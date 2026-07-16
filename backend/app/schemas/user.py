from pydantic import BaseModel, EmailStr, Field
from datetime import date, datetime
from typing import Literal, Optional
from app.models.user import ActivityLevel, Gender, UserGoal

ActivityType = Literal["gym", "running", "swimming", "sports", "walking", "other"]
WorkoutStyle = Literal["interval", "continuous", "mixed"]
WorkoutMinutes = Literal[30, 60, 90, 120, 150]


class UserProfileCreate(BaseModel):
    height_cm: Optional[float] = None
    weight_kg: Optional[float] = None
    target_weight_kg: Optional[float] = None
    target_date: Optional[date] = None
    weekly_goal_kg: Optional[float] = None
    goal: Optional[UserGoal] = None
    activity_level: Optional[ActivityLevel] = None
    activity_type: Optional[list[ActivityType]] = None
    sessions_per_week: Optional[int] = Field(default=None, ge=1, le=7)
    minutes_per_session: Optional[WorkoutMinutes] = None
    workout_style: Optional[WorkoutStyle] = None
    daily_calorie_goal: Optional[int] = None
    daily_protein_goal_g: Optional[int] = None
    daily_carbs_goal_g: Optional[int] = None
    daily_fat_goal_g: Optional[int] = None


class UserProfileResponse(UserProfileCreate):
    id: str
    user_id: str
    updated_at: datetime

    class Config:
        from_attributes = True


class UserCreate(BaseModel):
    email: EmailStr
    name: str
    age: Optional[int] = Field(default=None, ge=10, le=100)
    gender: Optional[Gender] = None


class UserResponse(BaseModel):
    id: str
    email: str
    name: str
    avatar_url: Optional[str] = None
    dob: Optional[date] = None
    age: Optional[int] = None
    gender: Optional[Gender] = None
    onboarding_completed: bool = False
    created_at: datetime
    profile: Optional[UserProfileResponse] = None

    class Config:
        from_attributes = True


class OnboardingRequest(BaseModel):
    name: str
    age: Optional[int] = Field(default=None, ge=10, le=100)
    gender: Optional[Gender] = None
    height_cm: Optional[float] = None
    weight_kg: Optional[float] = None
    target_weight_kg: Optional[float] = None
    target_date: Optional[date] = None
    weekly_goal_kg: Optional[float] = None
    goal: Optional[UserGoal] = None
    activity_level: Optional[ActivityLevel] = None
    activity_type: Optional[list[ActivityType]] = None
    sessions_per_week: Optional[int] = Field(default=None, ge=1, le=7)
    minutes_per_session: Optional[WorkoutMinutes] = None
    workout_style: Optional[WorkoutStyle] = None


class UserProfileUpdate(UserProfileCreate):
    age: Optional[int] = Field(default=None, ge=10, le=100)


class WeightGoalRequest(BaseModel):
    height_cm: Optional[float] = None
    weight_kg: float
    target_weight_kg: Optional[float] = None
    target_date: Optional[date] = None
    weekly_goal_kg: Optional[float] = None
    goal: UserGoal
    activity_level: ActivityLevel
    activity_type: Optional[list[ActivityType]] = None
    sessions_per_week: Optional[int] = Field(default=None, ge=1, le=7)
    minutes_per_session: Optional[WorkoutMinutes] = None
    workout_style: Optional[WorkoutStyle] = None


class DeadlineValidationRequest(BaseModel):
    current_weight_kg: float
    target_weight_kg: float
    weekly_goal_kg: float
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
