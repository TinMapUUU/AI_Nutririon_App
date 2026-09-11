from __future__ import annotations

import hashlib
import logging
from calendar import monthrange
from contextlib import asynccontextmanager
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from typing import AsyncIterator

from fastapi import HTTPException, status
from sqlalchemy import func, select, text, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.payment import (
    QuotaReservation,
    QuotaReservationStatus,
    UsageActionType,
    UsageLog,
    UsagePoolType,
)
from app.models.subscription import Subscription
from app.policies.quota_manifest import (
    POLICY_VERSION,
    QUOTA_POLICIES,
    PlanKey,
    QuotaDefinition,
)
from app.services.payment_service import PRODUCT_PLAN_MAPPING, get_subscription_by_user_id, is_entitled

logger = logging.getLogger(__name__)

CREDIT_USD = 0.001
RESERVATION_TTL = timedelta(hours=1)


@dataclass(frozen=True)
class QuotaWindow:
    start_at: datetime
    reset_at: datetime


@dataclass(frozen=True)
class EffectivePlan:
    plan_key: PlanKey
    subscription: Subscription | None

    @property
    def is_premium(self) -> bool:
        return self.plan_key != "free"


@dataclass(frozen=True)
class UsageLimit:
    allowed: bool
    reset_at: datetime
    used: int
    limit: int
    unit: str
    reset_window: str
    policy_version: str
    plan_key: PlanKey

    @property
    def remaining(self) -> int:
        return max(0, self.limit - self.used)


@dataclass(frozen=True)
class QuotaReservationHandle:
    reservation_id: str
    pool_type: UsagePoolType
    action_type: UsageActionType
    amount: float
    usage: UsageLimit


class QuotaConfigurationError(HTTPException):
    def __init__(self) -> None:
        super().__init__(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Usage limits are temporarily unavailable",
        )


class UsageLimitExceeded(HTTPException):
    def __init__(
        self,
        *,
        pool_type: UsagePoolType,
        plan_key: PlanKey,
        limit: int,
        used: int,
        reset_at: datetime,
    ):
        super().__init__(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail={
                "code": "ai_quota_exhausted",
                "feature": pool_type.value,
                "plan": plan_key,
                "limit": limit,
                "used": min(used, limit),
                "remaining": max(0, limit - used),
                "reset_at": reset_at.isoformat().replace("+00:00", "Z"),
            },
        )


class QuotaReservationExpiredError(RuntimeError):
    pass


def utc_now() -> datetime:
    return datetime.now(timezone.utc)


def _as_utc(value: datetime) -> datetime:
    if value.tzinfo is None:
        return value.replace(tzinfo=timezone.utc)
    return value.astimezone(timezone.utc)


def next_utc_day_start(now: datetime | None = None) -> datetime:
    current = _as_utc(now or utc_now())
    tomorrow = current.date() + timedelta(days=1)
    return datetime(tomorrow.year, tomorrow.month, tomorrow.day, tzinfo=timezone.utc)


def current_utc_day_start(now: datetime | None = None) -> datetime:
    current = _as_utc(now or utc_now())
    return datetime(current.year, current.month, current.day, tzinfo=timezone.utc)


def current_utc_month_start(now: datetime | None = None) -> datetime:
    current = _as_utc(now or utc_now())
    return datetime(current.year, current.month, 1, tzinfo=timezone.utc)


def next_utc_month_start(now: datetime | None = None) -> datetime:
    current = _as_utc(now or utc_now())
    if current.month == 12:
        return datetime(current.year + 1, 1, 1, tzinfo=timezone.utc)
    return datetime(current.year, current.month + 1, 1, tzinfo=timezone.utc)


def add_months_clamped(value: datetime, months: int, *, anchor_day: int | None = None) -> datetime:
    current = _as_utc(value)
    month_index = current.year * 12 + current.month - 1 + months
    year, zero_based_month = divmod(month_index, 12)
    month = zero_based_month + 1
    day = min(anchor_day or current.day, monthrange(year, month)[1])
    return current.replace(year=year, month=month, day=day)


def anchored_month_window(anchor: datetime, now: datetime | None = None) -> QuotaWindow:
    anchor_utc = _as_utc(anchor)
    current = _as_utc(now or utc_now())
    month_offset = (current.year - anchor_utc.year) * 12 + current.month - anchor_utc.month
    start_at = add_months_clamped(anchor_utc, month_offset, anchor_day=anchor_utc.day)
    if start_at > current:
        month_offset -= 1
        start_at = add_months_clamped(anchor_utc, month_offset, anchor_day=anchor_utc.day)
    reset_at = add_months_clamped(anchor_utc, month_offset + 1, anchor_day=anchor_utc.day)
    return QuotaWindow(start_at=start_at, reset_at=reset_at)


def billing_cycle_month_window(subscription: Subscription | None, now: datetime | None = None) -> QuotaWindow:
    current = _as_utc(now or utc_now())
    if subscription is None:
        return QuotaWindow(current_utc_month_start(current), next_utc_month_start(current))

    explicit_start = (
        _as_utc(subscription.current_period_start)
        if getattr(subscription, "current_period_start", None) is not None
        else None
    )
    explicit_end = (
        _as_utc(subscription.current_period_end)
        if getattr(subscription, "current_period_end", None) is not None
        else None
    )
    if explicit_start is not None and explicit_end is not None and explicit_start <= current < explicit_end:
        return QuotaWindow(explicit_start, explicit_end)
    if explicit_start is not None:
        return anchored_month_window(explicit_start, current)
    if explicit_end is not None:
        fallback_anchor = add_months_clamped(explicit_end, -1, anchor_day=explicit_end.day)
        return anchored_month_window(fallback_anchor, current)
    return QuotaWindow(current_utc_month_start(current), next_utc_month_start(current))


def quota_window(
    policy: QuotaDefinition,
    subscription: Subscription | None,
    now: datetime | None = None,
) -> QuotaWindow:
    current = _as_utc(now or utc_now())
    if policy.reset_window == "utc_day":
        return QuotaWindow(current_utc_day_start(current), next_utc_day_start(current))
    if policy.reset_window == "billing_cycle_month":
        return billing_cycle_month_window(subscription, current)
    return QuotaWindow(current_utc_month_start(current), next_utc_month_start(current))


def _user_log_id(user_id: str) -> str:
    return hashlib.sha256(user_id.encode("utf-8")).hexdigest()[:16]


def _advisory_lock_id(user_id: str, pool_type: UsagePoolType, window: QuotaWindow) -> int:
    key = f"{user_id}:{pool_type.value}:{window.start_at.isoformat()}:{window.reset_at.isoformat()}"
    return int.from_bytes(hashlib.sha256(key.encode("utf-8")).digest()[:8], byteorder="big", signed=True)


def resolve_plan_key(subscription: Subscription | None) -> PlanKey:
    if not is_entitled(subscription):
        return "free"

    product_id = subscription.product_id or ""
    plan_key = PRODUCT_PLAN_MAPPING.get(product_id)
    if plan_key is None:
        logger.error(
            "quota_policy_unknown_entitled_product",
            extra={
                "product_id": product_id or None,
                "entitlement": subscription.entitlement,
                "app_user_id_hash": _user_log_id(
                    str(getattr(subscription, "user_id", "unknown"))
                ),
            },
        )
        raise QuotaConfigurationError()
    return plan_key  # type: ignore[return-value]


async def resolve_effective_plan(db: AsyncSession, user_id: str) -> EffectivePlan:
    subscription = await get_subscription_by_user_id(db, user_id)
    return EffectivePlan(resolve_plan_key(subscription), subscription)


def quota_definition(
    subscription: Subscription | None,
    pool_type: UsagePoolType,
) -> tuple[PlanKey, QuotaDefinition]:
    plan_key = resolve_plan_key(subscription)
    return plan_key, QUOTA_POLICIES[plan_key].pools[pool_type.value]


def scan_daily_limit(subscription: Subscription | None) -> int:
    return quota_definition(subscription, UsagePoolType.NUTRITION_SCAN)[1].limit


def recipe_monthly_limit(subscription: Subscription | None) -> int:
    return quota_definition(subscription, UsagePoolType.RECIPE_AI)[1].limit


def quota_amount(policy: QuotaDefinition, estimated_credit_cost: float, request_count: int = 1) -> float:
    if policy.unit == "request_count":
        if request_count < 1:
            raise ValueError("request_count must be positive")
        return float(request_count)
    if estimated_credit_cost <= 0:
        raise ValueError("credit-cost quota reservations require a positive estimated cost")
    return float(estimated_credit_cost)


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


async def _active_reserved_usage(
    db: AsyncSession,
    *,
    user_id: str,
    pool_type: UsagePoolType,
    window: QuotaWindow,
    now: datetime,
    unit: str,
) -> float:
    usage_column = (
        func.count(UsageLog.id)
        if unit == "request_count"
        else func.coalesce(func.sum(UsageLog.credit_cost), 0.0)
    )
    usage_result = await db.execute(
        select(usage_column).where(
            UsageLog.user_id == user_id,
            UsageLog.pool_type == pool_type,
            UsageLog.created_at >= window.start_at,
            UsageLog.created_at < window.reset_at,
        )
    )
    reservation_result = await db.execute(
        select(func.coalesce(func.sum(QuotaReservation.amount), 0.0)).where(
            QuotaReservation.user_id == user_id,
            QuotaReservation.pool_type == pool_type,
            QuotaReservation.period_start == window.start_at,
            QuotaReservation.period_end == window.reset_at,
            QuotaReservation.status == QuotaReservationStatus.RESERVED,
            QuotaReservation.expires_at > now,
        )
    )
    return float(usage_result.scalar() or 0.0) + float(reservation_result.scalar() or 0.0)


def _usage_limit(
    *,
    plan_key: PlanKey,
    policy: QuotaDefinition,
    window: QuotaWindow,
    used: float,
) -> UsageLimit:
    safe_used = min(int(used), policy.limit)
    return UsageLimit(
        allowed=safe_used < policy.limit,
        reset_at=window.reset_at,
        used=safe_used,
        limit=policy.limit,
        unit=policy.unit,
        reset_window=policy.reset_window,
        policy_version=POLICY_VERSION,
        plan_key=plan_key,
    )


async def reserve_quota(
    db: AsyncSession,
    *,
    user_id: str,
    pool_type: UsagePoolType,
    action_type: UsageActionType,
    estimated_credit_cost: float,
    request_count: int = 1,
) -> QuotaReservationHandle:
    effective_plan = await resolve_effective_plan(db, user_id)
    plan_key = effective_plan.plan_key
    policy = QUOTA_POLICIES[plan_key].pools[pool_type.value]
    now = utc_now()
    window = quota_window(policy, effective_plan.subscription, now)
    amount = quota_amount(policy, estimated_credit_cost, request_count)

    # End the read transaction opened by authentication/plan resolution. The advisory
    # lock below then protects only the short check-and-reserve transaction, never the AI call.
    await db.commit()
    try:
        await db.execute(
            text("SELECT pg_advisory_xact_lock(:lock_id)"),
            {"lock_id": _advisory_lock_id(user_id, pool_type, window)},
        )
        await db.execute(
            update(QuotaReservation)
            .where(
                QuotaReservation.user_id == user_id,
                QuotaReservation.pool_type == pool_type,
                QuotaReservation.period_start == window.start_at,
                QuotaReservation.period_end == window.reset_at,
                QuotaReservation.status == QuotaReservationStatus.RESERVED,
                QuotaReservation.expires_at <= now,
            )
            .values(status=QuotaReservationStatus.REFUNDED, refunded_at=now)
        )
        used = await _active_reserved_usage(
            db,
            user_id=user_id,
            pool_type=pool_type,
            window=window,
            now=now,
            unit=policy.unit,
        )
        if used + amount > policy.limit:
            await db.rollback()
            raise UsageLimitExceeded(
                pool_type=pool_type,
                plan_key=plan_key,
                limit=policy.limit,
                used=int(used),
                reset_at=window.reset_at,
            )

        reservation = QuotaReservation(
            user_id=user_id,
            plan_key=plan_key,
            action_type=action_type,
            pool_type=pool_type,
            period_start=window.start_at,
            period_end=window.reset_at,
            amount=amount,
            status=QuotaReservationStatus.RESERVED,
            expires_at=now + RESERVATION_TTL,
            created_at=now,
        )
        db.add(reservation)
        await db.flush()
        await db.commit()
    except HTTPException:
        raise
    except Exception:
        await db.rollback()
        logger.exception(
            "quota_reservation_failed",
            extra={"pool_type": pool_type.value, "app_user_id_hash": _user_log_id(user_id)},
        )
        raise

    usage = _usage_limit(
        plan_key=plan_key,
        policy=policy,
        window=window,
        used=used + amount,
    )
    return QuotaReservationHandle(
        reservation_id=reservation.id,
        pool_type=pool_type,
        action_type=action_type,
        amount=amount,
        usage=usage,
    )


async def complete_quota_reservation(
    db: AsyncSession,
    *,
    reservation_id: str,
    credit_cost: float,
    matched_local_model: bool = False,
    usage_entries: list[tuple[float, bool]] | None = None,
) -> UsageLog | None:
    now = utc_now()
    try:
        result = await db.execute(
            select(QuotaReservation)
            .where(QuotaReservation.id == reservation_id)
            .with_for_update()
        )
        reservation = result.scalar_one_or_none()
        if reservation is None:
            raise RuntimeError("Quota reservation not found")
        if reservation.status == QuotaReservationStatus.COMPLETED:
            await db.commit()
            return None
        if reservation.status == QuotaReservationStatus.REFUNDED or reservation.expires_at <= now:
            if reservation.status == QuotaReservationStatus.RESERVED:
                reservation.status = QuotaReservationStatus.REFUNDED
                reservation.refunded_at = now
            await db.commit()
            raise QuotaReservationExpiredError("Quota reservation expired before completion")

        reservation.status = QuotaReservationStatus.COMPLETED
        reservation.completed_at = now
        entries = usage_entries or [(credit_cost, matched_local_model)]
        if usage_entries is not None and reservation.amount != len(entries):
            raise ValueError("usage entry count must match reserved request count")
        logs = [
            UsageLog(
                user_id=reservation.user_id,
                action_type=reservation.action_type,
                pool_type=reservation.pool_type,
                credit_cost=entry_credit_cost,
                cost_usd_estimate=entry_credit_cost * CREDIT_USD,
                matched_local_model=entry_matched_local,
            )
            for entry_credit_cost, entry_matched_local in entries
        ]
        for log in logs:
            db.add(log)
        await db.flush()
        await db.commit()
        return logs[0]
    except QuotaReservationExpiredError:
        raise
    except Exception:
        await db.rollback()
        logger.exception("quota_reservation_completion_failed", extra={"reservation_id": reservation_id})
        raise


async def refund_quota_reservation(db: AsyncSession, *, reservation_id: str) -> bool:
    now = utc_now()
    try:
        result = await db.execute(
            select(QuotaReservation)
            .where(QuotaReservation.id == reservation_id)
            .with_for_update()
        )
        reservation = result.scalar_one_or_none()
        if reservation is None or reservation.status != QuotaReservationStatus.RESERVED:
            await db.commit()
            return False
        reservation.status = QuotaReservationStatus.REFUNDED
        reservation.refunded_at = now
        await db.commit()
        return True
    except Exception:
        await db.rollback()
        logger.exception("quota_reservation_refund_failed", extra={"reservation_id": reservation_id})
        raise


@asynccontextmanager
async def quota_reservation(
    db: AsyncSession,
    *,
    user_id: str,
    pool_type: UsagePoolType,
    action_type: UsageActionType,
    estimated_credit_cost: float,
    request_count: int = 1,
) -> AsyncIterator[QuotaReservationHandle]:
    handle = await reserve_quota(
        db,
        user_id=user_id,
        pool_type=pool_type,
        action_type=action_type,
        estimated_credit_cost=estimated_credit_cost,
        request_count=request_count,
    )
    try:
        yield handle
    except BaseException:
        await db.rollback()
        try:
            await refund_quota_reservation(db, reservation_id=handle.reservation_id)
        except Exception:
            logger.exception(
                "quota_reservation_refund_after_failure_failed",
                extra={
                    "reservation_id": handle.reservation_id,
                    "app_user_id_hash": _user_log_id(user_id),
                },
            )
        raise
    else:
        # This is a no-op after a successful completion and prevents forgotten
        # completion calls from leaving a live reservation.
        await refund_quota_reservation(db, reservation_id=handle.reservation_id)


async def ensure_nutrition_scan_allowed(
    db: AsyncSession,
    *,
    user_id: str,
    subscription: Subscription | None,
) -> UsageLimit:
    plan_key, policy = quota_definition(subscription, UsagePoolType.NUTRITION_SCAN)
    now = utc_now()
    window = quota_window(policy, subscription, now)
    used = await _active_reserved_usage(
        db,
        user_id=user_id,
        pool_type=UsagePoolType.NUTRITION_SCAN,
        window=window,
        now=now,
        unit=policy.unit,
    )
    if used >= policy.limit:
        raise UsageLimitExceeded(
            pool_type=UsagePoolType.NUTRITION_SCAN,
            plan_key=plan_key,
            limit=policy.limit,
            used=int(used),
            reset_at=window.reset_at,
        )
    return _usage_limit(plan_key=plan_key, policy=policy, window=window, used=used)


async def ensure_recipe_ai_allowed(
    db: AsyncSession,
    *,
    user_id: str,
    subscription: Subscription | None,
    estimated_credit_cost: float,
) -> UsageLimit:
    plan_key, policy = quota_definition(subscription, UsagePoolType.RECIPE_AI)
    now = utc_now()
    window = quota_window(policy, subscription, now)
    used = await _active_reserved_usage(
        db,
        user_id=user_id,
        pool_type=UsagePoolType.RECIPE_AI,
        window=window,
        now=now,
        unit=policy.unit,
    )
    amount = quota_amount(policy, estimated_credit_cost)
    if used + amount > policy.limit:
        raise UsageLimitExceeded(
            pool_type=UsagePoolType.RECIPE_AI,
            plan_key=plan_key,
            limit=policy.limit,
            used=int(used),
            reset_at=window.reset_at,
        )
    return _usage_limit(plan_key=plan_key, policy=policy, window=window, used=used)


async def get_usage_status(
    db: AsyncSession,
    *,
    user_id: str,
    subscription: Subscription | None,
) -> list[tuple[UsagePoolType, UsageLimit]]:
    plan_key = resolve_plan_key(subscription)
    now = utc_now()
    rows: list[tuple[UsagePoolType, UsageLimit]] = []
    for pool_type in (UsagePoolType.NUTRITION_SCAN, UsagePoolType.RECIPE_AI):
        policy = QUOTA_POLICIES[plan_key].pools[pool_type.value]
        window = quota_window(policy, subscription, now)
        used = await _active_reserved_usage(
            db,
            user_id=user_id,
            pool_type=pool_type,
            window=window,
            now=now,
            unit=policy.unit,
        )
        rows.append(
            (
                pool_type,
                _usage_limit(plan_key=plan_key, policy=policy, window=window, used=used),
            )
        )
    return rows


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
