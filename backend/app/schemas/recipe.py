from datetime import datetime
from typing import Literal, Optional

from pydantic import BaseModel, Field, field_validator


AppLocale = str
RecipeSource = Literal["url", "image"]
RecipeNameSource = Literal["AI", "USER"]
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
    dish_name_vi: Optional[str] = Field(default=None, max_length=255)
    dish_name_en: Optional[str] = Field(default=None, max_length=255)
    cuisine: Optional[str] = Field(default=None, max_length=64)
    nutrition_reference: Optional[RecipeNutritionReference] = None
    locale: AppLocale = "vi"


class IdentifyDishResponse(BaseModel):
    dish_name: str
    dish_name_vi: str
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
    original_name: Optional[str] = None
    localized_names: dict[str, str] = Field(default_factory=dict)
    name_source: RecipeNameSource = "AI"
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
    protein_g: Optional[float] = Field(default=None, ge=0)
    carbs_g: Optional[float] = Field(default=None, ge=0)
    fat_g: Optional[float] = Field(default=None, ge=0)
    fiber_g: Optional[float] = Field(default=None, ge=0)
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


class RecipeLocalizationRequest(BaseModel):
    locale: Literal["vi", "en"]


class RecipeLocalizedContentResponse(BaseModel):
    locale: Literal["vi", "en"]
    recipe_text: str
    cached: bool


class RecipeCreate(BaseModel):
    label: str = Field(min_length=1, max_length=255)
    original_name: Optional[str] = Field(default=None, max_length=255)
    localized_names: dict[str, str] = Field(default_factory=dict)
    name_source: Optional[RecipeNameSource] = None
    localized_recipe_texts: dict[str, str] = Field(default_factory=dict)
    image_url: Optional[str] = None
    cook_time_minutes: Optional[int] = Field(default=None, ge=0)
    servings: int = Field(default=1, gt=0)
    kcal: float = Field(ge=0)
    protein_g: Optional[float] = Field(default=None, ge=0)
    carbs_g: Optional[float] = Field(default=None, ge=0)
    fat_g: Optional[float] = Field(default=None, ge=0)
    fiber_g: Optional[float] = Field(default=None, ge=0)
    recipe_text: str = Field(min_length=1)
    note: Optional[str] = None
    source: RecipeSource = "url"
    pinned: bool = False
    ingredient_edits_count: Optional[int] = Field(default=None, ge=0)
    recipe_text_edited: Optional[bool] = None
    recipe_text_delta_chars: Optional[int] = Field(default=None, ge=0)

    @field_validator("localized_names")
    @classmethod
    def validate_localized_names(cls, value: dict[str, str]) -> dict[str, str]:
        if len(value) > 12:
            raise ValueError("localized_names contains too many locales")

        normalized: dict[str, str] = {}
        for locale, name in value.items():
            normalized_locale = locale.strip().lower().split("-")[0]
            normalized_name = name.strip()
            if not normalized_locale or len(normalized_locale) > 10:
                raise ValueError("localized_names contains an invalid locale")
            if not normalized_name or len(normalized_name) > 255:
                raise ValueError("localized_names contains an invalid name")
            normalized[normalized_locale] = normalized_name
        return normalized

    @field_validator("localized_recipe_texts")
    @classmethod
    def validate_localized_recipe_texts(cls, value: dict[str, str]) -> dict[str, str]:
        normalized: dict[str, str] = {}
        for locale, recipe_text in value.items():
            normalized_locale = locale.strip().lower().split("-")[0]
            normalized_text = recipe_text.strip()
            if normalized_locale not in {"vi", "en"}:
                raise ValueError("localized_recipe_texts contains an unsupported locale")
            if not normalized_text or len(normalized_text) > 50_000:
                raise ValueError("localized_recipe_texts contains invalid content")
            normalized[normalized_locale] = normalized_text
        return normalized


class RecipeUpdate(RecipeCreate):
    pass


class RecipeSummary(BaseModel):
    id: str
    label: str
    name: str
    original_name: Optional[str] = None
    localized_names: Optional[dict[str, str]] = None
    name_source: Optional[RecipeNameSource] = None
    image_url: Optional[str] = None

    class Config:
        from_attributes = True


class RecipeResponse(BaseModel):
    id: str
    user_id: str
    label: str
    name: str
    original_name: Optional[str] = None
    localized_names: Optional[dict[str, str]] = None
    name_source: Optional[RecipeNameSource] = None
    localized_recipe_texts: Optional[dict[str, str]] = None
    pinned: bool
    source: RecipeSource
    image_url: Optional[str] = None
    cook_time_minutes: Optional[int] = None
    servings: int
    kcal: float
    protein_g: Optional[float] = None
    carbs_g: Optional[float] = None
    fat_g: Optional[float] = None
    fiber_g: Optional[float] = None
    recipe_text: str
    note: Optional[str] = None
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True
