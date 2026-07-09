from datetime import date, datetime
from typing import Optional

from pydantic import BaseModel, Field

from app.models.food_log import MealType
from app.schemas.food import FoodResponse
from app.schemas.recipe import RecipeSummary


class FoodLogCreate(BaseModel):
    food_id: str
    quantity_g: float = Field(gt=0)
    meal_type: MealType
    logged_at: Optional[datetime] = None
    note: Optional[str] = Field(default=None, max_length=500)


class FoodLogResponse(BaseModel):
    id: str
    user_id: str
    food_id: Optional[str] = None
    recipe_id: Optional[str] = None
    quantity_g: float
    servings_logged: Optional[float] = None
    meal_type: MealType
    calories_total: float
    protein_total_g: float
    carbs_total_g: float
    fat_total_g: float
    image_url: Optional[str] = None
    note: Optional[str] = None
    logged_at: datetime
    created_at: datetime
    food: Optional[FoodResponse] = None
    recipe: Optional[RecipeSummary] = None

    class Config:
        from_attributes = True


class DailySummary(BaseModel):
    date: date
    total_calories: float
    total_protein_g: float
    total_carbs_g: float
    total_fat_g: float
    calorie_goal: Optional[int] = None
    logs: list[FoodLogResponse]


class DateWithLogStats(BaseModel):
    date: date
    total_calories: float
    calorie_goal: Optional[int] = None
    ratio: float


class DatesWithLogsResponse(BaseModel):
    dates: list[DateWithLogStats]


class LogFromRecipeRequest(BaseModel):
    recipe_id: str
    servings_logged: float = Field(default=1.0, gt=0)
    meal_type: MealType
    logged_at: Optional[datetime] = None
    note: Optional[str] = Field(default=None, max_length=500)
