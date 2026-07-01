import stripe
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.core.config import settings
from app.models.subscription import Subscription, SubscriptionPlan, SubscriptionStatus
from datetime import datetime


async def create_checkout_session(user_id: str, plan: SubscriptionPlan, success_url: str, cancel_url: str) -> str:
    if not settings.STRIPE_SECRET_KEY:
        raise ValueError("Stripe checkout is not configured")

    plan_price_ids = {
        SubscriptionPlan.PREMIUM: settings.STRIPE_PREMIUM_PRICE_ID,
        SubscriptionPlan.FAMILY: settings.STRIPE_FAMILY_PRICE_ID,
    }
    price_id = plan_price_ids.get(plan)
    if not price_id:
        raise ValueError(f"Stripe price ID is not configured for plan '{plan.value}'")

    stripe.api_key = settings.STRIPE_SECRET_KEY
    session = stripe.checkout.Session.create(
        mode="subscription",
        line_items=[{"price": price_id, "quantity": 1}],
        success_url=success_url,
        cancel_url=cancel_url,
        metadata={"user_id": user_id, "plan": plan.value},
    )
    return session.url


async def handle_stripe_webhook(db: AsyncSession, payload: bytes, sig_header: str) -> None:
    if not settings.STRIPE_SECRET_KEY or not settings.STRIPE_WEBHOOK_SECRET:
        raise ValueError("Stripe webhook is not configured")

    stripe.api_key = settings.STRIPE_SECRET_KEY
    try:
        event = stripe.Webhook.construct_event(payload, sig_header, settings.STRIPE_WEBHOOK_SECRET)
    except Exception:
        raise ValueError("Invalid webhook signature")

    if event["type"] == "checkout.session.completed":
        session = event["data"]["object"]
        user_id = session["metadata"]["user_id"]
        plan = SubscriptionPlan(session["metadata"]["plan"])
        await _activate_subscription(db, user_id, plan, session["subscription"], session["customer"])

    elif event["type"] in ("customer.subscription.deleted", "customer.subscription.updated"):
        sub_data = event["data"]["object"]
        await _update_subscription_status(db, sub_data)


async def _activate_subscription(db: AsyncSession, user_id: str, plan: SubscriptionPlan, stripe_sub_id: str, stripe_customer_id: str) -> None:
    result = await db.execute(select(Subscription).where(Subscription.user_id == user_id))
    sub = result.scalar_one_or_none()
    if sub:
        sub.plan = plan
        sub.status = SubscriptionStatus.ACTIVE
        sub.stripe_subscription_id = stripe_sub_id
        sub.stripe_customer_id = stripe_customer_id
        sub.updated_at = datetime.utcnow()


async def _update_subscription_status(db: AsyncSession, stripe_sub: dict) -> None:
    result = await db.execute(
        select(Subscription).where(Subscription.stripe_subscription_id == stripe_sub["id"])
    )
    sub = result.scalar_one_or_none()
    if not sub:
        return
    if stripe_sub["status"] in ("canceled", "unpaid"):
        sub.status = SubscriptionStatus.CANCELLED
        sub.plan = SubscriptionPlan.FREE
    elif stripe_sub["status"] == "active":
        sub.status = SubscriptionStatus.ACTIVE
    sub.updated_at = datetime.utcnow()
