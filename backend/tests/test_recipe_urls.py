import base64
import json

import pytest
from fastapi import HTTPException

from app.api.v1 import recipes

VIDEO_ID = "-mKcsFwkrD4"


def youtube_html(
    *,
    status: str,
    title: str | None = None,
    reason: str = "Sign in to confirm you are not a bot",
) -> str:
    player_response = {
        "playabilityStatus": {
            "status": status,
            "reason": reason,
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
    async def fake_fetch_limited_response(_client, _url, **_kwargs):
        return (
            f"https://www.youtube.com/watch?v={VIDEO_ID}",
            youtube_html(status="LOGIN_REQUIRED", title="Public noodle recipe").encode(),
            "text/html",
            "utf-8",
        )

    async def fake_oembed(_client, _url):
        return None

    monkeypatch.setattr(recipes, "fetch_limited_response", fake_fetch_limited_response)
    monkeypatch.setattr(recipes, "fetch_youtube_oembed", fake_oembed)

    content = await recipes.fetch_url_content(f"https://youtu.be/{VIDEO_ID}")

    assert content.title == "Public noodle recipe"
    assert "Tiêu đề YouTube: Public noodle recipe" in (content.youtube_metadata or "")
    assert "Mô tả YouTube: A public cooking video" in (content.youtube_metadata or "")
    assert content.source_reliability == "high"


@pytest.mark.asyncio
async def test_youtube_playability_restriction_without_metadata_fails_closed(monkeypatch):
    async def fake_fetch_limited_response(_client, _url, **_kwargs):
        return (
            f"https://www.youtube.com/watch?v={VIDEO_ID}",
            youtube_html(status="UNPLAYABLE", reason="Video unavailable").encode(),
            "text/html",
            "utf-8",
        )

    async def fake_oembed(_client, _url):
        return None

    monkeypatch.setattr(recipes, "fetch_limited_response", fake_fetch_limited_response)
    monkeypatch.setattr(recipes, "fetch_youtube_oembed", fake_oembed)

    with pytest.raises(HTTPException) as raised:
        await recipes.fetch_url_content(f"https://youtu.be/{VIDEO_ID}")

    assert raised.value.status_code == 422
    assert raised.value.detail == recipes.YOUTUBE_UNAVAILABLE_ERROR


def test_youtube_page_metadata_rejects_generic_provider_page():
    parser = recipes.RecipeHTMLParser()
    parser.feed(
        '<html><head><meta property="og:title" content="YouTube"></head></html>'
    )

    assert recipes.extract_youtube_metadata_from_page(
        parser,
        f"https://www.youtube.com/watch?v={VIDEO_ID}",
    ) is None


def test_youtube_private_or_deleted_sentinel_is_not_meaningful_metadata():
    assert not recipes.has_meaningful_youtube_metadata(
        "Tiêu đề YouTube: Private video\nẢnh thumbnail: https://example.com/private.jpg"
    )
    assert not recipes.has_meaningful_youtube_metadata(
        "Mô tả YouTube: This video is unavailable"
    )


@pytest.mark.asyncio
async def test_youtube_bot_restriction_uses_thumbnail_vision_fallback(monkeypatch):
    async def fake_fetch_limited_response(_client, _url, **_kwargs):
        return (
            f"https://www.youtube.com/watch?v={VIDEO_ID}",
            youtube_html(status="LOGIN_REQUIRED").encode(),
            "text/html",
            "utf-8",
        )

    async def fake_oembed(_client, _url):
        return None

    monkeypatch.setattr(recipes, "fetch_limited_response", fake_fetch_limited_response)
    monkeypatch.setattr(recipes, "fetch_youtube_oembed", fake_oembed)

    content = await recipes.fetch_url_content(f"https://youtu.be/{VIDEO_ID}")

    assert content.youtube_thumbnail_fallback is True
    assert content.image_url == f"https://i.ytimg.com/vi/{VIDEO_ID}/hqdefault.jpg"
    assert content.source_reliability == "low"
    user_content = recipes.build_url_recipe_user_content("Generate recipe", content)
    assert isinstance(user_content, list)
    assert user_content[0]["image_url"]["url"] == content.image_url


def test_youtube_video_id_and_thumbnail_are_strictly_derived():
    assert recipes.get_youtube_video_id(f"https://youtu.be/{VIDEO_ID}") == VIDEO_ID
    assert recipes.get_youtube_video_id("https://youtu.be/not-valid") is None
    assert recipes.get_youtube_thumbnail_url(f"https://youtu.be/{VIDEO_ID}") == (
        f"https://i.ytimg.com/vi/{VIDEO_ID}/hqdefault.jpg"
    )


def test_youtube_age_gate_is_not_treated_as_an_egress_bot_restriction():
    assert recipes.is_youtube_egress_restriction(
        "Sign in to confirm you are not a bot"
    )
    assert not recipes.is_youtube_egress_restriction(
        "Sign in to confirm your age"
    )


@pytest.mark.asyncio
async def test_direct_image_url_is_sent_to_vision_as_validated_data_url(monkeypatch):
    image_bytes = b"\xff\xd8\xff" + b"recipe-image"

    async def fake_fetch_limited_response(_client, url, **_kwargs):
        return url, image_bytes, "image/jpeg", "utf-8"

    monkeypatch.setattr(recipes, "fetch_limited_response", fake_fetch_limited_response)

    content = await recipes.fetch_url_content("https://images.example/recipe")

    assert content.image_url == "https://images.example/recipe"
    assert content.vision_image_data_url == (
        "data:image/jpeg;base64,"
        + base64.b64encode(image_bytes).decode("ascii")
    )
    user_content = recipes.build_url_recipe_user_content("Generate recipe", content)
    assert isinstance(user_content, list)
    assert user_content[0]["image_url"]["url"] == content.vision_image_data_url


@pytest.mark.asyncio
async def test_direct_image_url_rejects_unrecognized_image_content(monkeypatch):
    async def fake_fetch_limited_response(_client, url, **_kwargs):
        return url, b"<html>not actually an image</html>", "image/jpeg", "utf-8"

    monkeypatch.setattr(recipes, "fetch_limited_response", fake_fetch_limited_response)

    with pytest.raises(HTTPException) as raised:
        await recipes.fetch_url_content("https://images.example/not-an-image")

    assert raised.value.status_code == 422
    assert raised.value.detail == recipes.URL_RECIPE_ERROR


@pytest.mark.asyncio
async def test_public_recipe_website_html_still_extracts_page_metadata(monkeypatch):
    html = (
        '<html><head><title>Simple Soup</title>'
        '<meta property="og:description" content="A public recipe page">'
        "</head><body><p>Boil vegetables and simmer until tender.</p></body></html>"
    )

    async def fake_fetch_limited_response(_client, url, **_kwargs):
        return url, html.encode(), "text/html", "utf-8"

    monkeypatch.setattr(recipes, "fetch_limited_response", fake_fetch_limited_response)

    content = await recipes.fetch_url_content("https://recipes.example/soup")

    assert content.title == "Simple Soup"
    assert content.description == "A public recipe page"
    assert "Boil vegetables" in content.text
