"""
Test: Weight Goal Calculation with MET Flow Migration

Verify that weight goal calculation now uses MET-based TDEE instead of activity_multiplier.
"""

from app.services.calorie_calculator import calculate_weight_goal
from app.models.user import Gender, UserGoal, ActivityLevel


def test_weight_goal_with_met_flow():
    """Test weight goal calculation uses MET flow"""

    # Test data
    gender = Gender.MALE
    weight_kg = 70
    height_cm = 175
    age = 22
    goal = UserGoal.MAINTAIN
    activity_level = ActivityLevel.MODERATE

    # Activity data
    activity_type = ["walking"]
    sessions_per_week = 3
    minutes_per_session = 60
    intensity = "moderate"

    result = calculate_weight_goal(
        gender=gender,
        weight_kg=weight_kg,
        height_cm=height_cm,
        age=age,
        goal=goal,
        activity_level=activity_level,
        activity_type=activity_type,
        sessions_per_week=sessions_per_week,
        minutes_per_session=minutes_per_session,
        intensity=intensity,
    )

    # Expected calculation with MET flow:
    # BMR = (10×70 + 6.25×175 - 5×22) + 5 = 1688.75
    # MET_base (walking) = 3.5
    # MET_final = 3.5 × 1.0 (moderate) = 3.5
    # Calories/session = (3.5 × 3.5 × 70 / 200) × 60 = 257.25
    # EEE_daily = 257.25 × 3 / 7 = 110.21
    # TDEE = (1688.75 × 1.2) + 110.21 = 2136.71

    print("\n" + "="*60)
    print("TEST: Weight Goal with MET Flow")
    print("="*60)
    print(f"BMR: {result.bmr} kcal/day")
    print(f"TDEE: {result.tdee} kcal/day")
    print(f"Daily Calorie Goal: {result.daily_calorie_goal} kcal/day")
    print(f"Protein: {result.protein_g}g, Fat: {result.fat_g}g, Carbs: {result.carb_g}g")
    print("="*60)

    # Verify BMR
    assert result.bmr == 1688.8, f"BMR should be 1688.8, got {result.bmr}"

    # Verify TDEE (with MET flow)
    expected_tdee = 2136.7
    tolerance = 1.0  # Allow 1 kcal tolerance for rounding
    assert abs(result.tdee - expected_tdee) < tolerance, \
        f"TDEE should be ~{expected_tdee} (MET flow), got {result.tdee}"

    # OLD behavior would give: BMR × 1.55 × 1.0 = 1688.75 × 1.55 = 2617.6
    # NEW behavior gives: (BMR × 1.2) + EEE = 2136.7
    # Difference: ~481 kcal

    old_legacy_tdee = 1688.75 * 1.55  # Legacy activity_multiplier
    print(f"\n[VERIFIED]:")
    print(f"  MET flow TDEE: {result.tdee} kcal")
    print(f"  Old legacy TDEE would be: {old_legacy_tdee:.1f} kcal")
    print(f"  Difference: {abs(result.tdee - old_legacy_tdee):.1f} kcal")
    print(f"  Migration successful!")


def test_weight_goal_sessions_change():
    """Test that TDEE changes correctly when sessions change"""

    base_params = {
        "gender": Gender.MALE,
        "weight_kg": 70,
        "height_cm": 175,
        "age": 22,
        "goal": UserGoal.MAINTAIN,
        "activity_level": ActivityLevel.MODERATE,
        "activity_type": ["walking"],
        "minutes_per_session": 60,
        "intensity": "moderate",
    }

    # Test with 3 sessions
    result_3 = calculate_weight_goal(**base_params, sessions_per_week=3)

    # Test with 7 sessions
    result_7 = calculate_weight_goal(**base_params, sessions_per_week=7)

    print("\n" + "="*60)
    print("TEST: Sessions Change Impact")
    print("="*60)
    print(f"3 sessions/week -> TDEE: {result_3.tdee} kcal")
    print(f"7 sessions/week -> TDEE: {result_7.tdee} kcal")
    print(f"Difference: +{result_7.tdee - result_3.tdee:.1f} kcal")
    print("="*60)

    # Verify TDEE increases
    assert result_7.tdee > result_3.tdee, "TDEE should increase with more sessions"

    # Expected difference: (257.25 × 4) / 7 = 147.0 kcal
    expected_diff = 147.0
    actual_diff = result_7.tdee - result_3.tdee
    tolerance = 1.0

    assert abs(actual_diff - expected_diff) < tolerance, \
        f"Difference should be ~{expected_diff} kcal, got {actual_diff}"

    print(f"\n[VERIFIED]:")
    print(f"  Sessions change correctly affects TDEE")
    print(f"  Difference: {actual_diff:.1f} kcal (expected ~{expected_diff} kcal)")


def test_sedentary_still_works():
    """Test that sedentary case still works correctly"""

    result = calculate_weight_goal(
        gender=Gender.MALE,
        weight_kg=70,
        height_cm=175,
        age=22,
        goal=UserGoal.MAINTAIN,
        activity_level=ActivityLevel.SEDENTARY,
        activity_type=["sedentary"],
        sessions_per_week=0,
        minutes_per_session=0,
        intensity="moderate",
    )

    # Expected: TDEE = BMR × 1.2
    expected_tdee = 1688.75 * 1.2

    print("\n" + "="*60)
    print("TEST: Sedentary Case")
    print("="*60)
    print(f"TDEE: {result.tdee} kcal/day")
    print(f"Expected: {expected_tdee:.1f} kcal/day")
    print("="*60)

    tolerance = 1.0
    assert abs(result.tdee - expected_tdee) < tolerance, \
        f"Sedentary TDEE should be BMR × 1.2 = {expected_tdee:.1f}, got {result.tdee}"

    print(f"\n[VERIFIED]: Sedentary case works correctly")


if __name__ == "__main__":
    test_weight_goal_with_met_flow()
    test_weight_goal_sessions_change()
    test_sedentary_still_works()

    print("\n" + "="*60)
    print("[SUCCESS] ALL WEIGHT GOAL TESTS PASSED!")
    print("="*60)
