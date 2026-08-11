import logging
from types import SimpleNamespace
from unittest.mock import AsyncMock, MagicMock

import pytest
from fastapi import HTTPException

from app.api.v1 import ai_scan as ai_scan_api
from app.api.v1 import recipes as recipes_api
from app.core import dependencies


@pytest.mark.asyncio
async def test_get_current_user_not_found_is_user_safe(monkeypatch):
    monkeypatch.setattr(
        dependencies,
        "verify_supabase_token",
        AsyncMock(return_value={"sub": "12345678-1234-1234-1234-123456789012"}),
    )
    result = MagicMock()
    result.scalar_one_or_none.return_value = None
    db = SimpleNamespace(execute=AsyncMock(return_value=result))

    with pytest.raises(HTTPException) as caught:
        await dependencies.get_current_user(
            credentials=SimpleNamespace(credentials="valid-token"),
            db=db,
        )

    assert caught.value.status_code == 404
    assert caught.value.detail == "Tài khoản không tồn tại"
    assert "12345678-1234-1234-1234-123456789012" not in str(caught.value.detail)


@pytest.mark.asyncio
async def test_scan_unexpected_error_returns_generic_code(monkeypatch):
    monkeypatch.setattr(
        ai_scan_api,
        "_scan_food_impl",
        AsyncMock(side_effect=RuntimeError("redis://internal-cache/private-key")),
    )

    with pytest.raises(HTTPException) as caught:
        await ai_scan_api.scan_food(
            request=SimpleNamespace(),
            file=SimpleNamespace(),
            locale="vi",
            current_user=SimpleNamespace(id="12345678-1234-1234-1234-123456789012"),
            db=SimpleNamespace(),
        )

    assert caught.value.status_code == 500
    assert caught.value.detail == "internal_error"
    assert "redis" not in str(caught.value.detail).lower()


@pytest.mark.asyncio
async def test_recipe_log_uses_user_suffix_without_label(monkeypatch, caplog):
    user_id = "12345678-1234-1234-1234-123456789012"
    body = SimpleNamespace(
        source="image",
        label="private recipe label",
        ingredient_edits_count=1,
        recipe_text_edited=True,
        recipe_text_delta_chars=12,
    )
    db = SimpleNamespace(add=MagicMock(), flush=AsyncMock())
    monkeypatch.setattr(recipes_api, "apply_recipe_body", MagicMock())
    monkeypatch.setattr(recipes_api, "reload_recipe", AsyncMock(return_value=SimpleNamespace()))

    with caplog.at_level(logging.INFO, logger=recipes_api.__name__):
        await recipes_api.create_recipe(
            body=body,
            current_user=SimpleNamespace(id=user_id),
            db=db,
        )

    record = next(record for record in caplog.records if record.msg == "recipe_image_final_review")
    assert record.user_id_suffix == user_id[-8:]
    assert not hasattr(record, "user_id")
    assert not hasattr(record, "label")
