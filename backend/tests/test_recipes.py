from types import SimpleNamespace
from unittest.mock import AsyncMock

import pytest

from app.api.v1 import recipes as recipes_api
from app.api.v1.recipes import apply_recipe_body, normalize_generated_recipe
from app.models.recipe import Recipe
from app.schemas.recipe import RecipeCreate, RecipeLocalizationRequest


def make_recipe_body(**overrides) -> RecipeCreate:
    values = {
        "label": "Cháo lòng",
        "servings": 2,
        "kcal": 480,
        "recipe_text": "CÁCH NẤU:\n1. Nấu cháo.",
        "source": "image",
    }
    values.update(overrides)
    return RecipeCreate(**values)


def test_generated_recipe_keeps_bilingual_names() -> None:
    generated = normalize_generated_recipe(
        {
            "label": "Pork Offal Porridge",
            "originalName": "Cháo lòng",
            "localizedNames": {
                "vi": "Cháo lòng",
                "en": "Pork Offal Porridge",
            },
            "kcal": 480,
            "recipeText": "METHOD:\n1. Simmer the porridge.",
        },
        "invalid recipe",
        "high",
        "en",
    )

    assert generated.name_source == "AI"
    assert generated.original_name == "Cháo lòng"
    assert generated.localized_names == {
        "vi": "Cháo lòng",
        "en": "Pork Offal Porridge",
    }


def test_generated_recipe_adds_current_locale_fallback_for_older_ai_shape() -> None:
    generated = normalize_generated_recipe(
        {
            "label": "Cháo lòng",
            "kcal": 480,
            "recipeText": "CÁCH NẤU:\n1. Nấu cháo.",
        },
        "invalid recipe",
        "medium",
        "vi",
    )

    assert generated.original_name == "Cháo lòng"
    assert generated.localized_names == {"vi": "Cháo lòng"}


def test_user_renamed_recipe_drops_automatic_localized_names() -> None:
    recipe = Recipe(id="00000000-0000-0000-0000-000000000001", user_id="00000000-0000-0000-0000-000000000002")
    apply_recipe_body(
        recipe,
        make_recipe_body(
            label="Cháo lòng của mẹ",
            original_name="Cháo lòng",
            localized_names={"vi": "Cháo lòng", "en": "Pork Offal Porridge"},
            name_source="USER",
        ),
    )

    assert recipe.label == "Cháo lòng của mẹ"
    assert recipe.original_name == "Cháo lòng của mẹ"
    assert recipe.localized_names is None
    assert recipe.name_source == "USER"


def test_legacy_recipe_update_does_not_guess_name_source() -> None:
    recipe = Recipe(
        id="00000000-0000-0000-0000-000000000001",
        user_id="00000000-0000-0000-0000-000000000002",
        label="Legacy recipe",
        original_name=None,
        localized_names=None,
        name_source=None,
    )
    apply_recipe_body(recipe, make_recipe_body(label="Legacy recipe"))

    assert recipe.original_name is None
    assert recipe.localized_names is None
    assert recipe.name_source is None


def test_older_client_title_change_becomes_user_name() -> None:
    recipe = Recipe(
        id="00000000-0000-0000-0000-000000000001",
        user_id="00000000-0000-0000-0000-000000000002",
        label="Pork Offal Porridge",
        original_name="Cháo lòng",
        localized_names={"vi": "Cháo lòng", "en": "Pork Offal Porridge"},
        name_source="AI",
    )
    apply_recipe_body(recipe, make_recipe_body(label="Mom's porridge"))

    assert recipe.label == "Mom's porridge"
    assert recipe.original_name == "Mom's porridge"
    assert recipe.localized_names is None
    assert recipe.name_source == "USER"


@pytest.mark.asyncio
async def test_recipe_localization_uses_cached_content(monkeypatch) -> None:
    recipe = SimpleNamespace(
        localized_recipe_texts={"en": "METHOD:\n1. Simmer."},
        recipe_text="CÃCH Náº¤U:\n1. Náº¥u.",
    )
    request_ai = AsyncMock()
    monkeypatch.setattr(recipes_api, "get_owned_recipe_or_404", AsyncMock(return_value=recipe))
    monkeypatch.setattr(recipes_api, "request_openai_json", request_ai)

    result = await recipes_api.localize_recipe_content(
        "recipe-id",
        RecipeLocalizationRequest(locale="en"),
        SimpleNamespace(id="user-id"),
        SimpleNamespace(flush=AsyncMock()),
    )

    assert result.cached is True
    assert result.recipe_text == "METHOD:\n1. Simmer."
    request_ai.assert_not_awaited()


@pytest.mark.asyncio
async def test_recipe_localization_persists_missing_locale(monkeypatch) -> None:
    recipe = SimpleNamespace(localized_recipe_texts={"vi": "CÃCH Náº¤U:\n1. Náº¥u."}, recipe_text="CÃCH Náº¤U:\n1. Náº¥u.")
    db = SimpleNamespace(flush=AsyncMock())
    monkeypatch.setattr(recipes_api, "get_owned_recipe_or_404", AsyncMock(return_value=recipe))
    monkeypatch.setattr(
        recipes_api,
        "request_openai_json",
        AsyncMock(return_value={"recipe_text": "METHOD:\n1. Simmer."}),
    )

    result = await recipes_api.localize_recipe_content(
        "recipe-id",
        RecipeLocalizationRequest(locale="en"),
        SimpleNamespace(id="user-id"),
        db,
    )

    assert result.cached is False
    assert recipe.localized_recipe_texts["en"] == "METHOD:\n1. Simmer."
    db.flush.assert_awaited_once()


@pytest.mark.asyncio
async def test_recipe_scan_and_lookup_have_no_vn_database_or_local_model_reference(monkeypatch) -> None:
    assert not hasattr(recipes_api, "try_identify_recipe_with_local_model")
    assert not hasattr(recipes_api, "build_recipe_nutrition_reference")
    assert not hasattr(recipes_api, "FoodDatabaseVN")

    captured_messages = []

    async def fake_request(messages, **_kwargs):
        captured_messages.append(messages)
        return {
            "label": "Phở bò",
            "originalName": "Phở bò",
            "localizedNames": {"vi": "Phở bò", "en": "Beef Pho"},
            "servings": 1,
            "kcal": 430,
            "ingredients": [{"name": "Bánh phở", "amount": "150", "unit": "g", "is_required": True}],
            "recipeText": "NGUYÊN LIỆU...\n\nCÁCH NẤU...",
        }

    monkeypatch.setattr(recipes_api, "request_openai_json", fake_request)

    result = await recipes_api.lookup_recipe_from_name(
        "Phở bò",
        dish_name_vi="Phở bò",
        dish_name_en="Beef Pho",
        cuisine="vietnamese",
        locale="vi",
    )

    prompt = captured_messages[0][1]["content"]
    assert "food_database_vn" not in prompt.lower()
    assert result.kcal == 430
