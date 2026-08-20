from datetime import date, timedelta

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.dependencies import get_premium_user
from app.models.food import Food
from app.models.recipe import Recipe
from app.models.user import User
from app.schemas.nutrition import CoachInsight, DailyMicronutrients, MicronutrientPanel, PersonalizedMealSuggestions, WeeklyNutritionReport
from app.services.nutrition_service import APP_TIMEZONE, aggregate_micronutrients, day_bounds, get_logs_between, sum_macros


router = APIRouter()


def _panel_disclaimer(user: User) -> str:
    return (
        "Chỉ hiển thị dữ liệu có nguồn đã xác minh; không dùng để chẩn đoán thiếu chất."
        if user.locale.startswith("vi")
        else "Only verified-source data is shown; this does not diagnose deficiency."
    )


@router.get("/foods/{food_id}/micronutrients", response_model=MicronutrientPanel)
async def get_food_micronutrients(
    food_id: str,
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(select(Food).where(Food.id == food_id))
    food = result.scalar_one_or_none()
    if not food:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Food not found")
    trusted = bool(food and (food.is_verified or food.source.value in {"usda", "vn_database"}))
    values = food.nutrients_per_100 if trusted and food else {}
    nutrients = [
        {"key": key, "amount": value["amount"], "unit": value["unit"], "source": value.get("source") or food.source.value}
        for key, value in (values or {}).items()
        if isinstance(value, dict) and isinstance(value.get("amount"), (int, float)) and value.get("unit") in {"g", "mg", "ug"}
    ]
    if trusted and food and food.sodium_mg > 0 and not any(item["key"] == "sodium" for item in nutrients):
        nutrients.append({"key": "sodium", "amount": food.sodium_mg, "unit": "mg", "source": food.source.value})
    return MicronutrientPanel(basis_label="100 g", nutrients=nutrients, disclaimer=_panel_disclaimer(current_user))


@router.get("/recipes/{recipe_id}/micronutrients", response_model=MicronutrientPanel)
async def get_recipe_micronutrients(
    recipe_id: str,
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(select(Recipe).where(Recipe.id == recipe_id, Recipe.user_id == current_user.id))
    recipe = result.scalar_one_or_none()
    if not recipe:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Recipe not found")
    values = recipe.nutrients_per_serving if recipe else {}
    nutrients = [
        {"key": key, "amount": value["amount"], "unit": value["unit"], "source": value.get("source") or "verified_recipe_source"}
        for key, value in (values or {}).items()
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
    return DailyMicronutrients(
        date=selected_date,
        coverage_ratio=coverage,
        covered_logs=covered,
        total_logs=len(logs),
        nutrients=nutrients,
        disclaimer=disclaimer,
    )


@router.get("/coach", response_model=CoachInsight)
async def get_coach_insight(
    target_date: date | None = Query(default=None, alias="date"),
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    selected_date = target_date or date.today()
    start, end = day_bounds(selected_date)
    logs = await get_logs_between(db, current_user.id, start, end)
    totals = sum_macros(logs)
    profile = current_user.profile
    goals = {
        "calories": profile.daily_calorie_goal if profile else None,
        "protein": profile.daily_protein_goal_g if profile else None,
        "carbs": profile.daily_carbs_goal_g if profile else None,
        "fat": profile.daily_fat_goal_g if profile else None,
    }
    nutrients, coverage, _ = aggregate_micronutrients(logs)
    vi = current_user.locale.startswith("vi")
    if not logs:
        return CoachInsight(
            date=selected_date,
            status="no_data",
            headline="Chưa đủ dữ liệu hôm nay" if vi else "Not enough data today",
            observations=[],
            next_actions=["Ghi lại bữa ăn tiếp theo để nhận gợi ý theo dữ liệu thật." if vi else "Log your next meal to receive data-based guidance."],
            based_on=["food_logs"],
        )

    observations: list[str] = []
    actions: list[str] = []
    calorie_goal = goals["calories"]
    status = "on_track"
    if calorie_goal:
        remaining = round(calorie_goal - totals["calories"])
        observations.append(
            f"Còn {max(remaining, 0)} kcal so với mục tiêu đã lưu." if vi and remaining >= 0
            else f"Vượt {abs(remaining)} kcal so với mục tiêu đã lưu." if vi
            else f"{max(remaining, 0)} kcal remain against your saved target." if remaining >= 0
            else f"{abs(remaining)} kcal above your saved target."
        )
        if remaining < 0:
            status = "attention"
            actions.append("Xem lại khẩu phần trong các bữa còn lại." if vi else "Review portions in remaining meals.")

    macro_labels = {"protein": "protein", "carbs": "carbs", "fat": "fat"}
    for key, label in macro_labels.items():
        goal = goals[key]
        if goal and totals[key] < goal * 0.75:
            gap = round(goal - totals[key])
            actions.append(
                f"Ưu tiên thực phẩm phù hợp để thu hẹp {gap}g {label} còn lại."
                if vi else f"Prioritize suitable foods to close the remaining {gap}g {label} gap."
            )
    if logs and coverage < 0.7:
        observations.append(
            "Độ phủ dữ liệu vi chất còn thấp; chưa thể kết luận thiếu chất."
            if vi else "Micronutrient coverage is low; no deficiency conclusion can be made."
        )
    if not actions:
        actions.append("Tiếp tục ghi khẩu phần thực tế trong các bữa còn lại." if vi else "Keep logging actual portions for remaining meals.")
    return CoachInsight(
        date=selected_date,
        status=status,
        headline="Gợi ý dựa trên nhật ký hôm nay" if vi else "Guidance from today's diary",
        observations=observations,
        next_actions=actions[:3],
        based_on=["food_logs", "saved_macro_goals", *( ["verified_micronutrients"] if nutrients else [])],
    )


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
        local_date = log.logged_at.astimezone(APP_TIMEZONE).date()
        by_day.setdefault(local_date, []).append(log)
    daily = [sum_macros(day_logs) for day_logs in by_day.values()]
    divisor = len(daily) or 1
    goal = current_user.profile.daily_calorie_goal if current_user.profile else None
    within = sum(1 for item in daily if goal and goal * 0.9 <= item["calories"] <= goal * 1.1)
    _, coverage, _ = aggregate_micronutrients(logs)
    return WeeklyNutritionReport(
        week_start=selected_start,
        week_end=selected_start + timedelta(days=6),
        days_logged=len(daily),
        average_calories=round(sum(item["calories"] for item in daily) / divisor, 1),
        average_protein_g=round(sum(item["protein"] for item in daily) / divisor, 1),
        average_carbs_g=round(sum(item["carbs"] for item in daily) / divisor, 1),
        average_fat_g=round(sum(item["fat"] for item in daily) / divisor, 1),
        average_fiber_g=round(sum(item["fiber"] for item in daily) / divisor, 1),
        days_within_calorie_target=within,
        micronutrient_coverage_ratio=coverage,
        note=("Trung bình chỉ tính các ngày có nhật ký." if current_user.locale.startswith("vi") else "Averages include logged days only."),
    )


@router.get("/meal-suggestions", response_model=PersonalizedMealSuggestions)
async def get_personalized_meal_suggestions(
    target_date: date | None = Query(default=None, alias="date"),
    current_user: User = Depends(get_premium_user),
    db: AsyncSession = Depends(get_db),
):
    selected_date = target_date or date.today()
    start, end = day_bounds(selected_date)
    totals = sum_macros(await get_logs_between(db, current_user.id, start, end))
    profile = current_user.profile
    remaining = max(float(profile.daily_calorie_goal or 0) - totals["calories"], 0) if profile else 0
    target = min(max(remaining / 2 if remaining else 450, 200), 800)
    result = await db.execute(
        select(Food).where(Food.is_verified.is_(True), Food.calories_per_100g > 0).limit(150)
    )
    allergies = {item.casefold() for item in (profile.allergies or [])} if profile else set()
    cuisines = set(profile.cuisine_preferences or []) if profile else set()
    candidates = []
    for food in result.scalars().all():
        searchable_name = f"{food.name} {food.name_vi or ''}".casefold()
        if any(allergy in searchable_name for allergy in allergies):
            continue
        serving = food.serving_size_g if food.serving_size_g > 0 else 100
        quantity = min(max(target / food.calories_per_100g * 100, serving * 0.5), serving * 2)
        multiplier = quantity / 100
        cuisine = food.cuisine_type.value if food.cuisine_type else None
        cuisine_penalty = 0 if not cuisines or cuisine in cuisines else 120
        score = abs(food.calories_per_100g * multiplier - target) + cuisine_penalty - min(food.protein_g * multiplier, 40)
        candidates.append((score, food, quantity, cuisine))
    suggestions = [
        {
            "food_id": food.id,
            "name": food.name_vi if current_user.locale.startswith("vi") and food.name_vi else food.name,
            "quantity_g": round(quantity, 1),
            "calories": round(food.calories_per_100g * quantity / 100, 1),
            "protein_g": round(food.protein_g * quantity / 100, 1),
            "carbs_g": round(food.carbs_g * quantity / 100, 1),
            "fat_g": round(food.fat_g * quantity / 100, 1),
            "cuisine": cuisine,
            "source": food.source.value,
        }
        for _, food, quantity, cuisine in sorted(candidates, key=lambda item: item[0])[:5]
    ]
    disclaimer = (
        "Gợi ý dùng món đã xác minh và mục tiêu còn lại. Hãy kiểm tra thành phần đầy đủ nếu có dị ứng."
        if current_user.locale.startswith("vi")
        else "Suggestions use verified foods and remaining targets. Review full ingredients when managing allergies."
    )
    return PersonalizedMealSuggestions(date=selected_date, target_calories=round(target, 1), suggestions=suggestions, disclaimer=disclaimer)
