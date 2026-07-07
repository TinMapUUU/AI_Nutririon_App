from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from sqlalchemy.orm import selectinload
from app.models.user import User, UserProfile
from app.models.subscription import Subscription, SubscriptionPlan, SubscriptionStatus
from app.schemas.user import OnboardingRequest
from app.services.weight_goal_service import create_weight_goal_snapshot, get_or_create_profile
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
    if data.age is not None:
        user.age = data.age
    if data.gender:
        user.gender = data.gender

    profile = await get_or_create_profile(db, user)
    await create_weight_goal_snapshot(db, user, profile, data)

    user.onboarding_completed = True

    await db.flush()
    return user
