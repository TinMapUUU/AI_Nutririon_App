import uuid
from datetime import date as date_type, datetime, time, timedelta, timezone
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.core.timezone import get_request_timezone, local_today
from app.models.user import User, UserProfile
from app.models.water_log import WaterLog
from app.schemas.water_log import DailyWaterSummary, WaterLogCreate, WaterLogResponse


router = APIRouter()


@router.get("", response_model=DailyWaterSummary)
@router.get("/", response_model=DailyWaterSummary, include_in_schema=False)
async def get_daily_water_logs(
    summary_date: date_type | None = Query(default=None, alias="date"),
    tz_info: tuple[str, ZoneInfo] = Depends(get_request_timezone),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    _, tz = tz_info
    target_date = summary_date or local_today(tz)
    start_local = datetime.combine(target_date, time.min, tzinfo=tz)
    start_utc = start_local.astimezone(timezone.utc)
    end_utc = (start_local + timedelta(days=1)).astimezone(timezone.utc)

    profile_result = await db.execute(
        select(UserProfile.daily_water_goal_ml).where(UserProfile.user_id == current_user.id)
    )
    goal_ml = int(profile_result.scalar_one_or_none() or 2000)

    logs_result = await db.execute(
        select(WaterLog)
        .where(
            WaterLog.user_id == current_user.id,
            WaterLog.logged_at >= start_utc,
            WaterLog.logged_at < end_utc,
        )
        .order_by(WaterLog.logged_at)
    )
    logs = list(logs_result.scalars().all())
    return DailyWaterSummary(
        date=target_date,
        total_ml=sum(int(log.amount_ml) for log in logs),
        goal_ml=goal_ml,
        logs=[WaterLogResponse.model_validate(log) for log in logs],
    )


@router.post("", response_model=WaterLogResponse, status_code=status.HTTP_201_CREATED)
@router.post("/", response_model=WaterLogResponse, status_code=status.HTTP_201_CREATED, include_in_schema=False)
async def create_water_log(
    body: WaterLogCreate,
    response: Response,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    if body.client_request_id:
        existing_result = await db.execute(
            select(WaterLog).where(
                WaterLog.user_id == current_user.id,
                WaterLog.client_request_id == body.client_request_id,
            )
        )
        existing = existing_result.scalar_one_or_none()
        if existing is not None:
            response.status_code = status.HTTP_200_OK
            return WaterLogResponse.model_validate(existing)

    now = datetime.now(timezone.utc)
    log = WaterLog(
        id=str(uuid.uuid4()),
        user_id=current_user.id,
        amount_ml=body.amount_ml,
        logged_at=body.logged_at or now,
        client_request_id=body.client_request_id,
        created_at=now,
    )
    db.add(log)
    try:
        await db.flush()
    except IntegrityError:
        await db.rollback()
        if body.client_request_id:
            retry_result = await db.execute(
                select(WaterLog).where(
                    WaterLog.user_id == current_user.id,
                    WaterLog.client_request_id == body.client_request_id,
                )
            )
            existing = retry_result.scalar_one_or_none()
            if existing is not None:
                response.status_code = status.HTTP_200_OK
                return WaterLogResponse.model_validate(existing)
        raise

    return WaterLogResponse.model_validate(log)


@router.delete("/{log_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_water_log(
    log_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(WaterLog).where(WaterLog.id == log_id, WaterLog.user_id == current_user.id)
    )
    log = result.scalar_one_or_none()
    if not log:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Water log not found")
    await db.delete(log)
    await db.flush()
