from pydantic import BaseModel, Field
from typing import Literal


ActivityIntensity = Literal["light", "moderate", "hard", "intense"]


class ActivityCalculationRequest(BaseModel):
    activity_name: str = Field(min_length=1, max_length=120)
    intensity: ActivityIntensity = "moderate"
    sessions_per_week: int = Field(ge=0, le=7)
    minutes_per_session: int = Field(ge=0, le=600)
    weight_kg: float = Field(gt=0, le=500, allow_inf_nan=False)
    bmr: float = Field(gt=0, le=10000, allow_inf_nan=False)


class BMRRequest(BaseModel):
    gender: Literal["male", "female", "other"]
    weight_kg: float = Field(gt=0, le=500, allow_inf_nan=False)
    height_cm: float = Field(gt=0, le=300, allow_inf_nan=False)
    age: int = Field(gt=0, le=120)


class BMRResponse(BaseModel):
    bmr: float


class ActivityCalculationResponse(BaseModel):
    activity_name: str
    met_base: float
    intensity_multiplier: float
    met_final: float
    calories_session: float
    eeedaily: float
    tdee: float
    source: Literal["local", "ai", "sedentary"]
