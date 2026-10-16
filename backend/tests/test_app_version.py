import pytest
from httpx import ASGITransport, AsyncClient

from app.main import app


@pytest.mark.asyncio
async def test_app_version_check_endpoint():
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        response = await client.get("/api/v1/app/version-check")

    assert response.status_code == 200
    data = response.json()
    assert "min_version" in data
    assert "latest_version" in data
    assert "update_url_android" in data
    assert "enabled" in data
    assert data["update_url_android"] == "market://details?id=com.ainutrition.app"
    assert data["enabled"] is True
