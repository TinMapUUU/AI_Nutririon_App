import logging
import uuid
from datetime import date, datetime, time, timedelta, timezone
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Depends, HTTPException, Query, Request, status
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.database import get_db
from app.core.dependencies import get_current_user, get_premium_user
from app.core.locale import normalize_auth_locale, parse_accept_language
from app.core.rate_limit import get_rate_limiter
from app.core.timezone import get_request_timezone, local_today
from app.models.food import Food
from app.models.food_log import FoodLog
from app.models.garden import CoachMessage
from app.models.recipe import Recipe
from app.models.subscription import Subscription
from app.models.user import User, UserProfile
from app.models.water_log import WaterLog
from app.schemas.nutrition import (
    CoachHistoryResponse,
    CoachInsight,
    CoachMessageResponse,
    DailyMicronutrients,
    MicronutrientPanel,
    NutritionTrendsResponse,
    PersonalizedMealSuggestions,
    TrendDayPoint,
    WeeklyNutritionReport,
)
from app.schemas.recommendation import CoachChatRequest, CoachChatResponse, RecommendationResult
from app.services.coach_service import build_legacy_coach_response, coach_feature_variant, run_coach_v2
from app.services.coach_state_service import CoachStateStore, CoachStateUnavailable, DuplicateRequestInProgress
from app.services.nutrition_service import aggregate_micronutrients, day_bounds, get_logs_between, sum_macros
from app.services.payment_service import is_entitled
from app.services.recommendation_engine import recommend_next_meal


logger = logging.getLogger("uvicorn.error")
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


async def _persist_coach_exchange(
    db: AsyncSession,
    user_id: str,
    request_id: str | None,
    user_message: str,
    response: CoachChatResponse,
) -> None:
    try:
        if request_id:
            existing = await db.execute(
                select(CoachMessage.id)
                .where(CoachMessage.user_id == user_id, CoachMessage.request_id == request_id)
                .limit(1)
            )
            if existing.scalar_one_or_none() is not None:
                return
        now = datetime.now(timezone.utc)
        db.add(
            CoachMessage(
                id=str(uuid.uuid4()),
                user_id=user_id,
                request_id=request_id,
                role="user",
                content=user_message,
                metadata_json=None,
                created_at=now,
            )
        )
        db.add(
            CoachMessage(
                id=str(uuid.uuid4()),
                user_id=user_id,
                request_id=request_id,
                role="assistant",
                content=response.answer,
                metadata_json={
                    "quick_replies": list(response.quick_replies or []),
                    "confidence": response.confidence,
                    "disclaimer_required": response.disclaimer_required,
                },
                created_at=now + timedelta(microseconds=1),
            )
        )
        await db.flush()
    except Exception:
        logger.warning("coach_message_persistence_skipped", exc_info=True)


@router.get("/trends", response_model=NutritionTrendsResponse)
async def get_nutrition_trends(
    from_date: date = Query(..., alias="from"),
    to_date: date = Query(..., alias="to"),
    tz_info: tuple[str, ZoneInfo] = Depends(get_request_timezone),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    if from_date > to_date:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="'from' must be less than or equal to 'to'",
        )
    days_span = (to_date - from_date).days + 1
    if days_span > 90:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="Date range cannot exceed 90 days",
        )
    if days_span > 7:
        sub_result = await db.execute(
            select(Subscription).where(Subscription.user_id == current_user.id)
        )
        if not is_entitled(sub_result.scalar_one_or_none()):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail={"error": "premium_required", "message": "Tinh nang nay can goi Premium"},
            )

    tz_name, tz = tz_info
    start_local = datetime.combine(from_date, time.min, tzinfo=tz)
    end_local = datetime.combine(to_date + timedelta(days=1), time.min, tzinfo=tz)
    start_utc = start_local.astimezone(timezone.utc)
    end_utc = end_local.astimezone(timezone.utc)

    profile_result = await db.execute(
        select(UserProfile).where(UserProfile.user_id == current_user.id)
    )
    profile = profile_result.scalar_one_or_none()
    calorie_goal = profile.daily_calorie_goal if profile else None
    water_goal_ml = (
        int(profile.daily_water_goal_ml)
        if profile and getattr(profile, "daily_water_goal_ml", None)
        else 2000
    )

    food_day = func.date(func.timezone(tz_name, FoodLog.logged_at)).label("day")
    food_rows = await db.execute(
        select(
            food_day,
            func.coalesce(func.sum(FoodLog.calories_total), 0.0),
            func.coalesce(func.sum(FoodLog.protein_total_g), 0.0),
            func.coalesce(func.sum(FoodLog.carbs_total_g), 0.0),
            func.coalesce(func.sum(FoodLog.fat_total_g), 0.0),
        )
        .where(
            FoodLog.user_id == current_user.id,
            FoodLog.logged_at >= start_utc,
            FoodLog.logged_at < end_utc,
        )
        .group_by(food_day)
    )
    food_by_day = {row[0]: row[1:] for row in food_rows.all()}

    water_day = func.date(func.timezone(tz_name, WaterLog.logged_at)).label("day")
    water_rows = await db.execute(
        select(water_day, func.coalesce(func.sum(WaterLog.amount_ml), 0))
        .where(
            WaterLog.user_id == current_user.id,
            WaterLog.logged_at >= start_utc,
            WaterLog.logged_at < end_utc,
        )
        .group_by(water_day)
    )
    water_by_day = {row[0]: int(row[1]) for row in water_rows.all()}

    days: list[TrendDayPoint] = []
    for offset in range(days_span):
        day = from_date + timedelta(days=offset)
        cals, prot, carbs, fat = food_by_day.get(day, (0.0, 0.0, 0.0, 0.0))
        cals_rounded = round(float(cals), 1)
        water_ml = water_by_day.get(day, 0)
        goal_hit = bool(
            calorie_goal and calorie_goal > 0 and calorie_goal * 0.9 <= cals_rounded <= calorie_goal * 1.1
        )
        days.append(
            TrendDayPoint(
                date=day,
                calories=cals_rounded,
                calorie_goal=calorie_goal,
                protein_g=round(float(prot), 1),
                carbs_g=round(float(carbs), 1),
                fat_g=round(float(fat), 1),
                water_ml=water_ml,
                water_goal_ml=water_goal_ml,
                goal_hit=goal_hit,
            )
        )

    return NutritionTrendsResponse(
        from_date=from_date,
        to_date=to_date,
        timezone=tz_name,
        days=days,
    )


@router.get("/coach/history", response_model=CoachHistoryResponse)
async def get_coach_history(
    limit: int = Query(default=50, ge=1, le=100),
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(CoachMessage)
        .where(CoachMessage.user_id == current_user.id)
        .order_by(CoachMessage.created_at.desc())
        .limit(limit)
    )
    rows = list(result.scalars().all())
    rows.reverse()
    return CoachHistoryResponse(
        messages=[CoachMessageResponse.model_validate(row) for row in rows]
    )


@router.get("/recommendations/next-meal", response_model=RecommendationResult)
async def get_next_meal_recommendations(
    target_date: date | None = Query(default=None, alias="date"),
    tz_info: tuple[str, ZoneInfo] = Depends(get_request_timezone),
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    _, tz = tz_info
    return await recommend_next_meal(db, current_user, target_date or local_today(tz))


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
        if variant == "v2":
            await _persist_coach_exchange(
                db=db,
                user_id=current_user.id,
                request_id=body.request_id,
                user_message=body.message,
                response=response,
            )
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
    tz_info: tuple[str, ZoneInfo] = Depends(get_request_timezone),
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    _, tz = tz_info
    selected_date = target_date or local_today(tz)
    start, end = day_bounds(selected_date, tz)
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
    tz_info: tuple[str, ZoneInfo] = Depends(get_request_timezone),
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    _, tz = tz_info
    selected_date = target_date or local_today(tz)
    result = await recommend_next_meal(db, current_user, selected_date)
    vi = current_user.locale.startswith("vi")
    if not result.recommendations:
        return CoachInsight(date=selected_date, status="no_data", headline="Chưa có món an toàn đã xác minh" if vi else "No verified safe match yet", observations=result.safety_notices, next_actions=["Cập nhật ràng buộc trong Hồ sơ." if vi else "Review constraints in Profile."], based_on=result.based_on)
    top = result.recommendations[0]
    return CoachInsight(date=selected_date, status="on_track", headline=f"{'Bữa kế tiếp' if vi else 'Next meal'}: {top.name}", observations=top.reasons[:2], next_actions=[item.name for item in result.recommendations[1:4]], based_on=result.based_on)


@router.get("/weekly-report", response_model=WeeklyNutritionReport)
async def get_weekly_report(
    week_start: date | None = Query(default=None),
    tz_info: tuple[str, ZoneInfo] = Depends(get_request_timezone),
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    _, tz = tz_info
    today_local = local_today(tz)
    selected_start = week_start or (today_local - timedelta(days=today_local.weekday()))
    start, _ = day_bounds(selected_start, tz)
    _, end = day_bounds(selected_start + timedelta(days=6), tz)
    logs = await get_logs_between(db, current_user.id, start, end)
    by_day: dict[date, list] = {}
    for log in logs:
        by_day.setdefault(log.logged_at.astimezone(tz).date(), []).append(log)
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
    tz_info: tuple[str, ZoneInfo] = Depends(get_request_timezone),
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    _, tz = tz_info
    selected_date = target_date or local_today(tz)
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
