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
from app.models.ai_scan import AIScan, ScanModel
from app.models.food import Food, FoodSource
from app.models.food_log import FoodLog, MealType
from app.models.garden import CoachMessage, GardenState, UserAchievement, UserStreak
from app.models.subscription import Subscription, SubscriptionPlan, SubscriptionStatus
from app.models.user import User, UserProfile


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
async def test_water_removed_unified_micros_trends_garden_theme_and_cascade_delete():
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
    verified_food_id = str(uuid.uuid4())
    ai_food_id = str(uuid.uuid4())
    today_utc = datetime.now(timezone.utc)
    # 2026-12-27 02:00 UTC => 2026-12-27 09:00 Asia/Ho_Chi_Minh, 2026-12-26 21:00 America/New_York
    boundary_ts = datetime(2026, 12, 27, 2, 0, tzinfo=timezone.utc)

    async with session_factory() as db:
        user = User(id=uid, email=f"v2-{uid[:8]}@example.com", name="V2 User", locale="vi")
        profile = UserProfile(
            id=str(uuid.uuid4()),
            user_id=uid,
            daily_calorie_goal=2000,
            daily_protein_goal_g=50,
        )
        verified_food = Food(
            id=verified_food_id,
            name="Rice Bowl",
            calories_per_100g=200.0,
            protein_g=10.0,
            carbs_g=35.0,
            fat_g=2.0,
            fiber_g=1.5,
            source=FoodSource.USDA,
            is_verified=True,
            nutrients_per_100={
                "vitamin_c": {"amount": 10.0, "unit": "mg", "source": "usda"},
                "iron": {"amount": 2.0, "unit": "mg", "source": "usda"},
            },
        )
        ai_food = Food(
            id=ai_food_id,
            name="Pho AI",
            calories_per_100g=120.0,
            protein_g=8.0,
            carbs_g=15.0,
            fat_g=3.0,
            fiber_g=0.5,
            source=FoodSource.AI_GENERATED,
            is_verified=False,
        )
        ai_scan = AIScan(
            id=str(uuid.uuid4()),
            user_id=uid,
            image_url="https://example.com/pho.jpg",
            model_used=ScanModel.GPT4O,
            confirmed_food_id=ai_food_id,
            ai_result={
                "vitamins": {"vitamin_c_mg": 5.0, "vitamin_b12_mcg": 1.2},
                "minerals": {"iron_mg": 1.0, "calcium_mg": 40.0},
            },
            scanned_at=boundary_ts,
        )
        # 3 balanced days (protein >= 42.5g or fiber >= 25g) to unlock nutrition_balance_3 (150 XP)
        logs = [
            FoodLog(
                id=str(uuid.uuid4()),
                user_id=uid,
                food_id=verified_food_id,
                quantity_g=200.0,
                meal_type=MealType.BREAKFAST,
                calories_total=400.0,
                protein_total_g=50.0,
                carbs_total_g=70.0,
                fat_total_g=4.0,
                fiber_total_g=3.0,
                logged_at=boundary_ts,
            ),
            FoodLog(
                id=str(uuid.uuid4()),
                user_id=uid,
                food_id=ai_food_id,
                quantity_g=100.0,
                meal_type=MealType.LUNCH,
                calories_total=120.0,
                protein_total_g=8.0,
                carbs_total_g=15.0,
                fat_total_g=3.0,
                fiber_total_g=0.5,
                logged_at=boundary_ts + timedelta(hours=3),
            ),
            FoodLog(
                id=str(uuid.uuid4()),
                user_id=uid,
                food_id=verified_food_id,
                quantity_g=250.0,
                meal_type=MealType.DINNER,
                calories_total=500.0,
                protein_total_g=45.0,
                carbs_total_g=87.5,
                fat_total_g=5.0,
                fiber_total_g=26.0,
                logged_at=boundary_ts - timedelta(days=1),
            ),
            FoodLog(
                id=str(uuid.uuid4()),
                user_id=uid,
                food_id=verified_food_id,
                quantity_g=250.0,
                meal_type=MealType.DINNER,
                calories_total=500.0,
                protein_total_g=45.0,
                carbs_total_g=87.5,
                fat_total_g=5.0,
                fiber_total_g=26.0,
                logged_at=boundary_ts - timedelta(days=2),
            ),
        ]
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
        db.add_all([user, profile, verified_food, ai_food])
        await db.flush()
        db.add_all([ai_scan, *logs, coach_msg, coach_reply])
        await db.commit()

    async def _override_user():
        return user

    app.dependency_overrides[get_db] = _make_db_session
    app.dependency_overrides[get_current_user] = _override_user
    app.dependency_overrides[get_premium_user] = _override_user

    try:
        async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
            # 1. Water logs endpoint is unmounted (404)
            w_post = await client.post(
                "/api/v1/water-logs",
                json={"amount_ml": 500, "logged_at": boundary_ts.isoformat(), "client_request_id": "gone-1"},
            )
            assert w_post.status_code == 404

            # 2. Unified daily micronutrients: sums USDA verified (20mg C, 4mg Fe) + AI scan (5mg C, 1mg Fe, 1.2mcg B12, 40mg Ca)
            ds = await client.get(
                "/api/v1/food-logs/daily?date=2026-12-27",
                headers={"X-Timezone": "Asia/Ho_Chi_Minh"},
            )
            assert ds.status_code == 200, ds.text
            ds_body = ds.json()
            assert ds_body["total_vitamins"]["vitamin_c_mg"] == pytest.approx(25.0)
            assert ds_body["total_vitamins"]["vitamin_b12_mcg"] == pytest.approx(1.2)
            assert ds_body["total_minerals"]["iron_mg"] == pytest.approx(5.0)
            assert ds_body["total_minerals"]["calcium_mg"] == pytest.approx(40.0)
            assert ds_body["micronutrient_covered_logs"] == 2
            assert set(ds_body["micronutrient_sources"]) == {"usda", "ai_estimated"}

            # 3. Trends: Free <= 7 days allowed, NO water fields, 8 days -> 403 premium_required
            t_free = await client.get(
                "/api/v1/nutrition/trends?from=2026-12-21&to=2026-12-27",
                headers={"X-Timezone": "Asia/Ho_Chi_Minh"},
            )
            assert t_free.status_code == 200, t_free.text
            t_body = t_free.json()
            assert t_body["timezone"] == "Asia/Ho_Chi_Minh"
            assert len(t_body["days"]) == 7
            day_27 = next(d for d in t_body["days"] if d["date"] == "2026-12-27")
            assert day_27["calories"] == pytest.approx(520.0)
            assert "water_ml" not in day_27
            assert "water_goal_ml" not in day_27

            t_free_denied = await client.get("/api/v1/nutrition/trends?from=2026-12-20&to=2026-12-27")
            assert t_free_denied.status_code == 403
            assert t_free_denied.json()["detail"]["error"] == "premium_required"

            # 4. Garden theme Free vs Premium gating
            th_classic = await client.patch("/api/v1/garden/theme", json={"theme": "classic"})
            assert th_classic.status_code == 200, th_classic.text
            assert th_classic.json()["active_theme"] == "classic"

            th_free_denied = await client.patch("/api/v1/garden/theme", json={"theme": "zen_bonsai"})
            assert th_free_denied.status_code == 403
            assert th_free_denied.json()["detail"]["error"] == "premium_required"

            th_invalid = await client.patch("/api/v1/garden/theme", json={"theme": "invalid_biome"})
            assert th_invalid.status_code == 422

            # Grant active Premium subscription and verify 30-day trend + >90 validation + Premium biome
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

            th_prem = await client.patch("/api/v1/garden/theme", json={"theme": "zen_bonsai"})
            assert th_prem.status_code == 200, th_prem.text
            assert th_prem.json()["active_theme"] == "zen_bonsai"

            t_prem = await client.get("/api/v1/nutrition/trends?from=2026-11-28&to=2026-12-27")
            assert t_prem.status_code == 200, t_prem.text
            assert len(t_prem.json()["days"]) == 30

            t_too_long = await client.get("/api/v1/nutrition/trends?from=2026-01-01&to=2026-12-27")
            assert t_too_long.status_code == 422

            # 5. Garden state, nutrition_balance_3 (150 XP) & idempotent claim-milestone
            gs = await client.get("/api/v1/garden/state")
            assert gs.status_code == 200, gs.text
            gs_data = gs.json()
            codes = {a["achievement_code"] for a in gs_data["achievements"]}
            assert {"first_log", "streak_3", "nutrition_balance_3"}.issubset(codes)
            assert gs_data["balanced_nutrition_days"] == 3

            c1 = await client.post("/api/v1/garden/claim-milestone", json={"achievement_code": "nutrition_balance_3"})
            assert c1.status_code == 200, c1.text
            assert c1.json()["xp_awarded"] == 150
            assert c1.json()["growth_stage"] == 3
            assert c1.json()["already_claimed"] is False

            c2 = await client.post("/api/v1/garden/claim-milestone", json={"achievement_code": "nutrition_balance_3"})
            assert c2.status_code == 200, c2.text
            assert c2.json()["xp_awarded"] == 0
            assert c2.json()["xp_points"] == 150
            assert c2.json()["already_claimed"] is True

            # Verify Stage 5 is reachable via remaining XP total = 550
            from app.api.v1.garden import ACHIEVEMENT_XP_REWARDS, _compute_growth_stage
            assert sum(ACHIEVEMENT_XP_REWARDS.values()) == 550
            assert _compute_growth_stage(sum(ACHIEVEMENT_XP_REWARDS.values())) == 5

            # 6. Coach persistent history
            ch = await client.get("/api/v1/nutrition/coach/history?limit=10")
            assert ch.status_code == 200, ch.text
            msgs = ch.json()["messages"]
            assert len(msgs) == 2
            assert msgs[0]["role"] == "user"
            assert msgs[1]["role"] == "assistant"

            # 7. Cascade delete check: deleting User removes all new user-owned rows
            async with session_factory() as db:
                await db.execute(delete(User).where(User.id == uid))
                await db.commit()

                for model in (UserStreak, GardenState, UserAchievement, CoachMessage):
                    count = (
                        await db.execute(select(func.count()).select_from(model).where(model.user_id == uid))
                    ).scalar_one()
                    assert count == 0, f"Expected cascade delete on {model.__tablename__}"
    finally:
        app.dependency_overrides.clear()
        async with session_factory() as db:
            await db.execute(delete(FoodLog).where(FoodLog.user_id == uid))
            await db.execute(delete(AIScan).where(AIScan.user_id == uid))
            await db.execute(delete(Food).where(Food.id.in_([verified_food_id, ai_food_id])))
            await db.execute(delete(User).where(User.id == uid))
            await db.commit()
        await test_engine.dispose()
