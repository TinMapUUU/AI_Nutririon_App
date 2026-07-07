"""add weight goals

Revision ID: 005
Revises: 004
Create Date: 2026-07-06 00:00:00.000000
"""

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "005"
down_revision = "004"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("user_profiles", sa.Column("target_date", sa.Date(), nullable=True))

    op.create_table(
        "weight_goals",
        sa.Column("id", postgresql.UUID(as_uuid=False), primary_key=True),
        sa.Column(
            "user_id",
            postgresql.UUID(as_uuid=False),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("current_weight_kg", sa.Float(), nullable=False),
        sa.Column("target_weight_kg", sa.Float(), nullable=True),
        sa.Column("target_date", sa.Date(), nullable=True),
        sa.Column(
            "goal",
            postgresql.ENUM("lose_weight", "maintain", "gain_muscle", name="user_goal", create_type=False),
            nullable=False,
        ),
        sa.Column(
            "activity_level",
            postgresql.ENUM(
                "sedentary",
                "light",
                "moderate",
                "active",
                "very_active",
                name="activity_level",
                create_type=False,
            ),
            nullable=False,
        ),
        sa.Column("weekly_rate_kg", sa.Float(), nullable=False),
        sa.Column("bmr", sa.Float(), nullable=False),
        sa.Column("tdee", sa.Float(), nullable=False),
        sa.Column("daily_calorie_goal", sa.Integer(), nullable=False),
        sa.Column("protein_g", sa.Integer(), nullable=False),
        sa.Column("fat_g", sa.Integer(), nullable=False),
        sa.Column("carb_g", sa.Integer(), nullable=False),
        sa.Column("is_feasible", sa.Boolean(), nullable=False, server_default=sa.text("true")),
        sa.Column("suggested_target_date", sa.Date(), nullable=True),
        sa.Column("is_active", sa.Boolean(), nullable=False, server_default=sa.text("true")),
        sa.Column("calculated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.text("now()")),
    )
    op.create_index("ix_weight_goals_user_active", "weight_goals", ["user_id", "is_active"])
    op.create_index("ix_weight_goals_user_calculated_at", "weight_goals", ["user_id", "calculated_at"])


def downgrade() -> None:
    op.drop_index("ix_weight_goals_user_calculated_at", table_name="weight_goals")
    op.drop_index("ix_weight_goals_user_active", table_name="weight_goals")
    op.drop_table("weight_goals")
    op.drop_column("user_profiles", "target_date")
