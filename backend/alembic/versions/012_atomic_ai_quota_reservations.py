"""Add atomic AI quota reservations and subscription period start.

Revision ID: 012
Revises: 011
Create Date: 2026-07-29
"""

from alembic import op


revision = "012"
down_revision = "011"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute("ALTER TYPE usage_action_type ADD VALUE IF NOT EXISTS 'recipe_create'")
    op.execute("ALTER TYPE usage_action_type ADD VALUE IF NOT EXISTS 'recipe_optimize'")
    op.execute(
        """
        DO $$
        BEGIN
            CREATE TYPE quota_reservation_status AS ENUM ('reserved', 'completed', 'refunded');
        EXCEPTION
            WHEN duplicate_object THEN NULL;
        END
        $$;
        """
    )
    op.execute(
        "ALTER TABLE subscriptions "
        "ADD COLUMN IF NOT EXISTS current_period_start TIMESTAMP WITH TIME ZONE"
    )
    op.execute(
        """
        CREATE TABLE IF NOT EXISTS quota_reservations (
            id UUID PRIMARY KEY,
            user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            plan_key VARCHAR(32) NOT NULL,
            action_type usage_action_type NOT NULL,
            pool_type usage_pool_type NOT NULL,
            period_start TIMESTAMP WITH TIME ZONE NOT NULL,
            period_end TIMESTAMP WITH TIME ZONE NOT NULL,
            amount DOUBLE PRECISION NOT NULL CHECK (amount > 0),
            status quota_reservation_status NOT NULL,
            expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
            completed_at TIMESTAMP WITH TIME ZONE,
            refunded_at TIMESTAMP WITH TIME ZONE,
            created_at TIMESTAMP WITH TIME ZONE NOT NULL,
            CONSTRAINT ck_quota_reservation_period CHECK (period_start < period_end)
        )
        """
    )
    op.execute(
        "CREATE INDEX IF NOT EXISTS ix_quota_reservations_user_pool_period "
        "ON quota_reservations (user_id, pool_type, period_start, period_end)"
    )
    op.execute(
        "CREATE INDEX IF NOT EXISTS ix_quota_reservations_status_expires "
        "ON quota_reservations (status, expires_at)"
    )


def downgrade() -> None:
    op.execute("DROP INDEX IF EXISTS ix_quota_reservations_status_expires")
    op.execute("DROP INDEX IF EXISTS ix_quota_reservations_user_pool_period")
    op.execute("DROP TABLE IF EXISTS quota_reservations")
    op.execute("DROP TYPE IF EXISTS quota_reservation_status")
    op.execute("ALTER TABLE subscriptions DROP COLUMN IF EXISTS current_period_start")
    # PostgreSQL enum values are intentionally retained because removing values is unsafe.
