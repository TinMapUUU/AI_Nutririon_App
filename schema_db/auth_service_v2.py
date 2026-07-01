# services/auth_service.py — cập nhật theo schema v2
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.models.user import User, UserProfile, ActivityLevel, UserGoal
from app.models.subscription import Subscription, SubscriptionPlan, SubscriptionStatus
from app.schemas.user import OnboardingRequest
import uuid


async def get_or_create_user(db: AsyncSession, supabase_uid: str, email: str, name: str) -> User:
    result = await db.execute(select(User).where(User.id == supabase_uid))
    user = result.scalar_one_or_none()
    if user:
        return user

    user = User(id=supabase_uid, email=email, name=name)
    db.add(user)

    profile = UserProfile(id=str(uuid.uuid4()), user_id=supabase_uid)
    db.add(profile)

    sub = Subscription(
        id=str(uuid.uuid4()),
        user_id=supabase_uid,
        plan=SubscriptionPlan.FREE,
        status=SubscriptionStatus.ACTIVE,
    )
    db.add(sub)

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

    if data.height_cm is not None:
        profile.height_cm = data.height_cm
    if data.weight_kg is not None:
        profile.weight_kg = data.weight_kg
    if data.target_weight_kg is not None:
        profile.target_weight_kg = data.target_weight_kg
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

    # đánh dấu onboarding hoàn tất
    user.onboarding_completed = True

    await db.flush()
    return user


def _calculate_nutrition_goals(
    weight_kg: float,
    height_cm: float,
    goal: str,
    activity_level: str,
    age: int = 30,  # default nếu không có dob
) -> dict:
    # Mifflin-St Jeor (gender neutral average)
    bmr = 10 * weight_kg + 6.25 * height_cm - 5 * age

    multipliers = {
        "sedentary": 1.2,
        "light": 1.375,
        "moderate": 1.55,
        "active": 1.725,
        "very_active": 1.9,
    }
    tdee = bmr * multipliers.get(activity_level, 1.55)

    calorie_adjustments = {
        "lose_weight": -500,
        "maintain": 0,
        "gain_muscle": 300,
    }
    calories = int(tdee + calorie_adjustments.get(goal, 0))

    # macro split mặc định: 30% protein, 40% carbs, 30% fat
    protein_g = int((calories * 0.30) / 4)
    carbs_g = int((calories * 0.40) / 4)
    fat_g = int((calories * 0.30) / 9)

    return {
        "calories": calories,
        "protein_g": protein_g,
        "carbs_g": carbs_g,
        "fat_g": fat_g,
    }
