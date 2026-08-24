from typing import Annotated, Literal

from pydantic import BaseModel, Field, field_validator


Tag = Annotated[str, Field(min_length=1, max_length=64)]


class AllergyItem(BaseModel):
    original_text: str = Field(min_length=1, max_length=80)
    normalized_tags: list[Tag] = Field(default_factory=list, max_length=8)


class DietaryRestriction(BaseModel):
    original_text: str = Field(min_length=1, max_length=80)
    normalized_rules: list[Tag] = Field(default_factory=list, max_length=8)


class HealthCondition(BaseModel):
    condition: str = Field(min_length=1, max_length=80)
    notes: str | None = Field(default=None, max_length=240)


class HealthConsideration(BaseModel):
    condition: str
    nutrient: str
    action: Literal["limit", "increase", "monitor"]
    source: str
    confidence: Literal["high", "medium", "low"]


class ScientificRule(BaseModel):
    source_name: str
    source_url: str
    publication_year: int
    nutrient: str
    population: str | None = None
    reference_type: Literal["RDA", "AI", "UL"]
    value: float
    unit: str


class FoodPreference(BaseModel):
    original_text: str = Field(min_length=1, max_length=80)
    normalized_tags: list[Tag] = Field(default_factory=list, max_length=8)


class PersonalizationContext(BaseModel):
    allergies: list[str] = Field(default_factory=list)
    dietary_rules: list[str] = Field(default_factory=list)
    health_conditions: list[str] = Field(default_factory=list)
    food_preferences: list[str] = Field(default_factory=list)
    goal: str | None = None
    unresolved_hard_constraints: list[str] = Field(default_factory=list)

    @field_validator("allergies", "dietary_rules", "health_conditions", "food_preferences", mode="before")
    @classmethod
    def unique_values(cls, value):
        return list(dict.fromkeys(value or []))
