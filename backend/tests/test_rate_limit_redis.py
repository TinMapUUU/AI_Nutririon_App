import asyncio
import json
import os
import secrets
import time as time_module
from contextlib import asynccontextmanager
from types import SimpleNamespace

import pytest
from fastapi import Depends, FastAPI, HTTPException
from httpx import ASGITransport, AsyncClient
from jose import jwt
from redis.asyncio import Redis

from app.api.v1 import ai_scan, recipes
from app.core import rate_limit as rate_limit_module
from app.core.dependencies import get_current_user
from app.core.rate_limit import get_rate_limiter
from app.core.security import SUPABASE_AUTH_AUDIENCE
from app.core.database import get_db
from app.main import app as main_app


class RedisTestContext:
    def __init__(self, client: Redis):
        self.client = client
        self.token = secrets.token_hex(8)
        self.user_id = f"redis-test-{self.token}"
        self.prefix = f"rl:{self.user_id}:"
        self.keys: set[str] = set()

    def key(self, endpoint_key: str, window: int) -> str:
        value = f"{self.prefix}{endpoint_key}:{window}"
        self.keys.add(value)
        return value

    async def collect_keys(self) -> list[str]:
        keys = [key async for key in self.client.scan_iter(match=f"{self.prefix}*")]
        self.keys.update(keys)
        return keys


@pytest.fixture
async def redis_context():
    redis_url = os.environ.get("TEST_REDIS_URL")
    if not redis_url:
        pytest.fail("TEST_REDIS_URL is required for real-Redis integration tests")

    client = Redis.from_url(redis_url, decode_responses=True)
    try:
        await client.ping()
    except Exception as exc:
        await client.aclose()
        pytest.fail(f"real Redis is unavailable at TEST_REDIS_URL: {exc}")

    context = RedisTestContext(client)
    try:
        yield context
    finally:
        if context.keys:
            await client.unlink(*context.keys)
        await client.aclose()


@asynccontextmanager
async def restricted_client(
    context: RedisTestContext,
    *,
    allow_incr: bool = True,
    allow_expire: bool = False,
):
    token = secrets.token_hex(8)
    username = f"rltest_{token}"
    password = secrets.token_urlsafe(24)
    admin = context.client
    commands = ["+ping", "+select", "+multi", "+exec"]
    if allow_incr:
        # redis-py implements Redis.incr() with INCRBY.
        commands.append("+incrby")
    if allow_expire:
        commands.append("+expire")

    await admin.execute_command(
        "ACL",
        "SETUSER",
        username,
        "reset",
        "on",
        f">{password}",
        f"~{context.prefix}*",
        *commands,
    )
    client = Redis.from_url(
        os.environ["TEST_REDIS_URL"],
        username=username,
        password=password,
        decode_responses=True,
    )
    try:
        await client.ping()
        yield client, username
    finally:
        await client.aclose()
        await admin.execute_command("ACL", "DELUSER", username)


def request_for(application: FastAPI):
    from starlette.requests import Request

    return Request(
        {
            "type": "http",
            "http_version": "1.1",
            "method": "GET",
            "scheme": "http",
            "path": "/probe",
            "raw_path": b"/probe",
            "query_string": b"",
            "headers": [],
            "client": ("127.0.0.1", 4567),
            "server": ("test", 80),
            "app": application,
        }
    )


def request_key(context: RedisTestContext, endpoint_key: str, window_seconds: int = 60) -> str:
    window = int(rate_limit_module.time()) // window_seconds
    return context.key(endpoint_key, window)


@pytest.mark.asyncio
async def test_acl_failure_state_is_safe(redis_context):
    context = redis_context
    endpoint_key = "acl_failure"
    key = request_key(context, endpoint_key)
    application = FastAPI()

    async with restricted_client(context, allow_incr=True, allow_expire=False) as (
        restricted,
        _username,
    ):
        application.state.redis = restricted
        limiter = get_rate_limiter(endpoint_key, 10, 60)
        await limiter(request_for(application), current_user=SimpleNamespace(id=context.user_id))

        exists = int(await context.client.exists(key))
        value = await context.client.get(key)
        ttl = await context.client.ttl(key)
        assert (exists == 0) or (ttl > 0 and value is not None and value.isdigit()), (
            exists,
            value,
            ttl,
        )


@pytest.mark.asyncio
async def test_legacy_no_ttl_key_is_repaired(redis_context):
    context = redis_context
    endpoint_key = "legacy_repair"
    key = request_key(context, endpoint_key)
    await context.client.set(key, 5)

    application = FastAPI()
    application.state.redis = context.client
    limiter = get_rate_limiter(endpoint_key, 10, 60)
    await limiter(request_for(application), current_user=SimpleNamespace(id=context.user_id))

    assert await context.client.get(key) == "6"
    assert await context.client.ttl(key) > 0


@pytest.mark.asyncio
async def test_new_key_ttl_invariant(redis_context):
    context = redis_context
    endpoint_key = "new_key"
    key = request_key(context, endpoint_key)
    application = FastAPI()
    application.state.redis = context.client
    limiter = get_rate_limiter(endpoint_key, 10, 60)

    await limiter(request_for(application), current_user=SimpleNamespace(id=context.user_id))

    assert await context.client.get(key) == "1"
    assert await context.client.ttl(key) > 0


@pytest.mark.asyncio
async def test_recovery_after_acl_restore(redis_context):
    context = redis_context
    endpoint_key = "acl_recovery"
    key = request_key(context, endpoint_key)
    application = FastAPI()
    limiter = get_rate_limiter(endpoint_key, 10, 60)

    async with restricted_client(context, allow_incr=True, allow_expire=False) as (
        restricted,
        username,
    ):
        application.state.redis = restricted
        await limiter(request_for(application), current_user=SimpleNamespace(id=context.user_id))

        await context.client.execute_command("ACL", "SETUSER", username, "+expire")
        await limiter(request_for(application), current_user=SimpleNamespace(id=context.user_id))

        value = await context.client.get(key)
        ttl = await context.client.ttl(key)
        assert value is not None and value.isdigit()
        assert ttl > 0


@pytest.mark.asyncio
async def test_concurrent_limit(redis_context):
    context = redis_context
    endpoint_key = "concurrency"
    key = request_key(context, endpoint_key)
    application = FastAPI()
    application.state.redis = context.client
    limiter = get_rate_limiter(endpoint_key, 10, 60)
    user = SimpleNamespace(id=context.user_id)

    async def invoke():
        try:
            await limiter(request_for(application), current_user=user)
            return "allowed"
        except HTTPException as exc:
            assert exc.status_code == 429
            return "limited"

    results = await asyncio.gather(*(invoke() for _ in range(50)))
    assert results.count("allowed") == 10
    assert results.count("limited") == 40
    assert await context.client.get(key) == "50"
    assert await context.client.ttl(key) > 0


@pytest.mark.asyncio
async def test_fixed_window_boundary(redis_context):
    context = redis_context
    endpoint_key = "fixed_window"
    window_seconds = 6

    while int(time_module.time()) % window_seconds < 1:
        await asyncio.sleep(0.1)
    while int(time_module.time()) % window_seconds > 2:
        await asyncio.sleep(0.1)

    first_window = int(time_module.time()) // window_seconds
    first_key = context.key(endpoint_key, first_window)
    application = FastAPI()
    application.state.redis = context.client
    limiter = get_rate_limiter(endpoint_key, 1, window_seconds)
    user = SimpleNamespace(id=context.user_id)

    await limiter(request_for(application), current_user=user)
    first_ttl = await context.client.ttl(first_key)
    assert first_ttl > 0

    with pytest.raises(HTTPException) as limited:
        await limiter(request_for(application), current_user=user)
    retry_after = limited.value.detail["retry_after_seconds"]
    second_ttl = await context.client.ttl(first_key)
    assert second_ttl > 0
    assert second_ttl <= first_ttl
    assert second_ttl <= retry_after + 1

    while int(time_module.time()) // window_seconds == first_window:
        await asyncio.sleep(0.1)

    second_window = int(time_module.time()) // window_seconds
    second_key = context.key(endpoint_key, second_window)
    await limiter(request_for(application), current_user=user)
    assert second_key != first_key
    assert await context.client.get(second_key) == "1"
    assert await context.client.ttl(second_key) > 0


@pytest.mark.asyncio
async def test_fail_open_regression(redis_context, caplog):
    context = redis_context
    endpoint_key = "fail_open"
    application = FastAPI()
    calls: list[str] = []
    limiter = get_rate_limiter(endpoint_key, 10, 60)

    @application.get("/probe", dependencies=[Depends(limiter)])
    async def probe():
        calls.append("business")
        return {"ok": True}

    application.dependency_overrides[get_current_user] = lambda: SimpleNamespace(
        id=context.user_id
    )
    async with restricted_client(context, allow_incr=False, allow_expire=False) as (
        restricted,
        _username,
    ):
        application.state.redis = restricted
        with caplog.at_level("WARNING", logger="app.core.rate_limit"):
            async with AsyncClient(
                transport=ASGITransport(app=application),
                base_url="http://test",
            ) as client:
                response = await client.get("/probe")

    assert response.status_code == 200
    assert calls == ["business"]
    assert "rate_limit_redis_unavailable" in caplog.text
    assert context.user_id not in caplog.text
    assert "rl:" not in caplog.text


class AuthDbResult:
    def __init__(self, user):
        self.user = user

    def scalar_one_or_none(self):
        return self.user


class AuthDb:
    def __init__(self, user):
        self.user = user
        self.execute_count = 0

    async def execute(self, _query):
        self.execute_count += 1
        return AuthDbResult(self.user)


async def auth_db_factory(user_id: str):
    yield AuthDb(SimpleNamespace(id=user_id, profile=None))


@pytest.mark.asyncio
async def test_six_routes_rate_limit_before_quota(redis_context, monkeypatch):
    context = redis_context
    secret = "redis-integration-test-secret"
    supabase_url = "https://redis-integration-test.supabase.co"
    user_id = context.user_id
    token = jwt.encode(
        {
            "sub": user_id,
            "aud": SUPABASE_AUTH_AUDIENCE,
            "iss": f"{supabase_url}/auth/v1",
            "exp": int(time_module.time()) + 600,
        },
        secret,
        algorithm="HS256",
    )

    import app.core.security as security

    monkeypatch.setattr(security.settings, "SUPABASE_JWT_SECRET", secret)
    monkeypatch.setattr(security.settings, "SUPABASE_URL", supabase_url)
    monkeypatch.setattr(main_app.state, "redis", redis_context.client, raising=False)

    async def fake_db():
        yield AuthDb(SimpleNamespace(id=user_id, profile=None))

    main_app.dependency_overrides[get_db] = fake_db
    monkeypatch.setattr(
        ai_scan,
        "quota_reservation",
        lambda *_args, **_kwargs: (_ for _ in ()).throw(
            AssertionError("ai scan quota must not run after 429")
        ),
    )
    monkeypatch.setattr(
        recipes,
        "reserve_quota",
        lambda *_args, **_kwargs: (_ for _ in ()).throw(
            AssertionError("recipe quota must not run after 429")
        ),
    )

    current_window = int(rate_limit_module.time()) // 60
    limits = {
        "ai_scan": 10,
        "ai_scan_confirm": 20,
        "recipe_gen": 5,
        "recipe_opt": 5,
    }
    for endpoint_key, limit in limits.items():
        await redis_context.client.set(
            context.key(endpoint_key, current_window),
            limit,
            ex=60,
        )

    headers = {"Authorization": f"Bearer {token}"}
    requests = [
        ("post", "/api/v1/ai-scan/", {"files": {"file": ("food.jpg", b"data", "image/jpeg")}, "data": {"locale": "vi"}}, "ai_scan"),
        (
            "post",
            "/api/v1/ai-scan/confirm",
            {
                "json": {
                    "scan_id": "scan-1",
                    "food_id": "food-1",
                    "quantity_g": 100,
                    "meal_type": "breakfast",
                    "create_log": False,
                }
            },
            "ai_scan_confirm",
        ),
        ("post", "/api/v1/recipes/generate-from-url", {"json": {"url": "https://example.com/recipe", "locale": "vi"}}, "recipe_gen"),
        ("post", "/api/v1/recipes/generate-from-image", {"files": {"file": ("food.jpg", b"data", "image/jpeg")}, "data": {"locale": "vi"}}, "recipe_gen"),
        ("post", "/api/v1/recipes/generate-from-name", {"json": {"dish_name": "pho", "locale": "vi"}}, "recipe_gen"),
        ("post", "/api/v1/recipes/optimize", {"json": {"recipe_text": "recipe", "kcal": 500, "servings": 1, "ingredients": [], "locale": "vi"}}, "recipe_opt"),
    ]

    try:
        async with AsyncClient(
            transport=ASGITransport(app=main_app),
            base_url="http://test",
        ) as client:
            for method, path, kwargs, _endpoint_key in requests:
                response = await getattr(client, method)(path, headers=headers, **kwargs)
                assert response.status_code == 429, (path, response.text)
                serialized = json.dumps(response.json())
                assert user_id not in serialized
                assert "rl:" not in serialized
    finally:
        main_app.dependency_overrides.pop(get_db, None)


@pytest.mark.asyncio
async def test_429_contract(redis_context):
    context = redis_context
    endpoint_key = "contract"
    limit = 2
    key = request_key(context, endpoint_key)
    await context.client.set(key, limit, ex=60)

    application = FastAPI()
    application.state.redis = context.client
    limiter = get_rate_limiter(endpoint_key, limit, 60)

    @application.get("/probe", dependencies=[Depends(limiter)])
    async def probe():
        return {"ok": True}

    application.dependency_overrides[get_current_user] = lambda: SimpleNamespace(
        id=context.user_id
    )
    async with AsyncClient(
        transport=ASGITransport(app=application),
        base_url="http://test",
    ) as client:
        response = await client.get("/probe")

    assert response.status_code == 429
    assert response.headers["content-type"].startswith("application/json")
    detail = response.json()["detail"]
    assert detail["code"] == "rate_limit_exceeded"
    assert detail["retry_after_seconds"] > 0
    assert response.headers["Retry-After"] == str(detail["retry_after_seconds"])
    serialized = json.dumps(response.json())
    assert context.user_id not in serialized
    assert "rl:" not in serialized
