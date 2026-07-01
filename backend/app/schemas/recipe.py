from datetime import datetime
from typing import Optional

from pydantic import BaseModel, Field


class RecipeCreate(BaseModel):
    title: str = Field(min_length=1, max_length=255)
    description: Optional[str] = None
    instructions: Optional[str] = None
    ingredients: Optional[list[dict]] = None
    servings: int = Field(default=1, ge=1)
    prep_time_min: Optional[int] = Field(default=None, ge=0)
    cook_time_min: Optional[int] = Field(default=None, ge=0)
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
    prep_time_min: Optional[int] = None
    cook_time_min: Optional[int] = None
    image_url: Optional[str] = None
    nutrition_per_serving: Optional[dict] = None
    is_public: bool
    created_at: datetime

    class Config:
        from_attributes = True
