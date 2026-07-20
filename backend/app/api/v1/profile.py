from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User, UserProfile
from app.models.weight_goal import WeightGoal
from app.schemas.user import DeadlineValidationRequest, DeadlineValidationResponse, WeightGoalRequest, WeightGoalResponse
from app.services.calorie_calculator import validate_deadline
from app.services.weight_goal_service import (
    create_weight_goal_snapshot,
    get_or_create_profile,
    get_user_age,
)

router = APIRouter()


@router.post("/validate-deadline", response_model=DeadlineValidationResponse)
async def validate_weight_goal_deadline(
    body: DeadlineValidationRequest,
    current_user: User = Depends(get_current_user),
):
    result = validate_deadline(
        current_weight=body.current_weight_kg,
        target_weight=body.target_weight_kg,
        weekly_rate=body.weekly_goal_kg,
        deadline_date=body.deadline_date,
        goal=body.goal,
    )
    return result


@router.put("/weight-goal", response_model=WeightGoalResponse)
async def update_weight_goal(
    body: WeightGoalRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    profile = await get_or_create_profile(db, current_user)
    try:
        weight_goal = await create_weight_goal_snapshot(db, current_user, profile, body)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail=str(exc)) from exc
    return weight_goal


@router.get("/weight-goal/active", response_model=WeightGoalResponse)
async def get_active_weight_goal(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(WeightGoal).where(WeightGoal.user_id == current_user.id, WeightGoal.is_active.is_(True))
    )
    weight_goal = result.scalar_one_or_none()
    if weight_goal:
        return weight_goal

    profile_result = await db.execute(select(UserProfile).where(UserProfile.user_id == current_user.id))
    profile = profile_result.scalar_one_or_none()
    if not profile or not _can_rebuild_active_weight_goal(current_user, profile):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Active weight goal not found")

    fallback_payload = WeightGoalRequest(
        height_cm=profile.height_cm,
        weight_kg=profile.weight_kg,
        target_weight_kg=profile.target_weight_kg,
        target_date=profile.target_date,
        weekly_goal_kg=profile.weekly_goal_kg,
        goal=profile.goal,
        activity_level=profile.activity_level,
        activity_type=profile.activity_type,
        sessions_per_week=profile.sessions_per_week,
        minutes_per_session=profile.minutes_per_session,
        workout_style=profile.workout_style,
    )
    try:
        weight_goal = await create_weight_goal_snapshot(db, current_user, profile, fallback_payload)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail=str(exc)) from exc
    return weight_goal


def _can_rebuild_active_weight_goal(user: User, profile: UserProfile) -> bool:
    return bool(
        get_user_age(user) is not None
        and user.gender
        and profile.height_cm
        and profile.weight_kg
        and profile.goal
        and profile.activity_level
    )


@router.get("/weight-goal/history", response_model=list[WeightGoalResponse])
async def get_weight_goal_history(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(WeightGoal)
        .where(WeightGoal.user_id == current_user.id)
        .order_by(WeightGoal.calculated_at.desc())
    )
    return result.scalars().all()
