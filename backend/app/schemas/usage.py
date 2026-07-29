from datetime import datetime
from typing import Literal

from pydantic import BaseModel


QuotaFeature = Literal["nutrition_scan", "recipe_ai"]
PlanKey = Literal["free", "premium_monthly", "premium_annual", "premium_lifetime"]


class UsageSummaryQuota(BaseModel):
    limit: int
    used: int
    remaining: int
    reset_at: datetime


class UsageSummaryResponse(BaseModel):
    plan: PlanKey
    is_premium: bool
    reset_at: datetime
    quotas: dict[QuotaFeature, UsageSummaryQuota]
