import httpx
from jose import JWTError, jwt

from app.core.config import settings

SUPABASE_AUTH_AUDIENCE = "authenticated"


async def verify_supabase_token(token: str) -> dict:
    if settings.SUPABASE_JWT_SECRET:
        try:
            return verify_supabase_token_locally(token)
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
    except httpx.RequestError as e:
        raise ValueError(f"Could not verify Supabase token: {e}") from e

    if response.status_code != httpx.codes.OK:
        raise ValueError("Invalid Supabase token")

    user = response.json()
    user_id = user.get("id")
    if not user_id:
        raise ValueError("Token missing subject")

    return {
        "sub": user_id,
        "email": user.get("email"),
        "user_metadata": user.get("user_metadata") or {},
    }


def get_expected_supabase_issuer() -> str | None:
    if not settings.SUPABASE_URL:
        return None
    return settings.SUPABASE_URL.rstrip("/") + "/auth/v1"


def extract_user_id(payload: dict) -> str:
    user_id = payload.get("sub")
    if not user_id:
        raise ValueError("Token missing subject")
    return user_id
