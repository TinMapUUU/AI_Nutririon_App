from pydantic import BaseModel, ConfigDict
from datetime import datetime
from typing import Optional


class AIScanResult(BaseModel):
    food_name: str
    food_name_vi: Optional[str] = None
    confidence: float
    estimated_quantity_g: float
    serving_size_g: Optional[float] = None
    calories_per_100g: float
    protein_g: float
    carbs_g: float
    fat_g: float
    vitamins: dict | None = None
    minerals: dict | None = None
    alternatives: list[dict] = []


class AIScanResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True, protected_namespaces=())

    scan_id: str
    image_url: str
    model_used: str
    vn_food_id: Optional[int] = None
    result: Optional[AIScanResult] = None
    scanned_at: datetime
    daily_scans_used: int
    daily_scans_limit: int


class ConfirmScanRequest(BaseModel):
    scan_id: str
    food_id: Optional[str] = None
    quantity_g: float
    meal_type: str
    logged_at: Optional[datetime] = None
    create_log: bool = True
