from pydantic import field_validator
from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    DATABASE_URL: str
    REDIS_URL: str = "redis://localhost:6379/0"
    SUPABASE_URL: str = ""
    SUPABASE_SERVICE_KEY: str = ""
    SUPABASE_JWT_SECRET: str = ""
    OPENAI_API_KEY: str = ""
    ANTHROPIC_API_KEY: str = ""
    STRIPE_SECRET_KEY: str = ""
    STRIPE_WEBHOOK_SECRET: str = ""
    REVENUECAT_API_KEY: str = ""
    REVENUECAT_WEBHOOK_SECRET: str = ""
    REVENUECAT_MONTHLY_PRODUCT_ALIASES: str = ""
    REVENUECAT_ANNUAL_PRODUCT_ALIASES: str = ""
    REVENUECAT_LIFETIME_PRODUCT_ALIASES: str = ""
    STRIPE_PREMIUM_PRICE_ID: str = ""
    STRIPE_FAMILY_PRICE_ID: str = ""
    ENVIRONMENT: str = "development"
    SQL_ECHO: bool = False
    CORS_ORIGINS: str = "http://localhost:3000,http://localhost:8081,https://nutritionhealth.id.vn"
    AI_SCAN_OPENAI_FALLBACK_ENABLED: bool = True
    AI_SCAN_TIMEOUT_SECONDS: float = 15.0
    AI_COACH_PROVIDER: str = "openai"
    AI_COACH_MODEL: str = "gpt-4o-mini"
    AI_COACH_V2_ENABLED: bool = True
    AI_COACH_SHADOW_MODE: bool = False
    AI_COACH_V2_ROLLOUT_PERCENT: int = 100
    AI_COACH_V2_ALLOWLIST: str = ""
    AI_COACH_RATE_LIMIT_PER_MINUTE: int = 10
    AI_COACH_MAX_TOOL_CALLS: int = 3
    AI_COACH_TOOL_TIMEOUT_MS: int = 2000
    AI_COACH_TOTAL_TIMEOUT_MS: int = 20000
    AI_COACH_MAX_SAFETY_RETRIES: int = 1
    AI_COACH_CONVERSATION_TTL_SECONDS: int = 3600
    AI_COACH_IDEMPOTENCY_TTL_SECONDS: int = 86400
    AI_COACH_PROMPT_VERSION: str = "coach-v2.1"
    AI_COACH_CONTEXT_SCHEMA_VERSION: str = "2.0"
    AI_COACH_TOOL_SCHEMA_VERSION: str = "1.0"
    AI_COACH_SAFETY_RULE_VERSION: str = "2026-08-24"
    # Deprecated no-op: kept so existing .env / Render env vars do not trigger Pydantic extra='forbid' errors.
    LOCAL_MODEL_CONFIDENCE_THRESHOLD: float = 0.25
    S3_BUCKET: str = ""
    S3_REGION: str = "ap-southeast-1"
    AWS_ACCESS_KEY_ID: str = ""
    AWS_SECRET_ACCESS_KEY: str = ""
    APP_MIN_VERSION: str = "1.0.0"
    APP_LATEST_VERSION: str = "1.0.0"
    APP_UPDATE_URL_ANDROID: str = "market://details?id=com.ainutrition.app"
    APP_UPDATE_CHECK_ENABLED: bool = True

    @field_validator("DATABASE_URL", mode="before")
    @classmethod
    def normalize_database_url(cls, value: str) -> str:
        if value.startswith("postgres://"):
            return value.replace("postgres://", "postgresql+asyncpg://", 1)
        if value.startswith("postgresql://"):
            return value.replace("postgresql://", "postgresql+asyncpg://", 1)
        return value

    @property
    def cors_origins_list(self) -> list[str]:
        return [o.strip() for o in self.CORS_ORIGINS.split(",")]

    @property
    def ai_coach_allowlist(self) -> set[str]:
        return {value.strip() for value in self.AI_COACH_V2_ALLOWLIST.split(",") if value.strip()}

    class Config:
        env_file = ".env"


settings = Settings()
