from fastapi import Depends, Header, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from sqlalchemy.orm import joinedload, selectinload
from app.core.database import get_db
from app.core.security import AUTHENTICATION_ERROR_DETAIL, extract_user_id, verify_supabase_token
from app.models.user import User
from app.models.subscription import Subscription
from app.services.payment_service import is_entitled
from app.services.device_session_service import assert_loaded_active_device

bearer_scheme = HTTPBearer()


async def get_current_user(
    credentials: HTTPAuthorizationCredentials = Depends(bearer_scheme),
    db: AsyncSession = Depends(get_db),
    x_device_id: str | None = Header(default=None, alias="X-Device-ID"),
) -> User:
    token = credentials.credentials
    try:
        payload = await verify_supabase_token(token)
        user_id = extract_user_id(payload)
    except ValueError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=AUTHENTICATION_ERROR_DETAIL,
        ) from exc

    result = await db.execute(
        select(User)
        .options(selectinload(User.profile), joinedload(User.active_device_session))
        .where(User.id == user_id)
    )
    user = result.scalar_one_or_none()
    if not user:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Tài khoản không tồn tại")
    assert_loaded_active_device(
        getattr(user, "active_device_session", None),
        x_device_id if isinstance(x_device_id, str) else None,
    )
    return user


async def get_premium_user(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> User:
    result = await db.execute(
        select(Subscription).where(Subscription.user_id == current_user.id)
    )
    sub = result.scalar_one_or_none()
    if not is_entitled(sub):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail={"error": "premium_required", "message": "Tinh nang nay can goi Premium"},
        )
    return current_user
