from datetime import date, datetime
from typing import Any, Literal

from pydantic import BaseModel, ConfigDict, Field


NutrientUnit = Literal["g", "mg", "ug"]
BasisUnit = Literal["g", "ml"]


class NutrientAmount(BaseModel):
    amount: float = Field(ge=0)
    unit: NutrientUnit
    basis_amount: Literal[100] = 100
    basis_unit: BasisUnit
    source: str = Field(min_length=1, max_length=120)


class NutrientTotal(BaseModel):
    key: str
    amount: float = Field(ge=0)
    unit: NutrientUnit
    source: str


class DailyMicronutrients(BaseModel):
    date: date
    coverage_ratio: float = Field(ge=0, le=1)
    covered_logs: int = Field(ge=0)
    total_logs: int = Field(ge=0)
    nutrients: list[NutrientTotal]
    disclaimer: str


class MicronutrientPanel(BaseModel):
    basis_label: str
    nutrients: list[NutrientTotal]
    disclaimer: str


class CoachInsight(BaseModel):
    date: date
    status: Literal["no_data", "on_track", "attention"]
    headline: str
    observations: list[str]
    next_actions: list[str]
    based_on: list[str]


class WeeklyNutritionReport(BaseModel):
    week_start: date
    week_end: date
    days_logged: int
    average_calories: float
    average_protein_g: float
    average_carbs_g: float
    average_fat_g: float
    average_fiber_g: float
    days_within_calorie_target: int
    micronutrient_coverage_ratio: float = Field(ge=0, le=1)
    note: str


class PersonalizedMealSuggestion(BaseModel):
    food_id: str
    name: str
    quantity_g: float = Field(gt=0)
    calories: float = Field(ge=0)
    protein_g: float = Field(ge=0)
    carbs_g: float = Field(ge=0)
    fat_g: float = Field(ge=0)
    cuisine: str | None = None
    source: str


class PersonalizedMealSuggestions(BaseModel):
    date: date
    target_calories: float = Field(ge=0)
    suggestions: list[PersonalizedMealSuggestion]
    disclaimer: str


class TrendDayPoint(BaseModel):
    date: date
    calories: float = Field(ge=0)
    calorie_goal: int | None = None
    protein_g: float = Field(ge=0)
    carbs_g: float = Field(ge=0)
    fat_g: float = Field(ge=0)
    water_ml: int = Field(ge=0)
    water_goal_ml: int = Field(ge=0)
    goal_hit: bool


class NutritionTrendsResponse(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    from_date: date = Field(alias="from")
    to_date: date = Field(alias="to")
    timezone: str
    days: list[TrendDayPoint]


class CoachMessageResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: str
    request_id: str | None = None
    role: str
    content: str
    metadata_json: dict[str, Any] | None = None
    created_at: datetime


class CoachHistoryResponse(BaseModel):
    messages: list[CoachMessageResponse]
