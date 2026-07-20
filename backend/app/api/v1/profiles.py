from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User, UserProfile
from app.schemas.user import UserProfileResponse, UserProfileUpdate, WeightGoalRequest
from app.services.calorie_calculator import estimate_activity_level
from app.services.weight_goal_service import create_weight_goal_snapshot
import uuid

router = APIRouter()


@router.get("/me", response_model=UserProfileResponse)
async def get_my_profile(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(select(UserProfile).where(UserProfile.user_id == current_user.id))
    profile = result.scalar_one_or_none()
    if not profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Profile not found")
    return profile


@router.put("/me", response_model=UserProfileResponse)
async def update_my_profile(
    body: UserProfileUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(select(UserProfile).where(UserProfile.user_id == current_user.id))
    profile = result.scalar_one_or_none()
    if not profile:
        profile = UserProfile(id=str(uuid.uuid4()), user_id=current_user.id)
        db.add(profile)

    payload = body.model_dump(exclude_none=True)
    age_changed = "age" in payload and payload["age"] != current_user.age
    if "age" in payload:
        current_user.age = payload.pop("age")
    if "locale" in payload:
        current_user.locale = payload.pop("locale")

    for field, value in payload.items():
        setattr(profile, field, value)

    activity_fields = {"activity_type", "sessions_per_week", "minutes_per_session", "workout_style"}
    weight_goal_fields = {
        "height_cm",
        "weight_kg",
        "target_weight_kg",
        "target_date",
        "weekly_goal_kg",
        "goal",
        "activity_level",
        *activity_fields,
    }
    should_recalculate = age_changed or any(field in payload for field in weight_goal_fields)

    if (
        any(field in payload for field in activity_fields)
        and profile.sessions_per_week is not None
        and profile.minutes_per_session is not None
    ):
        profile.activity_level = estimate_activity_level(
            profile.sessions_per_week,
            profile.minutes_per_session,
            activity_type=profile.activity_type,
        )

    if should_recalculate and _can_recalculate_weight_goal(current_user, profile):
        weight_goal_payload = WeightGoalRequest(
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
            await create_weight_goal_snapshot(db, current_user, profile, weight_goal_payload)
        except ValueError as exc:
            raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail=str(exc)) from exc

    await db.flush()
    await db.refresh(profile)
    return profile


def _can_recalculate_weight_goal(user: User, profile: UserProfile) -> bool:
    return bool(
        user.age is not None
        and user.gender
        and profile.height_cm
        and profile.weight_kg
        and profile.goal
        and profile.activity_level
    )
