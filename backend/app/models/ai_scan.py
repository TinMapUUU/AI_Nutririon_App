import uuid
from datetime import datetime
from typing import TYPE_CHECKING
from sqlalchemy import Text, DateTime, ForeignKey, Boolean, Enum as SAEnum, Float, Index, Integer
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy.dialects.postgresql import UUID, JSONB
from app.core.database import Base
import enum

if TYPE_CHECKING:
    from app.models.food import Food
    from app.models.user import User


class ScanModel(str, enum.Enum):
    LOCAL_PTH = "local_pth"
    GPT4O = "gpt4o"


class AIScan(Base):
    __tablename__ = "ai_scans"
    __table_args__ = (Index("ix_ai_scans_user_date", "user_id", "scanned_at"),)

    id: Mapped[str] = mapped_column(UUID(as_uuid=False), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id: Mapped[str] = mapped_column(UUID(as_uuid=False), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    image_url: Mapped[str] = mapped_column(Text, nullable=False)
    model_used: Mapped[ScanModel] = mapped_column(
        SAEnum(
            ScanModel,
            name="scan_model",
            values_callable=lambda enum_cls: [item.value for item in enum_cls],
        ),
        nullable=False,
    )
    confidence: Mapped[float | None] = mapped_column(Float, nullable=True)
    inference_time_ms: Mapped[int | None] = mapped_column(Integer, nullable=True)
    ai_result: Mapped[dict | None] = mapped_column(JSONB, nullable=True)
    vn_food_id: Mapped[int | None] = mapped_column(Integer, ForeignKey("food_database_vn.id"), nullable=True)
    confirmed_food_id: Mapped[str | None] = mapped_column(UUID(as_uuid=False), ForeignKey("foods.id"), nullable=True)
    is_confirmed: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    scanned_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow, nullable=False, index=True)

    user: Mapped["User"] = relationship("User", back_populates="ai_scans")
    confirmed_food: Mapped["Food"] = relationship("Food")
