import uuid
from datetime import datetime
from typing import TYPE_CHECKING
from sqlalchemy import CheckConstraint, DateTime, Enum as SAEnum, Float, ForeignKey, Index, String, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy.dialects.postgresql import JSONB, UUID
from app.core.database import Base
import enum

if TYPE_CHECKING:
    from app.models.food import Food
    from app.models.recipe import Recipe
    from app.models.user import User


class MealType(str, enum.Enum):
    BREAKFAST = "breakfast"
    LUNCH = "lunch"
    DINNER = "dinner"
    SNACK = "snack"


class FoodLog(Base):
    __tablename__ = "food_logs"
    __table_args__ = (
        Index("ix_food_logs_user_date", "user_id", "logged_at"),
        CheckConstraint(
            "(food_id IS NOT NULL AND recipe_id IS NULL) "
            "OR (food_id IS NULL AND recipe_id IS NOT NULL) "
            "OR (food_id IS NULL AND recipe_id IS NULL AND servings_logged IS NOT NULL)",
            name="ck_food_logs_source_xor",
        ),
    )

    id: Mapped[str] = mapped_column(UUID(as_uuid=False), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id: Mapped[str] = mapped_column(UUID(as_uuid=False), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    food_id: Mapped[str | None] = mapped_column(UUID(as_uuid=False), ForeignKey("foods.id"), nullable=True)
    recipe_id: Mapped[str | None] = mapped_column(
        UUID(as_uuid=False),
        ForeignKey("recipes.id", ondelete="SET NULL"),
        nullable=True,
        index=True,
    )
    quantity_g: Mapped[float] = mapped_column(Float, nullable=False)
    servings_logged: Mapped[float | None] = mapped_column(Float, nullable=True)
    meal_type: Mapped[MealType] = mapped_column(
        SAEnum(
            MealType,
            name="meal_type",
            values_callable=lambda enum_cls: [item.value for item in enum_cls],
        ),
        nullable=False,
    )
    calories_total: Mapped[float] = mapped_column(Float, nullable=False)
    protein_total_g: Mapped[float] = mapped_column(Float, nullable=False)
    carbs_total_g: Mapped[float] = mapped_column(Float, nullable=False)
    fat_total_g: Mapped[float] = mapped_column(Float, nullable=False)
    fiber_total_g: Mapped[float | None] = mapped_column(Float, nullable=True)
    nutrients_snapshot: Mapped[dict | None] = mapped_column(JSONB, nullable=True)
    image_url: Mapped[str | None] = mapped_column(Text, nullable=True)
    note: Mapped[str | None] = mapped_column(String(500), nullable=True)
    logged_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=datetime.utcnow, index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow, nullable=False)

    user: Mapped["User"] = relationship("User", back_populates="food_logs")
    food: Mapped["Food | None"] = relationship("Food", back_populates="logs")
    recipe: Mapped["Recipe | None"] = relationship("Recipe", back_populates="food_logs")
