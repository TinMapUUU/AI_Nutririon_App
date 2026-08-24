from types import SimpleNamespace

import pytest
from fastapi import HTTPException

from app.schemas.personalization import PersonalizationContext
from app.services.personalization_service import (
    assert_recipe_ingredients_safe,
    build_personalization_context,
    normalize_food_preference_items,
)


def ingredient(name: str):
    return SimpleNamespace(name=name)


def test_recipe_safety_uses_word_boundaries_and_blocks_real_allergen():
    context = PersonalizationContext(allergies=["fish"])
    assert_recipe_ingredients_safe([ingredient("carrot")], context)
    with pytest.raises(HTTPException):
        assert_recipe_ingredients_safe([ingredient("cá hấp")], context)


def test_recipe_safety_enforces_diet_and_normalizes_free_text_preferences():
    with pytest.raises(HTTPException):
        assert_recipe_ingredients_safe([ingredient("egg")], PersonalizationContext(dietary_rules=["vegan"]))
    normalized = normalize_food_preference_items([{"original_text": "Thích cơm nhà miền Trung", "normalized_tags": []}])
    assert normalized[0]["normalized_tags"] == ["home_cooking", "central_vietnam"]


def test_mackerel_allergy_is_normalized_to_the_broader_fish_safety_group():
    profile = SimpleNamespace(
        allergies=["cá thu"],
        dietary_preferences=[],
        health_conditions=[],
        food_preferences=[],
        cuisine_preferences=[],
        goal=None,
    )

    context = build_personalization_context(profile)

    assert context.allergies == ["fish"]
    assert context.unresolved_hard_constraints == []
