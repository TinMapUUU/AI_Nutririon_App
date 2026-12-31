from contextlib import asynccontextmanager
import logging
from pathlib import Path

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse, JSONResponse
from redis.asyncio import Redis
from app.core.config import settings
from app.api.router import api_router
from app.services.coach_provider import build_coach_provider
from app.services.usage_service import QuotaReservationExpiredError

logger = logging.getLogger("uvicorn.error")
DELETE_ACCOUNT_PAGE = Path(__file__).resolve().parent / "static" / "delete-account.html"
AUTH_BRIDGE_PAGE = Path(__file__).resolve().parent / "static" / "auth-bridge.html"


@asynccontextmanager
async def lifespan(app: FastAPI):
    app.state.redis = Redis.from_url(settings.REDIS_URL, decode_responses=True)
    app.state.coach_provider = build_coach_provider(settings)
    logger.info("APP_STARTUP_READY ai_scan_provider=openai_vision")
    try:
        yield
    finally:
        if app.state.coach_provider is not None:
            await app.state.coach_provider.aclose()
        await app.state.redis.aclose()


app = FastAPI(
    title="AI Nutrition API",
    version="1.0.0",
    docs_url="/docs" if settings.ENVIRONMENT == "development" else None,
    redoc_url=None,
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins_list,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(api_router, prefix="/api/v1")


@app.exception_handler(QuotaReservationExpiredError)
async def quota_reservation_expired_handler(
    _request: Request,
    _exc: QuotaReservationExpiredError,
):
    return JSONResponse(
        status_code=408,
        content={"detail": "quota_reservation_expired"},
    )


@app.api_route(
    "/delete-account",
    methods=["GET", "HEAD"],
    include_in_schema=False,
    response_class=FileResponse,
)
@app.api_route(
    "/delete-account.html",
    methods=["GET", "HEAD"],
    include_in_schema=False,
    response_class=FileResponse,
)
async def delete_account_page():
    return FileResponse(DELETE_ACCOUNT_PAGE, media_type="text/html")


@app.api_route(
    "/",
    methods=["GET", "HEAD"],
    include_in_schema=False,
    response_class=FileResponse,
)
@app.api_route(
    "/verify-email",
    methods=["GET", "HEAD"],
    include_in_schema=False,
    response_class=FileResponse,
)
@app.api_route(
    "/verify-email.html",
    methods=["GET", "HEAD"],
    include_in_schema=False,
    response_class=FileResponse,
)
@app.api_route(
    "/auth/callback",
    methods=["GET", "HEAD"],
    include_in_schema=False,
    response_class=FileResponse,
)
@app.api_route(
    "/reset-password",
    methods=["GET", "HEAD"],
    include_in_schema=False,
    response_class=FileResponse,
)
async def auth_bridge_page():
    return FileResponse(AUTH_BRIDGE_PAGE, media_type="text/html")


@app.get("/health")
async def health():
    return {"status": "ok", "environment": settings.ENVIRONMENT}
