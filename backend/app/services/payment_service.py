from __future__ import annotations

import hashlib
import logging
from datetime import datetime, timezone
from typing import Any

import httpx
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.models.payment import RevenueCatEvent
from app.models.subscription import Subscription, SubscriptionPlan, SubscriptionStatus, SubscriptionStore
from app.policies.quota_manifest import PRODUCT_TO_PLAN
from app.models.user import User

logger = logging.getLogger(__name__)
PREMIUM_ENTITLEMENT = "premium"
DEFAULT_REVENUECAT_PRODUCT_ALIASES: dict[str, tuple[str, ...]] = {
    "premium_monthly": ("mupy_premium:monthly",),
    "premium_annual": ("mupy_premium:annual",),
    "premium_lifetime": ("mupy_premium_lifetime",),
}


def _product_aliases(value: str) -> tuple[str, ...]:
    return tuple(dict.fromkeys(item.strip() for item in value.split(",") if item.strip()))


def _build_product_plan_mapping() -> dict[str, str]:
    mapping: dict[str, str] = dict(PRODUCT_TO_PLAN)
    aliases_by_plan = {
        "premium_monthly": (
            *DEFAULT_REVENUECAT_PRODUCT_ALIASES["premium_monthly"],
            *_product_aliases(settings.REVENUECAT_MONTHLY_PRODUCT_ALIASES),
        ),
        "premium_annual": (
            *DEFAULT_REVENUECAT_PRODUCT_ALIASES["premium_annual"],
            *_product_aliases(settings.REVENUECAT_ANNUAL_PRODUCT_ALIASES),
        ),
        "premium_lifetime": (
            *DEFAULT_REVENUECAT_PRODUCT_ALIASES["premium_lifetime"],
            *_product_aliases(settings.REVENUECAT_LIFETIME_PRODUCT_ALIASES),
        ),
    }
    for plan_key, aliases in aliases_by_plan.items():
        for alias in aliases:
            existing_plan = mapping.get(alias)
            if existing_plan is not None and existing_plan != plan_key:
                logger.error(
                    "revenuecat_product_alias_conflict",
                    extra={"product_id": alias, "existing_plan": existing_plan, "configured_plan": plan_key},
                )
                continue
            mapping[alias] = plan_key
    return mapping


PRODUCT_PLAN_MAPPING = _build_product_plan_mapping()
REVENUECAT_PRODUCTS = set(PRODUCT_PLAN_MAPPING)
REVENUECAT_API_BASE = "https://api.revenuecat.com/v1"


class RevenueCatConfigurationError(RuntimeError):
    def __init__(
        self,
        message: str,
        *,
        entitlement: str | None = None,
        product_id: str | None = None,
        store: str | None = None,
    ):
        self.entitlement = entitlement
        self.product_id = product_id
        self.store = store
        super().__init__(message)


class UnknownRevenueCatProductError(RevenueCatConfigurationError):
    def __init__(self, *, product_id: str | None, entitlement: str | None, store: str | None, app_user_id: str):
        self.product_id = product_id
        self.entitlement = entitlement
        self.store = store
        self.app_user_id = app_user_id
        super().__init__("RevenueCat product is not mapped to a supported plan")


def _app_user_log_id(app_user_id: str) -> str:
    return hashlib.sha256(app_user_id.encode("utf-8")).hexdigest()[:16]


def is_entitled(subscription: Subscription | None) -> bool:
    if not subscription:
        return False
    if subscription.is_lifetime and subscription.status == SubscriptionStatus.ACTIVE:
        return True
    if subscription.status not in {
        SubscriptionStatus.ACTIVE,
        SubscriptionStatus.TRIAL,
        SubscriptionStatus.GRACE_PERIOD,
    }:
        return False
    if subscription.entitlement and subscription.entitlement != PREMIUM_ENTITLEMENT:
        return False
    if subscription.expires_at and subscription.expires_at <= datetime.now(timezone.utc):
        return False
    return subscription.plan == SubscriptionPlan.PREMIUM


async def get_subscription_by_user_id(db: AsyncSession, user_id: str) -> Subscription | None:
    result = await db.execute(select(Subscription).where(Subscription.user_id == user_id))
    return result.scalar_one_or_none()


def parse_revenuecat_datetime(value: Any) -> datetime | None:
    if value in (None, ""):
        return None
    if isinstance(value, (int, float)):
        return datetime.fromtimestamp(float(value) / 1000, tz=timezone.utc)
    if isinstance(value, str):
        try:
            text = value.replace("Z", "+00:00")
            parsed = datetime.fromisoformat(text)
            return parsed if parsed.tzinfo else parsed.replace(tzinfo=timezone.utc)
        except ValueError:
            return None
    return None


def parse_store(value: Any) -> SubscriptionStore | None:
    normalized = str(value or "").strip().lower()
    if normalized in {"stripe", "web", "promotional"}:
        return SubscriptionStore.WEB
    if normalized in {"app_store", "appstore", "mac_app_store"}:
        return SubscriptionStore.APP_STORE
    if normalized in {"play_store", "playstore", "google_play"}:
        return SubscriptionStore.PLAY_STORE
    return None


def get_product_id(event: dict[str, Any]) -> str | None:
    product_id = event.get("product_id") or event.get("product_identifier")
    return str(product_id).strip() if product_id else None


def get_subscriber_store(
    subscriber: dict[str, Any],
    premium: dict[str, Any],
    product_id: str | None,
) -> SubscriptionStore | None:
    direct_store = parse_store(premium.get("store") or subscriber.get("store"))
    if direct_store is not None:
        return direct_store
    if not product_id:
        return None

    for collection_name in ("subscriptions", "non_subscriptions"):
        collection = subscriber.get(collection_name)
        if not isinstance(collection, dict):
            continue
        records = collection.get(product_id)
        if isinstance(records, dict):
            records = [records]
        if not isinstance(records, list):
            continue
        for record in reversed(records):
            if isinstance(record, dict):
                parsed_store = parse_store(record.get("store"))
                if parsed_store is not None:
                    return parsed_store
    return None


async def get_or_create_subscription(db: AsyncSession, user_id: str, revenuecat_app_user_id: str) -> Subscription | None:
    user = await db.get(User, user_id)
    if not user:
        return None

    subscription = await get_subscription_by_user_id(db, user_id)
    if subscription:
        return subscription

    subscription = Subscription(
        user_id=user_id,
        plan=SubscriptionPlan.FREE,
        status=SubscriptionStatus.ACTIVE,
        revenuecat_app_user_id=revenuecat_app_user_id,
    )
    db.add(subscription)
    await db.flush()
    return subscription


def apply_revenuecat_state(
    subscription: Subscription,
    *,
    revenuecat_app_user_id: str,
    product_id: str | None,
    status: SubscriptionStatus,
    store: SubscriptionStore | None,
    current_period_start: datetime | None,
    current_period_end: datetime | None,
    will_renew: bool,
    is_lifetime: bool,
) -> None:
    subscription.revenuecat_app_user_id = revenuecat_app_user_id
    subscription.revenuecat_id = revenuecat_app_user_id
    subscription.entitlement = PREMIUM_ENTITLEMENT
    subscription.product_id = product_id
    subscription.plan = SubscriptionPlan.PREMIUM
    subscription.status = status
    subscription.store = store
    subscription.current_period_start = current_period_start
    subscription.current_period_end = current_period_end
    subscription.expires_at = current_period_end
    subscription.is_lifetime = is_lifetime
    subscription.will_renew = will_renew


async def apply_revenuecat_event(db: AsyncSession, event: dict[str, Any]) -> bool:
    event_id = str(event.get("id") or event.get("event_id") or "")
    event_type = str(event.get("type") or "").upper()
    app_user_id = str(event.get("app_user_id") or event.get("appUserId") or "").strip()
    if not event_id:
        event_id = f"{event_type}:{app_user_id}:{event.get('event_timestamp_ms') or event.get('event_timestamp')}"

    existing_event = await db.get(RevenueCatEvent, event_id)
    if existing_event:
        return False

    db.add(
        RevenueCatEvent(
            id=event_id,
            event_type=event_type or "UNKNOWN",
            app_user_id=app_user_id or None,
            payload=event,
        )
    )

    if not app_user_id:
        await db.flush()
        return True

    subscription = await get_or_create_subscription(db, app_user_id, app_user_id)
    if not subscription:
        await db.flush()
        return True

    product_id = get_product_id(event)
    plan_key = PRODUCT_PLAN_MAPPING.get(product_id or "")
    if (product_id and plan_key is None) or (
        event_type in {
            "INITIAL_PURCHASE",
            "RENEWAL",
            "UNCANCELLATION",
            "PRODUCT_CHANGE",
            "NON_RENEWING_PURCHASE",
        }
        and (not product_id or plan_key is None)
    ):
        store_value = str(event.get("store") or "")
        logger.error(
            "revenuecat_webhook_unmapped_product",
            extra={
                "entitlement": PREMIUM_ENTITLEMENT,
                "product_id": product_id,
                "store": store_value,
                "environment": settings.ENVIRONMENT,
                "app_user_id_hash": _app_user_log_id(app_user_id),
            },
        )
        raise UnknownRevenueCatProductError(
            product_id=product_id,
            entitlement=PREMIUM_ENTITLEMENT,
            store=store_value,
            app_user_id=app_user_id,
        )
    current_period_start = parse_revenuecat_datetime(
        event.get("purchased_at_ms")
        or event.get("purchased_at")
        or event.get("purchase_date_ms")
        or event.get("purchase_date")
    )
    current_period_end = parse_revenuecat_datetime(event.get("expiration_at_ms") or event.get("expiration_at"))
    store = parse_store(event.get("store"))
    canonical_product_id = plan_key if plan_key in {
        "premium_monthly",
        "premium_annual",
        "premium_lifetime",
    } else product_id
    is_lifetime = event_type == "NON_RENEWING_PURCHASE" or plan_key == "premium_lifetime"

    if event_type in {"INITIAL_PURCHASE", "RENEWAL", "UNCANCELLATION", "PRODUCT_CHANGE", "NON_RENEWING_PURCHASE"}:
        apply_revenuecat_state(
            subscription,
            revenuecat_app_user_id=app_user_id,
            product_id=canonical_product_id,
            status=SubscriptionStatus.ACTIVE,
            store=store,
            current_period_start=current_period_start,
            current_period_end=None if is_lifetime else current_period_end,
            will_renew=not is_lifetime,
            is_lifetime=is_lifetime,
        )
    elif event_type == "CANCELLATION":
        apply_revenuecat_state(
            subscription,
            revenuecat_app_user_id=app_user_id,
            product_id=canonical_product_id or subscription.product_id,
            status=SubscriptionStatus.ACTIVE,
            store=store or subscription.store,
            current_period_start=current_period_start or subscription.current_period_start,
            current_period_end=current_period_end or subscription.current_period_end,
            will_renew=False,
            is_lifetime=subscription.is_lifetime,
        )
    elif event_type == "EXPIRATION":
        subscription.status = SubscriptionStatus.EXPIRED
        subscription.will_renew = False
        subscription.current_period_end = current_period_end or subscription.current_period_end
        subscription.expires_at = subscription.current_period_end
    elif event_type == "BILLING_ISSUE":
        subscription.status = SubscriptionStatus.BILLING_ISSUE
        subscription.will_renew = True
    elif event_type == "TRANSFER":
        transferred_to = event.get("transferred_to") if isinstance(event.get("transferred_to"), list) else []
        if app_user_id in transferred_to:
            subscription.status = SubscriptionStatus.ACTIVE

    await db.flush()
    return True


async def fetch_revenuecat_subscriber(revenuecat_app_user_id: str) -> dict[str, Any]:
    api_key = settings.REVENUECAT_API_KEY.strip()
    if not api_key:
        logger.error(
            "revenuecat_sync_missing_api_key",
            extra={
                "entitlement": PREMIUM_ENTITLEMENT,
                "product_id": None,
                "store": None,
                "environment": settings.ENVIRONMENT,
                "app_user_id_hash": _app_user_log_id(revenuecat_app_user_id),
            },
        )
        raise RevenueCatConfigurationError(
            "REVENUECAT_API_KEY is not configured",
            entitlement=PREMIUM_ENTITLEMENT,
        )

    async with httpx.AsyncClient(timeout=15.0) as client:
        response = await client.get(
            f"{REVENUECAT_API_BASE}/subscribers/{revenuecat_app_user_id}",
            headers={"Authorization": f"Bearer {api_key}"},
        )
    response.raise_for_status()
    return response.json()


def get_premium_entitlement(entitlements: dict[str, Any]) -> dict[str, Any] | None:
    premium = entitlements.get(PREMIUM_ENTITLEMENT)
    if isinstance(premium, dict):
        return premium

    now = datetime.now(timezone.utc)
    for plan_key in ("premium_lifetime", "premium_annual", "premium_monthly"):
        for entitlement in entitlements.values():
            if not isinstance(entitlement, dict):
                continue
            product_id = get_product_id(entitlement)
            expires_at = parse_revenuecat_datetime(
                entitlement.get("expires_date") or entitlement.get("expires_date_ms")
            )
            is_active = expires_at is None or expires_at > now
            if product_id and PRODUCT_PLAN_MAPPING.get(product_id) == plan_key and is_active:
                return entitlement
    return None


async def sync_revenuecat_subscriber(db: AsyncSession, revenuecat_app_user_id: str) -> Subscription | None:
    data = await fetch_revenuecat_subscriber(revenuecat_app_user_id)
    subscriber = data.get("subscriber") if isinstance(data.get("subscriber"), dict) else {}
    entitlements = subscriber.get("entitlements") if isinstance(subscriber.get("entitlements"), dict) else {}
    premium = get_premium_entitlement(entitlements)

    subscription = await get_or_create_subscription(db, revenuecat_app_user_id, revenuecat_app_user_id)
    if not subscription:
        return None

    if not premium:
        subscription.revenuecat_app_user_id = revenuecat_app_user_id
        subscription.status = SubscriptionStatus.EXPIRED
        subscription.will_renew = False
        await db.flush()
        return subscription

    product_id = get_product_id(premium) or get_product_id(subscriber)
    store = get_subscriber_store(subscriber, premium, product_id)
    plan_key = PRODUCT_PLAN_MAPPING.get(product_id or "")
    if not product_id or plan_key is None:
        logger.error(
            "revenuecat_sync_unknown_product",
            extra={
                "entitlement": PREMIUM_ENTITLEMENT,
                "product_id": product_id,
                "store": store.value if store else str(premium.get("store") or ""),
                "environment": settings.ENVIRONMENT,
                "app_user_id_hash": _app_user_log_id(revenuecat_app_user_id),
            },
        )
        raise UnknownRevenueCatProductError(
            product_id=product_id,
            entitlement=PREMIUM_ENTITLEMENT,
            store=store.value if store else str(premium.get("store") or ""),
            app_user_id=revenuecat_app_user_id,
        )
    logger.info(
        "revenuecat_sync_product_resolved",
        extra={
            "entitlement": PREMIUM_ENTITLEMENT,
            "product_id": product_id,
            "mapped_plan": plan_key,
            "store": store.value if store else str(premium.get("store") or ""),
            "environment": settings.ENVIRONMENT,
            "app_user_id_hash": _app_user_log_id(revenuecat_app_user_id),
        },
    )
    current_period_start = parse_revenuecat_datetime(
        premium.get("purchase_date")
        or premium.get("purchase_date_ms")
        or premium.get("purchased_at")
        or premium.get("purchased_at_ms")
    )
    expires_at = parse_revenuecat_datetime(premium.get("expires_date") or premium.get("expires_date_ms"))
    canonical_product_id = plan_key
    # Lifetime is determined by the mapped product, never by a missing expiry
    # field. A transiently incomplete monthly/annual payload must not become a
    # lifetime entitlement.
    is_lifetime = plan_key == "premium_lifetime"
    now = datetime.now(timezone.utc)
    active = is_lifetime or expires_at is None or expires_at > now
    status = SubscriptionStatus.ACTIVE if active else SubscriptionStatus.EXPIRED

    apply_revenuecat_state(
        subscription,
        revenuecat_app_user_id=revenuecat_app_user_id,
        product_id=canonical_product_id,
        status=status,
        store=store,
        current_period_start=current_period_start,
        current_period_end=None if is_lifetime else expires_at,
        will_renew=not is_lifetime and active,
        is_lifetime=is_lifetime,
    )
    await db.flush()
    return subscription
