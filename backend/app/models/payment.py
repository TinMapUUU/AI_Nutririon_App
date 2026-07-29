import uuid
from datetime import datetime
import enum

from sqlalchemy import Boolean, DateTime, Enum as SAEnum, Float, ForeignKey, Index, String
from sqlalchemy.dialects.postgresql import JSONB, UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import Base


class UsageActionType(str, enum.Enum):
    RECIPE_URL = "recipe_url"
    RECIPE_IMAGE = "recipe_image"
    RECIPE_CREATE = "recipe_create"
    RECIPE_OPTIMIZE = "recipe_optimize"
    SCAN_CALORIE = "scan_calorie"
    OPTIMIZE = "optimize"
    IDENTIFY_DISH = "identify_dish"


class UsagePoolType(str, enum.Enum):
    NUTRITION_SCAN = "nutrition_scan"
    RECIPE_AI = "recipe_ai"


class QuotaReservationStatus(str, enum.Enum):
    RESERVED = "reserved"
    COMPLETED = "completed"
    REFUNDED = "refunded"


class RevenueCatEvent(Base):
    __tablename__ = "revenuecat_events"

    id: Mapped[str] = mapped_column(String(255), primary_key=True)
    event_type: Mapped[str] = mapped_column(String(80), nullable=False, index=True)
    app_user_id: Mapped[str | None] = mapped_column(String(255), nullable=True, index=True)
    payload: Mapped[dict] = mapped_column(JSONB, nullable=False)
    processed_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow, nullable=False)


class UsageLog(Base):
    __tablename__ = "usage_logs"
    __table_args__ = (
        Index("ix_usage_logs_user_pool_created", "user_id", "pool_type", "created_at"),
        Index("ix_usage_logs_user_action_created", "user_id", "action_type", "created_at"),
    )

    id: Mapped[str] = mapped_column(UUID(as_uuid=False), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id: Mapped[str] = mapped_column(UUID(as_uuid=False), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    action_type: Mapped[UsageActionType] = mapped_column(
        SAEnum(
            UsageActionType,
            name="usage_action_type",
            values_callable=lambda enum_cls: [item.value for item in enum_cls],
        ),
        nullable=False,
    )
    pool_type: Mapped[UsagePoolType] = mapped_column(
        SAEnum(
            UsagePoolType,
            name="usage_pool_type",
            values_callable=lambda enum_cls: [item.value for item in enum_cls],
        ),
        nullable=False,
    )
    credit_cost: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    cost_usd_estimate: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    matched_local_model: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow, nullable=False)


class QuotaReservation(Base):
    __tablename__ = "quota_reservations"
    __table_args__ = (
        Index(
            "ix_quota_reservations_user_pool_period",
            "user_id",
            "pool_type",
            "period_start",
            "period_end",
        ),
        Index("ix_quota_reservations_status_expires", "status", "expires_at"),
    )

    id: Mapped[str] = mapped_column(UUID(as_uuid=False), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id: Mapped[str] = mapped_column(
        UUID(as_uuid=False),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
    )
    plan_key: Mapped[str] = mapped_column(String(32), nullable=False)
    action_type: Mapped[UsageActionType] = mapped_column(
        SAEnum(
            UsageActionType,
            name="usage_action_type",
            values_callable=lambda enum_cls: [item.value for item in enum_cls],
        ),
        nullable=False,
    )
    pool_type: Mapped[UsagePoolType] = mapped_column(
        SAEnum(
            UsagePoolType,
            name="usage_pool_type",
            values_callable=lambda enum_cls: [item.value for item in enum_cls],
        ),
        nullable=False,
    )
    period_start: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    period_end: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    amount: Mapped[float] = mapped_column(Float, nullable=False)
    status: Mapped[QuotaReservationStatus] = mapped_column(
        SAEnum(
            QuotaReservationStatus,
            name="quota_reservation_status",
            values_callable=lambda enum_cls: [item.value for item in enum_cls],
        ),
        default=QuotaReservationStatus.RESERVED,
        nullable=False,
    )
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    completed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    refunded_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow, nullable=False)
