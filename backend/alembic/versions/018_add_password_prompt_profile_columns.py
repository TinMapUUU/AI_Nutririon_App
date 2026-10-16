"""Add password prompt tracking and has_password flag to user_profiles.

Revision ID: 018
Revises: 017
"""

from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op


revision: str = "018"
down_revision: Union[str, None] = "017"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column(
        "user_profiles",
        sa.Column("has_password", sa.Boolean(), nullable=False, server_default=sa.text("false")),
    )
    op.add_column(
        "user_profiles",
        sa.Column("password_prompt_count", sa.Integer(), nullable=False, server_default=sa.text("0")),
    )
    op.add_column(
        "user_profiles",
        sa.Column("password_prompt_last_at", sa.DateTime(timezone=True), nullable=True),
    )


def downgrade() -> None:
    op.drop_column("user_profiles", "password_prompt_last_at")
    op.drop_column("user_profiles", "password_prompt_count")
    op.drop_column("user_profiles", "has_password")
