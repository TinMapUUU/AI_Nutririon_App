import uuid
from datetime import date, datetime, timedelta, timezone
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.core.timezone import get_request_timezone, local_today
from app.models.food_log import FoodLog
from app.models.garden import GardenState, UserAchievement, UserStreak
from app.models.subscription import Subscription
from app.models.user import User, UserProfile
from app.schemas.garden import (
    AchievementResponse,
    ClaimMilestoneRequest,
    ClaimMilestoneResponse,
    GardenStateResponse,
    UpdateGardenThemeRequest,
)
from app.services.payment_service import is_entitled


router = APIRouter()

ACHIEVEMENT_XP_REWARDS: dict[str, int] = {
    "first_log": 50,
    "streak_3": 100,
    "streak_7": 250,
    "nutrition_balance_3": 150,
}

ALLOWED_GARDEN_THEMES: set[str] = {"classic", "zen_bonsai", "tropical_orchid"}
PREMIUM_GARDEN_THEMES: set[str] = {"zen_bonsai", "tropical_orchid"}


def _compute_growth_stage(xp_points: int) -> int:
    if xp_points >= 500:
        return 5
    if xp_points >= 300:
        return 4
    if xp_points >= 150:
        return 3
    if xp_points >= 50:
        return 2
    return 1


def _compute_streaks(logged_dates: set[date], today_local: date) -> tuple[int, int, date | None]:
    if not logged_dates:
        return 0, 0, None
    sorted_dates = sorted(logged_dates)
    longest = 1
    run = 1
    for idx in range(1, len(sorted_dates)):
        if (sorted_dates[idx] - sorted_dates[idx - 1]).days == 1:
            run += 1
        else:
            run = 1
        longest = max(longest, run)

    latest = sorted_dates[-1]
    if latest == today_local or latest == today_local - timedelta(days=1):
        current = 1
        cursor = latest - timedelta(days=1)
        while cursor in logged_dates:
            current += 1
            cursor -= timedelta(days=1)
    else:
        current = 0
    return current, longest, latest


@router.get("/state", response_model=GardenStateResponse)
async def get_garden_state(
    tz_info: tuple[str, ZoneInfo] = Depends(get_request_timezone),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    tz_name, tz = tz_info
    today_local = local_today(tz)
    now = datetime.now(timezone.utc)

    food_day = func.date(func.timezone(tz_name, FoodLog.logged_at))
    food_dates_result = await db.execute(
        select(food_day).where(FoodLog.user_id == current_user.id).distinct()
    )
    food_dates = {row[0] for row in food_dates_result.all() if row[0] is not None}

    profile_result = await db.execute(
        select(UserProfile.daily_protein_goal_g).where(UserProfile.user_id == current_user.id)
    )
    protein_goal = float(profile_result.scalar_one_or_none() or 60.0)
    protein_threshold = protein_goal * 0.85

    day_nutrition_rows = await db.execute(
        select(
            food_day.label("day"),
            func.coalesce(func.sum(FoodLog.protein_total_g), 0.0),
            func.coalesce(func.sum(func.coalesce(FoodLog.fiber_total_g, 0.0)), 0.0),
        )
        .where(FoodLog.user_id == current_user.id)
        .group_by(food_day)
    )
    balanced_nutrition_days = sum(
        1
        for _, total_protein, total_fiber in day_nutrition_rows.all()
        if float(total_protein) >= protein_threshold or float(total_fiber) >= 25.0
    )

    current_streak, longest_streak, last_qualified = _compute_streaks(food_dates, today_local)

    streak_result = await db.execute(
        select(UserStreak).where(UserStreak.user_id == current_user.id)
    )
    streak = streak_result.scalar_one_or_none()
    if streak is None:
        streak = UserStreak(
            id=str(uuid.uuid4()),
            user_id=current_user.id,
            current_streak=current_streak,
            longest_streak=longest_streak,
            last_qualified_date=last_qualified,
            updated_at=now,
        )
        db.add(streak)
    else:
        streak.current_streak = current_streak
        streak.longest_streak = max(int(streak.longest_streak), longest_streak)
        streak.last_qualified_date = last_qualified
        streak.updated_at = now

    garden_result = await db.execute(
        select(GardenState).where(GardenState.user_id == current_user.id)
    )
    garden = garden_result.scalar_one_or_none()
    if garden is None:
        garden = GardenState(
            id=str(uuid.uuid4()),
            user_id=current_user.id,
            growth_stage=1,
            xp_points=0,
            hydration_bonus_days=balanced_nutrition_days,
            active_theme="classic",
            updated_at=now,
        )
        db.add(garden)
    else:
        garden.hydration_bonus_days = balanced_nutrition_days
        garden.growth_stage = _compute_growth_stage(int(garden.xp_points))
        garden.updated_at = now

    ach_result = await db.execute(
        select(UserAchievement).where(UserAchievement.user_id == current_user.id)
    )
    achievements_map = {row.achievement_code: row for row in ach_result.scalars().all()}

    qualified_codes: list[str] = []
    if len(food_dates) >= 1:
        qualified_codes.append("first_log")
    if streak.longest_streak >= 3:
        qualified_codes.append("streak_3")
    if streak.longest_streak >= 7:
        qualified_codes.append("streak_7")
    if balanced_nutrition_days >= 3:
        qualified_codes.append("nutrition_balance_3")

    for code in qualified_codes:
        if code not in achievements_map:
            ach = UserAchievement(
                id=str(uuid.uuid4()),
                user_id=current_user.id,
                achievement_code=code,
                unlocked_at=now,
                claimed_at=None,
            )
            db.add(ach)
            achievements_map[code] = ach

    await db.flush()

    achievements_out = [
        AchievementResponse(
            achievement_code=ach.achievement_code,
            unlocked_at=ach.unlocked_at,
            claimed_at=ach.claimed_at,
            xp_reward=ACHIEVEMENT_XP_REWARDS.get(ach.achievement_code, 0),
        )
        for ach in sorted(achievements_map.values(), key=lambda item: item.achievement_code)
    ]

    return GardenStateResponse(
        current_streak=int(streak.current_streak),
        longest_streak=int(streak.longest_streak),
        last_qualified_date=streak.last_qualified_date,
        growth_stage=int(garden.growth_stage),
        xp_points=int(garden.xp_points),
        balanced_nutrition_days=int(balanced_nutrition_days),
        hydration_bonus_days=int(garden.hydration_bonus_days),
        active_theme=garden.active_theme,
        achievements=achievements_out,
    )


@router.post("/claim-milestone", response_model=ClaimMilestoneResponse)
async def claim_garden_milestone(
    body: ClaimMilestoneRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    ach_result = await db.execute(
        select(UserAchievement).where(
            UserAchievement.user_id == current_user.id,
            UserAchievement.achievement_code == body.achievement_code,
        )
    )
    ach = ach_result.scalar_one_or_none()
    if ach is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Achievement not unlocked",
        )

    now = datetime.now(timezone.utc)
    garden_result = await db.execute(
        select(GardenState).where(GardenState.user_id == current_user.id)
    )
    garden = garden_result.scalar_one_or_none()
    if garden is None:
        garden = GardenState(
            id=str(uuid.uuid4()),
            user_id=current_user.id,
            growth_stage=1,
            xp_points=0,
            hydration_bonus_days=0,
            active_theme="classic",
            updated_at=now,
        )
        db.add(garden)

    if ach.claimed_at is not None:
        return ClaimMilestoneResponse(
            achievement_code=ach.achievement_code,
            claimed_at=ach.claimed_at,
            xp_awarded=0,
            xp_points=int(garden.xp_points),
            growth_stage=int(garden.growth_stage),
            already_claimed=True,
        )

    xp_reward = ACHIEVEMENT_XP_REWARDS.get(ach.achievement_code, 0)
    ach.claimed_at = now
    garden.xp_points = int(garden.xp_points) + xp_reward
    garden.growth_stage = _compute_growth_stage(int(garden.xp_points))
    garden.updated_at = now
    await db.flush()

    return ClaimMilestoneResponse(
        achievement_code=ach.achievement_code,
        claimed_at=now,
        xp_awarded=xp_reward,
        xp_points=int(garden.xp_points),
        growth_stage=int(garden.growth_stage),
        already_claimed=False,
    )


@router.patch("/theme", response_model=GardenStateResponse)
async def update_garden_theme(
    body: UpdateGardenThemeRequest,
    tz_info: tuple[str, ZoneInfo] = Depends(get_request_timezone),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    if body.theme not in ALLOWED_GARDEN_THEMES:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail=f"Invalid theme. Allowed themes: {', '.join(sorted(ALLOWED_GARDEN_THEMES))}",
        )

    if body.theme in PREMIUM_GARDEN_THEMES:
        sub_result = await db.execute(
            select(Subscription).where(Subscription.user_id == current_user.id)
        )
        if not is_entitled(sub_result.scalar_one_or_none()):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail={
                    "error": "premium_required",
                    "code": "premium_required",
                    "message": "Chủ đề Nhà kính này cần gói Premium",
                },
            )

    now = datetime.now(timezone.utc)
    garden_result = await db.execute(
        select(GardenState).where(GardenState.user_id == current_user.id)
    )
    garden = garden_result.scalar_one_or_none()
    if garden is None:
        garden = GardenState(
            id=str(uuid.uuid4()),
            user_id=current_user.id,
            growth_stage=1,
            xp_points=0,
            hydration_bonus_days=0,
            active_theme=body.theme,
            updated_at=now,
        )
        db.add(garden)
    else:
        garden.active_theme = body.theme
        garden.updated_at = now
    await db.flush()

    return await get_garden_state(tz_info=tz_info, current_user=current_user, db=db)
