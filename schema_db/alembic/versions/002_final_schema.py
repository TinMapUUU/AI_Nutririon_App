"""final schema v2 - reset clean

Revision ID: 002
Revises:
Create Date: 2024-01-01 00:00:00
"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID, JSONB

revision = "002"
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:

    # ── ENUMS ──────────────────────────────────────────────────────────────
    op.execute("CREATE TYPE gender AS ENUM ('male', 'female', 'other')")
    op.execute("CREATE TYPE activity_level AS ENUM ('sedentary', 'light', 'moderate', 'active', 'very_active')")
    op.execute("CREATE TYPE user_goal AS ENUM ('lose_weight', 'maintain', 'gain_muscle')")
    op.execute("CREATE TYPE food_source AS ENUM ('usda', 'custom', 'ai_generated', 'user_created', 'vn_database')")
    op.execute("CREATE TYPE cuisine_type AS ENUM ('vietnamese', 'asian', 'international')")
    op.execute("CREATE TYPE meal_type AS ENUM ('breakfast', 'lunch', 'dinner', 'snack')")
    op.execute("CREATE TYPE subscription_plan AS ENUM ('free', 'premium', 'family')")
    op.execute("CREATE TYPE subscription_status AS ENUM ('active', 'cancelled', 'expired', 'trial')")
    op.execute("CREATE TYPE scan_model AS ENUM ('local_pth', 'gpt4o')")

    # ── USERS ──────────────────────────────────────────────────────────────
    # users.id = UUID khớp với Supabase Auth UID
    op.create_table(
        "users",
        sa.Column("id", UUID(as_uuid=False), primary_key=True),  # = supabase auth uid
        sa.Column("email", sa.String(255), nullable=False, unique=True),
        sa.Column("name", sa.String(255), nullable=False),
        sa.Column("avatar_url", sa.Text, nullable=True),
        sa.Column("dob", sa.Date, nullable=True),
        sa.Column("gender", sa.Enum("male", "female", "other", name="gender"), nullable=True),
        sa.Column("onboarding_completed", sa.Boolean, nullable=False, server_default="false"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
    )
    op.create_index("ix_users_email", "users", ["email"])

    # ── USER PROFILES ──────────────────────────────────────────────────────
    op.create_table(
        "user_profiles",
        sa.Column("id", UUID(as_uuid=False), primary_key=True),
        sa.Column("user_id", UUID(as_uuid=False), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False, unique=True),
        sa.Column("height_cm", sa.Float, nullable=True),
        sa.Column("weight_kg", sa.Float, nullable=True),
        sa.Column("target_weight_kg", sa.Float, nullable=True),
        sa.Column("weekly_goal_kg", sa.Float, nullable=True),          # ví dụ: -0.5 kg/tuần
        sa.Column("goal", sa.Enum("lose_weight", "maintain", "gain_muscle", name="user_goal"), nullable=True),
        sa.Column("activity_level", sa.Enum("sedentary", "light", "moderate", "active", "very_active", name="activity_level"), nullable=True),
        sa.Column("daily_calorie_goal", sa.Integer, nullable=True),
        sa.Column("daily_protein_goal_g", sa.Integer, nullable=True),
        sa.Column("daily_carbs_goal_g", sa.Integer, nullable=True),
        sa.Column("daily_fat_goal_g", sa.Integer, nullable=True),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
    )
    op.create_index("ix_user_profiles_user_id", "user_profiles", ["user_id"])

    # ── SUBSCRIPTIONS ──────────────────────────────────────────────────────
    op.create_table(
        "subscriptions",
        sa.Column("id", UUID(as_uuid=False), primary_key=True),
        sa.Column("user_id", UUID(as_uuid=False), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False, unique=True),
        sa.Column("plan", sa.Enum("free", "premium", "family", name="subscription_plan"), nullable=False, server_default="free"),
        sa.Column("status", sa.Enum("active", "cancelled", "expired", "trial", name="subscription_status"), nullable=False, server_default="active"),
        sa.Column("revenuecat_id", sa.String(255), nullable=True),
        sa.Column("stripe_customer_id", sa.String(255), nullable=True),
        sa.Column("stripe_subscription_id", sa.String(255), nullable=True),
        sa.Column("trial_ends_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
    )
    op.create_index("ix_subscriptions_user_id", "subscriptions", ["user_id"])

    # ── FOOD DATABASE VN (54 món từ .pth) ─────────────────────────────────
    # Bảng riêng, tách khỏi foods để dễ quản lý model local
    op.create_table(
        "food_database_vn",
        sa.Column("id", sa.Integer, primary_key=True, autoincrement=True),
        sa.Column("name_vi", sa.String(255), nullable=False),           # tên tiếng Việt
        sa.Column("name_en", sa.String(255), nullable=True),            # tên tiếng Anh
        sa.Column("pth_class_index", sa.Integer, nullable=False, unique=True),  # index class trong .pth model
        sa.Column("pth_class_name", sa.String(100), nullable=False),    # tên class trong model
        sa.Column("calories_per_100g", sa.Float, nullable=False),
        sa.Column("protein_g", sa.Float, nullable=False, server_default="0"),
        sa.Column("carbs_g", sa.Float, nullable=False, server_default="0"),
        sa.Column("fat_g", sa.Float, nullable=False, server_default="0"),
        sa.Column("fiber_g", sa.Float, nullable=False, server_default="0"),
        sa.Column("serving_size_g", sa.Float, nullable=False, server_default="100"),  # khẩu phần mặc định
        sa.Column("image_vector", JSONB, nullable=True),                 # feature vector nếu cần
        sa.Column("is_active", sa.Boolean, nullable=False, server_default="true"),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
    )
    op.create_index("ix_food_vn_class_index", "food_database_vn", ["pth_class_index"])
    op.create_index("ix_food_vn_name_vi", "food_database_vn", ["name_vi"])

    # ── FOODS (general database) ───────────────────────────────────────────
    op.create_table(
        "foods",
        sa.Column("id", UUID(as_uuid=False), primary_key=True),
        sa.Column("name", sa.String(255), nullable=False),
        sa.Column("name_vi", sa.String(255), nullable=True),
        sa.Column("cuisine_type", sa.Enum("vietnamese", "asian", "international", name="cuisine_type"), nullable=True),
        sa.Column("calories_per_100g", sa.Float, nullable=False),
        sa.Column("protein_g", sa.Float, nullable=False, server_default="0"),
        sa.Column("carbs_g", sa.Float, nullable=False, server_default="0"),
        sa.Column("fat_g", sa.Float, nullable=False, server_default="0"),
        sa.Column("fiber_g", sa.Float, nullable=False, server_default="0"),
        sa.Column("sugar_g", sa.Float, nullable=False, server_default="0"),
        sa.Column("sodium_mg", sa.Float, nullable=False, server_default="0"),
        sa.Column("serving_size_g", sa.Float, nullable=False, server_default="100"),
        sa.Column("barcode", sa.String(50), nullable=True),
        sa.Column("source", sa.Enum("usda", "custom", "ai_generated", "user_created", "vn_database", name="food_source"), nullable=False, server_default="custom"),
        sa.Column("vn_food_id", sa.Integer, sa.ForeignKey("food_database_vn.id"), nullable=True),  # link về VN db nếu có
        sa.Column("image_url", sa.Text, nullable=True),
        sa.Column("is_verified", sa.Boolean, nullable=False, server_default="false"),
        sa.Column("created_by", UUID(as_uuid=False), sa.ForeignKey("users.id", ondelete="SET NULL"), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
    )
    op.create_index("ix_foods_name", "foods", ["name"])
    op.create_index("ix_foods_name_vi", "foods", ["name_vi"])
    op.create_index("ix_foods_barcode", "foods", ["barcode"])
    op.create_index("ix_foods_source", "foods", ["source"])

    # ── FOOD LOGS ──────────────────────────────────────────────────────────
    # Lưu computed nutrition tại thời điểm log — tránh tính lại khi query
    op.create_table(
        "food_logs",
        sa.Column("id", UUID(as_uuid=False), primary_key=True),
        sa.Column("user_id", UUID(as_uuid=False), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("food_id", UUID(as_uuid=False), sa.ForeignKey("foods.id"), nullable=False),
        sa.Column("quantity_g", sa.Float, nullable=False),
        sa.Column("meal_type", sa.Enum("breakfast", "lunch", "dinner", "snack", name="meal_type"), nullable=False),
        # computed columns — ghi tại thời điểm insert, không tính lại
        sa.Column("calories_total", sa.Float, nullable=False),
        sa.Column("protein_total_g", sa.Float, nullable=False),
        sa.Column("carbs_total_g", sa.Float, nullable=False),
        sa.Column("fat_total_g", sa.Float, nullable=False),
        sa.Column("image_url", sa.Text, nullable=True),
        sa.Column("note", sa.String(500), nullable=True),
        sa.Column("logged_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
    )
    op.create_index("ix_food_logs_user_id", "food_logs", ["user_id"])
    op.create_index("ix_food_logs_logged_at", "food_logs", ["logged_at"])
    op.create_index("ix_food_logs_user_date", "food_logs", ["user_id", "logged_at"])  # composite cho daily query

    # ── AI SCANS ───────────────────────────────────────────────────────────
    op.create_table(
        "ai_scans",
        sa.Column("id", UUID(as_uuid=False), primary_key=True),
        sa.Column("user_id", UUID(as_uuid=False), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("image_url", sa.Text, nullable=False),
        sa.Column("model_used", sa.Enum("local_pth", "gpt4o", name="scan_model"), nullable=False),
        sa.Column("confidence", sa.Float, nullable=True),               # 0.0 - 1.0
        sa.Column("inference_time_ms", sa.Integer, nullable=True),
        sa.Column("ai_result", JSONB, nullable=True),                   # raw result từ model
        sa.Column("vn_food_id", sa.Integer, sa.ForeignKey("food_database_vn.id"), nullable=True),   # nếu local model nhận diện được
        sa.Column("confirmed_food_id", UUID(as_uuid=False), sa.ForeignKey("foods.id"), nullable=True),
        sa.Column("is_confirmed", sa.Boolean, nullable=False, server_default="false"),
        sa.Column("scanned_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
    )
    op.create_index("ix_ai_scans_user_id", "ai_scans", ["user_id"])
    op.create_index("ix_ai_scans_scanned_at", "ai_scans", ["scanned_at"])
    op.create_index("ix_ai_scans_user_date", "ai_scans", ["user_id", "scanned_at"])  # cho daily limit check

    # ── RECIPES ────────────────────────────────────────────────────────────
    op.create_table(
        "recipes",
        sa.Column("id", UUID(as_uuid=False), primary_key=True),
        sa.Column("user_id", UUID(as_uuid=False), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("title", sa.String(255), nullable=False),
        sa.Column("description", sa.Text, nullable=True),
        sa.Column("instructions", sa.Text, nullable=True),
        sa.Column("ingredients", JSONB, nullable=True),                 # [{food_id, name, quantity_g}]
        sa.Column("servings", sa.Integer, nullable=False, server_default="1"),
        sa.Column("cuisine_type", sa.Enum("vietnamese", "asian", "international", name="cuisine_type"), nullable=True),
        sa.Column("tags", JSONB, nullable=True),                        # ["healthy", "quick", ...]
        sa.Column("prep_time_min", sa.Integer, nullable=True),
        sa.Column("cook_time_min", sa.Integer, nullable=True),
        sa.Column("image_url", sa.Text, nullable=True),
        sa.Column("nutrition_per_serving", JSONB, nullable=True),       # {calories, protein, carbs, fat}
        sa.Column("is_public", sa.Boolean, nullable=False, server_default="false"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
    )
    op.create_index("ix_recipes_user_id", "recipes", ["user_id"])
    op.create_index("ix_recipes_is_public", "recipes", ["is_public"])

    # ── MEAL PLANS ─────────────────────────────────────────────────────────
    op.create_table(
        "meal_plans",
        sa.Column("id", UUID(as_uuid=False), primary_key=True),
        sa.Column("user_id", UUID(as_uuid=False), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("week_start", sa.Date, nullable=False),
        sa.Column("plan_data", JSONB, nullable=True),
        sa.Column("ai_generated", sa.Boolean, nullable=False, server_default="false"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
    )
    op.create_index("ix_meal_plans_user_id", "meal_plans", ["user_id"])


def downgrade() -> None:
    op.drop_table("meal_plans")
    op.drop_table("recipes")
    op.drop_table("ai_scans")
    op.drop_table("food_logs")
    op.drop_table("foods")
    op.drop_table("food_database_vn")
    op.drop_table("subscriptions")
    op.drop_table("user_profiles")
    op.drop_table("users")

    op.execute("DROP TYPE IF EXISTS scan_model")
    op.execute("DROP TYPE IF EXISTS subscription_status")
    op.execute("DROP TYPE IF EXISTS subscription_plan")
    op.execute("DROP TYPE IF EXISTS meal_type")
    op.execute("DROP TYPE IF EXISTS cuisine_type")
    op.execute("DROP TYPE IF EXISTS food_source")
    op.execute("DROP TYPE IF EXISTS user_goal")
    op.execute("DROP TYPE IF EXISTS activity_level")
    op.execute("DROP TYPE IF EXISTS gender")
