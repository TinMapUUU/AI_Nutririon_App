import enum
import uuid
from datetime import date, datetime
from typing import TYPE_CHECKING

from sqlalchemy import Boolean, Date, DateTime, Enum as SAEnum, Float, ForeignKey, Index, Integer, JSON, String, Text
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base

if TYPE_CHECKING:
    from app.models.ai_scan import AIScan
    from app.models.food_log import FoodLog
    from app.models.meal_plan import MealPlan
    from app.models.recipe import Recipe
    from app.models.subscription import Subscription
    from app.models.weight_goal import WeightGoal
    from app.models.device_session import UserDeviceSession


class Gender(str, enum.Enum):
    MALE = "male"
    FEMALE = "female"
    OTHER = "other"


class UserGoal(str, enum.Enum):
    LOSE_WEIGHT = "lose_weight"
    MAINTAIN = "maintain"
    GAIN_MUSCLE = "gain_muscle"


class ActivityLevel(str, enum.Enum):
    SEDENTARY = "sedentary"
    LIGHT = "light"
    MODERATE = "moderate"
    ACTIVE = "active"
    VERY_ACTIVE = "very_active"


class WorkoutStyle(str, enum.Enum):
    INTERVAL = "interval"
    CONTINUOUS = "continuous"
    MIXED = "mixed"


class User(Base):
    __tablename__ = "users"
    __table_args__ = (Index("ix_users_email", "email"),)

    id: Mapped[str] = mapped_column(UUID(as_uuid=False), primary_key=True)
    email: Mapped[str] = mapped_column(String(255), unique=True, nullable=False)
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    avatar_url: Mapped[str | None] = mapped_column(Text, nullable=True)
    phone: Mapped[str | None] = mapped_column(String(20), unique=True, nullable=True)
    phone_verified: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    email_verified: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    locale: Mapped[str] = mapped_column(String(10), default="vi", nullable=False)
    dob: Mapped[date | None] = mapped_column(Date, nullable=True)
    age: Mapped[int | None] = mapped_column(Integer, nullable=True)
    gender: Mapped[Gender | None] = mapped_column(
        SAEnum(
            Gender,
            name="gender",
            values_callable=lambda enum_cls: [item.value for item in enum_cls],
        ),
        nullable=True,
    )
    onboarding_completed: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow, nullable=False)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=datetime.utcnow,
        onupdate=datetime.utcnow,
        nullable=False,
    )

    profile: Mapped["UserProfile | None"] = relationship(
        "UserProfile",
        back_populates="user",
        cascade="all, delete-orphan",
        uselist=False,
    )
    food_logs: Mapped[list["FoodLog"]] = relationship("FoodLog", back_populates="user")
    recipes: Mapped[list["Recipe"]] = relationship("Recipe", back_populates="user")
    subscription: Mapped["Subscription | None"] = relationship(
        "Subscription",
        back_populates="user",
        cascade="all, delete-orphan",
        uselist=False,
    )
    ai_scans: Mapped[list["AIScan"]] = relationship("AIScan", back_populates="user")
    meal_plans: Mapped[list["MealPlan"]] = relationship("MealPlan", back_populates="user")
    weight_goals: Mapped[list["WeightGoal"]] = relationship(
        "WeightGoal",
        back_populates="user",
        cascade="all, delete-orphan",
    )
    active_device_session: Mapped["UserDeviceSession | None"] = relationship(
        "UserDeviceSession",
        primaryjoin="and_(User.id == foreign(UserDeviceSession.user_id), UserDeviceSession.revoked_at.is_(None))",
        uselist=False,
        viewonly=True,
        lazy="noload",
    )


class UserProfile(Base):
    __tablename__ = "user_profiles"
    __table_args__ = (Index("ix_user_profiles_user_id", "user_id"),)

    id: Mapped[str] = mapped_column(
        UUID(as_uuid=False),
        primary_key=True,
        default=lambda: str(uuid.uuid4()),
    )
    user_id: Mapped[str] = mapped_column(
        UUID(as_uuid=False),
        ForeignKey("users.id", ondelete="CASCADE"),
        unique=True,
        nullable=False,
    )
    height_cm: Mapped[float | None] = mapped_column(Float, nullable=True)
    weight_kg: Mapped[float | None] = mapped_column(Float, nullable=True)
    target_weight_kg: Mapped[float | None] = mapped_column(Float, nullable=True)
    target_date: Mapped[date | None] = mapped_column(Date, nullable=True)
    weekly_goal_kg: Mapped[float | None] = mapped_column(Float, nullable=True)
    goal: Mapped[UserGoal | None] = mapped_column(
        SAEnum(
            UserGoal,
            name="user_goal",
            values_callable=lambda enum_cls: [item.value for item in enum_cls],
        ),
        nullable=True,
    )
    activity_level: Mapped[ActivityLevel | None] = mapped_column(
        SAEnum(
            ActivityLevel,
            name="activity_level",
            values_callable=lambda enum_cls: [item.value for item in enum_cls],
        ),
        nullable=True,
    )
    activity_type: Mapped[list[str] | None] = mapped_column(JSON, nullable=True)
    sessions_per_week: Mapped[int | None] = mapped_column(Integer, nullable=True)
    minutes_per_session: Mapped[int | None] = mapped_column(Integer, nullable=True)
    workout_style: Mapped[str | None] = mapped_column(String(32), nullable=True)
    daily_calorie_goal: Mapped[int | None] = mapped_column(Integer, nullable=True)
    daily_protein_goal_g: Mapped[int | None] = mapped_column(Integer, nullable=True)
    daily_carbs_goal_g: Mapped[int | None] = mapped_column(Integer, nullable=True)
    daily_fat_goal_g: Mapped[int | None] = mapped_column(Integer, nullable=True)
    cuisine_preferences: Mapped[list[str] | None] = mapped_column(JSONB, nullable=True)
    dietary_preferences: Mapped[list[str] | None] = mapped_column(JSONB, nullable=True)
    allergies: Mapped[list[str] | None] = mapped_column(JSONB, nullable=True)
    health_conditions: Mapped[list[dict] | None] = mapped_column(JSONB, nullable=True)
    food_preferences: Mapped[list[dict] | None] = mapped_column(JSONB, nullable=True)
    has_password: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    password_prompt_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    password_prompt_last_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    ad_free_scans_used: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    daily_water_goal_ml: Mapped[int] = mapped_column(Integer, default=2000, nullable=False)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=datetime.utcnow,
        onupdate=datetime.utcnow,
        nullable=False,
    )

    user: Mapped[User] = relationship("User", back_populates="profile")


class LanguagePack(Base):
    __tablename__ = "language_packs"
    __table_args__ = (Index("ix_language_packs_locale", "locale"),)

    id: Mapped[str] = mapped_column(
        UUID(as_uuid=False),
        primary_key=True,
        default=lambda: str(uuid.uuid4()),
    )
    locale: Mapped[str] = mapped_column(String(10), unique=True, nullable=False)
    name: Mapped[str] = mapped_column(String(50), nullable=False)
    translations: Mapped[dict] = mapped_column(JSONB, nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    version: Mapped[int] = mapped_column(Integer, default=1, nullable=False)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=datetime.utcnow,
        onupdate=datetime.utcnow,
        nullable=False,
    )
