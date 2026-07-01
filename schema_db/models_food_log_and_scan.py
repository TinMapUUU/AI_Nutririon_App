# models/food_log.py — cập nhật theo schema v2
import uuid
from datetime import datetime
from sqlalchemy import String, Float, DateTime, Integer, Text, ForeignKey, Enum as SAEnum
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy.dialects.postgresql import UUID
from app.core.database import Base
import enum


class MealType(str, enum.Enum):
    BREAKFAST = "breakfast"
    LUNCH = "lunch"
    DINNER = "dinner"
    SNACK = "snack"


class FoodLog(Base):
    __tablename__ = "food_logs"

    id: Mapped[str] = mapped_column(UUID(as_uuid=False), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id: Mapped[str] = mapped_column(UUID(as_uuid=False), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    food_id: Mapped[str] = mapped_column(UUID(as_uuid=False), ForeignKey("foods.id"), nullable=False)
    quantity_g: Mapped[float] = mapped_column(Float, nullable=False)
    meal_type: Mapped[MealType] = mapped_column(SAEnum(MealType), nullable=False)
    # computed tại thời điểm insert — không tính lại khi query
    calories_total: Mapped[float] = mapped_column(Float, nullable=False)
    protein_total_g: Mapped[float] = mapped_column(Float, nullable=False)
    carbs_total_g: Mapped[float] = mapped_column(Float, nullable=False)
    fat_total_g: Mapped[float] = mapped_column(Float, nullable=False)
    image_url: Mapped[str | None] = mapped_column(Text, nullable=True)
    note: Mapped[str | None] = mapped_column(String(500), nullable=True)
    logged_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=datetime.utcnow, index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow, nullable=False)

    user: Mapped["User"] = relationship("User", back_populates="food_logs")
    food: Mapped["Food"] = relationship("Food", back_populates="logs")


# models/ai_scan.py — cập nhật theo schema v2
class ScanModel(str, enum.Enum):
    LOCAL_PTH = "local_pth"
    GPT4O = "gpt4o"


class AIScan(Base):
    __tablename__ = "ai_scans"

    id: Mapped[str] = mapped_column(UUID(as_uuid=False), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id: Mapped[str] = mapped_column(UUID(as_uuid=False), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    image_url: Mapped[str] = mapped_column(Text, nullable=False)
    model_used: Mapped[ScanModel] = mapped_column(SAEnum(ScanModel), nullable=False)
    confidence: Mapped[float | None] = mapped_column(Float, nullable=True)
    inference_time_ms: Mapped[int | None] = mapped_column(Integer, nullable=True)
    ai_result: Mapped[dict | None] = mapped_column(nullable=True)  # JSONB
    vn_food_id: Mapped[int | None] = mapped_column(Integer, ForeignKey("food_database_vn.id"), nullable=True)
    confirmed_food_id: Mapped[str | None] = mapped_column(UUID(as_uuid=False), ForeignKey("foods.id"), nullable=True)
    is_confirmed: Mapped[bool] = mapped_column(nullable=False, default=False)
    scanned_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow, nullable=False, index=True)

    user: Mapped["User"] = relationship("User", back_populates="ai_scans")
