from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

import httpx
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.models.payment import RevenueCatEvent
from app.models.subscription import Subscription, SubscriptionPlan, SubscriptionStatus, SubscriptionStore
from app.models.user import User

PREMIUM_ENTITLEMENT = "premium"
REVENUECAT_PRODUCTS = {"premium_monthly", "premium_annual", "premium_lifetime"}
REVENUECAT_API_BASE = "https://api.revenuecat.com/v1"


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
    product_id = str(product_id).strip() if product_id else None
    return product_id if product_id in REVENUECAT_PRODUCTS else product_id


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
    current_period_end = parse_revenuecat_datetime(event.get("expiration_at_ms") or event.get("expiration_at"))
    store = parse_store(event.get("store"))
    is_lifetime = event_type == "NON_RENEWING_PURCHASE" or product_id == "premium_lifetime"

    if event_type in {"INITIAL_PURCHASE", "RENEWAL", "UNCANCELLATION", "PRODUCT_CHANGE", "NON_RENEWING_PURCHASE"}:
        apply_revenuecat_state(
            subscription,
            revenuecat_app_user_id=app_user_id,
            product_id=product_id,
            status=SubscriptionStatus.ACTIVE,
            store=store,
            current_period_end=None if is_lifetime else current_period_end,
            will_renew=not is_lifetime,
            is_lifetime=is_lifetime,
        )
    elif event_type == "CANCELLATION":
        apply_revenuecat_state(
            subscription,
            revenuecat_app_user_id=app_user_id,
            product_id=product_id or subscription.product_id,
            status=SubscriptionStatus.ACTIVE,
            store=store or subscription.store,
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
        raise ValueError("REVENUECAT_API_KEY is not configured")

    async with httpx.AsyncClient(timeout=15.0) as client:
        response = await client.get(
            f"{REVENUECAT_API_BASE}/subscribers/{revenuecat_app_user_id}",
            headers={"Authorization": f"Bearer {api_key}"},
        )
    response.raise_for_status()
    return response.json()


async def sync_revenuecat_subscriber(db: AsyncSession, revenuecat_app_user_id: str) -> Subscription | None:
    data = await fetch_revenuecat_subscriber(revenuecat_app_user_id)
    subscriber = data.get("subscriber") if isinstance(data.get("subscriber"), dict) else {}
    entitlements = subscriber.get("entitlements") if isinstance(subscriber.get("entitlements"), dict) else {}
    premium = entitlements.get(PREMIUM_ENTITLEMENT) if isinstance(entitlements.get(PREMIUM_ENTITLEMENT), dict) else None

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
    expires_at = parse_revenuecat_datetime(premium.get("expires_date") or premium.get("expires_date_ms"))
    is_lifetime = product_id == "premium_lifetime" or expires_at is None
    now = datetime.now(timezone.utc)
    active = is_lifetime or expires_at is None or expires_at > now
    status = SubscriptionStatus.ACTIVE if active else SubscriptionStatus.EXPIRED

    apply_revenuecat_state(
        subscription,
        revenuecat_app_user_id=revenuecat_app_user_id,
        product_id=product_id,
        status=status,
        store=parse_store(premium.get("store")),
        current_period_end=None if is_lifetime else expires_at,
        will_renew=not is_lifetime and active,
        is_lifetime=is_lifetime,
    )
    await db.flush()
    return subscription
