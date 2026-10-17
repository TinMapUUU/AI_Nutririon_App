from datetime import date, timedelta

from fastapi import APIRouter, Depends, HTTPException, Query, Request, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.database import get_db
from app.core.dependencies import get_premium_user
from app.core.rate_limit import get_rate_limiter
from app.core.locale import normalize_auth_locale, parse_accept_language
from app.models.food import Food
from app.models.recipe import Recipe
from app.models.user import User
from app.schemas.nutrition import (
    CoachInsight,
    DailyMicronutrients,
    MicronutrientPanel,
    PersonalizedMealSuggestions,
    WeeklyNutritionReport,
)
from app.schemas.recommendation import CoachChatRequest, CoachChatResponse, RecommendationResult
from app.services.coach_service import build_legacy_coach_response, coach_feature_variant, run_coach_v2
from app.services.coach_state_service import CoachStateStore, CoachStateUnavailable, DuplicateRequestInProgress
from app.services.nutrition_service import APP_TIMEZONE, aggregate_micronutrients, day_bounds, get_logs_between, sum_macros
from app.services.recommendation_engine import recommend_next_meal


router = APIRouter()
coach_rate_limit = get_rate_limiter(
    "nutrition_coach",
    settings.AI_COACH_RATE_LIMIT_PER_MINUTE,
    60,
    fail_closed=settings.AI_COACH_V2_ENABLED,
    hash_identity=True,
)


def _panel_disclaimer(user: User) -> str:
    user_locale = getattr(user, "locale", "en") or "en"
    return (
        "Chỉ hiển thị dữ liệu có nguồn đã xác minh; không dùng để chẩn đoán thiếu chất."
        if user_locale.startswith("vi")
        else "Only verified-source data is shown; this does not diagnose deficiency."
    )


@router.get("/recommendations/next-meal", response_model=RecommendationResult)
async def get_next_meal_recommendations(
    target_date: date | None = Query(default=None, alias="date"),
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    return await recommend_next_meal(db, current_user, target_date or date.today())


@router.post(
    "/coach/chat",
    response_model=CoachChatResponse,
    dependencies=[Depends(coach_rate_limit)],
)
async def chat_with_coach(
    body: CoachChatRequest,
    request: Request,
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    raw_accept = request.headers.get("accept-language")
    if raw_accept and raw_accept.strip():
        effective_locale = parse_accept_language(raw_accept, fallback="en")
    elif getattr(current_user, "locale", None) and str(current_user.locale).strip():
        effective_locale = normalize_auth_locale(current_user.locale)
    else:
        effective_locale = "en"

    variant = coach_feature_variant(str(current_user.id), settings)
    if variant == "legacy":
        return await build_legacy_coach_response(db, current_user, body, locale=effective_locale)
    state_store = CoachStateStore(
        getattr(request.app.state, "redis", None),
        conversation_ttl_seconds=settings.AI_COACH_CONVERSATION_TTL_SECONDS,
        idempotency_ttl_seconds=settings.AI_COACH_IDEMPOTENCY_TTL_SECONDS,
        wait_timeout_ms=settings.AI_COACH_TOTAL_TIMEOUT_MS + 1000,
    )
    try:
        response = await run_coach_v2(
            db=db,
            user=current_user,
            body=body,
            state_store=state_store,
            provider=getattr(request.app.state, "coach_provider", None),
            settings=settings,
            variant=variant,
            persist=variant == "v2",
            locale=effective_locale,
        )
        if variant == "shadow":
            return await build_legacy_coach_response(db, current_user, body, locale=effective_locale)
        return response
    except CoachStateUnavailable as exc:
        if variant == "shadow":
            return await build_legacy_coach_response(db, current_user, body, locale=effective_locale)
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail={"code": "coach_state_unavailable", "message": "AI Coach is temporarily unavailable."},
        ) from exc
    except DuplicateRequestInProgress as exc:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail={"code": "coach_request_in_progress", "message": "This Coach request is still processing."},
            headers={"Retry-After": "1"},
        ) from exc


@router.get("/foods/{food_id}/micronutrients", response_model=MicronutrientPanel)
async def get_food_micronutrients(
    food_id: str,
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    food = (await db.execute(select(Food).where(Food.id == food_id))).scalar_one_or_none()
    if not food:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Food not found")
    trusted = bool(food.is_verified or food.source.value in {"usda", "vn_database"})
    values = food.nutrients_per_100 if trusted else {}
    nutrients = [
        {"key": key, "amount": value["amount"], "unit": value["unit"], "source": value.get("source") or food.source.value}
        for key, value in (values or {}).items()
        if isinstance(value, dict) and isinstance(value.get("amount"), (int, float)) and value.get("unit") in {"g", "mg", "ug"}
    ]
    if trusted and food.sodium_mg > 0 and not any(item["key"] == "sodium" for item in nutrients):
        nutrients.append({"key": "sodium", "amount": food.sodium_mg, "unit": "mg", "source": food.source.value})
    return MicronutrientPanel(basis_label="100 g", nutrients=nutrients, disclaimer=_panel_disclaimer(current_user))


@router.get("/recipes/{recipe_id}/micronutrients", response_model=MicronutrientPanel)
async def get_recipe_micronutrients(
    recipe_id: str,
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    recipe = (await db.execute(select(Recipe).where(Recipe.id == recipe_id, Recipe.user_id == current_user.id))).scalar_one_or_none()
    if not recipe:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Recipe not found")
    nutrients = [
        {"key": key, "amount": value["amount"], "unit": value["unit"], "source": value.get("source") or "verified_recipe_source"}
        for key, value in (recipe.nutrients_per_serving or {}).items()
        if isinstance(value, dict) and isinstance(value.get("amount"), (int, float)) and value.get("unit") in {"g", "mg", "ug"}
    ]
    return MicronutrientPanel(basis_label="1 serving", nutrients=nutrients, disclaimer=_panel_disclaimer(current_user))


@router.get("/daily/micronutrients", response_model=DailyMicronutrients)
async def get_daily_micronutrients(
    target_date: date | None = Query(default=None, alias="date"),
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    selected_date = target_date or date.today()
    start, end = day_bounds(selected_date)
    logs = await get_logs_between(db, current_user.id, start, end)
    nutrients, coverage, covered = aggregate_micronutrients(logs)
    disclaimer = (
        "Chỉ tính dữ liệu vi chất có nguồn đã xác minh; độ phủ không đủ không đồng nghĩa thiếu chất."
        if current_user.locale.startswith("vi")
        else "Only verified-source micronutrients are counted; incomplete coverage does not imply deficiency."
    )
    return DailyMicronutrients(date=selected_date, coverage_ratio=coverage, covered_logs=covered, total_logs=len(logs), nutrients=nutrients, disclaimer=disclaimer)


@router.get("/coach", response_model=CoachInsight)
async def get_coach_insight(
    target_date: date | None = Query(default=None, alias="date"),
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    selected_date = target_date or date.today()
    result = await recommend_next_meal(db, current_user, selected_date)
    vi = current_user.locale.startswith("vi")
    if not result.recommendations:
        return CoachInsight(date=selected_date, status="no_data", headline="Chưa có món an toàn đã xác minh" if vi else "No verified safe match yet", observations=result.safety_notices, next_actions=["Cập nhật ràng buộc trong Hồ sơ." if vi else "Review constraints in Profile."], based_on=result.based_on)
    top = result.recommendations[0]
    return CoachInsight(date=selected_date, status="on_track", headline=f"{'Bữa kế tiếp' if vi else 'Next meal'}: {top.name}", observations=top.reasons[:2], next_actions=[item.name for item in result.recommendations[1:4]], based_on=result.based_on)


@router.get("/weekly-report", response_model=WeeklyNutritionReport)
async def get_weekly_report(
    week_start: date | None = Query(default=None),
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    selected_start = week_start or (date.today() - timedelta(days=date.today().weekday()))
    start, _ = day_bounds(selected_start)
    _, end = day_bounds(selected_start + timedelta(days=6))
    logs = await get_logs_between(db, current_user.id, start, end)
    by_day: dict[date, list] = {}
    for log in logs:
        by_day.setdefault(log.logged_at.astimezone(APP_TIMEZONE).date(), []).append(log)
    daily = [sum_macros(day_logs) for day_logs in by_day.values()]
    divisor = len(daily) or 1
    goal = current_user.profile.daily_calorie_goal if current_user.profile else None
    within = sum(1 for item in daily if goal and goal * 0.9 <= item["calories"] <= goal * 1.1)
    _, coverage, _ = aggregate_micronutrients(logs)
    return WeeklyNutritionReport(
        week_start=selected_start, week_end=selected_start + timedelta(days=6), days_logged=len(daily),
        average_calories=round(sum(item["calories"] for item in daily) / divisor, 1),
        average_protein_g=round(sum(item["protein"] for item in daily) / divisor, 1),
        average_carbs_g=round(sum(item["carbs"] for item in daily) / divisor, 1),
        average_fat_g=round(sum(item["fat"] for item in daily) / divisor, 1),
        average_fiber_g=round(sum(item["fiber"] for item in daily) / divisor, 1),
        days_within_calorie_target=within, micronutrient_coverage_ratio=coverage,
        note="Trung bình chỉ tính các ngày có nhật ký." if current_user.locale.startswith("vi") else "Averages include logged days only.",
    )


@router.get("/meal-suggestions", response_model=PersonalizedMealSuggestions)
async def get_personalized_meal_suggestions(
    target_date: date | None = Query(default=None, alias="date"),
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    selected_date = target_date or date.today()
    result = await recommend_next_meal(db, current_user, selected_date)
    return PersonalizedMealSuggestions(
        date=selected_date,
        target_calories=result.target.calories,
        suggestions=[{
            "food_id": item.id, "name": item.name, "quantity_g": float(item.serving_label.removesuffix(" g")),
            "calories": item.nutrition.calories, "protein_g": item.nutrition.protein_g,
            "carbs_g": item.nutrition.carbs_g, "fat_g": item.nutrition.fat_g,
            "cuisine": None, "source": item.source,
        } for item in result.recommendations],
        disclaimer=result.safety_notices[0] if result.safety_notices else ("Gợi ý đã qua bộ lọc an toàn cá nhân hóa." if current_user.locale.startswith("vi") else "Suggestions passed personalized safety filters."),
    )
