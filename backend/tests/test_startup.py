import asyncio
from types import SimpleNamespace

import pytest

from app import main
from app.services.local_model_service import LocalModelService


@pytest.mark.asyncio
async def test_local_model_lazy_load_is_concurrency_safe(monkeypatch, tmp_path):
    service = LocalModelService(tmp_path / "classifier.pth")
    load_calls = 0

    def fake_load() -> bool:
        nonlocal load_calls
        load_calls += 1
        service.model = object()
        service.transform = object()
        service._loaded = True
        return True

    monkeypatch.setattr(service, "load", fake_load)

    results = await asyncio.gather(*(service.ensure_loaded() for _ in range(4)))

    assert results == [True, True, True, True]
    assert load_calls == 1


@pytest.mark.asyncio
async def test_lifespan_does_not_wait_for_local_model_warmup(monkeypatch):
    warmup_started = asyncio.Event()
    release_warmup = asyncio.Event()

    class FakeLocalModel:
        async def ensure_loaded(self) -> bool:
            warmup_started.set()
            await release_warmup.wait()
            return True

    class FakeRedis:
        async def aclose(self) -> None:
            return None

    monkeypatch.setattr(main, "LocalModelService", FakeLocalModel)
    monkeypatch.setattr(main.Redis, "from_url", lambda *_args, **_kwargs: FakeRedis())
    monkeypatch.setattr(main, "build_coach_provider", lambda _settings: None)
    application = SimpleNamespace(state=SimpleNamespace())

    async with main.lifespan(application):
        await asyncio.wait_for(warmup_started.wait(), timeout=1)
        assert application.state.local_model is not None

    assert not release_warmup.is_set()


@pytest.mark.asyncio
async def test_health_is_lightweight_and_model_independent():
    result = await main.health()

    assert result["status"] == "ok"
    assert "environment" in result
