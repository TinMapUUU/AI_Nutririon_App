from datetime import datetime
from typing import Any, Literal, Optional

from pydantic import BaseModel, Field

from app.models.subscription import SubscriptionPlan, SubscriptionStatus, SubscriptionStore


class PaymentSubscriptionResponse(BaseModel):
    id: str
    user_id: str
    revenuecat_app_user_id: Optional[str] = None
    entitlement: Optional[str] = None
    product_id: Optional[str] = None
    plan: SubscriptionPlan
    status: SubscriptionStatus
    is_lifetime: bool
    current_period_start: Optional[datetime] = None
    current_period_end: Optional[datetime] = None
    will_renew: bool
    store: Optional[SubscriptionStore] = None
    expires_at: Optional[datetime] = None
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True


class EntitlementResponse(BaseModel):
    entitled: bool
    subscription: Optional[PaymentSubscriptionResponse] = None


class UsagePoolResponse(BaseModel):
    pool: Literal["nutrition_scan", "recipe_ai"]
    used: float
    limit: float
    remaining: float
    unit: Literal["request_count", "credit_cost"]
    reset_at: datetime
    reset_window: Literal["utc_day", "billing_cycle_month", "utc_calendar_month"]
    policy_version: str
    plan_key: str


class UsageStatusResponse(BaseModel):
    pools: list[UsagePoolResponse]


class PaymentSyncRequest(BaseModel):
    revenueCatAppUserId: str = Field(min_length=1, max_length=255)


class PaymentSyncResponse(BaseModel):
    entitled: bool
    subscription: Optional[PaymentSubscriptionResponse] = None


class RevenueCatWebhookResponse(BaseModel):
    status: Literal["ok", "duplicate"]


class SoftLimitError(BaseModel):
    error: Literal["soft_limit_reached"] = "soft_limit_reached"
    resetAt: str
    poolType: str
    message: str


class RevenueCatSubscriberResponse(BaseModel):
    subscriber: dict[str, Any] = Field(default_factory=dict)
