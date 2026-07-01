"""align timestamp timezones

Revision ID: 003
Revises: 002
Create Date: 2026-07-01 00:05:00.000000
"""

from alembic import op
import sqlalchemy as sa

revision = "003"
down_revision = "002"
branch_labels = None
depends_on = None


TIMESTAMP_COLUMNS = (
    ("users", ("created_at", "updated_at")),
    ("user_profiles", ("updated_at",)),
    ("subscriptions", ("expires_at", "created_at", "updated_at")),
    ("foods", ("created_at",)),
    ("food_logs", ("logged_at", "created_at")),
    ("ai_scans", ("scanned_at",)),
    ("recipes", ("created_at", "updated_at")),
    ("meal_plans", ("created_at",)),
)


def upgrade() -> None:
    for table_name, columns in TIMESTAMP_COLUMNS:
        for column_name in columns:
            op.alter_column(
                table_name,
                column_name,
                existing_type=sa.DateTime(),
                type_=sa.DateTime(timezone=True),
                postgresql_using=f"{column_name} AT TIME ZONE 'UTC'",
            )


def downgrade() -> None:
    for table_name, columns in TIMESTAMP_COLUMNS:
        for column_name in columns:
            op.alter_column(
                table_name,
                column_name,
                existing_type=sa.DateTime(timezone=True),
                type_=sa.DateTime(),
                postgresql_using=f"{column_name} AT TIME ZONE 'UTC'",
            )
