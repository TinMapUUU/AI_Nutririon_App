from types import SimpleNamespace

import pytest

from app import main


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
