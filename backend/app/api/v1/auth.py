from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials
from sqlalchemy.ext.asyncio import AsyncSession
from app.core.database import get_db
from app.core.dependencies import bearer_scheme, get_current_user
from app.core.security import extract_user_id, verify_supabase_token
from app.models.user import User
from app.schemas.user import UserResponse, OnboardingRequest, validate_phone_number
from app.services.auth_service import get_or_create_user, complete_onboarding
from pydantic import BaseModel, EmailStr, field_validator

router = APIRouter()


class SyncUserRequest(BaseModel):
    supabase_uid: str
    email: EmailStr
    name: str
    phone: str | None = None
    phone_verified: bool = False
    email_verified: bool = False
    locale: str | None = None

    @field_validator("phone")
    @classmethod
    def validate_optional_phone(cls, value: str | None) -> str | None:
        return validate_phone_number(value) if value else value


@router.post("/sync", response_model=UserResponse, status_code=status.HTTP_200_OK)
async def sync_user(
    body: SyncUserRequest,
    credentials: HTTPAuthorizationCredentials = Depends(bearer_scheme),
    db: AsyncSession = Depends(get_db),
):
    try:
        payload = await verify_supabase_token(credentials.credentials)
        token_user_id = extract_user_id(payload)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail=str(e))

    if token_user_id != body.supabase_uid:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Identity mismatch")

    verified_email = payload.get("email")
    if (
        not isinstance(verified_email, str)
        or not verified_email
        or verified_email.casefold() != str(body.email).casefold()
    ):
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Identity mismatch")

    try:
        user = await get_or_create_user(
            db,
            token_user_id,
            verified_email,
            body.name,
            phone=body.phone,
            phone_verified=body.phone_verified,
            email_verified=body.email_verified,
            locale=body.locale,
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Identity mismatch") from exc
    return user


@router.post("/onboarding", response_model=UserResponse)
async def onboarding(
    body: OnboardingRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    try:
        user = await complete_onboarding(db, current_user, body)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail=str(exc)) from exc
    await db.refresh(user, ["profile"])
    return user


@router.get("/me", response_model=UserResponse)
async def get_me(current_user: User = Depends(get_current_user)):
    return current_user
