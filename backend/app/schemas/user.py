from pydantic import BaseModel, EmailStr
from datetime import date, datetime
from typing import Optional
from app.models.user import ActivityLevel, Gender, UserGoal


class UserProfileCreate(BaseModel):
    height_cm: Optional[float] = None
    weight_kg: Optional[float] = None
    target_weight_kg: Optional[float] = None
    weekly_goal_kg: Optional[float] = None
    goal: Optional[UserGoal] = None
    activity_level: Optional[ActivityLevel] = None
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
    dob: Optional[date] = None
    gender: Optional[Gender] = None


class UserResponse(BaseModel):
    id: str
    email: str
    name: str
    avatar_url: Optional[str] = None
    dob: Optional[date] = None
    gender: Optional[Gender] = None
    onboarding_completed: bool = False
    created_at: datetime
    profile: Optional[UserProfileResponse] = None

    class Config:
        from_attributes = True


class OnboardingRequest(BaseModel):
    name: str
    dob: Optional[date] = None
    gender: Optional[Gender] = None
    height_cm: Optional[float] = None
    weight_kg: Optional[float] = None
    target_weight_kg: Optional[float] = None
    weekly_goal_kg: Optional[float] = None
    goal: Optional[UserGoal] = None
    activity_level: Optional[ActivityLevel] = None
