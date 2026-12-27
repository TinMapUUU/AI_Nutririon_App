"""Add recipe macro columns, daily water goal, and water_logs table.

Revision ID: 020
Revises: 019
"""

from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql


revision: str = "020"
down_revision: Union[str, None] = "019"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column("recipes", sa.Column("protein_g", sa.Float(), nullable=True))
    op.add_column("recipes", sa.Column("carbs_g", sa.Float(), nullable=True))
    op.add_column("recipes", sa.Column("fat_g", sa.Float(), nullable=True))
    op.add_column("recipes", sa.Column("fiber_g", sa.Float(), nullable=True))

    op.add_column(
        "user_profiles",
        sa.Column(
            "daily_water_goal_ml",
            sa.Integer(),
            nullable=False,
            server_default=sa.text("2000"),
        ),
    )

    op.create_table(
        "water_logs",
        sa.Column("id", postgresql.UUID(as_uuid=False), primary_key=True),
        sa.Column(
            "user_id",
            postgresql.UUID(as_uuid=False),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("amount_ml", sa.Integer(), nullable=False),
        sa.Column("logged_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("client_request_id", sa.String(length=64), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint(
            "amount_ml > 0 AND amount_ml <= 5000",
            name="ck_water_logs_amount_range",
        ),
    )
    op.create_index("ix_water_logs_user_date", "water_logs", ["user_id", "logged_at"])
    op.create_index(
        "uq_water_logs_user_client_req",
        "water_logs",
        ["user_id", "client_request_id"],
        unique=True,
        postgresql_where=sa.text("client_request_id IS NOT NULL"),
    )


def downgrade() -> None:
    op.drop_index("uq_water_logs_user_client_req", table_name="water_logs")
    op.drop_index("ix_water_logs_user_date", table_name="water_logs")
    op.drop_table("water_logs")
    op.drop_column("user_profiles", "daily_water_goal_ml")
    op.drop_column("recipes", "fiber_g")
    op.drop_column("recipes", "fat_g")
    op.drop_column("recipes", "carbs_g")
    op.drop_column("recipes", "protein_g")
