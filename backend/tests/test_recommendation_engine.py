from app.schemas.personalization import PersonalizationContext
from app.schemas.recommendation import CoachSessionContext
from app.services.recommendation_engine import (
    CandidateMeal,
    MealTarget,
    confidence_notice,
    is_meal_list_followup,
    rank_candidates,
    update_session_from_message,
)
from app.services.scientific_rules_service import reference_status


TARGET = MealTarget(450, 32, 45, 12, 8, 1, ("protein", "fiber"))


def meal(identifier: str, *, ingredients=(), allergens=(), diets=(), preferences=(), calories=450, protein=32, carbs=45, fat=12, fiber=8):
    return CandidateMeal(
        id=identifier,
        name_vi=identifier,
        name_en=identifier,
        ingredient_tags=tuple(ingredients),
        allergen_tags=tuple(allergens),
        diet_tags=tuple(diets),
        preference_tags=tuple(preferences),
        health_tags=(),
        calories=calories,
        protein_g=protein,
        carbs_g=carbs,
        fat_g=fat,
        fiber_g=fiber,
    )


def ranked_ids(candidates, context, session=None):
    return [item[0].id for item in rank_candidates(candidates, TARGET, context, session)]


def test_01_peanut_allergy_is_hard_exclusion_even_with_preference_and_protein_fit():
    context = PersonalizationContext(allergies=["peanut"], food_preferences=["vietnamese"])
    unsafe = meal("peanut-favorite", ingredients=("peanut",), allergens=("peanut",), preferences=("vietnamese",), protein=40)
    safe = meal("safe-vietnamese", ingredients=("vegetables",), preferences=("vietnamese",))
    assert ranked_ids([unsafe, safe], context) == ["safe-vietnamese"]


def test_02_vegan_korean_preference_reranks_only_safe_candidates():
    context = PersonalizationContext(dietary_rules=["vegan"], food_preferences=["korean"])
    korean = meal("korean-vegan", diets=("vegan",), preferences=("korean", "spicy"))
    generic = meal("generic-vegan", diets=("vegan",), preferences=("vietnamese",))
    beef = meal("korean-beef", ingredients=("beef",), preferences=("korean",))
    assert ranked_ids([generic, beef, korean], context)[0] == "korean-vegan"
    assert "korean-beef" not in ranked_ids([generic, beef, korean], context)


def test_03_low_protein_and_near_fat_target_prefers_lean_protein():
    target = MealTarget(450, 35, 45, 2, 5, 1, ("protein",))
    lean = meal("lean", protein=36, fat=2)
    fatty = meal("fatty", protein=38, fat=24)
    ranked = rank_candidates([fatty, lean], target, PersonalizationContext())
    assert ranked[0][0].id == "lean"


def test_04_spicy_followup_preserves_vegan_and_allergy_filters():
    session, _ = update_session_from_message("Tôi muốn món cay", CoachSessionContext())
    context = PersonalizationContext(allergies=["shellfish"], dietary_rules=["vegan"])
    safe = meal("spicy-vegan", diets=("vegan",), preferences=("spicy",))
    unsafe = meal("spicy-shrimp", ingredients=("shellfish",), allergens=("shellfish",), preferences=("spicy",))
    assert ranked_ids([unsafe, safe], context, session) == ["spicy-vegan"]


def test_05_no_rice_is_session_only_and_not_persisted_to_profile():
    context = PersonalizationContext(food_preferences=["vietnamese"])
    session, _ = update_session_from_message("Hôm nay tôi không muốn ăn cơm", CoachSessionContext())
    assert "rice" in session.exclude_tags
    assert "rice" not in context.food_preferences
    assert ranked_ids([meal("rice", ingredients=("rice",)), meal("soup", ingredients=("vegetables",))], context, session) == ["soup"]


def test_06_dislike_fish_reranks_and_offers_profile_save_without_mutation():
    session, offer = update_session_from_message("Tôi không thích cá", CoachSessionContext())
    assert "fish" in session.exclude_tags
    assert offer == ["fish"]


def test_07_above_rda_without_ul_is_not_dangerous():
    rda = {"reference_type": "RDA", "value": 100}
    assert reference_status(130, rda) == "within_recommended_range"


def test_08_low_scan_confidence_uses_estimate_language_not_strong_warning():
    notice = confidence_notice(0.4, vi=True)
    assert notice and "ước tính" in notice
    assert "nguy hiểm" not in notice


def test_09_followup_asks_for_meal_list_not_macro_repetition():
    assert is_meal_list_followup("Vậy đó là những món nào?") is True
