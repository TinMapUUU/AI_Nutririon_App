import json
from types import SimpleNamespace

import pytest
from pydantic import ValidationError

from app.services import ai_service
from app.schemas.ai_scan import AIScanResult


@pytest.mark.asyncio
async def test_gpt_scan_prompt_and_result_include_micronutrients(monkeypatch):
    captured_request = {}
    response_payload = {
        "food_name": "Cashews",
        "food_name_vi": "Hạt điều",
        "confidence": 0.98,
        "estimated_quantity_g": 40,
        "calories_per_100g": 553,
        "protein_g": 18.2,
        "carbs_g": 30.2,
        "fat_g": 43.9,
        "vitamins": {
            "vitamin_a_mcg": None,
            "vitamin_c_mg": 0.5,
            "vitamin_d_mcg": None,
            "vitamin_e_mg": 0.9,
            "vitamin_b12_mcg": None,
        },
        "minerals": {
            "calcium_mg": 37,
            "iron_mg": 6.7,
            "magnesium_mg": 292,
            "potassium_mg": 660,
            "zinc_mg": 5.8,
            "phosphorus_mg": 593,
        },
        "alternatives": [],
    }

    class FakeCompletions:
        async def create(self, **kwargs):
            captured_request.update(kwargs)
            message = SimpleNamespace(content=json.dumps(response_payload))
            return SimpleNamespace(choices=[SimpleNamespace(message=message)])

    fake_client = SimpleNamespace(chat=SimpleNamespace(completions=FakeCompletions()))
    monkeypatch.setattr(ai_service, "AsyncOpenAI", lambda **_kwargs: fake_client)
    monkeypatch.setattr(ai_service.settings, "AI_SCAN_OPENAI_FALLBACK_ENABLED", True)
    monkeypatch.setattr(ai_service.settings, "OPENAI_API_KEY", "sk-test")

    result = await ai_service.analyze_food_image("data:image/jpeg;base64,test", locale="vi")

    prompt = captured_request["messages"][1]["content"][1]["text"]
    assert "vitamin_a_mcg" in prompt
    assert "phosphorus_mg" in prompt
    assert "USDA, FoodData Central" in prompt
    assert "Do not fabricate values" in prompt
    assert result.vitamins == response_payload["vitamins"]
    assert result.minerals == response_payload["minerals"]
    assert result.vitamins["vitamin_a_mcg"] is None


@pytest.mark.asyncio
async def test_disabled_ai_scan_fails_closed_instead_of_returning_mock_food(monkeypatch):
    monkeypatch.setattr(ai_service.settings, "AI_SCAN_OPENAI_FALLBACK_ENABLED", False)

    with pytest.raises(RuntimeError, match="disabled"):
        await ai_service.analyze_food_image("data:image/jpeg;base64,test")


def test_ai_scan_result_rejects_negative_or_non_finite_nutrition():
    with pytest.raises(ValidationError):
        AIScanResult(
            food_name="Invalid",
            confidence=0.8,
            estimated_quantity_g=100,
            calories_per_100g=-1,
            protein_g=10,
            carbs_g=10,
            fat_g=5,
        )

    with pytest.raises(ValidationError):
        AIScanResult(
            food_name="Invalid",
            confidence=float("nan"),
            estimated_quantity_g=100,
            calories_per_100g=100,
            protein_g=10,
            carbs_g=10,
            fat_g=5,
        )
