from datetime import datetime, timedelta, timezone
from types import SimpleNamespace
from unittest.mock import AsyncMock, MagicMock

import pytest
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import ec
from httpx import AsyncClient, ASGITransport
from jose import jwt
from jose.utils import base64url_encode

from app.core import security
from app.core.security import verify_supabase_token
from app.main import app
from app.api.v1 import auth as auth_api
from app.services import auth_service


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


@pytest.mark.asyncio
async def test_remote_verification_maps_confirmed_identity_claims(monkeypatch):
    monkeypatch.setattr(security.settings, "SUPABASE_URL", "https://example.supabase.co")
    monkeypatch.setattr(security.settings, "SUPABASE_SERVICE_KEY", "service-key")

    class FakeResponse:
        status_code = 200

        @staticmethod
        def json():
            return {
                "id": "user-verified",
                "email": "verified@example.com",
                "phone": "+84912345678",
                "email_confirmed_at": "2026-08-25T00:00:00Z",
                "phone_confirmed_at": None,
                "user_metadata": {"name": "Verified User"},
            }

    class FakeClient:
        async def __aenter__(self):
            return self

        async def __aexit__(self, *_args):
            return None

        async def get(self, *_args, **_kwargs):
            return FakeResponse()

    monkeypatch.setattr(security.httpx, "AsyncClient", lambda **_kwargs: FakeClient())

    issued_at = int(datetime.now(timezone.utc).timestamp())
    token = jwt.encode(
        {
            "sub": "user-verified",
            "amr": [{"method": "otp"}],
            "iat": issued_at,
        },
        "test-secret",
        algorithm="HS256",
    )

    payload = await security.verify_supabase_token_remotely(token)

    assert payload["sub"] == "user-verified"
    assert payload["phone"] == "+84912345678"
    assert payload["email_verified"] is True
    assert payload["phone_verified"] is False
    assert payload["amr"] == [{"method": "otp"}]
    assert payload["iat"] == issued_at


@pytest.mark.asyncio
async def test_remote_verification_rejects_token_subject_mismatch(monkeypatch):
    monkeypatch.setattr(security.settings, "SUPABASE_URL", "https://example.supabase.co")
    monkeypatch.setattr(security.settings, "SUPABASE_SERVICE_KEY", "service-key")

    class FakeResponse:
        status_code = 200

        @staticmethod
        def json():
            return {"id": "user-verified", "email": "verified@example.com"}

    class FakeClient:
        async def __aenter__(self):
            return self

        async def __aexit__(self, *_args):
            return None

        async def get(self, *_args, **_kwargs):
            return FakeResponse()

    monkeypatch.setattr(security.httpx, "AsyncClient", lambda **_kwargs: FakeClient())
    mismatched_token = jwt.encode(
        {"sub": "different-user", "amr": [{"method": "otp"}], "iat": 1},
        "test-secret",
        algorithm="HS256",
    )

    with pytest.raises(ValueError, match="identity mismatch"):
        await security.verify_supabase_token_remotely(mismatched_token)


@pytest.mark.asyncio
async def test_verify_supabase_token_uses_es256_jwks(monkeypatch):
    supabase_url = "https://example.supabase.co"
    key_id = "test-es256-key"
    private_key = ec.generate_private_key(ec.SECP256R1())
    public_numbers = private_key.public_key().public_numbers()
    private_pem = private_key.private_bytes(
        encoding=serialization.Encoding.PEM,
        format=serialization.PrivateFormat.PKCS8,
        encryption_algorithm=serialization.NoEncryption(),
    )

    token = jwt.encode(
        {
            "sub": "user-es256",
            "email": "es256@example.com",
            "aud": "authenticated",
            "iss": f"{supabase_url}/auth/v1",
            "exp": datetime.now(timezone.utc) + timedelta(minutes=5),
        },
        private_pem,
        algorithm="ES256",
        headers={"kid": key_id},
    )

    async def fake_get_jwks(force_refresh: bool = False) -> dict:
        return {
            "keys": [
                {
                    "alg": "ES256",
                    "crv": "P-256",
                    "kid": key_id,
                    "kty": "EC",
                    "use": "sig",
                    "x": base64url_encode(public_numbers.x.to_bytes(32, "big")).decode(),
                    "y": base64url_encode(public_numbers.y.to_bytes(32, "big")).decode(),
                }
            ]
        }

    monkeypatch.setattr(security.settings, "SUPABASE_URL", supabase_url)
    monkeypatch.setattr(security, "get_supabase_jwks", fake_get_jwks)

    payload = await verify_supabase_token(token)

    assert payload["sub"] == "user-es256"
    assert payload["email"] == "es256@example.com"


@pytest.mark.asyncio
async def test_sync_rejects_payload_email_different_from_verified_jwt(monkeypatch):
    async def fake_verify_supabase_token(token: str) -> dict:
        assert token == "valid-user-a-token"
        return {"sub": "user-a", "email": "a@example.com"}

    service_called = False

    async def fake_get_or_create_user(*args, **kwargs):
        nonlocal service_called
        service_called = True
        return {
            "id": "user-a",
            "email": "b@example.com",
            "name": "Alice",
            "created_at": datetime.now(timezone.utc),
            "profile": None,
        }

    monkeypatch.setattr(auth_api, "verify_supabase_token", fake_verify_supabase_token)
    monkeypatch.setattr(auth_api, "get_or_create_user", fake_get_or_create_user)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        response = await client.post(
            "/api/v1/auth/sync",
            headers={"Authorization": "Bearer valid-user-a-token"},
            json={
                "supabase_uid": "user-a",
                "email": "b@example.com",
                "name": "Alice",
            },
        )

    assert response.status_code == 403
    assert response.json()["detail"] == "Identity mismatch"
    assert service_called is False


@pytest.mark.asyncio
async def test_sync_authentication_failure_does_not_expose_internal_detail(monkeypatch):
    async def fake_verify_supabase_token(token: str) -> dict:
        raise ValueError("Could not verify token through https://internal-auth.example")

    monkeypatch.setattr(auth_api, "verify_supabase_token", fake_verify_supabase_token)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        response = await client.post(
            "/api/v1/auth/sync",
            headers={"Authorization": "Bearer invalid-token"},
            json={
                "supabase_uid": "user-a",
                "email": "a@example.com",
                "name": "Alice",
            },
        )

    assert response.status_code == 401
    assert response.json()["detail"] == "authentication_failed"


@pytest.mark.asyncio
async def test_sync_rejects_body_user_id_different_from_verified_jwt(monkeypatch):
    async def fake_verify_supabase_token(token: str) -> dict:
        assert token == "valid-user-a-token"
        return {"sub": "user-a", "email": "a@example.com"}

    get_or_create_user = AsyncMock()
    monkeypatch.setattr(auth_api, "verify_supabase_token", fake_verify_supabase_token)
    monkeypatch.setattr(auth_api, "get_or_create_user", get_or_create_user)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        response = await client.post(
            "/api/v1/auth/sync",
            headers={"Authorization": "Bearer valid-user-a-token"},
            json={
                "supabase_uid": "user-b",
                "email": "a@example.com",
                "name": "Alice",
            },
        )

    assert response.status_code == 403
    assert response.json()["detail"] == "Identity mismatch"
    get_or_create_user.assert_not_awaited()


@pytest.mark.asyncio
async def test_sync_uses_verified_jwt_identity_and_flags(monkeypatch):
    register_device = AsyncMock()
    async def fake_verify_supabase_token(token: str) -> dict:
        assert token == "valid-user-a-token"
        return {
            "sub": "user-a",
            "email": "a@example.com",
            "phone": "+84912345678",
            "user_metadata": {
                "email_verified": True,
                "phone_verified": False,
            },
        }

    synced: dict = {}

    async def fake_get_or_create_user(db, user_id: str, email: str, name: str, **kwargs):
        synced.update(user_id=user_id, email=email, name=name, **kwargs)
        return {
            "id": user_id,
            "email": email,
            "name": name,
            "phone_verified": kwargs["phone_verified"],
            "email_verified": kwargs["email_verified"],
            "created_at": datetime.now(timezone.utc),
            "profile": None,
        }

    monkeypatch.setattr(auth_api, "verify_supabase_token", fake_verify_supabase_token)
    monkeypatch.setattr(auth_api, "get_or_create_user", fake_get_or_create_user)
    monkeypatch.setattr(auth_api, "register_or_transfer_device", register_device)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        response = await client.post(
            "/api/v1/auth/sync",
            headers={"Authorization": "Bearer valid-user-a-token", "X-Device-ID": "device-a"},
            json={
                "supabase_uid": "user-a",
                "email": "a@example.com",
                "name": "Alice",
                "phone": "+84912345678",
                "phone_verified": True,
                "email_verified": False,
            },
        )

    assert response.status_code == 200
    assert synced["user_id"] == "user-a"
    assert synced["email"] == "a@example.com"
    assert synced["phone_verified"] is False
    assert synced["email_verified"] is True
    register_device.assert_awaited_once()


@pytest.mark.asyncio
async def test_get_or_create_user_rejects_email_collision_without_merging(monkeypatch):
    stale_user = SimpleNamespace(id="user-b", email="b@example.com")
    merge_stale_email_user = AsyncMock()

    monkeypatch.setattr(auth_service, "_get_user_by_id", AsyncMock(return_value=None))
    monkeypatch.setattr(auth_service, "_get_user_by_email", AsyncMock(return_value=stale_user))
    monkeypatch.setattr(auth_service, "_merge_stale_email_user", merge_stale_email_user)

    with pytest.raises(ValueError, match="Identity mismatch"):
        await auth_service.get_or_create_user(
            AsyncMock(),
            "user-a",
            "b@example.com",
            "Alice",
        )

    merge_stale_email_user.assert_not_awaited()


@pytest.mark.asyncio
async def test_sync_uses_verified_identity_across_legitimate_account_switch(monkeypatch):
    identities = {
        "user-a-token": {"sub": "user-a", "email": "a@example.com"},
        "user-b-token": {"sub": "user-b", "email": "b@example.com"},
    }
    synced_identities: list[tuple[str, str]] = []

    async def fake_verify_supabase_token(token: str) -> dict:
        return identities[token]

    async def fake_get_or_create_user(db, user_id: str, email: str, name: str, **kwargs):
        synced_identities.append((user_id, email))
        return {
            "id": user_id,
            "email": email,
            "name": name,
            "created_at": datetime.now(timezone.utc),
            "profile": None,
        }

    monkeypatch.setattr(auth_api, "verify_supabase_token", fake_verify_supabase_token)
    monkeypatch.setattr(auth_api, "get_or_create_user", fake_get_or_create_user)
    monkeypatch.setattr(auth_api, "register_or_transfer_device", AsyncMock())

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        response_a = await client.post(
            "/api/v1/auth/sync",
            headers={"Authorization": "Bearer user-a-token", "X-Device-ID": "device-a"},
            json={"supabase_uid": "user-a", "email": "a@example.com", "name": "Alice"},
        )
        response_b = await client.post(
            "/api/v1/auth/sync",
            headers={"Authorization": "Bearer user-b-token", "X-Device-ID": "device-b"},
            json={"supabase_uid": "user-b", "email": "b@example.com", "name": "Bob"},
        )

    assert response_a.status_code == 200
    assert response_a.json()["id"] == "user-a"
    assert response_b.status_code == 200
    assert response_b.json()["id"] == "user-b"
    assert synced_identities == [
        ("user-a", "a@example.com"),
        ("user-b", "b@example.com"),
    ]


@pytest.mark.asyncio
async def test_new_user_defaults_use_only_verified_identity(monkeypatch):
    db = SimpleNamespace(add=MagicMock(), flush=AsyncMock())

    monkeypatch.setattr(auth_service, "_get_user_by_id", AsyncMock(return_value=None))
    monkeypatch.setattr(auth_service, "_get_user_by_email", AsyncMock(return_value=None))

    user = await auth_service.get_or_create_user(
        db,
        "user-a",
        "a@example.com",
        "Alice",
    )

    assert user.id == "user-a"
    assert user.email == "a@example.com"
    assert user.profile is not None
    assert user.profile.user_id == "user-a"
    assert user.subscription is not None
    assert user.subscription.user_id == "user-a"


@pytest.mark.asyncio
async def test_user_phone_defaults_to_unverified_on_sync(monkeypatch):
    db = SimpleNamespace(add=MagicMock(), flush=AsyncMock())

    monkeypatch.setattr(auth_service, "_get_user_by_id", AsyncMock(return_value=None))
    monkeypatch.setattr(auth_service, "_get_user_by_email", AsyncMock(return_value=None))
    monkeypatch.setattr(auth_service, "_phone_available_for_user", AsyncMock(return_value=True))

    user = await auth_service.get_or_create_user(
        db,
        "user-phone-test",
        "phone@example.com",
        "Phone Tester",
        phone="+84912345678",
        phone_verified=False,
    )

    assert user.id == "user-phone-test"
    assert user.phone == "+84912345678"
    assert user.phone_verified is False


def test_user_profile_prompt_validation():
    from app.schemas.user import UserProfileUpdate

    # Valid bounds
    valid = UserProfileUpdate(password_prompt_count=3, password_prompt_last_at=datetime.now(timezone.utc))
    assert valid.password_prompt_count == 3

    # Reject count > 10
    with pytest.raises(ValueError):
        UserProfileUpdate(password_prompt_count=15)

    # Reject future timestamp
    with pytest.raises(ValueError, match="cannot be in the future"):
        UserProfileUpdate(password_prompt_last_at=datetime.now(timezone.utc) + timedelta(hours=2))

    # ad_free_scans_used validation
    profile_update = UserProfileUpdate(ad_free_scans_used=3)
    assert profile_update.ad_free_scans_used == 3
    with pytest.raises(ValueError):
        UserProfileUpdate(ad_free_scans_used=-1)

