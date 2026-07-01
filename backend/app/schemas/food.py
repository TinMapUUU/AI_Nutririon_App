from pydantic import BaseModel
from datetime import datetime
from typing import Optional
from app.models.food import CuisineType, FoodSource


class FoodBase(BaseModel):
    name: str
    name_vi: Optional[str] = None
    cuisine_type: Optional[CuisineType] = None
    calories_per_100g: float
    protein_g: float = 0.0
    carbs_g: float = 0.0
    fat_g: float = 0.0
    fiber_g: float = 0.0
    sugar_g: float = 0.0
    sodium_mg: float = 0.0
    serving_size_g: float = 100.0
    barcode: Optional[str] = None
    vn_food_id: Optional[int] = None
    image_url: Optional[str] = None


class FoodCreate(FoodBase):
    source: FoodSource = FoodSource.USER_CREATED


class FoodResponse(FoodBase):
    id: str
    source: FoodSource
    is_verified: bool
    created_by: Optional[str] = None
    created_at: datetime

    class Config:
        from_attributes = True


class FoodSearchResult(BaseModel):
    id: str
    name: str
    name_vi: Optional[str] = None
    cuisine_type: Optional[CuisineType] = None
    calories_per_100g: float
    protein_g: float
    carbs_g: float
    fat_g: float
    serving_size_g: float
    image_url: Optional[str] = None

    class Config:
        from_attributes = True
