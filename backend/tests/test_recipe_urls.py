import json

import pytest
from fastapi import HTTPException

from app.api.v1 import recipes


def youtube_html(*, status: str, title: str | None = None) -> str:
    player_response = {
        "playabilityStatus": {
            "status": status,
            "reason": "Sign in to confirm you are not a bot",
        }
    }
    meta = ""
    if title:
        meta = (
            f'<meta property="og:title" content="{title}">'
            '<meta property="og:description" content="A public cooking video">'
            '<meta property="og:image" content="https://img.youtube.com/vi/test/hqdefault.jpg">'
        )
    return (
        f"<html><head>{meta}</head><body><script>"
        f"var ytInitialPlayerResponse = {json.dumps(player_response)};"
        "</script></body></html>"
    )


@pytest.mark.asyncio
async def test_youtube_playability_restriction_uses_public_page_metadata(monkeypatch):
    async def fake_fetch_limited_text(_client, _url, **_kwargs):
        return (
            "https://www.youtube.com/watch?v=test",
            youtube_html(status="LOGIN_REQUIRED", title="Public noodle recipe"),
        )

    async def fake_oembed(_client, _url):
        return None

    monkeypatch.setattr(recipes, "fetch_limited_text", fake_fetch_limited_text)
    monkeypatch.setattr(recipes, "fetch_youtube_oembed", fake_oembed)

    content = await recipes.fetch_url_content("https://youtu.be/test")

    assert content.title == "Public noodle recipe"
    assert "Tiêu đề YouTube: Public noodle recipe" in (content.youtube_metadata or "")
    assert "Mô tả YouTube: A public cooking video" in (content.youtube_metadata or "")
    assert content.source_reliability == "high"


@pytest.mark.asyncio
async def test_youtube_playability_restriction_without_metadata_fails_closed(monkeypatch):
    async def fake_fetch_limited_text(_client, _url, **_kwargs):
        return (
            "https://www.youtube.com/watch?v=test",
            youtube_html(status="UNPLAYABLE"),
        )

    async def fake_oembed(_client, _url):
        return None

    monkeypatch.setattr(recipes, "fetch_limited_text", fake_fetch_limited_text)
    monkeypatch.setattr(recipes, "fetch_youtube_oembed", fake_oembed)

    with pytest.raises(HTTPException) as raised:
        await recipes.fetch_url_content("https://youtu.be/test")

    assert raised.value.status_code == 422
    assert raised.value.detail == recipes.YOUTUBE_UNAVAILABLE_ERROR


def test_youtube_page_metadata_rejects_generic_provider_page():
    parser = recipes.RecipeHTMLParser()
    parser.feed(
        '<html><head><meta property="og:title" content="YouTube"></head></html>'
    )

    assert recipes.extract_youtube_metadata_from_page(
        parser,
        "https://www.youtube.com/watch?v=test",
    ) is None


def test_youtube_private_or_deleted_sentinel_is_not_meaningful_metadata():
    assert not recipes.has_meaningful_youtube_metadata(
        "Tiêu đề YouTube: Private video\nẢnh thumbnail: https://example.com/private.jpg"
    )
    assert not recipes.has_meaningful_youtube_metadata(
        "Mô tả YouTube: This video is unavailable"
    )
