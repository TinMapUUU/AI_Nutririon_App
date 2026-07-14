"""Add RevenueCat subscription fields and usage logs.

Revision ID: 009
Revises: 008
Create Date: 2026-07-13
"""

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


revision = "009"
down_revision = "008"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute("ALTER TYPE subscription_status ADD VALUE IF NOT EXISTS 'grace_period'")
    op.execute("ALTER TYPE subscription_status ADD VALUE IF NOT EXISTS 'billing_issue'")

    subscription_store = postgresql.ENUM("web", "app_store", "play_store", name="subscription_store")
    usage_action_type = postgresql.ENUM(
        "recipe_url",
        "recipe_image",
        "scan_calorie",
        "optimize",
        "identify_dish",
        name="usage_action_type",
        create_type=False,
    )
    usage_pool_type = postgresql.ENUM("nutrition_scan", "recipe_ai", name="usage_pool_type", create_type=False)

    subscription_store.create(op.get_bind(), checkfirst=True)
    usage_action_type.create(op.get_bind(), checkfirst=True)
    usage_pool_type.create(op.get_bind(), checkfirst=True)

    op.execute("ALTER TABLE subscriptions ADD COLUMN IF NOT EXISTS revenuecat_app_user_id VARCHAR(255)")
    op.execute("ALTER TABLE subscriptions ADD COLUMN IF NOT EXISTS entitlement VARCHAR(64)")
    op.execute("ALTER TABLE subscriptions ADD COLUMN IF NOT EXISTS product_id VARCHAR(128)")
    op.execute("ALTER TABLE subscriptions ADD COLUMN IF NOT EXISTS is_lifetime BOOLEAN NOT NULL DEFAULT FALSE")
    op.execute("ALTER TABLE subscriptions ADD COLUMN IF NOT EXISTS will_renew BOOLEAN NOT NULL DEFAULT FALSE")
    op.execute("ALTER TABLE subscriptions ADD COLUMN IF NOT EXISTS store subscription_store")
    op.execute("ALTER TABLE subscriptions ADD COLUMN IF NOT EXISTS current_period_end TIMESTAMP WITH TIME ZONE")
    op.execute("CREATE INDEX IF NOT EXISTS ix_subscriptions_revenuecat_app_user_id ON subscriptions (revenuecat_app_user_id)")

    op.execute(
        """
        CREATE TABLE IF NOT EXISTS revenuecat_events (
            id VARCHAR(255) PRIMARY KEY,
            event_type VARCHAR(80) NOT NULL,
            app_user_id VARCHAR(255),
            payload JSONB NOT NULL,
            processed_at TIMESTAMP WITH TIME ZONE NOT NULL
        )
        """
    )
    op.execute("CREATE INDEX IF NOT EXISTS ix_revenuecat_events_event_type ON revenuecat_events (event_type)")
    op.execute("CREATE INDEX IF NOT EXISTS ix_revenuecat_events_app_user_id ON revenuecat_events (app_user_id)")

    op.execute(
        """
        CREATE TABLE IF NOT EXISTS usage_logs (
            id UUID PRIMARY KEY,
            user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            action_type usage_action_type NOT NULL,
            pool_type usage_pool_type NOT NULL,
            credit_cost DOUBLE PRECISION NOT NULL,
            cost_usd_estimate DOUBLE PRECISION NOT NULL,
            matched_local_model BOOLEAN NOT NULL,
            created_at TIMESTAMP WITH TIME ZONE NOT NULL
        )
        """
    )
    op.execute("CREATE INDEX IF NOT EXISTS ix_usage_logs_user_pool_created ON usage_logs (user_id, pool_type, created_at)")
    op.execute("CREATE INDEX IF NOT EXISTS ix_usage_logs_user_action_created ON usage_logs (user_id, action_type, created_at)")

    op.execute("ALTER TABLE subscriptions ALTER COLUMN is_lifetime DROP DEFAULT")
    op.execute("ALTER TABLE subscriptions ALTER COLUMN will_renew DROP DEFAULT")


def downgrade() -> None:
    op.drop_index("ix_usage_logs_user_action_created", table_name="usage_logs")
    op.drop_index("ix_usage_logs_user_pool_created", table_name="usage_logs")
    op.drop_table("usage_logs")
    op.drop_index("ix_revenuecat_events_app_user_id", table_name="revenuecat_events")
    op.drop_index("ix_revenuecat_events_event_type", table_name="revenuecat_events")
    op.drop_table("revenuecat_events")

    op.drop_index("ix_subscriptions_revenuecat_app_user_id", table_name="subscriptions")
    op.drop_column("subscriptions", "current_period_end")
    op.drop_column("subscriptions", "store")
    op.drop_column("subscriptions", "will_renew")
    op.drop_column("subscriptions", "is_lifetime")
    op.drop_column("subscriptions", "product_id")
    op.drop_column("subscriptions", "entitlement")
    op.drop_column("subscriptions", "revenuecat_app_user_id")

    postgresql.ENUM(name="usage_pool_type").drop(op.get_bind(), checkfirst=True)
    postgresql.ENUM(name="usage_action_type").drop(op.get_bind(), checkfirst=True)
    postgresql.ENUM(name="subscription_store").drop(op.get_bind(), checkfirst=True)
