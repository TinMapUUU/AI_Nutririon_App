from app.api.v1.food_logs import _scale_micronutrient_group, _sum_micronutrient_groups


def test_diary_scales_ai_micronutrients_to_logged_quantity_and_skips_nulls():
    ai_result = {
        "vitamins": {"vitamin_c_mg": 2.0, "vitamin_d_mcg": None},
        "minerals": {"iron_mg": 6.5},
    }

    assert _scale_micronutrient_group(ai_result, "vitamins", 40) == {"vitamin_c_mg": 0.8}
    assert _scale_micronutrient_group(ai_result, "minerals", 40) == {"iron_mg": 2.6}


def test_diary_totals_sum_only_available_numeric_micronutrients():
    totals = _sum_micronutrient_groups(
        [{"iron_mg": 1.2}, None, {"iron_mg": 0.8, "calcium_mg": 30.0}]
    )

    assert totals == {"iron_mg": 2.0, "calcium_mg": 30.0}
    assert _sum_micronutrient_groups([None, None]) is None
