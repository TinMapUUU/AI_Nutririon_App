from fastapi import APIRouter, Depends, Query, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import and_, select, func
from sqlalchemy.orm import selectinload
from datetime import date as date_type, datetime, time, timedelta, timezone
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User, UserProfile
from app.models.food import Food
from app.models.food_log import FoodLog
from app.models.ai_scan import AIScan
from app.models.recipe import Recipe
from app.services.nutrition_service import build_food_nutrient_snapshot
from app.schemas.food_log import (
    DailySummary,
    DatesWithLogsResponse,
    FoodLogCreate,
    FoodLogResponse,
    LogFromRecipeRequest,
)
import uuid

router = APIRouter()
APP_TIMEZONE = timezone(timedelta(hours=7))
REFERENCE_MICRONUTRIENT_GOALS = {
    "vitamin_c_mg": 90.0,
    "iron_mg": 18.0,
    "calcium_mg": 1000.0,
    "magnesium_mg": 400.0,
    "zinc_mg": 11.0,
    "potassium_mg": 3500.0,
}


def _scale_micronutrient_group(
    ai_result: dict | None,
    group: str,
    quantity_g: float,
) -> dict[str, float] | None:
    raw_values = ai_result.get(group) if isinstance(ai_result, dict) else None
    if not isinstance(raw_values, dict):
        return None

    multiplier = max(float(quantity_g), 0.0) / 100
    scaled = {
        key: round(float(value) * multiplier, 4)
        for key, value in raw_values.items()
        if isinstance(key, str)
        and isinstance(value, (int, float))
        and not isinstance(value, bool)
        and float(value) >= 0
    }
    return scaled or None


def _sum_micronutrient_groups(groups: list[dict[str, float] | None]) -> dict[str, float] | None:
    totals: dict[str, float] = {}
    for group in groups:
        for key, value in (group or {}).items():
            totals[key] = totals.get(key, 0.0) + value
    return {key: round(value, 4) for key, value in totals.items()} or None


@router.get("/daily", response_model=DailySummary)
async def get_daily_summary(
    summary_date: date_type | None = Query(default=None, alias="date"),
    log_date: date_type | None = Query(default=None, include_in_schema=False),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    target_date = summary_date or log_date or date_type.today()
    start_local = datetime.combine(target_date, time.min, tzinfo=APP_TIMEZONE)
    end_local = start_local + timedelta(days=1)
    start = start_local.astimezone(timezone.utc)
    end = end_local.astimezone(timezone.utc)

    totals_result = await db.execute(
        select(
            func.coalesce(func.sum(FoodLog.calories_total), 0.0),
            func.coalesce(func.sum(FoodLog.protein_total_g), 0.0),
            func.coalesce(func.sum(FoodLog.carbs_total_g), 0.0),
            func.coalesce(func.sum(FoodLog.fat_total_g), 0.0),
        ).where(
            FoodLog.user_id == current_user.id,
            FoodLog.logged_at >= start,
            FoodLog.logged_at < end,
        )
    )
    total_calories, total_protein, total_carbs, total_fat = totals_result.one()

    latest_scan = (
        select(
            AIScan.confirmed_food_id.label("food_id"),
            AIScan.ai_result.label("ai_result"),
            func.row_number()
            .over(
                partition_by=AIScan.confirmed_food_id,
                order_by=AIScan.scanned_at.desc(),
            )
            .label("row_number"),
        )
        .where(
            AIScan.user_id == current_user.id,
            AIScan.confirmed_food_id.is_not(None),
        )
        .subquery()
    )
    result = await db.execute(
        select(FoodLog, latest_scan.c.ai_result)
        .outerjoin(
            latest_scan,
            and_(
                latest_scan.c.food_id == FoodLog.food_id,
                latest_scan.c.row_number == 1,
            ),
        )
        .options(selectinload(FoodLog.food), selectinload(FoodLog.recipe))
        .where(
            FoodLog.user_id == current_user.id,
            FoodLog.logged_at >= start,
            FoodLog.logged_at < end,
        )
        .order_by(FoodLog.logged_at)
    )
    log_rows = result.all()
    logs = [row[0] for row in log_rows]
    log_responses = []
    for log, ai_result in log_rows:
        log_responses.append(
            FoodLogResponse.model_validate(log).model_copy(
                update={
                    "vitamins": _scale_micronutrient_group(ai_result, "vitamins", log.quantity_g),
                    "minerals": _scale_micronutrient_group(ai_result, "minerals", log.quantity_g),
                }
            )
        )

    profile_result = await db.execute(select(UserProfile).where(UserProfile.user_id == current_user.id))
    profile = profile_result.scalar_one_or_none()
    calorie_goal = profile.daily_calorie_goal if profile else None
    protein_goal = profile.daily_protein_goal_g if profile else None
    carbs_goal = profile.daily_carbs_goal_g if profile else None
    fat_goal = profile.daily_fat_goal_g if profile else None
    total_fiber = sum(
        log.fiber_total_g if log.fiber_total_g is not None else (log.food.fiber_g * log.quantity_g / 100 if log.food else 0)
        for log in logs
    )

    return DailySummary(
        date=target_date,
        total_calories=round(float(total_calories), 1),
        total_protein_g=round(float(total_protein), 1),
        total_carbs_g=round(float(total_carbs), 1),
        total_fat_g=round(float(total_fat), 1),
        total_fiber_g=round(float(total_fiber), 1),
        calorie_goal=calorie_goal,
        protein_goal_g=protein_goal,
        carbs_goal_g=carbs_goal,
        fat_goal_g=fat_goal,
        remaining_calories=round(calorie_goal - float(total_calories), 1) if calorie_goal else None,
        remaining_protein_g=round(protein_goal - float(total_protein), 1) if protein_goal else None,
        remaining_carbs_g=round(carbs_goal - float(total_carbs), 1) if carbs_goal else None,
        remaining_fat_g=round(fat_goal - float(total_fat), 1) if fat_goal else None,
        total_vitamins=_sum_micronutrient_groups([log.vitamins for log in log_responses]),
        total_minerals=_sum_micronutrient_groups([log.minerals for log in log_responses]),
        reference_goals=REFERENCE_MICRONUTRIENT_GOALS,
        logs=log_responses,
    )


@router.get("/dates-with-logs", response_model=DatesWithLogsResponse)
async def get_dates_with_logs(
    month: str = Query(..., pattern=r"^\d{4}-\d{2}$"),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    try:
        month_date = datetime.strptime(f"{month}-01", "%Y-%m-%d").date()
    except ValueError as exc:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="month must be in YYYY-MM format",
        ) from exc

    local_logged_at = func.timezone("Asia/Ho_Chi_Minh", FoodLog.logged_at)
    local_log_date = func.date(local_logged_at).label("log_date")

    calorie_goal_result = await db.execute(
        select(UserProfile.daily_calorie_goal).where(UserProfile.user_id == current_user.id)
    )
    calorie_goal = calorie_goal_result.scalar_one_or_none()

    result = await db.execute(
        select(
            local_log_date,
            func.coalesce(func.sum(FoodLog.calories_total), 0.0).label("total_calories"),
        )
        .where(
            FoodLog.user_id == current_user.id,
            func.date_trunc("month", local_logged_at) == func.date_trunc("month", month_date),
        )
        .group_by(local_log_date)
        .order_by(local_log_date)
    )

    return {
        "dates": [
            {
                "date": row[0],
                "total_calories": round(float(row[1]), 1),
                "calorie_goal": calorie_goal,
                "ratio": round(float(row[1]) / calorie_goal, 3) if calorie_goal else 0,
            }
            for row in result.all()
        ]
    }


@router.post("", response_model=FoodLogResponse, status_code=status.HTTP_201_CREATED)
@router.post("/", response_model=FoodLogResponse, status_code=status.HTTP_201_CREATED, include_in_schema=False)
async def create_food_log(
    body: FoodLogCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    food_result = await db.execute(select(Food).where(Food.id == body.food_id))
    food = food_result.scalar_one_or_none()
    if not food:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Food not found")

    multiplier = body.quantity_g / 100
    log = FoodLog(
        id=str(uuid.uuid4()),
        user_id=current_user.id,
        food_id=body.food_id,
        quantity_g=body.quantity_g,
        meal_type=body.meal_type,
        calories_total=food.calories_per_100g * multiplier,
        protein_total_g=food.protein_g * multiplier,
        carbs_total_g=food.carbs_g * multiplier,
        fat_total_g=food.fat_g * multiplier,
        fiber_total_g=food.fiber_g * multiplier,
        nutrients_snapshot=build_food_nutrient_snapshot(food, body.quantity_g) or None,
        logged_at=body.logged_at or datetime.utcnow(),
        note=body.note,
    )
    db.add(log)
    await db.flush()

    result = await db.execute(
        select(FoodLog).options(selectinload(FoodLog.food)).where(FoodLog.id == log.id)
    )
    return result.scalar_one()


@router.post("/from-recipe", response_model=FoodLogResponse, status_code=status.HTTP_201_CREATED)
async def create_food_log_from_recipe(
    body: LogFromRecipeRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    recipe_result = await db.execute(
        select(Recipe).where(Recipe.id == body.recipe_id, Recipe.user_id == current_user.id)
    )
    recipe = recipe_result.scalar_one_or_none()
    if not recipe:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Recipe not found")

    multiplier = body.servings_logged
    log = FoodLog(
        id=str(uuid.uuid4()),
        user_id=current_user.id,
        food_id=None,
        recipe_id=recipe.id,
        quantity_g=0.0,
        servings_logged=body.servings_logged,
        meal_type=body.meal_type,
        calories_total=recipe.kcal * multiplier,
        protein_total_g=0.0,
        carbs_total_g=0.0,
        fat_total_g=0.0,
        fiber_total_g=None,
        nutrients_snapshot={
            key: {**value, "amount": round(float(value.get("amount", 0)) * multiplier, 4)}
            for key, value in (recipe.nutrients_per_serving or {}).items()
            if isinstance(value, dict) and value.get("unit") in {"g", "mg", "ug"}
        } or None,
        logged_at=body.logged_at or datetime.utcnow(),
        note=body.note,
    )
    db.add(log)
    await db.flush()

    result = await db.execute(
        select(FoodLog)
        .options(selectinload(FoodLog.food), selectinload(FoodLog.recipe))
        .where(FoodLog.id == log.id)
    )
    return result.scalar_one()


@router.delete("/{log_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_food_log(
    log_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(FoodLog).where(FoodLog.id == log_id, FoodLog.user_id == current_user.id)
    )
    log = result.scalar_one_or_none()
    if not log:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Log not found")
    await db.delete(log)
    await db.commit()
