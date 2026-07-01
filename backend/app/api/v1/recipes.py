from fastapi import APIRouter, Depends, Query, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, or_
from pydantic import BaseModel
from typing import Optional
from datetime import datetime
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.food import CuisineType
from app.models.user import User
from app.models.recipe import Recipe
import uuid

router = APIRouter()


class RecipeCreate(BaseModel):
    title: str
    description: Optional[str] = None
    instructions: Optional[str] = None
    ingredients: Optional[list[dict]] = None
    servings: int = 1
    cuisine_type: Optional[CuisineType] = None
    tags: Optional[list] = None
    prep_time_min: Optional[int] = None
    cook_time_min: Optional[int] = None
    image_url: Optional[str] = None
    is_public: bool = False


class RecipeResponse(BaseModel):
    id: str
    user_id: str
    title: str
    description: Optional[str] = None
    instructions: Optional[str] = None
    ingredients: Optional[list[dict]] = None
    servings: int
    cuisine_type: Optional[CuisineType] = None
    tags: Optional[list] = None
    prep_time_min: Optional[int] = None
    cook_time_min: Optional[int] = None
    image_url: Optional[str] = None
    nutrition_per_serving: Optional[dict] = None
    is_public: bool
    created_at: datetime

    class Config:
        from_attributes = True


@router.get("/", response_model=list[RecipeResponse])
async def list_recipes(
    q: Optional[str] = Query(None),
    limit: int = Query(20, ge=1, le=50),
    offset: int = Query(0, ge=0),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    query = select(Recipe).where(Recipe.user_id == current_user.id)
    if q:
        query = query.where(Recipe.title.ilike(f"%{q}%"))
    query = query.order_by(Recipe.created_at.desc()).limit(limit).offset(offset)
    result = await db.execute(query)
    return result.scalars().all()


@router.post("/", response_model=RecipeResponse, status_code=status.HTTP_201_CREATED)
async def create_recipe(
    body: RecipeCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    recipe = Recipe(id=str(uuid.uuid4()), user_id=current_user.id, **body.model_dump())
    db.add(recipe)
    await db.flush()
    await db.refresh(recipe)
    return recipe


@router.get("/{recipe_id}", response_model=RecipeResponse)
async def get_recipe(
    recipe_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(Recipe).where(
            Recipe.id == recipe_id,
            or_(Recipe.user_id == current_user.id, Recipe.is_public == True),
        )
    )
    recipe = result.scalar_one_or_none()
    if not recipe:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Recipe not found")
    return recipe


@router.put("/{recipe_id}", response_model=RecipeResponse)
async def update_recipe(
    recipe_id: str,
    body: RecipeCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(Recipe).where(Recipe.id == recipe_id, Recipe.user_id == current_user.id)
    )
    recipe = result.scalar_one_or_none()
    if not recipe:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Recipe not found")
    for field, value in body.model_dump(exclude_none=True).items():
        setattr(recipe, field, value)
    await db.flush()
    await db.refresh(recipe)
    return recipe


@router.delete("/{recipe_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_recipe(
    recipe_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(Recipe).where(Recipe.id == recipe_id, Recipe.user_id == current_user.id)
    )
    recipe = result.scalar_one_or_none()
    if not recipe:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Recipe not found")
    await db.delete(recipe)
