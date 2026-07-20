from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import delete, select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import selectinload
from app.models.ai_scan import AIScan
from app.models.food import Food
from app.models.food_log import FoodLog
from app.models.meal_plan import MealPlan
from app.models.payment import UsageLog
from app.models.recipe import Recipe
from app.models.user import User, UserProfile
from app.models.subscription import Subscription, SubscriptionPlan, SubscriptionStatus
from app.models.weight_goal import WeightGoal
from app.schemas.user import OnboardingRequest
from app.services.weight_goal_service import create_weight_goal_snapshot, get_or_create_profile
import uuid


async def get_or_create_user(
    db: AsyncSession,
    user_id: str,
    email: str,
    name: str,
    phone: str | None = None,
    phone_verified: bool = False,
    email_verified: bool = False,
    locale: str | None = None,
) -> User:
    if phone and not await _phone_available_for_user(db, phone, user_id):
        phone = None
        phone_verified = False

    existing_by_id = await _get_user_by_id(db, user_id)
    existing_by_email = await _get_user_by_email(db, email)

    if existing_by_id:
        if existing_by_email and existing_by_email.id != existing_by_id.id:
            return await _merge_stale_email_user(db, existing_by_email, user_id, email, name, existing_by_id)

        await _apply_user_identity(
            db,
            existing_by_id,
            email,
            name,
            phone=phone,
            phone_verified=phone_verified,
            email_verified=email_verified,
            locale=locale,
        )
        await _ensure_user_defaults(db, existing_by_id.id)
        await db.flush()
        return await _get_user_by_id(db, existing_by_id.id) or existing_by_id

    if existing_by_email:
        return await _merge_stale_email_user(
            db,
            existing_by_email,
            user_id,
            email,
            name,
            phone=phone,
            phone_verified=phone_verified,
            email_verified=email_verified,
            locale=locale,
        )

    try:
        return await _insert_new_user(
            db,
            user_id,
            email,
            name,
            phone=phone,
            phone_verified=phone_verified,
            email_verified=email_verified,
            locale=locale,
        )
    except IntegrityError as exc:
        await db.rollback()
        recovered = await _recover_user_after_integrity_error(
            db,
            user_id,
            email,
            name,
            phone=phone,
            phone_verified=phone_verified,
            email_verified=email_verified,
            locale=locale,
        )
        if recovered:
            return recovered
        raise RuntimeError("Unable to recover user after duplicate auth sync conflict") from exc


async def _insert_new_user(
    db: AsyncSession,
    user_id: str,
    email: str,
    name: str,
    phone: str | None = None,
    phone_verified: bool = False,
    email_verified: bool = False,
    locale: str | None = None,
) -> User:
    user = User(
        id=user_id,
        email=email,
        name=name,
        phone=phone,
        phone_verified=phone_verified,
        email_verified=email_verified,
        locale=locale or "vi",
    )
    user.profile = UserProfile(id=str(uuid.uuid4()), user_id=user_id)
    user.subscription = Subscription(
        id=str(uuid.uuid4()),
        user_id=user_id,
        plan=SubscriptionPlan.FREE,
        status=SubscriptionStatus.ACTIVE,
    )

    db.add(user)
    await db.flush()
    return user


async def _recover_user_after_integrity_error(
    db: AsyncSession,
    user_id: str,
    email: str,
    name: str,
    phone: str | None = None,
    phone_verified: bool = False,
    email_verified: bool = False,
    locale: str | None = None,
) -> User | None:
    existing_by_id = await _get_user_by_id(db, user_id)
    existing_by_email = await _get_user_by_email(db, email)

    if existing_by_id:
        if existing_by_email and existing_by_email.id != existing_by_id.id:
            return await _merge_stale_email_user(db, existing_by_email, user_id, email, name, existing_by_id)

        await _apply_user_identity(
            db,
            existing_by_id,
            email,
            name,
            phone=phone,
            phone_verified=phone_verified,
            email_verified=email_verified,
            locale=locale,
        )
        await _ensure_user_defaults(db, existing_by_id.id)
        await db.flush()
        return await _get_user_by_id(db, existing_by_id.id) or existing_by_id

    if existing_by_email:
        return await _merge_stale_email_user(
            db,
            existing_by_email,
            user_id,
            email,
            name,
            phone=phone,
            phone_verified=phone_verified,
            email_verified=email_verified,
            locale=locale,
        )

    return None


async def _get_user_by_id(db: AsyncSession, user_id: str) -> User | None:
    result = await db.execute(
        select(User).options(selectinload(User.profile)).where(User.id == user_id)
    )
    return result.scalar_one_or_none()


async def _get_user_by_email(db: AsyncSession, email: str) -> User | None:
    result = await db.execute(select(User).where(User.email == email))
    return result.scalar_one_or_none()


async def _apply_user_identity(
    db: AsyncSession,
    user: User,
    email: str,
    name: str,
    phone: str | None = None,
    phone_verified: bool = False,
    email_verified: bool = False,
    locale: str | None = None,
) -> None:
    if user.email != email:
        user.email = email
    if user.name != name:
        user.name = name
    if phone and await _phone_available_for_user(db, phone, user.id):
        user.phone = phone
        user.phone_verified = phone_verified
    if email_verified:
        user.email_verified = True
    if locale:
        user.locale = locale


async def _phone_available_for_user(db: AsyncSession, phone: str, user_id: str) -> bool:
    result = await db.execute(select(User.id).where(User.phone == phone, User.id != user_id))
    return result.scalar_one_or_none() is None


async def _merge_stale_email_user(
    db: AsyncSession,
    stale_user: User,
    user_id: str,
    email: str,
    name: str,
    target_user: User | None = None,
    phone: str | None = None,
    phone_verified: bool = False,
    email_verified: bool = False,
    locale: str | None = None,
) -> User:
    stale_user_id = stale_user.id
    stale_user.email = _make_replaced_email(stale_user_id)
    await db.flush()

    if target_user is None:
        target_user = User(
            id=user_id,
            email=email,
            name=name,
            locale=locale or stale_user.locale or "vi",
        )
        db.add(target_user)
    else:
        await _apply_user_identity(
            db,
            target_user,
            email,
            name,
            phone=phone,
            phone_verified=phone_verified,
            email_verified=email_verified,
            locale=locale,
        )

    if phone and await _phone_available_for_user(db, phone, user_id):
        target_user.phone = phone
        target_user.phone_verified = phone_verified
    if email_verified:
        target_user.email_verified = True

    await db.flush()
    await _move_user_references(db, stale_user_id, user_id)
    await db.execute(delete(User).where(User.id == stale_user_id))
    await _ensure_user_defaults(db, user_id)
    await db.flush()
    return await _get_user_by_id(db, user_id) or target_user


def _make_replaced_email(user_id: str) -> str:
    return f"replaced-{user_id}@local.invalid"


async def _move_user_references(db: AsyncSession, old_user_id: str, new_user_id: str) -> None:
    await _move_unique_user_reference(db, UserProfile, old_user_id, new_user_id)
    await _move_unique_user_reference(db, Subscription, old_user_id, new_user_id)

    for model in (FoodLog, Recipe, AIScan, MealPlan, WeightGoal, UsageLog):
        await db.execute(
            update(model)
            .where(model.user_id == old_user_id)
            .values(user_id=new_user_id)
        )

    await db.execute(
        update(Food)
        .where(Food.created_by == old_user_id)
        .values(created_by=new_user_id)
    )


async def _move_unique_user_reference(
    db: AsyncSession,
    model: type[UserProfile] | type[Subscription],
    old_user_id: str,
    new_user_id: str,
) -> None:
    source_id = await db.scalar(select(model.id).where(model.user_id == old_user_id))
    target_id = await db.scalar(select(model.id).where(model.user_id == new_user_id))
    if source_id and not target_id:
        await db.execute(
            update(model)
            .where(model.user_id == old_user_id)
            .values(user_id=new_user_id)
        )


async def _ensure_user_defaults(db: AsyncSession, user_id: str) -> None:
    profile_id = await db.scalar(select(UserProfile.id).where(UserProfile.user_id == user_id))
    if not profile_id:
        db.add(UserProfile(id=str(uuid.uuid4()), user_id=user_id))

    subscription_id = await db.scalar(select(Subscription.id).where(Subscription.user_id == user_id))
    if not subscription_id:
        db.add(
            Subscription(
                id=str(uuid.uuid4()),
                user_id=user_id,
                plan=SubscriptionPlan.FREE,
                status=SubscriptionStatus.ACTIVE,
            )
        )


async def complete_onboarding(db: AsyncSession, user: User, data: OnboardingRequest) -> User:
    user.name = data.name
    if data.phone:
        user.phone = data.phone
    if data.age is not None:
        user.age = data.age
    if data.gender:
        user.gender = data.gender

    profile = await get_or_create_profile(db, user)
    await create_weight_goal_snapshot(db, user, profile, data)

    user.onboarding_completed = True

    await db.flush()
    return user
