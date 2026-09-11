from datetime import datetime, timezone
from pathlib import Path
from types import SimpleNamespace

import pytest
from fastapi import HTTPException

from app.api.v1 import payments as payments_api
from app.models.payment import UsagePoolType
from app.models.subscription import SubscriptionPlan, SubscriptionStatus
from app.policies.quota_manifest import POLICY_VERSION, QUOTA_POLICIES
from app.services import usage_service


def subscription(product_id: str):
    return SimpleNamespace(
        entitlement="premium",
        expires_at=None,
        is_lifetime=product_id == "premium_lifetime",
        plan=SubscriptionPlan.PREMIUM,
        product_id=product_id,
        status=SubscriptionStatus.ACTIVE,
        current_period_start=datetime(2026, 7, 15, tzinfo=timezone.utc),
        current_period_end=datetime(2026, 8, 15, tzinfo=timezone.utc),
    )


@pytest.mark.parametrize(
    ("product_id", "scan_limit", "recipe_limit"),
    [
        (None, 5, 60),
        ("premium_monthly", 300, 30),
        ("premium_annual", 300, 30),
        ("premium_lifetime", 300, 30),
    ],
)
def test_plan_limits_match_enforced_policy(product_id, scan_limit, recipe_limit):
    current_subscription = subscription(product_id) if product_id else None
    assert usage_service.scan_daily_limit(current_subscription) == scan_limit
    assert usage_service.recipe_monthly_limit(current_subscription) == recipe_limit


def test_batch_scan_quota_amount_counts_each_image_without_changing_policy():
    policy = QUOTA_POLICIES["free"].pools["nutrition_scan"]
    assert policy.limit == 5
    assert policy.unit == "request_count"
    assert usage_service.quota_amount(policy, estimated_credit_cost=50, request_count=5) == 5


def test_unknown_entitled_product_fails_closed(caplog):
    with pytest.raises(HTTPException) as raised:
        usage_service.scan_daily_limit(subscription("premium_unknown"))

    assert raised.value.status_code == 503
    assert raised.value.detail == "Usage limits are temporarily unavailable"
    assert "quota_policy_unknown_entitled_product" in caplog.text


def test_quota_windows_are_utc_calendar_boundaries():
    now = datetime(2026, 12, 31, 23, 30, tzinfo=timezone.utc)
    assert usage_service.current_utc_day_start(now) == datetime(2026, 12, 31, tzinfo=timezone.utc)
    assert usage_service.next_utc_day_start(now) == datetime(2027, 1, 1, tzinfo=timezone.utc)
    assert usage_service.current_utc_month_start(now) == datetime(2026, 12, 1, tzinfo=timezone.utc)
    assert usage_service.next_utc_month_start(now) == datetime(2027, 1, 1, tzinfo=timezone.utc)
    assert QUOTA_POLICIES["premium_lifetime"].pools["recipe_ai"].reset_window == "utc_calendar_month"


def test_generate_and_optimize_share_recipe_pool():
    policy = QUOTA_POLICIES["premium_monthly"].pools["recipe_ai"]
    assert policy.shared_actions == ("recipe_create", "recipe_optimize")


@pytest.mark.parametrize(
    ("anchor_day", "expected_day"),
    [(29, 28), (30, 28), (31, 28)],
)
def test_monthly_anchor_handles_short_february(anchor_day, expected_day):
    anchor = datetime(2023, 1, anchor_day, tzinfo=timezone.utc)
    assert usage_service.add_months_clamped(anchor, 1, anchor_day=anchor_day) == datetime(
        2023, 2, expected_day, tzinfo=timezone.utc
    )


class ScalarResult:
    def __init__(self, value):
        self.value = value

    def scalar(self):
        return self.value


class FakeDb:
    def __init__(self, values):
        self.values = iter(values)

    async def execute(self, _query):
        return ScalarResult(next(self.values))


@pytest.mark.asyncio
async def test_scan_count_and_recipe_credit_sum_keep_zero_cost_semantics():
    scan_count = await usage_service.get_usage_count(
        FakeDb([1]),
        user_id="user",
        pool_type=UsagePoolType.NUTRITION_SCAN,
        start_at=datetime(2026, 1, 1, tzinfo=timezone.utc),
    )
    recipe_sum = await usage_service.get_usage_sum(
        FakeDb([0.0]),
        user_id="user",
        pool_type=UsagePoolType.RECIPE_AI,
        start_at=datetime(2026, 1, 1, tzinfo=timezone.utc),
    )
    assert scan_count == 1
    assert recipe_sum == 0.0


@pytest.mark.asyncio
async def test_scan_reset_at_is_next_utc_day_start(monkeypatch):
    fixed_now = datetime(2026, 7, 31, 23, 59, tzinfo=timezone.utc)
    monkeypatch.setattr(usage_service, "utc_now", lambda: fixed_now)
    result = await usage_service.ensure_nutrition_scan_allowed(
        FakeDb([0, 0]),
        user_id="user",
        subscription=None,
    )
    assert result.reset_at == datetime(2026, 8, 1, 0, 0, tzinfo=timezone.utc)
    assert result.reset_window == "utc_day"


@pytest.mark.asyncio
async def test_recipe_reset_at_is_next_utc_calendar_month(monkeypatch):
    fixed_now = datetime(2026, 7, 31, 23, 59, tzinfo=timezone.utc)
    monkeypatch.setattr(usage_service, "utc_now", lambda: fixed_now)
    result = await usage_service.ensure_recipe_ai_allowed(
        FakeDb([0.0, 0.0]),
        user_id="user",
        subscription=None,
        estimated_credit_cost=1.0,
    )
    assert result.reset_at == datetime(2026, 8, 1, 0, 0, tzinfo=timezone.utc)
    assert result.reset_window == "utc_calendar_month"


@pytest.mark.parametrize(
    ("product_id", "pool_type", "expected_reset", "reset_window"),
    [
        (
            "premium_monthly",
            UsagePoolType.NUTRITION_SCAN,
            datetime(2026, 8, 15, tzinfo=timezone.utc),
            "billing_cycle_month",
        ),
        (
            "premium_annual",
            UsagePoolType.NUTRITION_SCAN,
            datetime(2026, 8, 1, tzinfo=timezone.utc),
            "utc_calendar_month",
        ),
        (
            "premium_lifetime",
            UsagePoolType.RECIPE_AI,
            datetime(2026, 8, 1, tzinfo=timezone.utc),
            "utc_calendar_month",
        ),
    ],
)
async def test_reset_at_is_independent_for_each_premium_pool(
    monkeypatch, product_id, pool_type, expected_reset, reset_window
):
    fixed_now = datetime(2026, 7, 31, 23, 59, tzinfo=timezone.utc)
    monkeypatch.setattr(usage_service, "utc_now", lambda: fixed_now)
    current_subscription = subscription(product_id)
    if pool_type == UsagePoolType.NUTRITION_SCAN:
        result = await usage_service.ensure_nutrition_scan_allowed(
            FakeDb([0, 0]),
            user_id="user",
            subscription=current_subscription,
        )
    else:
        result = await usage_service.ensure_recipe_ai_allowed(
            FakeDb([0, 0]),
            user_id="user",
            subscription=current_subscription,
            estimated_credit_cost=1.0,
        )
    assert result.reset_at == expected_reset
    assert result.reset_window == reset_window


def test_quota_exhausted_error_is_structured():
    error = usage_service.UsageLimitExceeded(
        pool_type=UsagePoolType.RECIPE_AI,
        plan_key="premium_monthly",
        limit=30,
        used=31,
        reset_at=datetime(2026, 8, 15, tzinfo=timezone.utc),
    )
    assert error.status_code == 429
    assert error.detail == {
        "code": "ai_quota_exhausted",
        "feature": "recipe_ai",
        "plan": "premium_monthly",
        "limit": 30,
        "used": 30,
        "remaining": 0,
        "reset_at": "2026-08-15T00:00:00Z",
    }


@pytest.mark.asyncio
async def test_usage_api_returns_next_reset_for_each_pool(monkeypatch):
    fixed_now = datetime(2026, 7, 31, 23, 59, tzinfo=timezone.utc)
    monkeypatch.setattr(usage_service, "utc_now", lambda: fixed_now)
    async def no_subscription(*_args, **_kwargs):
        return None

    monkeypatch.setattr(payments_api, "get_subscription_by_user_id", no_subscription)
    response = await payments_api.get_usage(
        current_user=SimpleNamespace(id="user"),
        db=FakeDb([0, 0, 0.0, 0.0]),
    )
    resets = {item.pool: item.reset_at for item in response.pools}
    assert resets["nutrition_scan"] == datetime(2026, 8, 1, tzinfo=timezone.utc)
    assert resets["recipe_ai"] == datetime(2026, 8, 1, tzinfo=timezone.utc)


@pytest.mark.asyncio
async def test_usage_api_returns_policy_metadata(monkeypatch):
    reset_at = datetime(2026, 8, 1, tzinfo=timezone.utc)
    usage = usage_service.UsageLimit(
        True,
        reset_at,
        2.0,
        5.0,
        "request_count",
        "utc_day",
        POLICY_VERSION,
        "premium_monthly",
    )

    async def fake_subscription(*_args, **_kwargs):
        return subscription("premium_monthly")

    async def fake_status(*_args, **_kwargs):
        return [(UsagePoolType.NUTRITION_SCAN, usage)]

    monkeypatch.setattr(payments_api, "get_subscription_by_user_id", fake_subscription)
    monkeypatch.setattr(payments_api, "get_usage_status", fake_status)
    response = await payments_api.get_usage(current_user=SimpleNamespace(id="user"), db=object())
    item = response.pools[0]
    assert item.remaining == 3.0
    assert item.unit == "request_count"
    assert item.reset_at == reset_at
    assert item.reset_window == "utc_day"
    assert item.policy_version == POLICY_VERSION


def test_generated_mobile_manifest_matches_backend():
    from scripts.export_quota_manifest import OUTPUT_PATH, render

    if not Path(OUTPUT_PATH).exists():
        pytest.skip("mobile source is not mounted in the backend container")
    assert Path(OUTPUT_PATH).read_text(encoding="utf-8") == render()


def test_usage_service_and_config_do_not_duplicate_quota_literals():
    root = Path(__file__).resolve().parents[1]
    usage_source = (root / "app/services/usage_service.py").read_text(encoding="utf-8")
    config_source = (root / "app/core/config.py").read_text(encoding="utf-8")
    assert "RECIPE_MONTHLY_CREDITS" not in usage_source
    assert "SCAN_DAILY_CAP" not in usage_source
    assert "AI_SCAN_DAILY_FREE_LIMIT" not in config_source
