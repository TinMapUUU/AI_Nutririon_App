import uuid
from datetime import date

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.locale import get_locale_message
from app.models.user import User, UserGoal, UserProfile
from app.models.weight_goal import WeightGoal
from app.schemas.user import OnboardingRequest, WeightGoalRequest
from app.services.calorie_calculator import calculate_weight_goal, estimate_activity_level


class UnderageWeightLossError(ValueError):
    """Raised when an underage user attempts to select a calorie-deficit or weight-loss goal."""
    code: str = "UNDER_18_WEIGHT_LOSS"


def calculate_age(dob: date, today: date | None = None) -> int:
    current_date = today or date.today()
    age = current_date.year - dob.year - ((current_date.month, current_date.day) < (dob.month, dob.day))
    return max(age, 1)


def get_user_age(user: User) -> int | None:
    if user.age is not None:
        return user.age
    if user.dob:
        return calculate_age(user.dob)
    return None


async def get_or_create_profile(db: AsyncSession, user: User) -> UserProfile:
    result = await db.execute(select(UserProfile).where(UserProfile.user_id == user.id))
    profile = result.scalar_one_or_none()
    if profile:
        return profile

    profile = UserProfile(id=str(uuid.uuid4()), user_id=user.id)
    db.add(profile)
    user.profile = profile
    await db.flush()
    return profile


async def deactivate_active_weight_goals(db: AsyncSession, user_id: str) -> None:
    result = await db.execute(select(WeightGoal).where(WeightGoal.user_id == user_id, WeightGoal.is_active.is_(True)))
    for weight_goal in result.scalars().all():
        weight_goal.is_active = False


async def create_weight_goal_snapshot(
    db: AsyncSession,
    user: User,
    profile: UserProfile,
    payload: WeightGoalRequest | OnboardingRequest,
) -> WeightGoal:
    height_cm = payload.height_cm if payload.height_cm is not None else profile.height_cm
    weight_kg = payload.weight_kg if payload.weight_kg is not None else profile.weight_kg
    goal = payload.goal if payload.goal is not None else profile.goal
    activity_level = payload.activity_level if payload.activity_level is not None else profile.activity_level
    activity_type = getattr(payload, "activity_type", None) or profile.activity_type
    sessions_per_week = getattr(payload, "sessions_per_week", None) or profile.sessions_per_week
    minutes_per_session = getattr(payload, "minutes_per_session", None) or profile.minutes_per_session
    workout_style = getattr(payload, "workout_style", None) or profile.workout_style

    if sessions_per_week is not None and minutes_per_session is not None:
        activity_level = estimate_activity_level(sessions_per_week, minutes_per_session, activity_type=activity_type)

    age = get_user_age(user)

    if age is None:
        raise ValueError("age is required to calculate calorie goals")
    if not user.gender:
        raise ValueError("gender is required to calculate calorie goals")
    if height_cm is None or height_cm <= 0:
        raise ValueError("height_cm is required to calculate calorie goals")
    if weight_kg is None or weight_kg <= 0:
        raise ValueError("weight_kg is required to calculate calorie goals")
    if goal is None:
        raise ValueError("goal is required to calculate calorie goals")
    if activity_level is None:
        raise ValueError("activity_level is required to calculate calorie goals")

    goal_val = goal.value if hasattr(goal, "value") else str(goal)
    eff_locale = getattr(user, "locale", "en") or "en"
    if age < 18 and goal_val == UserGoal.LOSE_WEIGHT.value:
        raise UnderageWeightLossError(
            get_locale_message(
                "under_18_weight_loss_warning",
                locale=eff_locale,
            )
        )

    calculation = calculate_weight_goal(
        gender=user.gender,
        weight_kg=weight_kg,
        height_cm=height_cm,
        age=age,
        goal=goal,
        activity_level=activity_level,
        activity_type=activity_type,
        sessions_per_week=sessions_per_week,
        minutes_per_session=minutes_per_session,
        workout_style=workout_style,
        target_weight_kg=payload.target_weight_kg,
        target_date=payload.target_date,
        weekly_rate_kg=payload.weekly_goal_kg,
        locale=eff_locale,
    )

    await deactivate_active_weight_goals(db, user.id)

    weight_goal = WeightGoal(
        id=str(uuid.uuid4()),
        user_id=user.id,
        current_weight_kg=weight_kg,
        target_weight_kg=payload.target_weight_kg,
        target_date=payload.target_date,
        goal=goal,
        activity_level=activity_level,
        weekly_rate_kg=calculation.weekly_rate_kg,
        bmr=calculation.bmr,
        tdee=calculation.tdee,
        daily_calorie_goal=calculation.daily_calorie_goal,
        protein_g=calculation.protein_g,
        fat_g=calculation.fat_g,
        carb_g=calculation.carb_g,
        is_feasible=calculation.is_feasible,
        suggested_target_date=calculation.suggested_target_date,
        is_active=True,
    )
    db.add(weight_goal)

    profile.height_cm = height_cm
    profile.weight_kg = weight_kg
    profile.target_weight_kg = payload.target_weight_kg
    profile.target_date = payload.target_date
    profile.weekly_goal_kg = calculation.weekly_rate_kg
    profile.goal = goal
    profile.activity_level = activity_level
    profile.activity_type = activity_type
    profile.sessions_per_week = sessions_per_week
    profile.minutes_per_session = minutes_per_session
    profile.workout_style = workout_style
    profile.daily_calorie_goal = calculation.daily_calorie_goal
    profile.daily_protein_goal_g = calculation.protein_g
    profile.daily_carbs_goal_g = calculation.carb_g
    profile.daily_fat_goal_g = calculation.fat_g

    await db.flush()
    await db.refresh(weight_goal)
    return weight_goal
