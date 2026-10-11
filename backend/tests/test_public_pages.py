from pathlib import Path

import pytest
from httpx import ASGITransport, AsyncClient

from app.main import app


BACKEND_ROOT = Path(__file__).resolve().parents[1]
REPOSITORY_ROOT = BACKEND_ROOT.parent
DOCS_PAGE = REPOSITORY_ROOT / "docs" / "delete-account.html"
PACKAGED_PAGE = BACKEND_ROOT / "app" / "static" / "delete-account.html"
DOCS_AUTH_BRIDGE = REPOSITORY_ROOT / "docs" / "auth-bridge.html"
PACKAGED_AUTH_BRIDGE = BACKEND_ROOT / "app" / "static" / "auth-bridge.html"


def test_packaged_delete_account_page_matches_existing_docs_page():
    if not DOCS_PAGE.exists():
        pytest.skip("Repository docs are outside the backend-only container context")
    assert PACKAGED_PAGE.read_bytes() == DOCS_PAGE.read_bytes()


def test_packaged_auth_bridge_page_matches_existing_docs_page():
    if not DOCS_AUTH_BRIDGE.exists():
        pytest.skip("Repository docs are outside the backend-only container context")
    assert PACKAGED_AUTH_BRIDGE.read_bytes() == DOCS_AUTH_BRIDGE.read_bytes()


@pytest.mark.asyncio
@pytest.mark.parametrize("path", ["/delete-account", "/delete-account.html"])
async def test_delete_account_page_supports_get_and_head(path: str):
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        get_response = await client.get(path)
        head_response = await client.head(path)

    assert get_response.status_code == 200
    assert get_response.headers["content-type"].startswith("text/html")
    assert "Mupy — Your AI Nutrition Coach" in get_response.text
    assert "/account/delete-request" in get_response.text
    assert head_response.status_code == 200
    assert head_response.headers["content-type"].startswith("text/html")
    assert head_response.content == b""


@pytest.mark.asyncio
@pytest.mark.parametrize("path", ["/", "/verify-email", "/verify-email.html", "/auth/callback", "/reset-password"])
async def test_auth_bridge_page_supports_get_and_head(path: str):
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        get_response = await client.get(path)
        head_response = await client.head(path)

    assert get_response.status_code == 200
    assert get_response.headers["content-type"].startswith("text/html")
    assert "Mupy" in get_response.text
    assert "ainutrition://" in get_response.text
    assert head_response.status_code == 200
    assert head_response.headers["content-type"].startswith("text/html")
    assert head_response.content == b""
