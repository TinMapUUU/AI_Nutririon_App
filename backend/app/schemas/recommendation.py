from datetime import date as Date
from typing import Annotated, Literal

from pydantic import AliasChoices, BaseModel, Field


SessionTag = Annotated[str, Field(min_length=1, max_length=64)]


class NutritionValues(BaseModel):
    calories: float = Field(ge=0)
    protein_g: float = Field(ge=0)
    carbs_g: float = Field(ge=0)
    fat_g: float = Field(ge=0)
    fiber_g: float = Field(ge=0)


class NextMealTarget(NutritionValues):
    remaining_meals: int = Field(ge=1, le=4)
    priority_nutrients: list[str]


class ContextSummary(BaseModel):
    priority_nutrients: list[str]
    watch_nutrients: list[str]


class AppliedPersonalization(BaseModel):
    hard_constraints: list[str]
    allergies: list[str]
    diet_rules: list[str]
    health_considerations: list[str]
    preferences: list[str]
    preference_tags: list[str]
    session_constraints: list[str]


class RecommendationItem(BaseModel):
    id: str
    name: str
    serving_label: str
    nutrition: NutritionValues
    score: float = Field(ge=0, le=100)
    score_breakdown: dict[str, float]
    reason_codes: list[str]
    reasons: list[str]
    why: list[str]
    adjustments: list[str]
    ingredient_tags: list[str]
    source: Literal["food_database_vn"] = "food_database_vn"


class RecommendationResult(BaseModel):
    date: Date
    meal_context: str
    target: NextMealTarget
    context_summary: ContextSummary
    recommendations: list[RecommendationItem]
    applied_personalization: AppliedPersonalization
    safety_notices: list[str]
    data_confidence: Literal["low", "medium", "high"]
    based_on: list[str]


class CoachSessionContext(BaseModel):
    include_tags: list[SessionTag] = Field(default_factory=list, max_length=12)
    exclude_tags: list[SessionTag] = Field(default_factory=list, max_length=12)
    last_recommendation_ids: list[SessionTag] = Field(default_factory=list, max_length=12)
    meal_context: Literal["breakfast", "lunch", "dinner", "snack", "unknown"] | None = None


class CoachChatRequest(BaseModel):
    message: str = Field(min_length=1, max_length=500)
    date: Date | None = None
    session: CoachSessionContext = Field(default_factory=CoachSessionContext)
    request_id: str | None = Field(
        default=None,
        min_length=8,
        max_length=128,
        validation_alias=AliasChoices("request_id", "requestId", "message_id", "messageId"),
    )


class CoachClientRecommendation(BaseModel):
    id: str | None = None
    name: str
    reason: str
    personalized_because: list[str] = Field(default_factory=list)


class CoachAppliedConstraint(BaseModel):
    type: Literal["allergy", "diet", "health", "goal", "preference", "temporary"]
    label: str


class CoachChatResponse(BaseModel):
    answer: str
    result: RecommendationResult
    session: CoachSessionContext
    offer_profile_save: list[str] = Field(default_factory=list)
    recommendations: list[CoachClientRecommendation] = Field(default_factory=list)
    applied_constraints: list[CoachAppliedConstraint] = Field(default_factory=list)
    quick_replies: list[str] = Field(default_factory=list, max_length=6)
    confidence: Literal["high", "medium", "low"] = "low"
    disclaimer_required: bool = False
