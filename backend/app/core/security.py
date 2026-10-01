import asyncio
import time
from urllib.parse import quote

import httpx
from jose import JWTError, jwt

from app.core.config import settings

SUPABASE_AUTH_AUDIENCE = "authenticated"
SUPABASE_ASYMMETRIC_ALGORITHMS = {"ES256", "RS256"}
SUPABASE_JWKS_CACHE_TTL_SECONDS = 3600
AUTHENTICATION_ERROR_DETAIL = "authentication_failed"

_jwks_cache: dict | None = None
_jwks_cache_expires_at = 0.0
_jwks_lock = asyncio.Lock()


async def verify_supabase_token(token: str) -> dict:
    try:
        algorithm = jwt.get_unverified_header(token).get("alg")
    except JWTError:
        return await verify_supabase_token_remotely(token)

    if algorithm == "HS256" and settings.SUPABASE_JWT_SECRET:
        try:
            return verify_supabase_token_locally(token)
        except ValueError:
            if not settings.SUPABASE_URL or not settings.SUPABASE_SERVICE_KEY:
                raise

    if algorithm in SUPABASE_ASYMMETRIC_ALGORITHMS:
        try:
            return await verify_supabase_token_with_jwks(token)
        except ValueError:
            if not settings.SUPABASE_URL or not settings.SUPABASE_SERVICE_KEY:
                raise

    return await verify_supabase_token_remotely(token)


def verify_supabase_token_locally(token: str) -> dict:
    try:
        payload = jwt.decode(
            token,
            settings.SUPABASE_JWT_SECRET,
            algorithms=["HS256"],
            audience=SUPABASE_AUTH_AUDIENCE,
        )
    except JWTError as exc:
        raise ValueError("Invalid Supabase token") from exc

    expected_issuer = get_expected_supabase_issuer()
    issuer = payload.get("iss")
    if expected_issuer and issuer and issuer != expected_issuer:
        raise ValueError("Invalid Supabase token issuer")

    if not payload.get("sub"):
        raise ValueError("Token missing subject")

    return payload


async def verify_supabase_token_with_jwks(token: str) -> dict:
    try:
        header = jwt.get_unverified_header(token)
    except JWTError as exc:
        raise ValueError("Invalid Supabase token") from exc

    algorithm = header.get("alg")
    key_id = header.get("kid")
    if algorithm not in SUPABASE_ASYMMETRIC_ALGORITHMS or not key_id:
        raise ValueError("Invalid Supabase token")

    jwks = await get_supabase_jwks()
    signing_key = find_jwks_signing_key(jwks, key_id, algorithm)
    if not signing_key:
        jwks = await get_supabase_jwks(force_refresh=True)
        signing_key = find_jwks_signing_key(jwks, key_id, algorithm)
    if not signing_key:
        raise ValueError("Invalid Supabase token signing key")

    try:
        payload = jwt.decode(
            token,
            signing_key,
            algorithms=[algorithm],
            audience=SUPABASE_AUTH_AUDIENCE,
        )
    except JWTError as exc:
        raise ValueError("Invalid Supabase token") from exc

    validate_supabase_payload(payload)
    return payload


async def get_supabase_jwks(force_refresh: bool = False) -> dict:
    global _jwks_cache, _jwks_cache_expires_at

    now = time.monotonic()
    if not force_refresh and _jwks_cache and now < _jwks_cache_expires_at:
        return _jwks_cache

    async with _jwks_lock:
        now = time.monotonic()
        if not force_refresh and _jwks_cache and now < _jwks_cache_expires_at:
            return _jwks_cache

        if not settings.SUPABASE_URL:
            raise ValueError("SUPABASE_URL is not configured")

        jwks_url = settings.SUPABASE_URL.rstrip("/") + "/auth/v1/.well-known/jwks.json"
        try:
            async with httpx.AsyncClient(timeout=10) as client:
                response = await client.get(jwks_url)
                response.raise_for_status()
                jwks = response.json()
        except (httpx.RequestError, httpx.HTTPStatusError, ValueError) as exc:
            raise ValueError("Could not load Supabase signing keys") from exc

        if not isinstance(jwks, dict) or not isinstance(jwks.get("keys"), list):
            raise ValueError("Invalid Supabase signing keys")

        _jwks_cache = jwks
        _jwks_cache_expires_at = time.monotonic() + SUPABASE_JWKS_CACHE_TTL_SECONDS
        return jwks


def find_jwks_signing_key(jwks: dict, key_id: str, algorithm: str) -> dict | None:
    for key in jwks.get("keys", []):
        if (
            isinstance(key, dict)
            and key.get("kid") == key_id
            and key.get("alg") == algorithm
            and key.get("use") in (None, "sig")
        ):
            return key
    return None


async def verify_supabase_token_remotely(token: str) -> dict:
    if not settings.SUPABASE_URL:
        raise ValueError("SUPABASE_URL is not configured")
    if not settings.SUPABASE_SERVICE_KEY:
        raise ValueError("SUPABASE_SERVICE_KEY is not configured")

    auth_url = settings.SUPABASE_URL.rstrip("/") + "/auth/v1/user"
    headers = {
        "apikey": settings.SUPABASE_SERVICE_KEY,
        "Authorization": f"Bearer {token}",
    }

    try:
        async with httpx.AsyncClient(timeout=10) as client:
            response = await client.get(auth_url, headers=headers)
    except httpx.RequestError as exc:
        raise ValueError("Authentication verification unavailable") from exc

    if response.status_code != httpx.codes.OK:
        raise ValueError("Invalid Supabase token")

    user = response.json()
    user_id = user.get("id")
    if not user_id:
        raise ValueError("Token missing subject")

    try:
        token_claims = jwt.get_unverified_claims(token)
    except JWTError as exc:
        raise ValueError("Invalid Supabase token") from exc
    if token_claims.get("sub") != user_id:
        raise ValueError("Supabase token identity mismatch")

    session_claims: dict = {}
    authentication_methods = token_claims.get("amr")
    issued_at = token_claims.get("iat")
    if isinstance(authentication_methods, list):
        session_claims["amr"] = authentication_methods
    if isinstance(issued_at, (int, float)) and not isinstance(issued_at, bool):
        session_claims["iat"] = issued_at

    return {
        "sub": user_id,
        "email": user.get("email"),
        "phone": user.get("phone"),
        "email_verified": bool(user.get("email_confirmed_at")),
        "phone_verified": bool(user.get("phone_confirmed_at")),
        "user_metadata": user.get("user_metadata") or {},
        **session_claims,
    }


async def delete_supabase_user(user_id: str) -> None:
    if not settings.SUPABASE_URL or not settings.SUPABASE_SERVICE_KEY:
        raise ValueError("Supabase admin API is not configured")

    auth_url = settings.SUPABASE_URL.rstrip("/") + f"/auth/v1/admin/users/{quote(user_id, safe='')}"
    headers = {
        "apikey": settings.SUPABASE_SERVICE_KEY,
        "Authorization": f"Bearer {settings.SUPABASE_SERVICE_KEY}",
    }
    try:
        async with httpx.AsyncClient(timeout=10) as client:
            response = await client.delete(auth_url, headers=headers)
    except httpx.RequestError as exc:
        raise ValueError("Supabase account deletion unavailable") from exc

    if response.status_code not in {httpx.codes.OK, httpx.codes.NO_CONTENT, httpx.codes.NOT_FOUND}:
        raise ValueError("Supabase account deletion failed")


def validate_supabase_payload(payload: dict) -> None:
    expected_issuer = get_expected_supabase_issuer()
    issuer = payload.get("iss")
    if expected_issuer and issuer != expected_issuer:
        raise ValueError("Invalid Supabase token issuer")

    if not payload.get("sub"):
        raise ValueError("Token missing subject")


def get_expected_supabase_issuer() -> str | None:
    if not settings.SUPABASE_URL:
        return None
    return settings.SUPABASE_URL.rstrip("/") + "/auth/v1"


def extract_user_id(payload: dict) -> str:
    user_id = payload.get("sub")
    if not user_id:
        raise ValueError("Token missing subject")
    return user_id
