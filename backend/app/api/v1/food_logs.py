from fastapi import APIRouter, Depends, Query, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from sqlalchemy.orm import selectinload
from datetime import datetime, date
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User, UserProfile
from app.models.food import Food
from app.models.food_log import FoodLog
from app.schemas.food_log import FoodLogCreate, FoodLogResponse, DailySummary
import uuid

router = APIRouter()


@router.get("/daily", response_model=DailySummary)
async def get_daily_summary(
    log_date: date = Query(default_factory=date.today),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    start = datetime.combine(log_date, datetime.min.time())
    end = datetime.combine(log_date, datetime.max.time())

    result = await db.execute(
        select(FoodLog)
        .options(selectinload(FoodLog.food))
        .where(
            FoodLog.user_id == current_user.id,
            FoodLog.logged_at >= start,
            FoodLog.logged_at <= end,
        )
        .order_by(FoodLog.logged_at)
    )
    logs = result.scalars().all()

    total_calories = sum(l.calories_total for l in logs)
    total_protein = sum(l.protein_total_g for l in logs)
    total_carbs = sum(l.carbs_total_g for l in logs)
    total_fat = sum(l.fat_total_g for l in logs)

    profile_result = await db.execute(select(UserProfile).where(UserProfile.user_id == current_user.id))
    profile = profile_result.scalar_one_or_none()

    return DailySummary(
        date=log_date,
        total_calories=round(total_calories, 1),
        total_protein_g=round(total_protein, 1),
        total_carbs_g=round(total_carbs, 1),
        total_fat_g=round(total_fat, 1),
        calorie_goal=profile.daily_calorie_goal if profile else None,
        logs=logs,
    )


@router.post("/", response_model=FoodLogResponse, status_code=status.HTTP_201_CREATED)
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
