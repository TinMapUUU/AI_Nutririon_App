import hashlib
import logging

from fastapi import APIRouter, Depends, HTTPException, Request, status
from fastapi.security import HTTPAuthorizationCredentials
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.database import get_db
from app.core.dependencies import bearer_scheme
from app.core.rate_limit import RateLimitStatus, get_rate_limiter
from app.core.security import (
    AUTHENTICATION_ERROR_DETAIL,
    extract_user_id,
    verify_supabase_token_remotely as verify_supabase_token,
)
from app.schemas.account import (
    AccountDeletionRequestAccepted,
    AccountDeletionRequestCreate,
    AccountDeletionResponse,
)
from app.services.account_service import create_deletion_request, delete_authenticated_account
from app.services.coach_state_service import CoachStateStore, CoachStateUnavailable

router = APIRouter()
logger = logging.getLogger(__name__)

DELETE_REQUEST_MESSAGE = (
    "Yêu cầu đã được ghi nhận. Nếu email khớp với tài khoản Mupy, "
    "chúng tôi sẽ liên hệ để xác minh."
)
DELETE_ACCOUNT_MESSAGE = "Tài khoản Mupy đã được xóa."
_delete_request_limiter = get_rate_limiter(
    "account_delete_request",
    5,
    3600,
    fail_closed=True,
    hash_identity=True,
    unauthenticated_limit=5,
    unavailable_message="Dịch vụ tạm thời không khả dụng.",
)


async def limit_delete_request(request: Request) -> RateLimitStatus:
    return await _delete_request_limiter(request, current_user=None)


@router.post(
    "/delete-request",
    response_model=AccountDeletionRequestAccepted,
    status_code=status.HTTP_202_ACCEPTED,
    dependencies=[Depends(limit_delete_request)],
)
async def request_account_deletion(
    body: AccountDeletionRequestCreate,
    db: AsyncSession = Depends(get_db),
) -> AccountDeletionRequestAccepted:
    await create_deletion_request(db, str(body.email))
    return AccountDeletionRequestAccepted(message=DELETE_REQUEST_MESSAGE)


@router.delete("", response_model=AccountDeletionResponse)
async def delete_account(
    request: Request,
    credentials: HTTPAuthorizationCredentials = Depends(bearer_scheme),
    db: AsyncSession = Depends(get_db),
) -> AccountDeletionResponse:
    try:
        payload = await verify_supabase_token(credentials.credentials)
        user_id = extract_user_id(payload)
    except ValueError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=AUTHENTICATION_ERROR_DETAIL,
        ) from exc

    coach_state = CoachStateStore(
        getattr(request.app.state, "redis", None),
        conversation_ttl_seconds=settings.AI_COACH_CONVERSATION_TTL_SECONDS,
        idempotency_ttl_seconds=settings.AI_COACH_IDEMPOTENCY_TTL_SECONDS,
        wait_timeout_ms=settings.AI_COACH_TOTAL_TIMEOUT_MS,
    )
    try:
        await delete_authenticated_account(db, coach_state, user_id=user_id)
    except CoachStateUnavailable as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="account_deletion_unavailable",
        ) from exc
    except Exception as exc:
        logger.error(
            "account_deletion_failed",
            extra={
                "user_hash": hashlib.sha256(user_id.encode("utf-8")).hexdigest()[:12],
                "error_type": type(exc).__name__,
            },
        )
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail="account_deletion_failed",
        ) from exc

    return AccountDeletionResponse(message=DELETE_ACCOUNT_MESSAGE)
