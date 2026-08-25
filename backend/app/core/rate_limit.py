import hashlib
import logging
from dataclasses import dataclass
from datetime import datetime, timezone
from time import time
from typing import Awaitable, Callable

from fastapi import Depends, HTTPException, Request, status

from app.core.dependencies import get_current_user
from app.models.user import User

logger = logging.getLogger(__name__)

UNAUTHENTICATED_LIMIT = 20
RATE_LIMIT_MESSAGE = "Quá nhiều yêu cầu. Vui lòng thử lại sau."


@dataclass(frozen=True)
class RateLimitStatus:
    remaining: int
    reset_at: datetime


def get_rate_limiter(
    endpoint_key: str,
    limit: int,
    window_seconds: int,
    *,
    fail_closed: bool = False,
    hash_identity: bool = False,
    unauthenticated_limit: int = UNAUTHENTICATED_LIMIT,
    unavailable_message: str = "AI Coach is temporarily unavailable.",
) -> Callable[..., Awaitable[RateLimitStatus]]:
    if not endpoint_key or limit <= 0 or window_seconds <= 0 or unauthenticated_limit <= 0:
        raise ValueError("Invalid rate limit configuration")

    async def rate_limit_dependency(
        request: Request,
        current_user: User | None = Depends(get_current_user),
    ) -> RateLimitStatus:
        now = int(time())
        window = now // window_seconds
        retry_after_seconds = max(1, ((window + 1) * window_seconds) - now)
        reset_at = datetime.fromtimestamp(
            (window + 1) * window_seconds,
            tz=timezone.utc,
        )

        if current_user is not None and getattr(current_user, "id", None):
            identity = str(current_user.id)
            effective_limit = limit
        else:
            client_host = request.client.host if request.client else "unknown"
            identity = f"ip:{client_host}"
            effective_limit = unauthenticated_limit

        if hash_identity:
            identity = hashlib.sha256(identity.encode("utf-8")).hexdigest()[:32]

        key = f"rl:{identity}:{endpoint_key}:{window}"
        redis_client = getattr(request.app.state, "redis", None)
        if redis_client is None:
            logger.warning(
                "rate_limit_redis_unavailable",
                extra={"endpoint_key": endpoint_key, "reason": "client_missing"},
            )
            if fail_closed:
                raise HTTPException(
                    status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                    detail={"code": "rate_limit_unavailable", "message": unavailable_message},
                )
            return RateLimitStatus(remaining=effective_limit, reset_at=reset_at)

        try:
            async with redis_client.pipeline(transaction=True) as pipeline:
                pipeline.incr(key)
                pipeline.expire(key, retry_after_seconds)
                transaction_result = await pipeline.execute()

            if len(transaction_result) != 2 or not transaction_result[1]:
                raise RuntimeError("rate-limit counter expiry was not applied")
            request_count = int(transaction_result[0])
        except Exception as exc:
            logger.warning(
                "rate_limit_redis_unavailable",
                extra={
                    "endpoint_key": endpoint_key,
                    "error_type": type(exc).__name__,
                },
            )
            if fail_closed:
                raise HTTPException(
                    status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                    detail={"code": "rate_limit_unavailable", "message": unavailable_message},
                ) from exc
            return RateLimitStatus(remaining=effective_limit, reset_at=reset_at)

        if request_count > effective_limit:
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail={
                    "code": "rate_limit_exceeded",
                    "message": RATE_LIMIT_MESSAGE,
                    "retry_after_seconds": retry_after_seconds,
                    "limit": effective_limit,
                    "window_seconds": window_seconds,
                },
                headers={"Retry-After": str(retry_after_seconds)},
            )

        return RateLimitStatus(
            remaining=max(0, effective_limit - request_count),
            reset_at=reset_at,
        )

    return rate_limit_dependency
