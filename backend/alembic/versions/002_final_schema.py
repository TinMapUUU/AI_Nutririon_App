"""final schema v2

Revision ID: 002
Revises: 001
Create Date: 2026-07-01 00:00:00.000000
"""

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql
from sqlalchemy.dialects.postgresql import JSONB, UUID

revision = "002"
down_revision = "001"
branch_labels = None
depends_on = None


def _create_enum(name: str, values: tuple[str, ...]) -> None:
    quoted_values = ", ".join(f"'{value}'" for value in values)
    op.execute(
        f"""
        DO $$
        BEGIN
            CREATE TYPE {name} AS ENUM ({quoted_values});
        EXCEPTION WHEN duplicate_object THEN NULL;
        END $$;
        """
    )


def _drop_type(name: str) -> None:
    op.execute(f"DROP TYPE IF EXISTS {name}")


def upgrade() -> None:
    _create_enum("activity_level", ("sedentary", "light", "moderate", "active", "very_active"))
    _create_enum("user_goal", ("lose_weight", "maintain", "gain_muscle"))
    _create_enum("food_source", ("usda", "custom", "ai_generated", "user_created", "vn_database"))
    _create_enum("cuisine_type", ("vietnamese", "asian", "international"))
    _create_enum("meal_type", ("breakfast", "lunch", "dinner", "snack"))
    _create_enum("subscription_plan", ("free", "premium", "family"))
    _create_enum("subscription_status", ("active", "cancelled", "expired", "trial"))
    _create_enum("scan_model", ("local_pth", "gpt4o"))

    op.add_column("users", sa.Column("avatar_url", sa.Text(), nullable=True))
    op.add_column(
        "users",
        sa.Column("onboarding_completed", sa.Boolean(), nullable=False, server_default=sa.text("false")),
    )
    op.alter_column("users", "dob", existing_type=sa.DateTime(), type_=sa.Date(), postgresql_using="dob::date")

    op.add_column("user_profiles", sa.Column("target_weight_kg", sa.Float(), nullable=True))
    op.add_column("user_profiles", sa.Column("weekly_goal_kg", sa.Float(), nullable=True))
    op.add_column("user_profiles", sa.Column("daily_protein_goal_g", sa.Integer(), nullable=True))
    op.add_column("user_profiles", sa.Column("daily_carbs_goal_g", sa.Integer(), nullable=True))
    op.add_column("user_profiles", sa.Column("daily_fat_goal_g", sa.Integer(), nullable=True))
    op.alter_column(
        "user_profiles",
        "goal",
        existing_type=sa.String(length=50),
        type_=postgresql.ENUM("lose_weight", "maintain", "gain_muscle", name="user_goal", create_type=False),
        postgresql_using=(
            "CASE WHEN goal IN ('lose_weight', 'maintain', 'gain_muscle') "
            "THEN goal::user_goal ELSE NULL END"
        ),
    )
    op.alter_column(
        "user_profiles",
        "activity_level",
        existing_type=sa.String(length=50),
        type_=postgresql.ENUM(
            "sedentary",
            "light",
            "moderate",
            "active",
            "very_active",
            name="activity_level",
            create_type=False,
        ),
        postgresql_using=(
            "CASE WHEN activity_level IN ('sedentary', 'light', 'moderate', 'active', 'very_active') "
            "THEN activity_level::activity_level ELSE NULL END"
        ),
    )

    op.add_column("subscriptions", sa.Column("trial_ends_at", sa.DateTime(timezone=True), nullable=True))
    op.alter_column("subscriptions", "plan", server_default=None)
    op.alter_column(
        "subscriptions",
        "plan",
        existing_type=postgresql.ENUM("free", "premium", "family", name="subscriptionplan"),
        type_=postgresql.ENUM("free", "premium", "family", name="subscription_plan", create_type=False),
        postgresql_using="plan::text::subscription_plan",
        server_default=sa.text("'free'::subscription_plan"),
    )
    op.alter_column("subscriptions", "status", server_default=None)
    op.alter_column(
        "subscriptions",
        "status",
        existing_type=postgresql.ENUM("active", "cancelled", "expired", "trial", name="subscriptionstatus"),
        type_=postgresql.ENUM("active", "cancelled", "expired", "trial", name="subscription_status", create_type=False),
        postgresql_using="status::text::subscription_status",
        server_default=sa.text("'active'::subscription_status"),
    )

    op.create_table(
        "food_database_vn",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column("name_vi", sa.String(length=255), nullable=False),
        sa.Column("name_en", sa.String(length=255), nullable=True),
        sa.Column("pth_class_index", sa.Integer(), nullable=False, unique=True),
        sa.Column("pth_class_name", sa.String(length=100), nullable=False),
        sa.Column("calories_per_100g", sa.Float(), nullable=False),
        sa.Column("protein_g", sa.Float(), nullable=False, server_default="0"),
        sa.Column("carbs_g", sa.Float(), nullable=False, server_default="0"),
        sa.Column("fat_g", sa.Float(), nullable=False, server_default="0"),
        sa.Column("fiber_g", sa.Float(), nullable=False, server_default="0"),
        sa.Column("serving_size_g", sa.Float(), nullable=False, server_default="100"),
        sa.Column("image_vector", JSONB, nullable=True),
        sa.Column("is_active", sa.Boolean(), nullable=False, server_default=sa.text("true")),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
    )
    op.create_index("ix_food_vn_class_index", "food_database_vn", ["pth_class_index"])
    op.create_index("ix_food_vn_name_vi", "food_database_vn", ["name_vi"])

    op.add_column(
        "foods",
        sa.Column(
            "cuisine_type",
            postgresql.ENUM("vietnamese", "asian", "international", name="cuisine_type", create_type=False),
            nullable=True,
        ),
    )
    op.add_column("foods", sa.Column("serving_size_g", sa.Float(), nullable=False, server_default="100"))
    op.add_column("foods", sa.Column("vn_food_id", sa.Integer(), nullable=True))
    op.add_column("foods", sa.Column("created_by", UUID(as_uuid=False), nullable=True))
    op.alter_column("foods", "source", server_default=None)
    op.alter_column(
        "foods",
        "source",
        existing_type=postgresql.ENUM("usda", "custom", "ai_generated", "user_created", name="foodsource"),
        type_=postgresql.ENUM(
            "usda",
            "custom",
            "ai_generated",
            "user_created",
            "vn_database",
            name="food_source",
            create_type=False,
        ),
        postgresql_using="source::text::food_source",
        server_default=sa.text("'custom'::food_source"),
    )
    op.create_foreign_key("fk_foods_vn_food_id_food_database_vn", "foods", "food_database_vn", ["vn_food_id"], ["id"])
    op.create_foreign_key("fk_foods_created_by_users", "foods", "users", ["created_by"], ["id"], ondelete="SET NULL")
    op.create_index("ix_foods_name_vi", "foods", ["name_vi"])
    op.create_index("ix_foods_source", "foods", ["source"])

    op.add_column("food_logs", sa.Column("calories_total", sa.Float(), nullable=True))
    op.add_column("food_logs", sa.Column("protein_total_g", sa.Float(), nullable=True))
    op.add_column("food_logs", sa.Column("carbs_total_g", sa.Float(), nullable=True))
    op.add_column("food_logs", sa.Column("fat_total_g", sa.Float(), nullable=True))
    op.execute(
        """
        UPDATE food_logs AS fl
        SET
            calories_total = COALESCE(f.calories_per_100g, 0) * fl.quantity_g / 100,
            protein_total_g = COALESCE(f.protein_g, 0) * fl.quantity_g / 100,
            carbs_total_g = COALESCE(f.carbs_g, 0) * fl.quantity_g / 100,
            fat_total_g = COALESCE(f.fat_g, 0) * fl.quantity_g / 100
        FROM foods AS f
        WHERE fl.food_id = f.id
        """
    )
    op.alter_column("food_logs", "calories_total", nullable=False)
    op.alter_column("food_logs", "protein_total_g", nullable=False)
    op.alter_column("food_logs", "carbs_total_g", nullable=False)
    op.alter_column("food_logs", "fat_total_g", nullable=False)
    op.alter_column(
        "food_logs",
        "meal_type",
        existing_type=postgresql.ENUM("breakfast", "lunch", "dinner", "snack", name="mealtype"),
        type_=postgresql.ENUM("breakfast", "lunch", "dinner", "snack", name="meal_type", create_type=False),
        postgresql_using="meal_type::text::meal_type",
    )
    op.create_index("ix_food_logs_user_date", "food_logs", ["user_id", "logged_at"])

    op.add_column(
        "ai_scans",
        sa.Column("model_used", postgresql.ENUM("local_pth", "gpt4o", name="scan_model", create_type=False), nullable=True),
    )
    op.add_column("ai_scans", sa.Column("confidence", sa.Float(), nullable=True))
    op.add_column("ai_scans", sa.Column("inference_time_ms", sa.Integer(), nullable=True))
    op.add_column("ai_scans", sa.Column("vn_food_id", sa.Integer(), nullable=True))
    op.execute("UPDATE ai_scans SET model_used = 'gpt4o'::scan_model WHERE model_used IS NULL")
    op.alter_column("ai_scans", "model_used", nullable=False)
    op.create_foreign_key("fk_ai_scans_vn_food_id_food_database_vn", "ai_scans", "food_database_vn", ["vn_food_id"], ["id"])
    op.create_index("ix_ai_scans_user_date", "ai_scans", ["user_id", "scanned_at"])

    op.add_column(
        "recipes",
        sa.Column(
            "cuisine_type",
            postgresql.ENUM("vietnamese", "asian", "international", name="cuisine_type", create_type=False),
            nullable=True,
        ),
    )
    op.add_column("recipes", sa.Column("tags", JSONB, nullable=True))
    op.create_index("ix_recipes_is_public", "recipes", ["is_public"])

    _drop_type("foodsource")
    _drop_type("mealtype")
    _drop_type("subscriptionplan")
    _drop_type("subscriptionstatus")


def downgrade() -> None:
    _create_enum("foodsource", ("usda", "custom", "ai_generated", "user_created"))
    _create_enum("mealtype", ("breakfast", "lunch", "dinner", "snack"))
    _create_enum("subscriptionplan", ("free", "premium", "family"))
    _create_enum("subscriptionstatus", ("active", "cancelled", "expired", "trial"))

    op.drop_index("ix_recipes_is_public", table_name="recipes")
    op.drop_column("recipes", "tags")
    op.drop_column("recipes", "cuisine_type")

    op.drop_index("ix_ai_scans_user_date", table_name="ai_scans")
    op.drop_constraint("fk_ai_scans_vn_food_id_food_database_vn", "ai_scans", type_="foreignkey")
    op.drop_column("ai_scans", "vn_food_id")
    op.drop_column("ai_scans", "inference_time_ms")
    op.drop_column("ai_scans", "confidence")
    op.drop_column("ai_scans", "model_used")

    op.drop_index("ix_food_logs_user_date", table_name="food_logs")
    op.alter_column(
        "food_logs",
        "meal_type",
        existing_type=postgresql.ENUM("breakfast", "lunch", "dinner", "snack", name="meal_type"),
        type_=postgresql.ENUM("breakfast", "lunch", "dinner", "snack", name="mealtype", create_type=False),
        postgresql_using="meal_type::text::mealtype",
    )
    op.drop_column("food_logs", "fat_total_g")
    op.drop_column("food_logs", "carbs_total_g")
    op.drop_column("food_logs", "protein_total_g")
    op.drop_column("food_logs", "calories_total")

    op.drop_index("ix_foods_source", table_name="foods")
    op.drop_index("ix_foods_name_vi", table_name="foods")
    op.drop_constraint("fk_foods_created_by_users", "foods", type_="foreignkey")
    op.drop_constraint("fk_foods_vn_food_id_food_database_vn", "foods", type_="foreignkey")
    op.alter_column("foods", "source", server_default=None)
    op.alter_column(
        "foods",
        "source",
        existing_type=postgresql.ENUM(
            "usda",
            "custom",
            "ai_generated",
            "user_created",
            "vn_database",
            name="food_source",
        ),
        type_=postgresql.ENUM("usda", "custom", "ai_generated", "user_created", name="foodsource", create_type=False),
        postgresql_using="source::text::foodsource",
        server_default=sa.text("'custom'::foodsource"),
    )
    op.drop_column("foods", "created_by")
    op.drop_column("foods", "vn_food_id")
    op.drop_column("foods", "serving_size_g")
    op.drop_column("foods", "cuisine_type")

    op.drop_index("ix_food_vn_name_vi", table_name="food_database_vn")
    op.drop_index("ix_food_vn_class_index", table_name="food_database_vn")
    op.drop_table("food_database_vn")

    op.alter_column("subscriptions", "status", server_default=None)
    op.alter_column(
        "subscriptions",
        "status",
        existing_type=postgresql.ENUM("active", "cancelled", "expired", "trial", name="subscription_status"),
        type_=postgresql.ENUM("active", "cancelled", "expired", "trial", name="subscriptionstatus", create_type=False),
        postgresql_using="status::text::subscriptionstatus",
        server_default=sa.text("'active'::subscriptionstatus"),
    )
    op.alter_column("subscriptions", "plan", server_default=None)
    op.alter_column(
        "subscriptions",
        "plan",
        existing_type=postgresql.ENUM("free", "premium", "family", name="subscription_plan"),
        type_=postgresql.ENUM("free", "premium", "family", name="subscriptionplan", create_type=False),
        postgresql_using="plan::text::subscriptionplan",
        server_default=sa.text("'free'::subscriptionplan"),
    )
    op.drop_column("subscriptions", "trial_ends_at")

    op.alter_column("user_profiles", "activity_level", existing_type=sa.Enum(name="activity_level"), type_=sa.String(50), postgresql_using="activity_level::text")
    op.alter_column("user_profiles", "goal", existing_type=sa.Enum(name="user_goal"), type_=sa.String(50), postgresql_using="goal::text")
    op.drop_column("user_profiles", "daily_fat_goal_g")
    op.drop_column("user_profiles", "daily_carbs_goal_g")
    op.drop_column("user_profiles", "daily_protein_goal_g")
    op.drop_column("user_profiles", "weekly_goal_kg")
    op.drop_column("user_profiles", "target_weight_kg")

    op.alter_column("users", "dob", existing_type=sa.Date(), type_=sa.DateTime(), postgresql_using="dob::timestamp")
    op.drop_column("users", "onboarding_completed")
    op.drop_column("users", "avatar_url")

    _drop_type("scan_model")
    _drop_type("subscription_status")
    _drop_type("subscription_plan")
    _drop_type("meal_type")
    _drop_type("cuisine_type")
    _drop_type("food_source")
    _drop_type("user_goal")
    _drop_type("activity_level")
