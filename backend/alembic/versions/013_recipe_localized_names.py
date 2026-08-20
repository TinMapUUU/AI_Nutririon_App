"""Add backward-compatible recipe name localization metadata.

Revision ID: 013
Revises: 012
Create Date: 2026-08-18
"""

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


revision = "013"
down_revision = "012"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("recipes", sa.Column("original_name", sa.String(length=255), nullable=True))
    op.add_column("recipes", sa.Column("localized_names", postgresql.JSONB(), nullable=True))
    op.add_column("recipes", sa.Column("name_source", sa.String(length=8), nullable=True))
    op.create_check_constraint(
        "ck_recipes_name_source",
        "recipes",
        "name_source IS NULL OR name_source IN ('AI', 'USER')",
    )


def downgrade() -> None:
    op.drop_constraint("ck_recipes_name_source", "recipes", type_="check")
    op.drop_column("recipes", "name_source")
    op.drop_column("recipes", "localized_names")
    op.drop_column("recipes", "original_name")
