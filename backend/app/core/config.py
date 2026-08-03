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
    CORS_ORIGINS: str = "http://localhost:3000,http://localhost:8081"
    AI_SCAN_OPENAI_FALLBACK_ENABLED: bool = True
    LOCAL_MODEL_CONFIDENCE_THRESHOLD: float = 0.25
    S3_BUCKET: str = ""
    S3_REGION: str = "ap-southeast-1"
    AWS_ACCESS_KEY_ID: str = ""
    AWS_SECRET_ACCESS_KEY: str = ""

    @property
    def cors_origins_list(self) -> list[str]:
        return [o.strip() for o in self.CORS_ORIGINS.split(",")]

    class Config:
        env_file = ".env"


settings = Settings()
