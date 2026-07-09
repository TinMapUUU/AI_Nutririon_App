from fastapi import APIRouter, Depends, Query, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from sqlalchemy.orm import selectinload
from datetime import date as date_type, datetime, time, timedelta, timezone
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User, UserProfile
from app.models.food import Food
from app.models.food_log import FoodLog
from app.models.recipe import Recipe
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

    result = await db.execute(
        select(FoodLog)
        .options(selectinload(FoodLog.food), selectinload(FoodLog.recipe))
        .where(
            FoodLog.user_id == current_user.id,
            FoodLog.logged_at >= start,
            FoodLog.logged_at < end,
        )
        .order_by(FoodLog.logged_at)
    )
    logs = result.scalars().all()

    profile_result = await db.execute(
        select(UserProfile.daily_calorie_goal).where(UserProfile.user_id == current_user.id)
    )
    calorie_goal = profile_result.scalar_one_or_none()

    return DailySummary(
        date=target_date,
        total_calories=round(float(total_calories), 1),
        total_protein_g=round(float(total_protein), 1),
        total_carbs_g=round(float(total_carbs), 1),
        total_fat_g=round(float(total_fat), 1),
        calorie_goal=calorie_goal,
        logs=logs,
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
