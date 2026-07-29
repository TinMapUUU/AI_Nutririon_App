from pydantic import BaseModel
from datetime import datetime
from typing import Optional
from app.models.subscription import SubscriptionPlan, SubscriptionStatus


class SubscriptionResponse(BaseModel):
    id: str
    user_id: str
    plan: SubscriptionPlan
    status: SubscriptionStatus
    current_period_start: Optional[datetime] = None
    expires_at: Optional[datetime] = None
    created_at: datetime

    class Config:
        from_attributes = True


class RevenueCatWebhookEvent(BaseModel):
    event: dict


class CreateCheckoutRequest(BaseModel):
    plan: SubscriptionPlan
    success_url: str
    cancel_url: str
