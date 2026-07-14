from __future__ import annotations

from dataclasses import dataclass
from datetime import datetime, timedelta, timezone

from fastapi import HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.payment import UsageActionType, UsageLog, UsagePoolType
from app.models.subscription import Subscription
from app.services.payment_service import is_entitled

CREDIT_USD = 0.001

RECIPE_MONTHLY_CREDITS = {
    "premium_monthly": 700,
    "premium_annual": 800,
    "premium_lifetime": 700,
}

SCAN_DAILY_CAP = {
    "premium_monthly": 5,
    "premium_annual": 6,
    "premium_lifetime": 5,
}

FREE_SCAN_DAILY_CAP = 5
FREE_RECIPE_MONTHLY_CREDITS = 60


@dataclass(frozen=True)
class UsageLimit:
    allowed: bool
    reset_at: datetime
    used: float
    limit: float


class UsageLimitExceeded(HTTPException):
    def __init__(self, *, pool_type: UsagePoolType, reset_at: datetime):
        super().__init__(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail={
                "error": "soft_limit_reached",
                "resetAt": reset_at.isoformat().replace("+00:00", "Z"),
                "poolType": pool_type.value,
                "message": "Bạn đang dùng khá tích cực. Tính năng này sẽ tự reset theo chu kỳ.",
            },
        )


def utc_now() -> datetime:
    return datetime.now(timezone.utc)


def next_utc_day_start(now: datetime | None = None) -> datetime:
    current = now or utc_now()
    tomorrow = current.date() + timedelta(days=1)
    return datetime(tomorrow.year, tomorrow.month, tomorrow.day, tzinfo=timezone.utc)


def current_utc_day_start(now: datetime | None = None) -> datetime:
    current = now or utc_now()
    return datetime(current.year, current.month, current.day, tzinfo=timezone.utc)


def current_utc_month_start(now: datetime | None = None) -> datetime:
    current = now or utc_now()
    return datetime(current.year, current.month, 1, tzinfo=timezone.utc)


def next_utc_month_start(now: datetime | None = None) -> datetime:
    current = now or utc_now()
    if current.month == 12:
        return datetime(current.year + 1, 1, 1, tzinfo=timezone.utc)
    return datetime(current.year, current.month + 1, 1, tzinfo=timezone.utc)


def scan_daily_limit(subscription: Subscription | None) -> int:
    if is_entitled(subscription):
        return SCAN_DAILY_CAP.get(subscription.product_id or "", FREE_SCAN_DAILY_CAP)
    return FREE_SCAN_DAILY_CAP


def recipe_monthly_limit(subscription: Subscription | None) -> int:
    if is_entitled(subscription):
        return RECIPE_MONTHLY_CREDITS.get(subscription.product_id or "", 700)
    return FREE_RECIPE_MONTHLY_CREDITS


async def get_usage_sum(
    db: AsyncSession,
    *,
    user_id: str,
    pool_type: UsagePoolType,
    start_at: datetime,
) -> float:
    result = await db.execute(
        select(func.coalesce(func.sum(UsageLog.credit_cost), 0.0)).where(
            UsageLog.user_id == user_id,
            UsageLog.pool_type == pool_type,
            UsageLog.created_at >= start_at,
        )
    )
    return float(result.scalar() or 0.0)


async def get_usage_count(
    db: AsyncSession,
    *,
    user_id: str,
    pool_type: UsagePoolType,
    start_at: datetime,
) -> int:
    result = await db.execute(
        select(func.count(UsageLog.id)).where(
            UsageLog.user_id == user_id,
            UsageLog.pool_type == pool_type,
            UsageLog.created_at >= start_at,
        )
    )
    return int(result.scalar() or 0)


async def ensure_nutrition_scan_allowed(
    db: AsyncSession,
    *,
    user_id: str,
    subscription: Subscription | None,
) -> UsageLimit:
    start_at = current_utc_day_start()
    used = await get_usage_count(db, user_id=user_id, pool_type=UsagePoolType.NUTRITION_SCAN, start_at=start_at)
    limit = scan_daily_limit(subscription)
    reset_at = next_utc_day_start()
    if used >= limit:
        raise UsageLimitExceeded(pool_type=UsagePoolType.NUTRITION_SCAN, reset_at=reset_at)
    return UsageLimit(True, reset_at, float(used), float(limit))


async def ensure_recipe_ai_allowed(
    db: AsyncSession,
    *,
    user_id: str,
    subscription: Subscription | None,
    estimated_credit_cost: float,
) -> UsageLimit:
    start_at = current_utc_month_start()
    used = await get_usage_sum(db, user_id=user_id, pool_type=UsagePoolType.RECIPE_AI, start_at=start_at)
    limit = recipe_monthly_limit(subscription)
    reset_at = next_utc_month_start()
    if used + estimated_credit_cost > limit:
        raise UsageLimitExceeded(pool_type=UsagePoolType.RECIPE_AI, reset_at=reset_at)
    return UsageLimit(True, reset_at, used, float(limit))


async def log_usage(
    db: AsyncSession,
    *,
    user_id: str,
    action_type: UsageActionType,
    pool_type: UsagePoolType,
    credit_cost: float,
    matched_local_model: bool = False,
) -> UsageLog:
    log = UsageLog(
        user_id=user_id,
        action_type=action_type,
        pool_type=pool_type,
        credit_cost=credit_cost,
        cost_usd_estimate=credit_cost * CREDIT_USD,
        matched_local_model=matched_local_model,
    )
    db.add(log)
    await db.flush()
    return log
