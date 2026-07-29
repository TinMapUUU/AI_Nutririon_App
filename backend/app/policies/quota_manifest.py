from __future__ import annotations

from dataclasses import asdict, dataclass
from typing import Literal

POLICY_VERSION = "2026-07-29"

PlanKey = Literal["free", "premium_monthly", "premium_annual", "premium_lifetime"]
PoolKey = Literal["nutrition_scan", "recipe_ai"]
QuotaUnit = Literal["request_count", "credit_cost"]
ResetWindow = Literal["utc_day", "billing_cycle_month", "utc_calendar_month"]


@dataclass(frozen=True)
class QuotaDefinition:
    limit: int
    unit: QuotaUnit
    reset_window: ResetWindow
    display_semantics: str
    shared_actions: tuple[str, ...] = ()


@dataclass(frozen=True)
class PlanQuotaPolicy:
    plan_key: PlanKey
    product_id: str | None
    pools: dict[PoolKey, QuotaDefinition]


def _pools(
    scan_limit: int,
    recipe_limit: int,
    *,
    scan_reset_window: ResetWindow,
    recipe_unit: QuotaUnit,
    recipe_reset_window: ResetWindow,
) -> dict[PoolKey, QuotaDefinition]:
    return {
        "nutrition_scan": QuotaDefinition(
            limit=scan_limit,
            unit="request_count",
            reset_window=scan_reset_window,
            display_semantics="Food scan requests.",
        ),
        "recipe_ai": QuotaDefinition(
            limit=recipe_limit,
            unit=recipe_unit,
            reset_window=recipe_reset_window,
            display_semantics="Shared allowance for recipe creation and optimization.",
            shared_actions=("recipe_create", "recipe_optimize"),
        ),
    }


QUOTA_POLICIES: dict[PlanKey, PlanQuotaPolicy] = {
    "free": PlanQuotaPolicy(
        "free",
        None,
        _pools(
            5,
            60,
            scan_reset_window="utc_day",
            recipe_unit="credit_cost",
            recipe_reset_window="utc_calendar_month",
        ),
    ),
    "premium_monthly": PlanQuotaPolicy(
        "premium_monthly",
        "premium_monthly",
        _pools(
            300,
            30,
            scan_reset_window="billing_cycle_month",
            recipe_unit="request_count",
            recipe_reset_window="billing_cycle_month",
        ),
    ),
    "premium_annual": PlanQuotaPolicy(
        "premium_annual",
        "premium_annual",
        _pools(
            300,
            30,
            scan_reset_window="utc_calendar_month",
            recipe_unit="request_count",
            recipe_reset_window="utc_calendar_month",
        ),
    ),
    "premium_lifetime": PlanQuotaPolicy(
        "premium_lifetime",
        "premium_lifetime",
        _pools(
            300,
            30,
            scan_reset_window="utc_calendar_month",
            recipe_unit="request_count",
            recipe_reset_window="utc_calendar_month",
        ),
    ),
}

PRODUCT_TO_PLAN: dict[str, PlanKey] = {
    policy.product_id: plan_key
    for plan_key, policy in QUOTA_POLICIES.items()
    if policy.product_id is not None
}


def public_manifest() -> dict[str, object]:
    return {
        "policy_version": POLICY_VERSION,
        "products": PRODUCT_TO_PLAN,
        "plans": {key: asdict(policy) for key, policy in QUOTA_POLICIES.items()},
    }
