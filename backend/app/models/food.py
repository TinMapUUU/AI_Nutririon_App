import uuid
from datetime import datetime
from typing import TYPE_CHECKING
from sqlalchemy import String, Float, Boolean, DateTime, Enum as SAEnum, ForeignKey, Index, Integer, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy.dialects.postgresql import JSONB, UUID
from app.core.database import Base
import enum

if TYPE_CHECKING:
    from app.models.food_log import FoodLog


class FoodSource(str, enum.Enum):
    USDA = "usda"
    CUSTOM = "custom"
    AI_GENERATED = "ai_generated"
    USER_CREATED = "user_created"
    VN_DATABASE = "vn_database"


class CuisineType(str, enum.Enum):
    VIETNAMESE = "vietnamese"
    ASIAN = "asian"
    INTERNATIONAL = "international"


class FoodDatabaseVN(Base):
    __tablename__ = "food_database_vn"
    __table_args__ = (
        Index("ix_food_vn_class_index", "pth_class_index"),
        Index("ix_food_vn_name_vi", "name_vi"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    name_vi: Mapped[str] = mapped_column(String(255), nullable=False)
    name_en: Mapped[str | None] = mapped_column(String(255), nullable=True)
    pth_class_index: Mapped[int] = mapped_column(Integer, nullable=False, unique=True)
    pth_class_name: Mapped[str] = mapped_column(String(100), nullable=False)
    calories_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    protein_g: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    carbs_g: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    fat_g: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    fiber_g: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    serving_size_g: Mapped[float] = mapped_column(Float, default=100.0, nullable=False)
    image_vector: Mapped[dict | None] = mapped_column(JSONB, nullable=True)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)


class Food(Base):
    __tablename__ = "foods"

    id: Mapped[str] = mapped_column(UUID(as_uuid=False), primary_key=True, default=lambda: str(uuid.uuid4()))
    name: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    name_vi: Mapped[str | None] = mapped_column(String(255), nullable=True, index=True)
    cuisine_type: Mapped[CuisineType | None] = mapped_column(
        SAEnum(
            CuisineType,
            name="cuisine_type",
            values_callable=lambda enum_cls: [item.value for item in enum_cls],
        ),
        nullable=True,
    )
    calories_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    protein_g: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    carbs_g: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    fat_g: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    fiber_g: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    sugar_g: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    sodium_mg: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    nutrients_per_100: Mapped[dict | None] = mapped_column(JSONB, nullable=True)
    serving_size_g: Mapped[float] = mapped_column(Float, default=100.0, nullable=False)
    barcode: Mapped[str | None] = mapped_column(String(50), nullable=True, index=True)
    source: Mapped[FoodSource] = mapped_column(
        SAEnum(
            FoodSource,
            name="food_source",
            values_callable=lambda enum_cls: [item.value for item in enum_cls],
        ),
        default=FoodSource.CUSTOM,
        nullable=False,
        index=True,
    )
    vn_food_id: Mapped[int | None] = mapped_column(Integer, ForeignKey("food_database_vn.id"), nullable=True)
    image_url: Mapped[str | None] = mapped_column(Text, nullable=True)
    is_verified: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    scan_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    last_scanned: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    created_by: Mapped[str | None] = mapped_column(UUID(as_uuid=False), ForeignKey("users.id", ondelete="SET NULL"), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow, nullable=False)

    logs: Mapped[list["FoodLog"]] = relationship("FoodLog", back_populates="food")
