from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User, UserProfile
from app.schemas.user import UserProfileResponse, UserProfileUpdate
from app.core.locale import normalize_auth_locale
from app.services.calorie_calculator import estimate_activity_level
from app.services.personalization_service import normalize_food_preference_items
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
    if "age" in payload:
        current_user.age = payload.pop("age")
    if "locale" in payload:
        current_user.locale = normalize_auth_locale(payload.pop("locale"))
    if "ad_free_scans_used" in payload:
        current_scans = profile.ad_free_scans_used or 0
        new_scans = payload["ad_free_scans_used"]
        if new_scans < current_scans:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail="ad_free_scans_used can only increase and cannot be decreased",
            )
    if "food_preferences" in payload:
        payload["food_preferences"] = normalize_food_preference_items(payload["food_preferences"])

    for field, value in payload.items():
        setattr(profile, field, value)

    activity_fields = {"activity_type", "sessions_per_week", "minutes_per_session", "workout_style"}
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

    await db.flush()
    await db.refresh(profile)
    return profile
