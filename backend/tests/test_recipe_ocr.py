import pytest

from app.api.v1 import recipes


@pytest.mark.asyncio
async def test_ocr_pipeline_extracts_text_then_validates_recipe(monkeypatch):
    responses = iter([
        {"raw_text": "Phở gà\nGà 200g\nNấu 30 phút"},
        {
            "label": "Phở gà",
            "originalName": "Phở gà",
            "servings": 2,
            "kcal": 420,
            "ingredients": [{"name": "Gà", "amount": "200", "unit": "g", "is_required": True}],
            "recipeText": "Nguyên liệu và cách nấu",
        },
    ])

    async def fake_request(*_args, **_kwargs):
        return next(responses)

    monkeypatch.setattr(recipes, "request_openai_json", fake_request)
    raw_text = await recipes.extract_recipe_ocr_text("data:image/jpeg;base64,test")
    result = await recipes.parse_recipe_ocr_text(raw_text, "vi")
    assert raw_text.startswith("Phở gà")
    assert result.label == "Phở gà"
    assert result.kcal == 420
    assert len(result.ingredients) == 1


@pytest.mark.asyncio
async def test_ocr_pipeline_rejects_empty_or_malformed_ocr(monkeypatch):
    async def fake_request(*_args, **_kwargs):
        return {"raw_text": ""}

    monkeypatch.setattr(recipes, "request_openai_json", fake_request)
    with pytest.raises(ValueError, match="invalid or empty text"):
        await recipes.extract_recipe_ocr_text("data:image/jpeg;base64,test")


@pytest.mark.asyncio
async def test_ocr_pipeline_rejects_invalid_recipe_json(monkeypatch):
    async def fake_request(*_args, **_kwargs):
        return {"raw_text": "Recipe title and ingredients"}

    monkeypatch.setattr(recipes, "request_openai_json", fake_request)
    raw_text = await recipes.extract_recipe_ocr_text("data:image/jpeg;base64,test")
    with pytest.raises(Exception):
        await recipes.parse_recipe_ocr_text(raw_text, "vi")
