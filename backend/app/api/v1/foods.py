from fastapi import APIRouter, Depends, Query, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, or_
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User
from app.models.food import Food
from app.schemas.food import FoodCreate, FoodResponse, FoodSearchResult
import uuid

router = APIRouter()


@router.get("/search", response_model=list[FoodSearchResult])
async def search_foods(
    q: str = Query(..., min_length=1, max_length=100),
    limit: int = Query(20, ge=1, le=50),
    db: AsyncSession = Depends(get_db),
    _: User = Depends(get_current_user),
):
    result = await db.execute(
        select(Food)
        .where(
            or_(
                Food.name.ilike(f"%{q}%"),
                Food.name_vi.ilike(f"%{q}%"),
            )
        )
        .limit(limit)
    )
    return result.scalars().all()


@router.get("/barcode/{barcode}", response_model=FoodResponse)
async def get_food_by_barcode(
    barcode: str,
    db: AsyncSession = Depends(get_db),
    _: User = Depends(get_current_user),
):
    result = await db.execute(select(Food).where(Food.barcode == barcode))
    food = result.scalar_one_or_none()
    if not food:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Food not found")
    return food


@router.get("/{food_id}", response_model=FoodResponse)
async def get_food(
    food_id: str,
    db: AsyncSession = Depends(get_db),
    _: User = Depends(get_current_user),
):
    result = await db.execute(select(Food).where(Food.id == food_id))
    food = result.scalar_one_or_none()
    if not food:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Food not found")
    return food


@router.post("/", response_model=FoodResponse, status_code=status.HTTP_201_CREATED)
async def create_food(
    body: FoodCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    food = Food(id=str(uuid.uuid4()), created_by=current_user.id, **body.model_dump())
    db.add(food)
    await db.flush()
    await db.refresh(food)
    return food
