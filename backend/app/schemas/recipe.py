from datetime import datetime
from typing import Literal, Optional

from pydantic import BaseModel, Field


AppLocale = Literal["vi", "en"]
RecipeSource = Literal["url", "image"]
SourceReliability = Literal["high", "medium", "low"]
RecipeImageCategory = Literal["meal", "drink", "snack", "ingredient", "not_food"]


class RecipeGenerateFromUrlRequest(BaseModel):
    url: str = Field(min_length=8, max_length=2048)
    locale: AppLocale = "vi"


class RecipeNutritionReference(BaseModel):
    source: str
    dish_name: str
    dish_name_en: Optional[str] = None
    vn_food_id: Optional[int] = None
    pth_class_index: Optional[int] = None
    serving_size_g: float = Field(gt=0)
    calories_per_100g: float = Field(ge=0)
    calories_per_serving: float = Field(ge=0)
    protein_g: float = Field(ge=0)
    carbs_g: float = Field(ge=0)
    fat_g: float = Field(ge=0)


class RecipeGenerateFromNameRequest(BaseModel):
    dish_name: str = Field(min_length=1, max_length=255)
    cuisine: Optional[str] = Field(default=None, max_length=64)
    nutrition_reference: Optional[RecipeNutritionReference] = None
    locale: AppLocale = "vi"


class IdentifyDishResponse(BaseModel):
    dish_name: str
    dish_name_en: str
    cuisine: str
    category: RecipeImageCategory
    confidence: float
    recognition_source: str = "gpt4o"
    alternatives: list[str] = Field(default_factory=list)
    image_data_url: str
    nutrition_reference: Optional[RecipeNutritionReference] = None


class RecipeGeneratedIngredient(BaseModel):
    name: str
    amount: Optional[str] = None
    unit: Optional[str] = None
    is_required: bool = True


class RecipeGeneratedResponse(BaseModel):
    label: str
    dish_name_vi: Optional[str] = None
    dish_name_en: Optional[str] = None
    cuisine: Optional[str] = None
    category: Optional[RecipeImageCategory] = None
    low_confidence: bool = False
    alternatives: list[str] = Field(default_factory=list)
    image_url: Optional[str] = None
    cook_time_minutes: Optional[int] = None
    servings: int
    kcal: float
    ingredients: list[RecipeGeneratedIngredient] = Field(default_factory=list)
    recipe_text: str
    source_reliability: SourceReliability


class RecipeOptimizeRequest(BaseModel):
    recipe_text: str = Field(min_length=1)
    kcal: float = Field(ge=0)
    servings: int = Field(default=1, gt=0)
    ingredients: list[RecipeGeneratedIngredient] = Field(default_factory=list)
    locale: AppLocale = "vi"


class RecipeOptimizeResponse(BaseModel):
    recipe_text: str
    kcal: float
    ingredients: list[RecipeGeneratedIngredient] = Field(default_factory=list)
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
    ingredient_edits_count: Optional[int] = Field(default=None, ge=0)
    recipe_text_edited: Optional[bool] = None
    recipe_text_delta_chars: Optional[int] = Field(default=None, ge=0)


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
