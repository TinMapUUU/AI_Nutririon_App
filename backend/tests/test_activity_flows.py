import json
from types import SimpleNamespace

import pytest
from pydantic import ValidationError

from app.schemas.activity import ActivityCalculationRequest
from app.services import activity_calculator
from app.services.activity_calculator import calculate_activity_tdee, resolve_activity_met


@pytest.mark.asyncio
async def test_no_exercise_sets_zero_eee_and_bmr_based_tdee():
    result = calculate_activity_tdee(
        bmr=1600, weight_kg=70, met_base=0, intensity="moderate",
        sessions_per_week=3, minutes_per_session=60, source="sedentary",
    )
    assert result["eeedaily"] == 0
    assert result["tdee"] == 1920.0


@pytest.mark.asyncio
async def test_custom_activity_uses_local_lookup_without_ai(monkeypatch):
    monkeypatch.setattr(activity_calculator, "AsyncOpenAI", lambda **_: (_ for _ in ()).throw(AssertionError()))
    result = await resolve_activity_met(" Boxing ")
    assert result.met_base == 8.0
    assert result.source == "local"


@pytest.mark.asyncio
async def test_custom_activity_uses_validated_ai_met_and_engine(monkeypatch):
    class FakeCompletions:
        async def create(self, **_kwargs):
            message = SimpleNamespace(content=json.dumps({"met": 6.2}))
            return SimpleNamespace(choices=[SimpleNamespace(message=message)])

    fake_client = SimpleNamespace(chat=SimpleNamespace(completions=FakeCompletions()))
    monkeypatch.setattr(activity_calculator, "AsyncOpenAI", lambda **_: fake_client)
    monkeypatch.setattr(activity_calculator.settings, "OPENAI_API_KEY", "sk-test")
    resolution = await resolve_activity_met("Khiêu vũ salsa")
    result = calculate_activity_tdee(
        bmr=1500, weight_kg=60, met_base=resolution.met_base, intensity="hard",
        sessions_per_week=2, minutes_per_session=45, source=resolution.source,
    )
    assert resolution.source == "ai"
    assert result["met_final"] == 8.06
    assert result["tdee"] == 1908.8


@pytest.mark.asyncio
async def test_ai_met_rejects_out_of_range_payload(monkeypatch):
    class FakeCompletions:
        async def create(self, **_kwargs):
            return SimpleNamespace(choices=[SimpleNamespace(message=SimpleNamespace(content='{"met": 99}'))])

    monkeypatch.setattr(activity_calculator, "AsyncOpenAI", lambda **_: SimpleNamespace(chat=SimpleNamespace(completions=FakeCompletions())))
    monkeypatch.setattr(activity_calculator.settings, "OPENAI_API_KEY", "sk-test")
    with pytest.raises(ValueError, match="invalid MET"):
        await resolve_activity_met("Unusual activity")


def test_activity_request_accepts_zero_sessions_for_no_exercise():
    payload = ActivityCalculationRequest(
        activity_name="chưa tập luyện thường xuyên", intensity="moderate",
        sessions_per_week=0, minutes_per_session=0, weight_kg=70, bmr=1600,
    )
    assert payload.sessions_per_week == 0


def test_pickleball_is_available_in_the_local_met_catalog():
    assert activity_calculator.lookup_activity_met("pickleball") == 4.5
