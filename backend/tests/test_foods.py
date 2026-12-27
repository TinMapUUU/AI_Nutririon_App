import uuid
from datetime import datetime, timezone

import pytest
from httpx import ASGITransport, AsyncClient
from sqlalchemy import delete, select
from sqlalchemy.ext.asyncio import async_sessionmaker, create_async_engine
from sqlalchemy.pool import NullPool

from app.core.config import settings
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.main import app
from app.models.food import Food, FoodSource
from app.models.food_log import FoodLog, MealType
from app.models.recipe import Recipe
from app.models.user import User


def _make_test_session_factory():
    engine = create_async_engine(settings.DATABASE_URL, poolclass=NullPool)
    return engine, async_sessionmaker(engine, expire_on_commit=False)


@pytest.mark.asyncio
async def test_from_recipe_computes_macros_and_patch_enforces_source_xor():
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
    other_uid = str(uuid.uuid4())
    food_id = str(uuid.uuid4())
    recipe_cols_id = str(uuid.uuid4())
    recipe_json_id = str(uuid.uuid4())
    recipe_legacy_id = str(uuid.uuid4())

    async with session_factory() as db:
        user = User(id=uid, email=f"foods-{uid[:8]}@example.com", name="Test User", locale="vi")
        other = User(id=other_uid, email=f"other-{other_uid[:8]}@example.com", name="Other", locale="vi")
        food = Food(
            id=food_id,
            name="Chicken Breast",
            calories_per_100g=165.0,
            protein_g=31.0,
            carbs_g=0.0,
            fat_g=3.6,
            fiber_g=0.0,
            source=FoodSource.USDA,
            is_verified=True,
        )
        recipe_cols = Recipe(
            id=recipe_cols_id,
            user_id=uid,
            label="Pho Ga",
            servings=2,
            kcal=400.0,
            protein_g=30.0,
            carbs_g=45.0,
            fat_g=8.0,
            fiber_g=3.5,
            recipe_text="Cook chicken pho.",
            source="url",
        )
        recipe_json = Recipe(
            id=recipe_json_id,
            user_id=uid,
            label="Bun Bo",
            servings=1,
            kcal=500.0,
            nutrients_per_serving={
                "protein": {"amount": 25.0, "unit": "g", "source": "test"},
                "carbs": {"amount": 60.0, "unit": "g", "source": "test"},
                "fat": {"amount": 12.0, "unit": "g", "source": "test"},
                "fiber": {"amount": 4.0, "unit": "g", "source": "test"},
            },
            recipe_text="Cook bun bo.",
            source="url",
        )
        recipe_legacy = Recipe(
            id=recipe_legacy_id,
            user_id=uid,
            label="Legacy Dish",
            servings=1,
            kcal=300.0,
            recipe_text="Legacy recipe without macros.",
            source="url",
        )
        db.add_all([user, other, food, recipe_cols, recipe_json, recipe_legacy])
        await db.commit()

    current_user_box = {"user": user}

    async def _override_user():
        return current_user_box["user"]

    app.dependency_overrides[get_db] = _make_db_session
    app.dependency_overrides[get_current_user] = _override_user

    try:
        async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
            # 1. Recipe with explicit macro columns
            r1 = await client.post(
                "/api/v1/food-logs/from-recipe",
                json={
                    "recipe_id": recipe_cols_id,
                    "servings_logged": 1.5,
                    "meal_type": "lunch",
                    "logged_at": datetime(2026, 12, 27, 5, 0, tzinfo=timezone.utc).isoformat(),
                },
            )
            assert r1.status_code == 201, r1.text
            d1 = r1.json()
            assert d1["calories_total"] == pytest.approx(600.0)
            assert d1["protein_total_g"] == pytest.approx(45.0)
            assert d1["carbs_total_g"] == pytest.approx(67.5)
            assert d1["fat_total_g"] == pytest.approx(12.0)
            assert d1["fiber_total_g"] == pytest.approx(5.25)

            # 2. Recipe falling back to nutrients_per_serving JSONB
            r2 = await client.post(
                "/api/v1/food-logs/from-recipe",
                json={"recipe_id": recipe_json_id, "servings_logged": 2.0, "meal_type": "dinner"},
            )
            assert r2.status_code == 201, r2.text
            d2 = r2.json()
            assert d2["protein_total_g"] == pytest.approx(50.0)
            assert d2["carbs_total_g"] == pytest.approx(120.0)
            assert d2["fat_total_g"] == pytest.approx(24.0)
            assert d2["fiber_total_g"] == pytest.approx(8.0)

            # 3. Legacy recipe with no macro columns and no JSONB
            r3 = await client.post(
                "/api/v1/food-logs/from-recipe",
                json={"recipe_id": recipe_legacy_id, "servings_logged": 1.0, "meal_type": "snack"},
            )
            assert r3.status_code == 201, r3.text
            d3 = r3.json()
            assert d3["calories_total"] == pytest.approx(300.0)
            assert d3["protein_total_g"] == pytest.approx(0.0)
            assert d3["fiber_total_g"] is None

            # 4. PATCH recipe log servings + meal_type + note
            patch_recipe = await client.patch(
                f"/api/v1/food-logs/{d1['id']}",
                json={"servings_logged": 2.0, "meal_type": "dinner", "note": "extra broth"},
            )
            assert patch_recipe.status_code == 200, patch_recipe.text
            pr = patch_recipe.json()
            assert pr["calories_total"] == pytest.approx(800.0)
            assert pr["protein_total_g"] == pytest.approx(60.0)
            assert pr["meal_type"] == "dinner"
            assert pr["note"] == "extra broth"

            # 5. Reject quantity_g on recipe log (preserve source XOR)
            bad_recipe_patch = await client.patch(
                f"/api/v1/food-logs/{d1['id']}",
                json={"quantity_g": 100.0},
            )
            assert bad_recipe_patch.status_code == 422

            # 6. Create & PATCH food-backed log
            rf = await client.post(
                "/api/v1/food-logs",
                json={"food_id": food_id, "quantity_g": 100.0, "meal_type": "breakfast"},
            )
            assert rf.status_code == 201, rf.text
            food_log_id = rf.json()["id"]

            patch_food = await client.patch(
                f"/api/v1/food-logs/{food_log_id}",
                json={"quantity_g": 200.0, "note": "grilled"},
            )
            assert patch_food.status_code == 200, patch_food.text
            pf = patch_food.json()
            assert pf["calories_total"] == pytest.approx(330.0)
            assert pf["protein_total_g"] == pytest.approx(62.0)
            assert pf["note"] == "grilled"

            # 7. Reject servings_logged on food-backed log
            bad_food_patch = await client.patch(
                f"/api/v1/food-logs/{food_log_id}",
                json={"servings_logged": 1.0},
            )
            assert bad_food_patch.status_code == 422

            # 8. Clear note explicitly with null
            clear_note = await client.patch(
                f"/api/v1/food-logs/{food_log_id}",
                json={"note": None},
            )
            assert clear_note.status_code == 200
            assert clear_note.json()["note"] is None

            # 9. Non-owner gets 404
            current_user_box["user"] = other
            denied = await client.patch(
                f"/api/v1/food-logs/{food_log_id}",
                json={"quantity_g": 50.0},
            )
            assert denied.status_code == 404
    finally:
        app.dependency_overrides.clear()
        async with session_factory() as db:
            await db.execute(delete(FoodLog).where(FoodLog.user_id.in_([uid, other_uid])))
            await db.execute(delete(Recipe).where(Recipe.user_id.in_([uid, other_uid])))
            await db.execute(delete(Food).where(Food.id == food_id))
            await db.execute(delete(User).where(User.id.in_([uid, other_uid])))
            await db.commit()
        await test_engine.dispose()
