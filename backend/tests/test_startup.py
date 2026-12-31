import json
from types import SimpleNamespace

import pytest

from app import main
from app.core.config import Settings
from app.core.database import engine
from app.services.usage_service import QuotaReservationExpiredError


@pytest.mark.asyncio
async def test_lifespan_initializes_redis_and_coach_without_local_model(monkeypatch):
    closed = {"redis": False, "coach": False}

    class FakeRedis:
        async def aclose(self) -> None:
            closed["redis"] = True

    class FakeCoachProvider:
        async def aclose(self) -> None:
            closed["coach"] = True

    monkeypatch.setattr(main.Redis, "from_url", lambda *_args, **_kwargs: FakeRedis())
    monkeypatch.setattr(main, "build_coach_provider", lambda _settings: FakeCoachProvider())
    application = SimpleNamespace(state=SimpleNamespace())

    async with main.lifespan(application):
        assert application.state.redis is not None
        assert application.state.coach_provider is not None
        assert not hasattr(application.state, "local_model")

    assert closed == {"redis": True, "coach": True}


@pytest.mark.asyncio
async def test_health_is_lightweight_and_model_independent():
    result = await main.health()

    assert result["status"] == "ok"
    assert "environment" in result


def test_sql_echo_defaults_to_false_to_avoid_logging_pii_and_base64():
    fresh = Settings(DATABASE_URL="postgresql+asyncpg://u:p@localhost:5432/db")
    assert fresh.SQL_ECHO is False
    assert engine.echo is False


@pytest.mark.asyncio
async def test_quota_reservation_expired_handler_returns_408_without_traceback():
    handler = main.app.exception_handlers[QuotaReservationExpiredError]
    response = await handler(None, QuotaReservationExpiredError("expired"))

    assert response.status_code == 408
    assert json.loads(response.body.decode("utf-8")) == {
        "detail": "quota_reservation_expired"
    }
