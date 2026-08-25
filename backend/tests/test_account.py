from types import SimpleNamespace
from unittest.mock import AsyncMock

import pytest
from fastapi import HTTPException
from httpx import ASGITransport, AsyncClient
from starlette.requests import Request

from app.api.v1 import account as account_api
from app.api.v1 import auth as auth_api
from app.core.database import get_db
from app.core import security
from app.main import app
from app.services import account_service
from app.services.coach_state_service import CoachStateStore


def test_account_delete_and_auth_sync_require_live_supabase_session():
    assert account_api.verify_supabase_token is security.verify_supabase_token_remotely
    assert auth_api.verify_supabase_token is security.verify_supabase_token_remotely


async def fake_db_dependency():
    yield AsyncMock()


@pytest.mark.asyncio
async def test_delete_request_accepts_only_email_and_uses_generic_response(monkeypatch):
    captured: list[str] = []

    async def capture_request(_db, email: str) -> None:
        captured.append(email)

    monkeypatch.setattr(account_api, "create_deletion_request", capture_request)
    app.dependency_overrides[get_db] = fake_db_dependency
    app.dependency_overrides[account_api.limit_delete_request] = lambda: None
    try:
        async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
            existing = await client.post(
                "/api/v1/account/delete-request",
                json={"email": "existing@example.com"},
            )
            unknown = await client.post(
                "/api/v1/account/delete-request",
                json={"email": "unknown@example.com"},
            )
            extra_field = await client.post(
                "/api/v1/account/delete-request",
                json={"email": "extra@example.com", "userId": "attacker-selected-user"},
            )
    finally:
        app.dependency_overrides.clear()

    assert existing.status_code == 202
    assert unknown.status_code == 202
    assert existing.json() == unknown.json()
    assert "existing@example.com" not in existing.text
    assert extra_field.status_code == 422
    assert captured == ["existing@example.com", "unknown@example.com"]


class FakePipeline:
    def __init__(self, redis):
        self.redis = redis
        self.key = ""

    async def __aenter__(self):
        return self

    async def __aexit__(self, *_args):
        return False

    def incr(self, key: str):
        self.key = key

    def expire(self, _key: str, _ttl: int):
        return None

    async def execute(self):
        self.redis.keys.append(self.key)
        self.redis.counts[self.key] = self.redis.counts.get(self.key, 0) + 1
        return [self.redis.counts[self.key], True]


class FakeRateLimitRedis:
    def __init__(self):
        self.counts: dict[str, int] = {}
        self.keys: list[str] = []

    def pipeline(self, transaction: bool = True):
        assert transaction is True
        return FakePipeline(self)


def request_with_redis(redis) -> Request:
    application = SimpleNamespace(state=SimpleNamespace(redis=redis))
    return Request(
        {
            "type": "http",
            "http_version": "1.1",
            "method": "POST",
            "scheme": "https",
            "path": "/api/v1/account/delete-request",
            "raw_path": b"/api/v1/account/delete-request",
            "query_string": b"",
            "headers": [],
            "client": ("203.0.113.10", 443),
            "server": ("test", 443),
            "app": application,
        }
    )


@pytest.mark.asyncio
async def test_delete_request_rate_limit_is_five_per_hour_and_hashes_ip():
    redis = FakeRateLimitRedis()
    request = request_with_redis(redis)

    for _ in range(5):
        await account_api.limit_delete_request(request)

    with pytest.raises(HTTPException) as limited:
        await account_api.limit_delete_request(request)

    assert limited.value.status_code == 429
    assert limited.value.detail["limit"] == 5
    assert limited.value.detail["window_seconds"] == 3600
    assert all("203.0.113.10" not in key for key in redis.keys)


@pytest.mark.asyncio
async def test_delete_account_uses_only_verified_jwt_identity(monkeypatch):
    deleted_user_ids: list[str] = []

    async def verify_token(token: str) -> dict:
        assert token == "valid-token"
        return {"sub": "jwt-user-id", "email": "user@example.com"}

    async def capture_delete(_db, _coach_state, *, user_id: str) -> None:
        deleted_user_ids.append(user_id)

    monkeypatch.setattr(account_api, "verify_supabase_token", verify_token)
    monkeypatch.setattr(account_api, "delete_authenticated_account", capture_delete)
    app.dependency_overrides[get_db] = fake_db_dependency
    try:
        async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
            response = await client.request(
                "DELETE",
                "/api/v1/account",
                headers={"Authorization": "Bearer valid-token"},
                json={"userId": "attacker-selected-user"},
            )
    finally:
        app.dependency_overrides.clear()

    assert response.status_code == 200
    assert deleted_user_ids == ["jwt-user-id"]
    assert "jwt-user-id" not in response.text


@pytest.mark.asyncio
async def test_delete_account_provider_failure_is_generic(monkeypatch):
    async def verify_token(_token: str) -> dict:
        return {"sub": "jwt-user-id"}

    async def fail_delete(*_args, **_kwargs) -> None:
        raise ValueError("https://private.supabase.co/internal-detail")

    monkeypatch.setattr(account_api, "verify_supabase_token", verify_token)
    monkeypatch.setattr(account_api, "delete_authenticated_account", fail_delete)
    app.dependency_overrides[get_db] = fake_db_dependency
    try:
        async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
            response = await client.delete(
                "/api/v1/account",
                headers={"Authorization": "Bearer valid-token"},
            )
    finally:
        app.dependency_overrides.clear()

    assert response.status_code == 502
    assert response.json() == {"detail": "account_deletion_failed"}
    assert "supabase.co" not in response.text
    assert "jwt-user-id" not in response.text


class ScalarResult:
    def __init__(self, value):
        self.value = value

    def scalar_one_or_none(self):
        return self.value


@pytest.mark.asyncio
async def test_service_rolls_back_when_supabase_deletion_fails(monkeypatch):
    db = AsyncMock()
    db.execute.side_effect = [ScalarResult("User@Example.com"), None, None, None]
    coach_state = SimpleNamespace(purge_user=AsyncMock())
    provider_delete = AsyncMock(side_effect=ValueError("provider unavailable"))
    monkeypatch.setattr(account_service, "delete_supabase_user", provider_delete)

    with pytest.raises(ValueError, match="provider unavailable"):
        await account_service.delete_authenticated_account(
            db,
            coach_state,
            user_id="jwt-user-id",
        )

    coach_state.purge_user.assert_awaited_once_with("jwt-user-id")
    provider_delete.assert_awaited_once_with("jwt-user-id")
    db.rollback.assert_awaited_once()
    db.commit.assert_not_awaited()


@pytest.mark.asyncio
async def test_service_commits_after_supabase_deletion_succeeds(monkeypatch):
    db = AsyncMock()
    db.execute.side_effect = [ScalarResult("user@example.com"), None, None, None]
    coach_state = SimpleNamespace(purge_user=AsyncMock())
    provider_delete = AsyncMock()
    monkeypatch.setattr(account_service, "delete_supabase_user", provider_delete)

    await account_service.delete_authenticated_account(
        db,
        coach_state,
        user_id="jwt-user-id",
    )

    provider_delete.assert_awaited_once_with("jwt-user-id")
    db.commit.assert_awaited_once()
    db.rollback.assert_not_awaited()


@pytest.mark.asyncio
async def test_supabase_delete_encodes_identity_and_accepts_idempotent_not_found(monkeypatch):
    captured: dict = {}

    class FakeResponse:
        status_code = 404

    class FakeClient:
        def __init__(self, *, timeout: int):
            assert timeout == 10

        async def __aenter__(self):
            return self

        async def __aexit__(self, *_args):
            return False

        async def delete(self, url: str, *, headers: dict):
            captured.update(url=url, headers=headers)
            return FakeResponse()

    monkeypatch.setattr(security.settings, "SUPABASE_URL", "https://project.supabase.co")
    monkeypatch.setattr(security.settings, "SUPABASE_SERVICE_KEY", "service-key")
    monkeypatch.setattr(security.httpx, "AsyncClient", FakeClient)

    await security.delete_supabase_user("user/with/slash")

    assert captured["url"].endswith("/auth/v1/admin/users/user%2Fwith%2Fslash")
    assert captured["headers"]["apikey"] == "service-key"
    assert captured["headers"]["Authorization"] == "Bearer service-key"


class FakeCleanupRedis:
    def __init__(self):
        self.patterns: list[str] = []
        self.unlinked: tuple[str, ...] = ()

    async def scan_iter(self, *, match: str, count: int):
        assert count == 100
        self.patterns.append(match)
        if "conversation" in match:
            yield match

    async def unlink(self, *keys: str):
        self.unlinked = keys


@pytest.mark.asyncio
async def test_coach_state_purge_uses_hashed_identity_patterns():
    redis = FakeCleanupRedis()
    store = CoachStateStore(
        redis,
        conversation_ttl_seconds=3600,
        idempotency_ttl_seconds=86400,
        wait_timeout_ms=1000,
    )

    await store.purge_user("user-private-id")

    assert any(pattern.startswith("coach:v2:conversation:") for pattern in redis.patterns)
    assert any(pattern.startswith("coach:v2:idempotency:") for pattern in redis.patterns)
    assert any(pattern.startswith("rl:") for pattern in redis.patterns)
    assert all("user-private-id" not in pattern for pattern in redis.patterns[:-1])
    assert redis.unlinked
