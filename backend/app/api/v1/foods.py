from fastapi import APIRouter, Depends, Query, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import case, select, or_
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User
from app.models.food import Food, FoodDatabaseVN, FoodSource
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
    query = q.strip()
    if not query:
        return []

    pattern = f"%{query}%"
    results: list[FoodSearchResult] = []
    included_vn_food_ids: set[int] = set()

    foods_result = await db.execute(
        select(Food)
        .where(
            or_(
                Food.name.ilike(pattern),
                Food.name_vi.ilike(pattern),
            )
        )
        .order_by(
            case((Food.source == FoodSource.VN_DATABASE, 0), else_=1),
            Food.name_vi,
            Food.name,
        )
        .limit(limit)
    )
    for food in foods_result.scalars().all():
        if food.vn_food_id is not None:
            included_vn_food_ids.add(food.vn_food_id)
        results.append(_food_to_search_result(food))

    if len(results) >= limit:
        return results[:limit]

    vn_result = await db.execute(
        select(FoodDatabaseVN)
        .where(
            FoodDatabaseVN.is_active.is_(True),
            or_(
                FoodDatabaseVN.name_vi.ilike(pattern),
                FoodDatabaseVN.name_en.ilike(pattern),
            ),
        )
        .order_by(FoodDatabaseVN.name_vi)
        .limit(min(100, max(limit * 2, limit + len(included_vn_food_ids))))
    )
    for vn_food in vn_result.scalars().all():
        if vn_food.id in included_vn_food_ids:
            continue
        results.append(_vn_food_to_search_result(vn_food))
        if len(results) >= limit:
            break

    return results


def _food_to_search_result(food: Food) -> FoodSearchResult:
    return FoodSearchResult(
        id=food.id,
        name=food.name,
        name_vi=food.name_vi,
        calories_per_100g=food.calories_per_100g,
        protein_g=food.protein_g,
        carbs_g=food.carbs_g,
        fat_g=food.fat_g,
        serving_size_g=food.serving_size_g,
        source=food.source.value,
    )


def _vn_food_to_search_result(food: FoodDatabaseVN) -> FoodSearchResult:
    return FoodSearchResult(
        id=f"vn-{food.id}",
        name=food.name_en or food.name_vi,
        name_vi=food.name_vi,
        calories_per_100g=food.calories_per_100g,
        protein_g=food.protein_g,
        carbs_g=food.carbs_g,
        fat_g=food.fat_g,
        serving_size_g=food.serving_size_g,
        source="food_database_vn",
    )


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
