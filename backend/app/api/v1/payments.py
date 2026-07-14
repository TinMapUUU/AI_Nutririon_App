from fastapi import APIRouter, Depends, Header, HTTPException, Request, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User
from app.schemas.payment import EntitlementResponse, PaymentSyncRequest, PaymentSyncResponse, RevenueCatWebhookResponse
from app.services.payment_service import (
    apply_revenuecat_event,
    get_subscription_by_user_id,
    is_entitled,
    sync_revenuecat_subscriber,
)

router = APIRouter()


def verify_revenuecat_authorization(authorization: str | None) -> None:
    secret = settings.REVENUECAT_WEBHOOK_SECRET.strip()
    if not secret:
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail="RevenueCat webhook secret is not configured")
    token = (authorization or "").strip()
    if token.startswith("Bearer "):
        token = token.removeprefix("Bearer ").strip()
    if token != secret:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid RevenueCat webhook signature")


@router.get("/entitlement", response_model=EntitlementResponse)
async def get_entitlement(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    subscription = await get_subscription_by_user_id(db, current_user.id)
    return EntitlementResponse(entitled=is_entitled(subscription), subscription=subscription)


@router.post("/sync", response_model=PaymentSyncResponse)
async def sync_payment_entitlement(
    body: PaymentSyncRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    if body.revenueCatAppUserId != current_user.id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="RevenueCat app_user_id must match current user")
    try:
        subscription = await sync_revenuecat_subscriber(db, body.revenueCatAppUserId)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail=str(exc)) from exc
    except Exception as exc:
        raise HTTPException(status_code=status.HTTP_502_BAD_GATEWAY, detail="RevenueCat sync failed") from exc

    return PaymentSyncResponse(entitled=is_entitled(subscription), subscription=subscription)


@router.post("/revenuecat/webhook", response_model=RevenueCatWebhookResponse)
async def revenuecat_webhook(
    request: Request,
    authorization: str | None = Header(default=None),
    db: AsyncSession = Depends(get_db),
):
    verify_revenuecat_authorization(authorization)
    payload = await request.json()
    event = payload.get("event") if isinstance(payload, dict) else None
    if not isinstance(event, dict):
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="Invalid RevenueCat webhook payload")

    processed = await apply_revenuecat_event(db, event)
    return RevenueCatWebhookResponse(status="ok" if processed else "duplicate")
