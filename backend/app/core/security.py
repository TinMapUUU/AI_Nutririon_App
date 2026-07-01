import httpx

from app.core.config import settings


async def verify_supabase_token(token: str) -> dict:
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


def extract_user_id(payload: dict) -> str:
    user_id = payload.get("sub")
    if not user_id:
        raise ValueError("Token missing subject")
    return user_id
