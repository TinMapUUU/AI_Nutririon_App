"""Add user security fields and language packs.

Revision ID: 011
Revises: 010
Create Date: 2026-07-20
"""

from alembic import op


revision = "011"
down_revision = "010"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute("ALTER TABLE users ADD COLUMN IF NOT EXISTS phone VARCHAR(20)")
    op.execute("ALTER TABLE users ADD COLUMN IF NOT EXISTS phone_verified BOOLEAN NOT NULL DEFAULT false")
    op.execute("ALTER TABLE users ADD COLUMN IF NOT EXISTS email_verified BOOLEAN NOT NULL DEFAULT false")
    op.execute("ALTER TABLE users ADD COLUMN IF NOT EXISTS locale VARCHAR(10) NOT NULL DEFAULT 'vi'")
    op.execute("CREATE UNIQUE INDEX IF NOT EXISTS ix_users_phone_unique ON users(phone) WHERE phone IS NOT NULL")
    op.execute(
        """
        CREATE TABLE IF NOT EXISTS language_packs (
            id UUID PRIMARY KEY,
            locale VARCHAR(10) UNIQUE NOT NULL,
            name VARCHAR(50) NOT NULL,
            translations JSONB NOT NULL,
            is_active BOOLEAN NOT NULL DEFAULT true,
            version INT NOT NULL DEFAULT 1,
            updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
        )
        """
    )
    op.execute("CREATE INDEX IF NOT EXISTS ix_language_packs_locale ON language_packs(locale)")


def downgrade() -> None:
    op.drop_index("ix_language_packs_locale", table_name="language_packs")
    op.drop_table("language_packs")
    op.execute("DROP INDEX IF EXISTS ix_users_phone_unique")
    op.drop_column("users", "locale")
    op.drop_column("users", "email_verified")
    op.drop_column("users", "phone_verified")
    op.drop_column("users", "phone")
