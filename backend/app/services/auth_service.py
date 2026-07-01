from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from sqlalchemy.orm import selectinload
from app.models.user import ActivityLevel, User, UserGoal, UserProfile
from app.models.subscription import Subscription, SubscriptionPlan, SubscriptionStatus
from app.schemas.user import OnboardingRequest
import uuid


async def get_or_create_user(db: AsyncSession, user_id: str, email: str, name: str) -> User:
    result = await db.execute(
        select(User).options(selectinload(User.profile)).where(User.id == user_id)
    )
    user = result.scalar_one_or_none()
    if user:
        return user

    user = User(id=user_id, email=email, name=name)
    profile = UserProfile(id=str(uuid.uuid4()), user_id=user_id)
    sub = Subscription(
        id=str(uuid.uuid4()),
        user_id=user_id,
        plan=SubscriptionPlan.FREE,
        status=SubscriptionStatus.ACTIVE,
    )

    user.profile = profile
    user.subscription = sub
    db.add(user)

    await db.flush()
    return user


async def complete_onboarding(db: AsyncSession, user: User, data: OnboardingRequest) -> User:
    user.name = data.name
    if data.dob:
        user.dob = data.dob
    if data.gender:
        user.gender = data.gender

    result = await db.execute(select(UserProfile).where(UserProfile.user_id == user.id))
    profile = result.scalar_one_or_none()
    if not profile:
        profile = UserProfile(id=str(uuid.uuid4()), user_id=user.id)
        db.add(profile)
        user.profile = profile

    if data.height_cm is not None:
        profile.height_cm = data.height_cm
    if data.weight_kg is not None:
        profile.weight_kg = data.weight_kg
    if data.target_weight_kg is not None:
        profile.target_weight_kg = data.target_weight_kg
    if data.weekly_goal_kg is not None:
        profile.weekly_goal_kg = data.weekly_goal_kg
    if data.goal:
        profile.goal = data.goal
    if data.activity_level:
        profile.activity_level = data.activity_level

    if data.weight_kg and data.height_cm and data.goal and data.activity_level:
        goals = _calculate_nutrition_goals(
            weight_kg=data.weight_kg,
            height_cm=data.height_cm,
            goal=data.goal,
            activity_level=data.activity_level,
        )
        profile.daily_calorie_goal = goals["calories"]
        profile.daily_protein_goal_g = goals["protein_g"]
        profile.daily_carbs_goal_g = goals["carbs_g"]
        profile.daily_fat_goal_g = goals["fat_g"]

    user.onboarding_completed = True

    await db.flush()
    return user


def _enum_value(value: str | UserGoal | ActivityLevel) -> str:
    return value.value if hasattr(value, "value") else str(value)


def _calculate_nutrition_goals(
    weight_kg: float,
    height_cm: float,
    goal: str | UserGoal,
    activity_level: str | ActivityLevel,
) -> dict[str, int]:
    bmr = 10 * weight_kg + 6.25 * height_cm - 5 * 30 + 5

    activity_multipliers = {
        "sedentary": 1.2,
        "light": 1.375,
        "moderate": 1.55,
        "active": 1.725,
        "very_active": 1.9,
    }
    tdee = bmr * activity_multipliers.get(_enum_value(activity_level), 1.55)

    goal_adjustments = {
        "lose_weight": -500,
        "maintain": 0,
        "gain_muscle": 300,
    }
    calories = int(tdee + goal_adjustments.get(_enum_value(goal), 0))

    return {
        "calories": calories,
        "protein_g": int((calories * 0.30) / 4),
        "carbs_g": int((calories * 0.40) / 4),
        "fat_g": int((calories * 0.30) / 9),
    }
