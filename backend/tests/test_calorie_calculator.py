from datetime import date

from app.models.user import ActivityLevel, Gender, UserGoal
from app.services.calorie_calculator import calculate_weight_goal


def test_feasible_weight_loss_goal():
    result = calculate_weight_goal(
        gender=Gender.MALE,
        weight_kg=80,
        height_cm=180,
        age=30,
        goal=UserGoal.LOSE_WEIGHT,
        activity_level=ActivityLevel.MODERATE,
        target_weight_kg=76,
        target_date=date(2026, 8, 26),
        calculated_at=date(2026, 7, 1),
    )

    assert result.is_feasible is True
    assert result.suggested_target_date is None
    assert result.weekly_rate_kg == 0.5
    assert result.daily_calorie_goal > 1500
    assert result.protein_g == 176


def test_unrealistic_weight_loss_gets_suggested_target_date():
    result = calculate_weight_goal(
        gender=Gender.MALE,
        weight_kg=80,
        height_cm=180,
        age=30,
        goal=UserGoal.LOSE_WEIGHT,
        activity_level=ActivityLevel.MODERATE,
        target_weight_kg=70,
        target_date=date(2026, 7, 29),
        calculated_at=date(2026, 7, 1),
    )

    assert result.is_feasible is False
    assert result.weekly_rate_kg == 0.8
    assert result.suggested_target_date == date(2026, 9, 27)


def test_maintain_goal_uses_zero_weekly_rate_and_maintenance_protein():
    result = calculate_weight_goal(
        gender=Gender.MALE,
        weight_kg=70,
        height_cm=175,
        age=30,
        goal=UserGoal.MAINTAIN,
        activity_level=ActivityLevel.SEDENTARY,
        calculated_at=date(2026, 7, 1),
    )

    assert result.weekly_rate_kg == 0
    assert result.is_feasible is True
    assert result.suggested_target_date is None
    assert result.protein_g == 126


def test_female_weight_loss_uses_1200_kcal_floor():
    result = calculate_weight_goal(
        gender=Gender.FEMALE,
        weight_kg=60,
        height_cm=160,
        age=30,
        goal=UserGoal.LOSE_WEIGHT,
        activity_level=ActivityLevel.SEDENTARY,
        target_weight_kg=54,
        weekly_rate_kg=0.6,
        calculated_at=date(2026, 7, 1),
    )

    assert result.daily_calorie_goal == 1200
    assert result.protein_g == 132
