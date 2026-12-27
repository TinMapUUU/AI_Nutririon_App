import re

from pydantic import BaseModel, EmailStr, Field, field_serializer, field_validator
from datetime import date, datetime, timedelta, timezone
from typing import Literal, Optional
from app.models.user import ActivityLevel, Gender, UserGoal
from app.schemas.personalization import FoodPreference, HealthCondition

ActivityType = str
WorkoutStyle = Literal["light", "moderate", "hard", "intense", "interval", "continuous", "mixed"]
WorkoutMinutes = Literal[30, 60, 90, 120, 150]
PHONE_PATTERN = re.compile(r"^(0\d{9,10}|\+84\d{9,10})$")


def validate_phone_number(value: str) -> str:
    normalized = value.strip().replace(" ", "").replace("-", "")
    if not PHONE_PATTERN.fullmatch(normalized):
        raise ValueError("Invalid phone number")
    return normalized


def mask_phone_number(value: str | None) -> str | None:
    if not value:
        return None
    if len(value) <= 6:
        return "***"
    return f"{value[:3]}****{value[-3:]}"


class UserProfileCreate(BaseModel):
    height_cm: Optional[float] = Field(default=None, gt=0, allow_inf_nan=False)
    weight_kg: Optional[float] = Field(default=None, gt=0, allow_inf_nan=False)
    target_weight_kg: Optional[float] = Field(default=None, gt=0, allow_inf_nan=False)
    target_date: Optional[date] = None
    weekly_goal_kg: Optional[float] = Field(default=None, ge=0, allow_inf_nan=False)
    goal: Optional[UserGoal] = None
    activity_level: Optional[ActivityLevel] = None
    activity_type: Optional[list[ActivityType]] = None
    sessions_per_week: Optional[int] = Field(default=None, ge=1, le=7)
    minutes_per_session: Optional[WorkoutMinutes] = None
    workout_style: Optional[WorkoutStyle] = None
    daily_calorie_goal: Optional[int] = Field(default=None, ge=0)
    daily_protein_goal_g: Optional[int] = Field(default=None, ge=0)
    daily_carbs_goal_g: Optional[int] = Field(default=None, ge=0)
    daily_fat_goal_g: Optional[int] = Field(default=None, ge=0)
    cuisine_preferences: Optional[list[str]] = Field(default=None, max_length=12)
    dietary_preferences: Optional[list[str]] = Field(default=None, max_length=20)
    allergies: Optional[list[str]] = Field(default=None, max_length=30)
    health_conditions: Optional[list[HealthCondition]] = Field(default=None, max_length=12)
    food_preferences: Optional[list[FoodPreference]] = Field(default=None, max_length=20)
    has_password: Optional[bool] = False
    password_prompt_count: Optional[int] = Field(default=0, ge=0, le=10)
    password_prompt_last_at: Optional[datetime] = None
    ad_free_scans_used: Optional[int] = Field(default=0, ge=0, le=100)
    daily_water_goal_ml: Optional[int] = Field(default=None, ge=250, le=10000)

    @field_validator("password_prompt_last_at")
    @classmethod
    def validate_password_prompt_last_at(cls, value: Optional[datetime]) -> Optional[datetime]:
        if value is not None:
            now = datetime.now(timezone.utc)
            val_utc = value if value.tzinfo else value.replace(tzinfo=timezone.utc)
            if val_utc > now + timedelta(seconds=60):
                raise ValueError("password_prompt_last_at cannot be in the future")
        return value

    @field_validator("cuisine_preferences", "dietary_preferences", "allergies")
    @classmethod
    def normalize_preferences(cls, value: Optional[list[str]]) -> Optional[list[str]]:
        if value is None:
            return None
        normalized = list(dict.fromkeys(item.strip().lower() for item in value if item.strip()))
        if any(len(item) > 64 for item in normalized):
            raise ValueError("Preference values must be at most 64 characters")
        return normalized


class UserProfileResponse(UserProfileCreate):
    id: str
    user_id: str
    updated_at: datetime

    class Config:
        from_attributes = True


class UserCreate(BaseModel):
    email: EmailStr
    name: str = Field(min_length=2, max_length=100)
    phone: str
    age: Optional[int] = Field(default=None, ge=10, le=100)
    gender: Optional[Gender] = None

    @field_validator("phone")
    @classmethod
    def validate_phone(cls, value: str) -> str:
        return validate_phone_number(value)


class UserResponse(BaseModel):
    id: str
    email: str
    name: str
    avatar_url: Optional[str] = None
    phone: Optional[str] = None
    phone_verified: bool = False
    email_verified: bool = False
    locale: str = "vi"
    dob: Optional[date] = None
    age: Optional[int] = None
    gender: Optional[Gender] = None
    onboarding_completed: bool = False
    created_at: datetime
    profile: Optional[UserProfileResponse] = None

    @field_serializer("phone")
    def serialize_phone(self, value: Optional[str]) -> Optional[str]:
        return mask_phone_number(value)

    class Config:
        from_attributes = True


class OnboardingRequest(BaseModel):
    name: str = Field(min_length=2, max_length=100)
    phone: Optional[str] = None
    age: Optional[int] = Field(default=None, ge=10, le=100)
    gender: Optional[Gender] = None
    height_cm: Optional[float] = Field(default=None, gt=0, allow_inf_nan=False)
    weight_kg: Optional[float] = Field(default=None, gt=0, allow_inf_nan=False)
    target_weight_kg: Optional[float] = Field(default=None, gt=0, allow_inf_nan=False)
    target_date: Optional[date] = None
    weekly_goal_kg: Optional[float] = Field(default=None, ge=0, allow_inf_nan=False)
    goal: Optional[UserGoal] = None
    activity_level: Optional[ActivityLevel] = None
    activity_type: Optional[list[ActivityType]] = None
    sessions_per_week: Optional[int] = Field(default=None, ge=1, le=7)
    minutes_per_session: Optional[WorkoutMinutes] = None
    workout_style: Optional[WorkoutStyle] = None

    @field_validator("phone")
    @classmethod
    def validate_optional_phone(cls, value: Optional[str]) -> Optional[str]:
        return validate_phone_number(value) if value else value


class UserProfileUpdate(UserProfileCreate):
    age: Optional[int] = Field(default=None, ge=10, le=100)
    locale: Optional[str] = Field(default=None, min_length=2, max_length=10)


class WeightGoalRequest(BaseModel):
    height_cm: Optional[float] = Field(default=None, gt=0, allow_inf_nan=False)
    weight_kg: float = Field(gt=0, allow_inf_nan=False)
    target_weight_kg: Optional[float] = Field(default=None, gt=0, allow_inf_nan=False)
    target_date: Optional[date] = None
    weekly_goal_kg: Optional[float] = Field(default=None, ge=0, allow_inf_nan=False)
    goal: UserGoal
    activity_level: ActivityLevel
    activity_type: Optional[list[ActivityType]] = None
    sessions_per_week: Optional[int] = Field(default=None, ge=1, le=7)
    minutes_per_session: Optional[WorkoutMinutes] = None
    workout_style: Optional[WorkoutStyle] = None


class DeadlineValidationRequest(BaseModel):
    current_weight_kg: float = Field(gt=0, allow_inf_nan=False)
    target_weight_kg: float = Field(gt=0, allow_inf_nan=False)
    weekly_goal_kg: float = Field(ge=0, allow_inf_nan=False)
    deadline_date: date
    goal: UserGoal


class DeadlineValidationResponse(BaseModel):
    is_valid: bool
    min_weeks: int
    actual_weeks: float
    actual_weekly_rate: float
    suggested_deadline: date
    warning_level: Literal["safe", "warning", "danger"]
    warning_message: Optional[str] = None


class WeightGoalResponse(BaseModel):
    id: str
    user_id: str
    current_weight_kg: float
    target_weight_kg: Optional[float] = None
    target_date: Optional[date] = None
    goal: UserGoal
    activity_level: ActivityLevel
    weekly_rate_kg: float
    bmr: float
    tdee: float
    daily_calorie_goal: int
    protein_g: int
    fat_g: int
    carb_g: int
    is_feasible: bool
    suggested_target_date: Optional[date] = None
    is_active: bool
    calculated_at: datetime

    class Config:
        from_attributes = True


class WeightGoalRecommendationResponse(BaseModel):
    bmr: float
    tdee: float
    daily_calorie_goal: int
    protein_g: int
    fat_g: int
    carb_g: int
    weekly_rate_kg: float
    is_feasible: bool
    suggested_target_date: Optional[date] = None
    warning_message: Optional[str] = None
    warnings: list[str] = Field(default_factory=list)
    recommended_floor: int = 1200
    is_provisional: bool = False

    class Config:
        from_attributes = True
