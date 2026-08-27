import logging

from fastapi import APIRouter, Depends, Header, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials
from sqlalchemy.ext.asyncio import AsyncSession
from app.core.database import get_db
from app.core.dependencies import bearer_scheme, get_current_user
from app.core.security import (
    AUTHENTICATION_ERROR_DETAIL,
    extract_user_id,
    verify_supabase_token_remotely as verify_supabase_token,
)
from app.models.user import User
from app.schemas.user import UserResponse, OnboardingRequest, validate_phone_number
from app.services.auth_service import get_or_create_user, complete_onboarding
from app.services.device_session_service import register_or_transfer_device
from pydantic import BaseModel, EmailStr, field_validator

router = APIRouter()
logger = logging.getLogger("uvicorn.error")


class SyncUserRequest(BaseModel):
    supabase_uid: str
    email: EmailStr
    name: str
    phone: str | None = None
    locale: str | None = None

    @field_validator("phone")
    @classmethod
    def validate_optional_phone(cls, value: str | None) -> str | None:
        return validate_phone_number(value) if value else value


def _get_verified_boolean_claim(payload: dict, claim: str) -> bool:
    value = payload.get(claim)
    if isinstance(value, bool):
        return value

    user_metadata = payload.get("user_metadata")
    return isinstance(user_metadata, dict) and user_metadata.get(claim) is True


def _phone_claim_matches(payload: dict, phone: str | None) -> bool:
    verified_phone = payload.get("phone")
    if not phone or not isinstance(verified_phone, str) or not verified_phone:
        return False

    try:
        return validate_phone_number(verified_phone) == phone
    except ValueError:
        return False


@router.post("/sync", response_model=UserResponse, status_code=status.HTTP_200_OK)
async def sync_user(
    body: SyncUserRequest,
    credentials: HTTPAuthorizationCredentials = Depends(bearer_scheme),
    db: AsyncSession = Depends(get_db),
    x_device_id: str | None = Header(default=None, alias="X-Device-ID"),
    x_device_label: str | None = Header(default=None, alias="X-Device-Label"),
):
    logger.info("AUTH_SYNC_START")
    try:
        payload = await verify_supabase_token(credentials.credentials)
        token_user_id = extract_user_id(payload)
    except ValueError as exc:
        logger.warning("AUTH_SYNC_REJECTED reason=invalid_token")
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=AUTHENTICATION_ERROR_DETAIL,
        ) from exc

    if token_user_id != body.supabase_uid:
        logger.warning("AUTH_SYNC_REJECTED reason=uid_mismatch")
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Identity mismatch")

    verified_email = payload.get("email")
    if (
        not isinstance(verified_email, str)
        or not verified_email
        or verified_email.casefold() != str(body.email).casefold()
    ):
        logger.warning("AUTH_SYNC_REJECTED reason=email_mismatch")
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Identity mismatch")

    logger.info("AUTH_SYNC_IDENTITY_VERIFIED")

    email_verified = _get_verified_boolean_claim(payload, "email_verified")
    phone_verified = (
        _get_verified_boolean_claim(payload, "phone_verified")
        and _phone_claim_matches(payload, body.phone)
    )

    try:
        user = await get_or_create_user(
            db,
            token_user_id,
            verified_email,
            body.name,
            phone=body.phone,
            phone_verified=phone_verified,
            email_verified=email_verified,
            locale=body.locale,
        )
    except ValueError as exc:
        logger.warning("AUTH_SYNC_REJECTED reason=identity_conflict")
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Identity mismatch") from exc
    if not x_device_id:
        logger.warning("AUTH_SYNC_REJECTED reason=missing_device_id")
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="X-Device-ID is required")
    try:
        await register_or_transfer_device(
            db,
            user_id=token_user_id,
            device_id=x_device_id,
            device_label=x_device_label,
            token_payload=payload,
        )
    except HTTPException as exc:
        logger.warning("AUTH_SYNC_REJECTED reason=device_policy status=%d", exc.status_code)
        raise
    logger.info("AUTH_SYNC_SUCCESS")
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
