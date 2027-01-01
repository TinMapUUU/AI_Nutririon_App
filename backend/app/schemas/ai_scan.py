import math

from pydantic import BaseModel, ConfigDict, Field, field_validator
from datetime import datetime
from typing import Literal, Optional


def _validate_micronutrient_dict(value: dict | None) -> dict | None:
    if value is None:
        return None
    for amount in value.values():
        if amount is None:
            continue
        if isinstance(amount, bool) or not isinstance(amount, (int, float)):
            raise ValueError("Micronutrient values must be numeric or null")
        if not math.isfinite(float(amount)) or amount < 0:
            raise ValueError("Micronutrient values must be finite and non-negative")
    return value


class AIScanDetectedItem(BaseModel):
    item_id: str = Field(min_length=1, max_length=64)
    food_name: str = Field(min_length=1, max_length=200)
    food_name_vi: Optional[str] = Field(default=None, max_length=200)
    count: int = Field(default=1, ge=1, le=50)
    unit_label: Optional[str] = Field(default=None, max_length=40)
    unit_label_vi: Optional[str] = Field(default=None, max_length=40)
    confidence: float = Field(ge=0, le=1, allow_inf_nan=False)
    estimated_quantity_g: float = Field(gt=0, allow_inf_nan=False)
    calories_per_100g: float = Field(gt=0, allow_inf_nan=False)
    protein_g: float = Field(ge=0, allow_inf_nan=False)
    carbs_g: float = Field(ge=0, allow_inf_nan=False)
    fat_g: float = Field(ge=0, allow_inf_nan=False)
    fiber_g: float = Field(default=0.0, ge=0, allow_inf_nan=False)
    vitamins: dict | None = None
    minerals: dict | None = None
    anchor_x: float = Field(default=0.5, ge=0.0, le=1.0, allow_inf_nan=False)
    anchor_y: float = Field(default=0.5, ge=0.0, le=1.0, allow_inf_nan=False)

    @field_validator("vitamins", "minerals")
    @classmethod
    def validate_item_micronutrients(cls, value: dict | None) -> dict | None:
        return _validate_micronutrient_dict(value)


class AIScanResult(BaseModel):
    food_name: str = Field(min_length=1, max_length=200)
    food_name_vi: Optional[str] = Field(default=None, max_length=200)
    confidence: float = Field(ge=0, le=1, allow_inf_nan=False)
    estimated_quantity_g: float = Field(gt=0, allow_inf_nan=False)
    serving_size_g: Optional[float] = Field(default=None, gt=0, allow_inf_nan=False)
    calories_per_100g: float = Field(gt=0, allow_inf_nan=False)
    protein_g: float = Field(ge=0, allow_inf_nan=False)
    carbs_g: float = Field(ge=0, allow_inf_nan=False)
    fat_g: float = Field(ge=0, allow_inf_nan=False)
    fiber_g: float = Field(default=0.0, ge=0, allow_inf_nan=False)
    vitamins: dict | None = None
    minerals: dict | None = None
    alternatives: list[dict] = Field(default_factory=list, max_length=10)
    items: list[AIScanDetectedItem] = Field(default_factory=list, max_length=8)

    @field_validator("vitamins", "minerals")
    @classmethod
    def validate_micronutrients(cls, value: dict | None) -> dict | None:
        return _validate_micronutrient_dict(value)

    @field_validator("alternatives")
    @classmethod
    def validate_alternatives(cls, value: list[dict]) -> list[dict]:
        for alternative in value:
            confidence = alternative.get("confidence")
            if confidence is not None and (
                isinstance(confidence, bool)
                or not isinstance(confidence, (int, float))
                or not math.isfinite(float(confidence))
                or not 0 <= confidence <= 1
            ):
                raise ValueError("Alternative confidence must be between 0 and 1")
        return value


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


BatchScanItemStatus = Literal[
    "success",
    "not_recognized",
    "upload_error",
    "ai_error",
    "timeout",
    "backend_error",
]


class BatchScanError(BaseModel):
    code: str
    message: str


class BatchScanItem(BaseModel):
    image_index: int = Field(ge=0)
    status: BatchScanItemStatus
    scan_id: Optional[str] = None
    model_used: Optional[str] = None
    result: Optional[AIScanResult] = None
    error: Optional[BatchScanError] = None


class BatchScanResponse(BaseModel):
    items: list[BatchScanItem]
    daily_scans_used: int
    daily_scans_limit: int


class ConfirmScanItemInput(BaseModel):
    item_id: str = Field(min_length=1, max_length=64)
    quantity_g: float = Field(gt=0, allow_inf_nan=False)
    count: Optional[int] = Field(default=None, ge=1, le=50)


class ConfirmScanRequest(BaseModel):
    scan_id: str = Field(min_length=1, max_length=100)
    food_id: Optional[str] = None
    quantity_g: float = Field(gt=0, allow_inf_nan=False)
    meal_type: Literal["breakfast", "lunch", "dinner", "snack"]
    logged_at: Optional[datetime] = None
    create_log: bool = True
    selected_items: Optional[list[ConfirmScanItemInput]] = Field(default=None, max_length=8)
