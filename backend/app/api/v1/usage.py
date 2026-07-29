from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User
from app.schemas.usage import UsageSummaryQuota, UsageSummaryResponse
from app.services.usage_service import get_usage_status, resolve_plan_key
from app.services.payment_service import get_subscription_by_user_id

router = APIRouter()


@router.get("/summary", response_model=UsageSummaryResponse)
async def get_usage_summary(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> UsageSummaryResponse:
    """Return quota state for the authenticated user only.

    `get_current_user` derives the identity from the JWT; no caller-supplied
    user ID is accepted here.
    """

    subscription = await get_subscription_by_user_id(db, current_user.id)
    plan_key = resolve_plan_key(subscription)
    rows = await get_usage_status(db, user_id=current_user.id, subscription=subscription)
    quotas = {
        pool.value: UsageSummaryQuota(
            limit=max(0, usage.limit),
            used=min(max(0, usage.used), max(0, usage.limit)),
            remaining=min(max(0, usage.remaining), max(0, usage.limit)),
            reset_at=usage.reset_at,
        )
        for pool, usage in rows
    }
    # Free has different daily/monthly windows. Returning the nearest reset is
    # deterministic while each quota retains its authoritative reset_at.
    reset_at = min(quota.reset_at for quota in quotas.values())
    return UsageSummaryResponse(
        plan=plan_key,
        is_premium=plan_key != "free",
        reset_at=reset_at,
        quotas=quotas,
    )
