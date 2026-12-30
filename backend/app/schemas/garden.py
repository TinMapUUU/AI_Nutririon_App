from datetime import date, datetime
from typing import Optional

from pydantic import BaseModel, ConfigDict, Field


class AchievementResponse(BaseModel):
    achievement_code: str
    unlocked_at: datetime
    claimed_at: Optional[datetime] = None
    xp_reward: int = 0


class GardenStateResponse(BaseModel):
    current_streak: int
    longest_streak: int
    last_qualified_date: Optional[date] = None
    growth_stage: int
    xp_points: int
    balanced_nutrition_days: int = 0
    hydration_bonus_days: int = 0
    active_theme: str
    achievements: list[AchievementResponse]


class UpdateGardenThemeRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    theme: str = Field(min_length=1, max_length=64)


class ClaimMilestoneRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    achievement_code: str = Field(min_length=1, max_length=64)


class ClaimMilestoneResponse(BaseModel):
    achievement_code: str
    claimed_at: datetime
    xp_awarded: int
    xp_points: int
    growth_stage: int
    already_claimed: bool
