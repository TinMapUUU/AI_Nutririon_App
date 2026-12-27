import uuid
from datetime import date, datetime, timedelta, timezone

import pytest
from httpx import ASGITransport, AsyncClient
from sqlalchemy import delete, func, select
from sqlalchemy.ext.asyncio import async_sessionmaker, create_async_engine
from sqlalchemy.pool import NullPool

from app.core.config import settings
from app.core.database import get_db
from app.core.dependencies import get_current_user, get_premium_user
from app.core.timezone import DEFAULT_TIMEZONE_NAME, resolve_request_timezone
from app.main import app
from app.models.food import Food, FoodSource
from app.models.food_log import FoodLog, MealType
from app.models.garden import CoachMessage, GardenState, UserAchievement, UserStreak
from app.models.subscription import Subscription, SubscriptionPlan, SubscriptionStatus
from app.models.user import User, UserProfile
from app.models.water_log import WaterLog


def _make_test_session_factory():
    engine = create_async_engine(settings.DATABASE_URL, poolclass=NullPool)
    return engine, async_sessionmaker(engine, expire_on_commit=False)


def test_resolve_request_timezone_valid_and_fallback():
    name, tz = resolve_request_timezone("America/New_York")
    assert name == "America/New_York"
    assert tz.key == "America/New_York"

    bad_name, bad_tz = resolve_request_timezone("Invalid/Zone'; DROP TABLE users;--")
    assert bad_name == DEFAULT_TIMEZONE_NAME
    assert bad_tz.key == DEFAULT_TIMEZONE_NAME

    none_name, _ = resolve_request_timezone(None)
    assert none_name == DEFAULT_TIMEZONE_NAME


@pytest.mark.asyncio
async def test_water_logs_idempotency_trends_garden_timezone_and_cascade_delete():
    test_engine, session_factory = _make_test_session_factory()
    async def _make_db_session():
        async with session_factory() as session:
            try:
                yield session
                await session.commit()
            except Exception:
                await session.rollback()
                raise

    uid = str(uuid.uuid4())
    food_id = str(uuid.uuid4())
    today_utc = datetime.now(timezone.utc)
    # 2026-12-27 02:00 UTC => 2026-12-27 09:00 Asia/Ho_Chi_Minh, 2026-12-26 21:00 America/New_York
    boundary_ts = datetime(2026, 12, 27, 2, 0, tzinfo=timezone.utc)

    async with session_factory() as db:
        user = User(id=uid, email=f"v2-{uid[:8]}@example.com", name="V2 User", locale="vi")
        profile = UserProfile(
            id=str(uuid.uuid4()),
            user_id=uid,
            daily_calorie_goal=2000,
            daily_water_goal_ml=1000,
        )
        food = Food(
            id=food_id,
            name="Rice Bowl",
            calories_per_100g=200.0,
            protein_g=10.0,
            carbs_g=35.0,
            fat_g=2.0,
            fiber_g=1.5,
            source=FoodSource.USDA,
            is_verified=True,
        )
        log = FoodLog(
            id=str(uuid.uuid4()),
            user_id=uid,
            food_id=food_id,
            quantity_g=250.0,
            meal_type=MealType.BREAKFAST,
            calories_total=500.0,
            protein_total_g=25.0,
            carbs_total_g=87.5,
            fat_total_g=5.0,
            fiber_total_g=3.75,
            logged_at=boundary_ts,
        )
        coach_msg = CoachMessage(
            id=str(uuid.uuid4()),
            user_id=uid,
            request_id="req-1",
            role="user",
            content="What should I eat for lunch?",
            created_at=today_utc,
        )
        coach_reply = CoachMessage(
            id=str(uuid.uuid4()),
            user_id=uid,
            request_id="req-1",
            role="assistant",
            content="Try grilled chicken salad.",
            metadata_json={"quick_replies": ["More protein"], "confidence": "high", "disclaimer_required": False},
            created_at=today_utc + timedelta(microseconds=1),
        )
        db.add_all([user, profile, food])
        await db.flush()
        db.add_all([log, coach_msg, coach_reply])
        await db.commit()

    async def _override_user():
        return user

    app.dependency_overrides[get_db] = _make_db_session
    app.dependency_overrides[get_current_user] = _override_user
    app.dependency_overrides[get_premium_user] = _override_user

    try:
        async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
            # 1. Water logs idempotency (201 then 200 with same client_request_id)
            w1 = await client.post(
                "/api/v1/water-logs",
                json={
                    "amount_ml": 500,
                    "logged_at": boundary_ts.isoformat(),
                    "client_request_id": "offline-water-001",
                },
            )
            assert w1.status_code == 201, w1.text
            w2 = await client.post(
                "/api/v1/water-logs",
                json={
                    "amount_ml": 500,
                    "logged_at": boundary_ts.isoformat(),
                    "client_request_id": "offline-water-001",
                },
            )
            assert w2.status_code == 200, w2.text
            assert w1.json()["id"] == w2.json()["id"]

            # Daily summary under Asia/Ho_Chi_Minh sees 2026-12-27
            wd_vn = await client.get(
                "/api/v1/water-logs?date=2026-12-27",
                headers={"X-Timezone": "Asia/Ho_Chi_Minh"},
            )
            assert wd_vn.status_code == 200
            assert wd_vn.json()["total_ml"] == 500
            assert wd_vn.json()["goal_ml"] == 1000

            # Daily summary under America/New_York buckets 02:00 UTC into 2026-12-26
            wd_ny = await client.get(
                "/api/v1/water-logs?date=2026-12-26",
                headers={"X-Timezone": "America/New_York"},
            )
            assert wd_ny.status_code == 200
            assert wd_ny.json()["total_ml"] == 500

            # 2. Trends: Free <= 7 days allowed, 8 days -> 403 premium_required
            t_free = await client.get(
                "/api/v1/nutrition/trends?from=2026-12-21&to=2026-12-27",
                headers={"X-Timezone": "Asia/Ho_Chi_Minh"},
            )
            assert t_free.status_code == 200, t_free.text
            t_body = t_free.json()
            assert t_body["timezone"] == "Asia/Ho_Chi_Minh"
            assert len(t_body["days"]) == 7
            day_27 = next(d for d in t_body["days"] if d["date"] == "2026-12-27")
            assert day_27["calories"] == pytest.approx(500.0)
            assert day_27["water_ml"] == 500
            assert day_27["water_goal_ml"] == 1000

            t_free_denied = await client.get("/api/v1/nutrition/trends?from=2026-12-20&to=2026-12-27")
            assert t_free_denied.status_code == 403
            assert t_free_denied.json()["detail"]["error"] == "premium_required"

            # Grant active Premium subscription and verify 30-day trend + >90 validation
            async with session_factory() as db:
                db.add(
                    Subscription(
                        id=str(uuid.uuid4()),
                        user_id=uid,
                        plan=SubscriptionPlan.PREMIUM,
                        status=SubscriptionStatus.ACTIVE,
                        product_id="premium_monthly",
                        entitlement="premium",
                        expires_at=datetime.now(timezone.utc) + timedelta(days=30),
                    )
                )
                await db.commit()

            t_prem = await client.get("/api/v1/nutrition/trends?from=2026-11-28&to=2026-12-27")
            assert t_prem.status_code == 200, t_prem.text
            assert len(t_prem.json()["days"]) == 30

            t_too_long = await client.get("/api/v1/nutrition/trends?from=2026-01-01&to=2026-12-27")
            assert t_too_long.status_code == 422

            # 3. Garden state & idempotent claim-milestone
            gs = await client.get("/api/v1/garden/state")
            assert gs.status_code == 200, gs.text
            gs_data = gs.json()
            assert any(a["achievement_code"] == "first_log" for a in gs_data["achievements"])

            c1 = await client.post("/api/v1/garden/claim-milestone", json={"achievement_code": "first_log"})
            assert c1.status_code == 200, c1.text
            assert c1.json()["xp_awarded"] == 50
            assert c1.json()["growth_stage"] == 2
            assert c1.json()["already_claimed"] is False

            c2 = await client.post("/api/v1/garden/claim-milestone", json={"achievement_code": "first_log"})
            assert c2.status_code == 200, c2.text
            assert c2.json()["xp_awarded"] == 0
            assert c2.json()["xp_points"] == 50
            assert c2.json()["already_claimed"] is True

            # 4. Coach persistent history
            ch = await client.get("/api/v1/nutrition/coach/history?limit=10")
            assert ch.status_code == 200, ch.text
            msgs = ch.json()["messages"]
            assert len(msgs) == 2
            assert msgs[0]["role"] == "user"
            assert msgs[1]["role"] == "assistant"

            # 5. Cascade delete check: deleting User removes all new user-owned rows
            async with session_factory() as db:
                await db.execute(delete(User).where(User.id == uid))
                await db.commit()

                for model in (WaterLog, UserStreak, GardenState, UserAchievement, CoachMessage):
                    count = (
                        await db.execute(select(func.count()).select_from(model).where(model.user_id == uid))
                    ).scalar_one()
                    assert count == 0, f"Expected cascade delete on {model.__tablename__}"
    finally:
        app.dependency_overrides.clear()
        async with session_factory() as db:
            await db.execute(delete(FoodLog).where(FoodLog.user_id == uid))
            await db.execute(delete(Food).where(Food.id == food_id))
            await db.execute(delete(User).where(User.id == uid))
            await db.commit()
        await test_engine.dispose()
