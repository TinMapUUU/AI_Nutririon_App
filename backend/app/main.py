from contextlib import asynccontextmanager
import logging
from pathlib import Path

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from redis.asyncio import Redis
from app.core.config import settings
from app.api.router import api_router
from app.services.local_model_service import LocalModelService
from app.services.coach_provider import build_coach_provider

logger = logging.getLogger(__name__)
DELETE_ACCOUNT_PAGE = Path(__file__).resolve().parent / "static" / "delete-account.html"


@asynccontextmanager
async def lifespan(app: FastAPI):
    app.state.redis = Redis.from_url(settings.REDIS_URL, decode_responses=True)
    app.state.local_model = LocalModelService()
    app.state.coach_provider = build_coach_provider(settings)
    try:
        app.state.local_model.load()
    except Exception as exc:
        logger.warning("Local food classifier disabled: %s", exc)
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


@app.get("/health")
async def health():
    return {"status": "ok", "environment": settings.ENVIRONMENT}
