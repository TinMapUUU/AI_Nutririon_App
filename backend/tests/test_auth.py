from datetime import datetime, timedelta, timezone

import pytest
from httpx import AsyncClient, ASGITransport
from jose import jwt

from app.core import security
from app.core.security import verify_supabase_token
from app.main import app


@pytest.mark.asyncio
async def test_health():
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        response = await client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"


@pytest.mark.asyncio
async def test_me_unauthenticated():
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        response = await client.get("/api/v1/auth/me")
    assert response.status_code == 403


@pytest.mark.asyncio
async def test_verify_supabase_token_uses_local_jwt_secret(monkeypatch):
    secret = "test-secret"
    supabase_url = "https://example.supabase.co"
    monkeypatch.setattr(security.settings, "SUPABASE_JWT_SECRET", secret)
    monkeypatch.setattr(security.settings, "SUPABASE_URL", supabase_url)

    token = jwt.encode(
        {
            "sub": "user-123",
            "email": "user@example.com",
            "aud": "authenticated",
            "iss": f"{supabase_url}/auth/v1",
            "exp": datetime.now(timezone.utc) + timedelta(minutes=5),
        },
        secret,
        algorithm="HS256",
    )

    payload = await verify_supabase_token(token)

    assert payload["sub"] == "user-123"
    assert payload["email"] == "user@example.com"


@pytest.mark.asyncio
async def test_verify_supabase_token_rejects_invalid_local_token(monkeypatch):
    monkeypatch.setattr(security.settings, "SUPABASE_JWT_SECRET", "test-secret")
    monkeypatch.setattr(security.settings, "SUPABASE_URL", "https://example.supabase.co")
    monkeypatch.setattr(security.settings, "SUPABASE_SERVICE_KEY", "")

    token = jwt.encode(
        {
            "sub": "user-123",
            "aud": "authenticated",
            "iss": "https://example.supabase.co/auth/v1",
            "exp": datetime.now(timezone.utc) + timedelta(minutes=5),
        },
        "wrong-secret",
        algorithm="HS256",
    )

    with pytest.raises(ValueError, match="Invalid Supabase token"):
        await verify_supabase_token(token)


@pytest.mark.asyncio
async def test_verify_supabase_token_falls_back_to_remote_when_local_rejects(monkeypatch):
    monkeypatch.setattr(security.settings, "SUPABASE_JWT_SECRET", "test-secret")
    monkeypatch.setattr(security.settings, "SUPABASE_URL", "https://example.supabase.co")
    monkeypatch.setattr(security.settings, "SUPABASE_SERVICE_KEY", "service-key")

    async def fake_remote_verify(token: str) -> dict:
        assert token == "externally-signed-token"
        return {"sub": "user-remote", "email": "remote@example.com"}

    monkeypatch.setattr(security, "verify_supabase_token_remotely", fake_remote_verify)

    payload = await verify_supabase_token("externally-signed-token")

    assert payload["sub"] == "user-remote"
