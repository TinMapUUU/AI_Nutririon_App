from fastapi import APIRouter
from pydantic import BaseModel

from app.core.config import settings

router = APIRouter()


class AppVersionResponse(BaseModel):
    min_version: str
    latest_version: str
    update_url_android: str
    enabled: bool


@router.get("/version-check", response_model=AppVersionResponse)
async def check_app_version() -> AppVersionResponse:
    return AppVersionResponse(
        min_version=settings.APP_MIN_VERSION,
        latest_version=settings.APP_LATEST_VERSION,
        update_url_android=settings.APP_UPDATE_URL_ANDROID,
        enabled=settings.APP_UPDATE_CHECK_ENABLED,
    )
