from types import SimpleNamespace

import pytest
from fastapi import HTTPException

from app.api.v1 import payments as payments_api
from app.core.config import settings
from app.schemas.payment import PaymentSyncRequest
from app.services.payment_service import (
    RevenueCatConfigurationError,
    fetch_revenuecat_subscriber,
    sync_revenuecat_subscriber,
)


@pytest.mark.asyncio
async def test_missing_revenuecat_secret_raises_server_configuration_error(monkeypatch):
    monkeypatch.setattr(settings, "REVENUECAT_API_KEY", "")

    with pytest.raises(RevenueCatConfigurationError) as raised:
        await fetch_revenuecat_subscriber("test-user")
    assert raised.value.entitlement == "premium"
    assert raised.value.product_id is None
    assert raised.value.store is None


@pytest.mark.asyncio
async def test_payment_sync_does_not_expose_configuration_error(monkeypatch):
    async def fail_sync(*_args, **_kwargs):
        raise RevenueCatConfigurationError("REVENUECAT_API_KEY is not configured")

    monkeypatch.setattr(payments_api, "sync_revenuecat_subscriber", fail_sync)

    with pytest.raises(HTTPException) as raised:
        await payments_api.sync_payment_entitlement(
            PaymentSyncRequest(revenueCatAppUserId="test-user"),
            current_user=SimpleNamespace(id="test-user"),
            db=object(),
        )

    assert raised.value.status_code == 503
    assert raised.value.detail == "Payment synchronization is temporarily unavailable"
    assert "REVENUECAT_API_KEY" not in raised.value.detail


def test_unknown_revenuecat_product_is_not_mapped():
    from app.services.payment_service import PRODUCT_PLAN_MAPPING, UnknownRevenueCatProductError

    assert {
        "premium_monthly": "premium_monthly",
        "premium_annual": "premium_annual",
        "premium_lifetime": "premium_lifetime",
        "mupy_premium:monthly": "premium_monthly",
        "mupy_premium:annual": "premium_annual",
        "mupy_premium_lifetime": "premium_lifetime",
    }.items() <= PRODUCT_PLAN_MAPPING.items()
    error = UnknownRevenueCatProductError(
        product_id="test_store_unknown",
        entitlement="premium",
        store="app_store",
        app_user_id="user",
    )
    assert "test_store_unknown" not in str(error)


@pytest.mark.asyncio
@pytest.mark.parametrize(
    ("product_identifier", "expected_product_id", "is_lifetime"),
    [
        ("mupy_premium:monthly", "premium_monthly", False),
        ("mupy_premium:annual", "premium_annual", False),
        ("mupy_premium_lifetime", "premium_lifetime", True),
    ],
)
async def test_payment_sync_recognizes_products_under_nonstandard_entitlements(
    monkeypatch,
    product_identifier,
    expected_product_id,
    is_lifetime,
):
    from app.models.subscription import SubscriptionPlan, SubscriptionStatus
    from app.services import payment_service

    subscription = SimpleNamespace()

    class FakeDatabase:
        async def flush(self):
            return None

    async def fetch_subscriber(_app_user_id):
        return {
            "subscriber": {
                "entitlements": {
                    "premium_access_from_store": {
                        "product_identifier": product_identifier,
                        "store": "play_store",
                        **(
                            {}
                            if is_lifetime
                            else {"expires_date": "2099-01-01T00:00:00Z"}
                        ),
                    }
                }
            }
        }

    async def get_subscription(*_args, **_kwargs):
        return subscription

    async def flush():
        return None

    monkeypatch.setattr(payment_service, "fetch_revenuecat_subscriber", fetch_subscriber)
    monkeypatch.setattr(payment_service, "get_or_create_subscription", get_subscription)

    result = await sync_revenuecat_subscriber(FakeDatabase(), "test-user")

    assert result is subscription
    assert subscription.plan == SubscriptionPlan.PREMIUM
    assert subscription.status == SubscriptionStatus.ACTIVE
    assert subscription.product_id == expected_product_id
    assert subscription.is_lifetime is is_lifetime
    assert (subscription.expires_at is None) is is_lifetime
