from pydantic import BaseModel
from datetime import datetime
from typing import Optional


class AIScanResult(BaseModel):
    food_name: str
    food_name_vi: Optional[str] = None
    confidence: float
    estimated_quantity_g: float
    calories_per_100g: float
    protein_g: float
    carbs_g: float
    fat_g: float
    alternatives: list[dict] = []


class AIScanResponse(BaseModel):
    scan_id: str
    image_url: str
    result: Optional[AIScanResult] = None
    scanned_at: datetime
    daily_scans_used: int
    daily_scans_limit: int

    class Config:
        from_attributes = True


class ConfirmScanRequest(BaseModel):
    scan_id: str
    food_id: Optional[str] = None
    quantity_g: float
    meal_type: str
    create_log: bool = True