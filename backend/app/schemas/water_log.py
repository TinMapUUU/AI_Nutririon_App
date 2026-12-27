from datetime import date, datetime
from typing import Optional

from pydantic import BaseModel, ConfigDict, Field


class WaterLogCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    amount_ml: int = Field(gt=0, le=5000)
    logged_at: Optional[datetime] = None
    client_request_id: Optional[str] = Field(default=None, max_length=64)


class WaterLogResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: str
    user_id: str
    amount_ml: int
    logged_at: datetime
    client_request_id: Optional[str] = None
    created_at: datetime


class DailyWaterSummary(BaseModel):
    date: date
    total_ml: int
    goal_ml: int
    logs: list[WaterLogResponse]
