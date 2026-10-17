from datetime import date, datetime
from typing import Any, Literal

from pydantic import BaseModel, ConfigDict, Field

from app.schemas.personalization import FoodPreference, HealthCondition
from app.schemas.recommendation import CoachAppliedConstraint, CoachClientRecommendation


MealContext = Literal["breakfast", "lunch", "dinner", "snack", "unknown"]
CoachIntent = Literal[
    "allergy_query",
    "meal_history",
    "meal_recommendation",
    "nutrient_history",
    "recipe_optimization",
    "profile_query",
    "general_nutrition",
]


class CoreConstraint(BaseModel):
    original_text: str
    normalized_key: str


class TodayNutritionSummary(BaseModel):
    date: date
    calories: float = Field(ge=0)
    protein_g: float = Field(ge=0)
    carbs_g: float = Field(ge=0)
    fat_g: float = Field(ge=0)
    fiber_g: float = Field(ge=0)
    is_stale: bool = False
    calculated_at: datetime | None = None


class NutritionGoalSummary(BaseModel):
    goal: str | None = None
    calories: float | None = Field(default=None, ge=0)
    protein_g: float | None = Field(default=None, ge=0)
    carbs_g: float | None = Field(default=None, ge=0)
    fat_g: float | None = Field(default=None, ge=0)
    tdee: float | None = Field(default=None, ge=0)
    bmr: float | None = Field(default=None, ge=0)
    target_date: date | None = None
    target_weight_kg: float | None = Field(default=None, ge=0)
    current_weight_kg: float | None = Field(default=None, ge=0)
    remaining_calories: float | None = None
    is_provisional: bool = False


class ConversationState(BaseModel):
    temporary_preferences: list[str] = Field(default_factory=list, max_length=12)
    temporary_avoidances: list[str] = Field(default_factory=list, max_length=12)
    rejected_recommendation_ids: list[str] = Field(default_factory=list, max_length=12)
    meal_context: MealContext = "unknown"
    last_recommendation_ids: list[str] = Field(default_factory=list, max_length=12)
    health_warnings_shown: list[str] = Field(default_factory=list, max_length=12)
    updated_at: datetime


class CoreUserNutritionContext(BaseModel):
    user_id: str = Field(exclude=True)
    locale: str
    goal: NutritionGoalSummary | None = None
    allergies: list[CoreConstraint] = Field(default_factory=list)
    dietary_rules: list[CoreConstraint] = Field(default_factory=list)
    health_conditions: list[HealthCondition] = Field(default_factory=list)
    food_preferences: list[FoodPreference] = Field(default_factory=list)
    today_nutrition: TodayNutritionSummary
    scan_confidence: float | None = None
    conversation_state: ConversationState
    age: int | None = None
    gender: str | None = None
    tdee: float | None = Field(default=None, ge=0)
    bmr: float | None = Field(default=None, ge=0)
    target_date: date | None = None
    target_weight_kg: float | None = Field(default=None, ge=0)
    current_weight_kg: float | None = Field(default=None, ge=0)
    remaining_calories: float | None = None
    is_provisional: bool = False


class CoachModelResponse(BaseModel):
    answer: str = Field(min_length=1, max_length=1800)
    recommendations: list[CoachClientRecommendation] = Field(default_factory=list, max_length=5)
    applied_constraints: list[CoachAppliedConstraint] = Field(default_factory=list, max_length=12)
    quick_replies: list[str] = Field(default_factory=list, max_length=6)
    confidence: Literal["high", "medium", "low"] = "low"
    disclaimer_required: bool = False


class CoachToolCall(BaseModel):
    call_id: str
    name: str
    arguments: dict[str, Any] = Field(default_factory=dict)


class CoachProviderTurn(BaseModel):
    response: CoachModelResponse | None = None
    tool_calls: list[CoachToolCall] = Field(default_factory=list)
    assistant_message: dict[str, Any] | None = None
    input_tokens: int | None = None
    output_tokens: int | None = None


class ToolTrace(BaseModel):
    name: str
    latency_ms: int
    success: bool
    cache_hit: bool = False


class CoachTrace(BaseModel):
    model_config = ConfigDict(protected_namespaces=())

    trace_id: str
    context_used: list[str]
    tool_calls: list[ToolTrace] = Field(default_factory=list)
    safety_result: str
    reason_codes: list[str] = Field(default_factory=list)
    applied_constraint_types: list[str] = Field(default_factory=list)
    applied_constraint_count: int = 0
    prompt_version: str
    context_schema_version: str
    tool_schema_version: str
    safety_rule_version: str
    model_version: str
    feature_flag_variant: str
    safety_retry_count: int = 0
    safety_fallback_used: bool = False
    total_latency_ms: int | None = None
    context_latency_ms: int | None = None
    input_tokens: int | None = None
    output_tokens: int | None = None
