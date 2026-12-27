from collections import defaultdict
from datetime import date, datetime, time, timedelta, timezone
from zoneinfo import ZoneInfo

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.core.timezone import DEFAULT_TIMEZONE
from app.models.food import FoodSource
from app.models.food_log import FoodLog


APP_TIMEZONE = DEFAULT_TIMEZONE
TRUSTED_FOOD_SOURCES = {FoodSource.USDA, FoodSource.VN_DATABASE}


def day_bounds(target_date: date, tz: timezone | ZoneInfo = APP_TIMEZONE) -> tuple[datetime, datetime]:
    start_local = datetime.combine(target_date, time.min, tzinfo=tz)
    return start_local.astimezone(timezone.utc), (start_local + timedelta(days=1)).astimezone(timezone.utc)


async def get_logs_between(db: AsyncSession, user_id: str, start: datetime, end: datetime) -> list[FoodLog]:
    result = await db.execute(
        select(FoodLog)
        .options(selectinload(FoodLog.food), selectinload(FoodLog.recipe))
        .where(FoodLog.user_id == user_id, FoodLog.logged_at >= start, FoodLog.logged_at < end)
        .order_by(FoodLog.logged_at)
    )
    return list(result.scalars().all())


def build_food_nutrient_snapshot(food, quantity_g: float) -> dict[str, dict]:
    multiplier = quantity_g / 100
    snapshot: dict[str, dict] = {}
    if food.source in TRUSTED_FOOD_SOURCES or food.is_verified:
        for key, value in (food.nutrients_per_100 or {}).items():
            if not isinstance(value, dict) or not isinstance(value.get("amount"), (int, float)):
                continue
            unit = value.get("unit")
            if unit not in {"g", "mg", "ug"}:
                continue
            snapshot[key] = {
                "amount": round(float(value["amount"]) * multiplier, 4),
                "unit": unit,
                "source": str(value.get("source") or food.source.value),
            }
        if food.sodium_mg > 0 and "sodium" not in snapshot:
            snapshot["sodium"] = {
                "amount": round(food.sodium_mg * multiplier, 4),
                "unit": "mg",
                "source": food.source.value,
            }
    return snapshot


def get_log_nutrients(log: FoodLog) -> dict[str, dict]:
    if log.nutrients_snapshot:
        return log.nutrients_snapshot
    if log.food:
        return build_food_nutrient_snapshot(log.food, log.quantity_g)
    if log.recipe and log.recipe.nutrients_per_serving:
        multiplier = log.servings_logged or 1
        return {
            key: {**value, "amount": round(float(value.get("amount", 0)) * multiplier, 4)}
            for key, value in log.recipe.nutrients_per_serving.items()
            if isinstance(value, dict) and value.get("unit") in {"g", "mg", "ug"}
        }
    return {}


def aggregate_micronutrients(logs: list[FoodLog]) -> tuple[list[dict], float, int]:
    totals: dict[tuple[str, str], float] = defaultdict(float)
    sources: dict[tuple[str, str], set[str]] = defaultdict(set)
    covered = 0
    for log in logs:
        nutrients = get_log_nutrients(log)
        if nutrients:
            covered += 1
        for key, value in nutrients.items():
            amount, unit = value.get("amount"), value.get("unit")
            if not isinstance(amount, (int, float)) or unit not in {"g", "mg", "ug"}:
                continue
            totals[(key, unit)] += float(amount)
            sources[(key, unit)].add(str(value.get("source") or "unknown"))
    response = [
        {"key": key, "amount": round(amount, 2), "unit": unit, "source": ", ".join(sorted(sources[(key, unit)]))}
        for (key, unit), amount in sorted(totals.items())
    ]
    coverage = covered / len(logs) if logs else 0.0
    return response, round(coverage, 3), covered


def sum_macros(logs: list[FoodLog]) -> dict[str, float]:
    return {
        "calories": sum(log.calories_total for log in logs),
        "protein": sum(log.protein_total_g for log in logs),
        "carbs": sum(log.carbs_total_g for log in logs),
        "fat": sum(log.fat_total_g for log in logs),
        "fiber": sum(
            log.fiber_total_g if log.fiber_total_g is not None else (log.food.fiber_g * log.quantity_g / 100 if log.food else 0)
            for log in logs
        ),
    }
