import json
import logging
from types import SimpleNamespace

import pytest
from fastapi import Depends
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from httpx import ASGITransport, AsyncClient
from redis.exceptions import ConnectionError as RedisConnectionError

from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.main import app

CONFIRM_URL = "/api/v1/ai-scan/confirm"
CONFIRM_BODY = {
    "scan_id": "scan-1",
    "food_id": "food-1",
    "quantity_g": 100,
    "meal_type": "breakfast",
    "create_log": False,
}
bearer_scheme = HTTPBearer()


class FakeResult:
    def __init__(self, value):
        self.value = value

    def scalar_one_or_none(self):
        return self.value


class FakeDb:
    def __init__(self):
        self.execute_count = 0

    async def execute(self, _query):
        self.execute_count += 1
        if self.execute_count == 1:
            return FakeResult(
                SimpleNamespace(
                    id="scan-1",
                    vn_food_id=None,
                    ai_result=None,
                    confirmed_food_id=None,
                    is_confirmed=False,
                )
            )
        return FakeResult(SimpleNamespace(id="food-1"))

    async def flush(self):
        return None


class FakePipeline:
    def __init__(self, owner):
        self.owner = owner
        self.key = None
        self.seconds = None

    def incr(self, key: str):
        self.key = key
        return self

    def expire(self, key: str, seconds: int):
        self.key = key
        self.seconds = seconds
        return self

    async def execute(self):
        request_count = await self.owner.incr(self.key)
        expiry_set = await self.owner.expire(self.key, self.seconds)
        return [request_count, expiry_set]

    async def __aenter__(self):
        return self

    async def __aexit__(self, _exc_type, _exc, _tb):
        return None


class FixedRedis:
    def __init__(self, value: int):
        self.value = value
        self.keys: list[str] = []

    async def incr(self, key: str):
        self.keys.append(key)
        return self.value

    async def expire(self, _key: str, _seconds: int):
        return True

    def pipeline(self, transaction=True):
        assert transaction is True
        return FakePipeline(self)


class InMemoryRedis:
    def __init__(self):
        self.counters: dict[str, int] = {}
        self.keys: list[str] = []

    async def incr(self, key: str):
        self.keys.append(key)
        self.counters[key] = self.counters.get(key, 0) + 1
        return self.counters[key]

    async def expire(self, _key: str, _seconds: int):
        return True

    def pipeline(self, transaction=True):
        assert transaction is True
        return FakePipeline(self)


class UnavailableRedis:
    def __init__(self):
        self.keys: list[str] = []

    async def incr(self, key: str):
        self.keys.append(key)
        raise RedisConnectionError("Redis is unavailable")

    async def expire(self, _key: str, _seconds: int):
        raise AssertionError("expire must not run after a failed INCR")

    def pipeline(self, transaction=True):
        assert transaction is True
        return FakePipeline(self)


async def fake_current_user(
    credentials: HTTPAuthorizationCredentials = Depends(bearer_scheme),
):
    return SimpleNamespace(id=credentials.credentials)


async def fake_get_db():
    yield FakeDb()


@pytest.fixture(autouse=True)
def isolate_app_dependencies():
    previous_overrides = app.dependency_overrides.copy()
    had_redis = hasattr(app.state, "redis")
    previous_redis = getattr(app.state, "redis", None)
    app.dependency_overrides[get_current_user] = fake_current_user
    app.dependency_overrides[get_db] = fake_get_db
    try:
        yield
    finally:
        app.dependency_overrides = previous_overrides
        if had_redis:
            app.state.redis = previous_redis
        elif hasattr(app.state, "redis"):
            del app.state.redis


async def confirm_scan(client: AsyncClient, user_id: str):
    return await client.post(
        CONFIRM_URL,
        headers={"Authorization": f"Bearer {user_id}"},
        json=CONFIRM_BODY,
    )


@pytest.mark.asyncio
async def test_request_within_limit_passes():
    redis = FixedRedis(1)
    app.state.redis = redis

    async with AsyncClient(
        transport=ASGITransport(app=app),
        base_url="http://test",
    ) as client:
        response = await confirm_scan(client, "user-a")

    assert response.status_code == 201
    assert redis.keys
    assert "rl:user-a:ai_scan_confirm:" in redis.keys[0]


@pytest.mark.asyncio
async def test_request_exceeding_limit_returns_safe_429():
    redis = FixedRedis(21)
    app.state.redis = redis

    async with AsyncClient(
        transport=ASGITransport(app=app),
        base_url="http://test",
    ) as client:
        response = await confirm_scan(client, "user-a")

    assert response.status_code == 429
    detail = response.json()["detail"]
    assert detail["code"] == "rate_limit_exceeded"
    assert detail["message"] == "Quá nhiều yêu cầu. Vui lòng thử lại sau."
    assert detail["retry_after_seconds"] > 0
    assert detail["limit"] == 20
    assert detail["window_seconds"] == 60
    assert response.headers["Retry-After"] == str(detail["retry_after_seconds"])
    serialized_response = json.dumps(response.json())
    assert "user-a" not in serialized_response
    assert "rl:" not in serialized_response


@pytest.mark.asyncio
async def test_two_users_do_not_share_rate_limit_counter():
    redis = InMemoryRedis()
    app.state.redis = redis

    async with AsyncClient(
        transport=ASGITransport(app=app),
        base_url="http://test",
    ) as client:
        for _ in range(20):
            response = await confirm_scan(client, "user-a")
            assert response.status_code == 201
        response_a = await confirm_scan(client, "user-a")
        response_b = await confirm_scan(client, "user-b")

    assert response_a.status_code == 429
    assert response_b.status_code == 201
    assert any("rl:user-a:ai_scan_confirm:" in key for key in redis.keys)
    assert any("rl:user-b:ai_scan_confirm:" in key for key in redis.keys)


@pytest.mark.asyncio
async def test_redis_unavailable_fails_open(caplog):
    redis = UnavailableRedis()
    app.state.redis = redis

    with caplog.at_level(logging.WARNING, logger="app.core.rate_limit"):
        async with AsyncClient(
            transport=ASGITransport(app=app),
            base_url="http://test",
        ) as client:
            response = await confirm_scan(client, "user-a")

    assert response.status_code == 201
    assert "rate_limit_redis_unavailable" in caplog.text


@pytest.mark.asyncio
async def test_missing_auth_is_rejected_before_rate_limit():
    redis = InMemoryRedis()
    app.state.redis = redis

    async with AsyncClient(
        transport=ASGITransport(app=app),
        base_url="http://test",
    ) as client:
        response = await client.post(CONFIRM_URL, json=CONFIRM_BODY)

    assert response.status_code in {401, 403}
    assert redis.keys == []
