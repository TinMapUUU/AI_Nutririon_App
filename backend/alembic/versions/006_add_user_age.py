"""add user age

Revision ID: 006
Revises: 005
Create Date: 2026-07-07 00:00:00.000000
"""

from alembic import op
import sqlalchemy as sa

revision = "006"
down_revision = "005"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("users", sa.Column("age", sa.Integer(), nullable=True))
    op.execute("UPDATE users SET age = GREATEST(1, DATE_PART('year', AGE(dob))::int) WHERE dob IS NOT NULL")


def downgrade() -> None:
    op.drop_column("users", "age")
