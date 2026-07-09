from datetime import datetime
from typing import Literal, Optional

from pydantic import BaseModel, Field


RecipeSource = Literal["url", "image"]
SourceReliability = Literal["high", "medium", "low"]


class RecipeGenerateFromUrlRequest(BaseModel):
    url: str = Field(min_length=8, max_length=2048)


class RecipeGeneratedResponse(BaseModel):
    label: str
    image_url: Optional[str] = None
    cook_time_minutes: Optional[int] = None
    servings: int
    kcal: float
    recipe_text: str
    source_reliability: SourceReliability


class RecipeOptimizeRequest(BaseModel):
    recipe_text: str = Field(min_length=1)
    kcal: float = Field(ge=0)


class RecipeOptimizeResponse(BaseModel):
    recipe_text: str
    kcal: float
    changes: list[str]


class RecipePinRequest(BaseModel):
    pinned: bool


class RecipeCreate(BaseModel):
    label: str = Field(min_length=1, max_length=255)
    image_url: Optional[str] = None
    cook_time_minutes: Optional[int] = Field(default=None, ge=0)
    servings: int = Field(default=1, gt=0)
    kcal: float = Field(ge=0)
    recipe_text: str = Field(min_length=1)
    note: Optional[str] = None
    source: RecipeSource = "url"
    pinned: bool = False


class RecipeUpdate(RecipeCreate):
    pass


class RecipeSummary(BaseModel):
    id: str
    label: str
    name: str
    image_url: Optional[str] = None

    class Config:
        from_attributes = True


class RecipeResponse(BaseModel):
    id: str
    user_id: str
    label: str
    name: str
    pinned: bool
    source: RecipeSource
    image_url: Optional[str] = None
    cook_time_minutes: Optional[int] = None
    servings: int
    kcal: float
    recipe_text: str
    note: Optional[str] = None
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True
