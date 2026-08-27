from datetime import date

import pytest
from pydantic import ValidationError

from app.api.v1.profile import preview_weight_goal_recommendation
from app.api.v1.profiles import update_my_profile
from app.models.user import User, UserProfile
from app.schemas.user import UserProfileUpdate, WeightGoalRequest


class ScalarResult:
    def __init__(self, value):
        self.value = value

    def scalar_one_or_none(self):
        return self.value


class FakeSession:
    def __init__(self, profile: UserProfile):
        self.profile = profile
        self.flush_count = 0
        self.refresh_count = 0

    async def execute(self, _query):
        return ScalarResult(self.profile)

    async def flush(self):
        self.flush_count += 1

    async def refresh(self, _value):
        self.refresh_count += 1

    def add(self, _value):
        raise AssertionError("Existing-profile update must not create another profile")


def make_user_and_profile() -> tuple[User, UserProfile]:
    user = User(
        id="00000000-0000-0000-0000-000000000001",
        email="user@example.com",
        name="User",
        age=30,
        gender="female",
    )
    profile = UserProfile(
        id="00000000-0000-0000-0000-000000000002",
        user_id=user.id,
        height_cm=165,
        weight_kg=60,
        target_weight_kg=55,
        target_date=date(2026, 12, 31),
        goal="lose_weight",
        activity_level="moderate",
        daily_calorie_goal=1800,
        daily_protein_goal_g=120,
        daily_carbs_goal_g=200,
        daily_fat_goal_g=60,
    )
    return user, profile


@pytest.mark.asyncio
async def test_measurement_update_preserves_user_selected_calorie_goal() -> None:
    user, profile = make_user_and_profile()
    db = FakeSession(profile)

    updated = await update_my_profile(
        UserProfileUpdate(weight_kg=62),
        current_user=user,
        db=db,
    )

    assert updated.weight_kg == 62
    assert updated.daily_calorie_goal == 1800
    assert updated.daily_protein_goal_g == 120
    assert db.flush_count == 1
    assert db.refresh_count == 1


@pytest.mark.asyncio
async def test_recommendation_preview_is_non_mutating() -> None:
    user, profile = make_user_and_profile()
    db = FakeSession(profile)

    recommendation = await preview_weight_goal_recommendation(
        WeightGoalRequest(
            height_cm=165,
            weight_kg=62,
            target_weight_kg=55,
            target_date=date(2026, 12, 31),
            goal="lose_weight",
            activity_level="moderate",
        ),
        current_user=user,
        db=db,
    )

    assert recommendation.daily_calorie_goal > 0
    assert db.flush_count == 0
    assert profile.daily_calorie_goal == 1800


@pytest.mark.parametrize("invalid_weight", [-1, 0, float("nan"), float("inf")])
def test_weight_goal_rejects_non_positive_or_non_finite_weight(invalid_weight: float) -> None:
    with pytest.raises(ValidationError):
        WeightGoalRequest(
            weight_kg=invalid_weight,
            goal="maintain",
            activity_level="moderate",
        )


def test_profile_update_rejects_negative_nutrition_targets() -> None:
    with pytest.raises(ValidationError):
        UserProfileUpdate(weight_kg=-10)
    with pytest.raises(ValidationError):
        UserProfileUpdate(daily_calorie_goal=-1)


def test_maintain_profile_allows_zero_weekly_goal() -> None:
    payload = UserProfileUpdate(weekly_goal_kg=0)

    assert payload.weekly_goal_kg == 0
