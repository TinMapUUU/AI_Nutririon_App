"""add food scan tracking

Revision ID: 004
Revises: 003
Create Date: 2026-07-03 00:00:00.000000
"""

from alembic import op
import sqlalchemy as sa

revision = "004"
down_revision = "003"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column(
        "foods",
        sa.Column("scan_count", sa.Integer(), nullable=False, server_default=sa.text("0")),
    )
    op.add_column("foods", sa.Column("last_scanned", sa.DateTime(timezone=True), nullable=True))


def downgrade() -> None:
    op.drop_column("foods", "last_scanned")
    op.drop_column("foods", "scan_count")
