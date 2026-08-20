"""Add V2 nutrition metadata, preferences, and single-device sessions.

Revision ID: 014
Revises: 013
Create Date: 2026-08-18
"""

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


revision = "014"
down_revision = "013"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("foods", sa.Column("nutrients_per_100", postgresql.JSONB(), nullable=True))
    op.add_column("food_logs", sa.Column("fiber_total_g", sa.Float(), nullable=True))
    op.add_column("food_logs", sa.Column("nutrients_snapshot", postgresql.JSONB(), nullable=True))
    op.add_column("recipes", sa.Column("nutrients_per_serving", postgresql.JSONB(), nullable=True))
    op.add_column("user_profiles", sa.Column("cuisine_preferences", postgresql.JSONB(), nullable=True))
    op.add_column("user_profiles", sa.Column("dietary_preferences", postgresql.JSONB(), nullable=True))
    op.add_column("user_profiles", sa.Column("allergies", postgresql.JSONB(), nullable=True))

    op.create_table(
        "user_device_sessions",
        sa.Column("id", postgresql.UUID(as_uuid=False), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=False), nullable=False),
        sa.Column("device_hash", sa.String(length=64), nullable=False),
        sa.Column("device_label", sa.String(length=120), nullable=True),
        sa.Column("verified_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("last_seen_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("revoked_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_user_device_sessions_user_id", "user_device_sessions", ["user_id"])
    op.create_index(
        "uq_user_device_sessions_one_active",
        "user_device_sessions",
        ["user_id"],
        unique=True,
        postgresql_where=sa.text("revoked_at IS NULL"),
    )

    op.create_table(
        "device_transfer_challenges",
        sa.Column("id", postgresql.UUID(as_uuid=False), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=False), nullable=False),
        sa.Column("requested_device_hash", sa.String(length=64), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("completed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(
        "ix_device_transfer_challenges_user_created",
        "device_transfer_challenges",
        ["user_id", "created_at"],
    )


def downgrade() -> None:
    op.drop_index("ix_device_transfer_challenges_user_created", table_name="device_transfer_challenges")
    op.drop_table("device_transfer_challenges")
    op.drop_index("uq_user_device_sessions_one_active", table_name="user_device_sessions")
    op.drop_index("ix_user_device_sessions_user_id", table_name="user_device_sessions")
    op.drop_table("user_device_sessions")
    op.drop_column("user_profiles", "allergies")
    op.drop_column("user_profiles", "dietary_preferences")
    op.drop_column("user_profiles", "cuisine_preferences")
    op.drop_column("recipes", "nutrients_per_serving")
    op.drop_column("food_logs", "nutrients_snapshot")
    op.drop_column("food_logs", "fiber_total_g")
    op.drop_column("foods", "nutrients_per_100")
