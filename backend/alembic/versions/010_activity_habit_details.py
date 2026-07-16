"""Add activity habit detail fields to user profiles.

Revision ID: 010
Revises: 009
Create Date: 2026-07-16
"""

from alembic import op


revision = "010"
down_revision = "009"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute("ALTER TABLE user_profiles ADD COLUMN IF NOT EXISTS activity_type JSON")
    op.execute("ALTER TABLE user_profiles ADD COLUMN IF NOT EXISTS sessions_per_week INTEGER")
    op.execute("ALTER TABLE user_profiles ADD COLUMN IF NOT EXISTS minutes_per_session INTEGER")
    op.execute("ALTER TABLE user_profiles ADD COLUMN IF NOT EXISTS workout_style VARCHAR(32)")


def downgrade() -> None:
    op.drop_column("user_profiles", "workout_style")
    op.drop_column("user_profiles", "minutes_per_session")
    op.drop_column("user_profiles", "sessions_per_week")
    op.drop_column("user_profiles", "activity_type")
