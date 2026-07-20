from typing import Any

from fastapi import APIRouter, Depends, HTTPException, Response, status
from pydantic import BaseModel
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.models.user import LanguagePack

router = APIRouter()


class LanguageOption(BaseModel):
    locale: str
    name: str
    bundled: bool


BUNDLED_LANGUAGES = {
    "vi": "Ti\u1ebfng Vi\u1ec7t",
    "en": "English",
}


@router.get("", response_model=list[LanguageOption])
@router.get("/", response_model=list[LanguageOption], include_in_schema=False)
async def list_languages(db: AsyncSession = Depends(get_db)):
    languages = [
        LanguageOption(locale=locale, name=name, bundled=True)
        for locale, name in BUNDLED_LANGUAGES.items()
    ]

    result = await db.execute(
        select(LanguagePack).where(LanguagePack.is_active.is_(True)).order_by(LanguagePack.name.asc())
    )
    for pack in result.scalars().all():
        if pack.locale in BUNDLED_LANGUAGES:
            continue
        languages.append(LanguageOption(locale=pack.locale, name=pack.name, bundled=False))

    return languages


@router.get("/{locale}/translations")
async def get_language_translations(
    locale: str,
    response: Response,
    db: AsyncSession = Depends(get_db),
) -> dict[str, Any]:
    normalized_locale = locale.lower().strip()
    result = await db.execute(
        select(LanguagePack).where(
            LanguagePack.locale == normalized_locale,
            LanguagePack.is_active.is_(True),
        )
    )
    pack = result.scalar_one_or_none()
    if not pack:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Language pack not found")

    response.headers["Cache-Control"] = "max-age=3600"
    return pack.translations
