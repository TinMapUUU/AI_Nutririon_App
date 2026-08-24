"""Add structured personalization fields.

Revision ID: 016
Revises: 015
"""

from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql


revision: str = "016"
down_revision: Union[str, None] = "015"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column("user_profiles", sa.Column("health_conditions", postgresql.JSONB(astext_type=sa.Text()), nullable=True))
    op.add_column("user_profiles", sa.Column("food_preferences", postgresql.JSONB(astext_type=sa.Text()), nullable=True))


def downgrade() -> None:
    op.drop_column("user_profiles", "food_preferences")
    op.drop_column("user_profiles", "health_conditions")
