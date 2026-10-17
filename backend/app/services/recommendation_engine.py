import json
from dataclasses import dataclass
from datetime import date, datetime, timedelta
from functools import lru_cache
from pathlib import Path

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.food import FoodDatabaseVN
from app.models.ai_scan import AIScan
from app.schemas.personalization import PersonalizationContext
from app.schemas.recommendation import CoachSessionContext, RecommendationResult
from app.core.locale import normalize_auth_locale
from app.services.nutrition_service import APP_TIMEZONE, day_bounds, get_logs_between, sum_macros
from app.services.personalization_service import build_personalization_context, candidate_is_safe, normalize_text
from app.services.scientific_rules_service import daily_reference, load_health_considerations, load_scientific_rules


DATA_DIR = Path(__file__).resolve().parent.parent / "data"


@dataclass(frozen=True)
class CandidateMeal:
    id: str
    name_vi: str
    name_en: str
    ingredient_tags: tuple[str, ...]
    allergen_tags: tuple[str, ...]
    diet_tags: tuple[str, ...]
    preference_tags: tuple[str, ...]
    health_tags: tuple[str, ...]
    calories: float
    protein_g: float
    carbs_g: float
    fat_g: float
    fiber_g: float
    serving_label: str = "1 phần"
    source_class_names: tuple[str, ...] = ()
    meal_contexts: tuple[str, ...] = ("breakfast", "lunch", "dinner")


@dataclass(frozen=True)
class MealTarget:
    calories: float
    protein_g: float
    carbs_g: float
    fat_g: float
    fiber_g: float
    remaining_meals: int
    priority_nutrients: tuple[str, ...]


@lru_cache(maxsize=1)
def _catalog() -> list[dict]:
    return json.loads((DATA_DIR / "recommendation_catalog.json").read_text(encoding="utf-8"))


@lru_cache(maxsize=1)
def _config() -> dict:
    return json.loads((DATA_DIR / "recommendation_config.json").read_text(encoding="utf-8"))


def calculate_next_meal_target(profile, totals: dict[str, float], hour: int, fiber_goal: float = 25) -> MealTarget:
    remaining_meals = 3 if hour < 10 else 2 if hour < 16 else 1
    calorie_goal = float(getattr(profile, "daily_calorie_goal", None) or 1800)
    protein_goal = float(getattr(profile, "daily_protein_goal_g", None) or 90)
    carbs_goal = float(getattr(profile, "daily_carbs_goal_g", None) or 225)
    fat_goal = float(getattr(profile, "daily_fat_goal_g", None) or 60)
    gaps = {
        "calories": max(calorie_goal - totals["calories"], 0),
        "protein_g": max(protein_goal - totals["protein"], 0),
        "carbs_g": max(carbs_goal - totals["carbs"], 0),
        "fat_g": max(fat_goal - totals["fat"], 0),
        "fiber_g": max(fiber_goal - totals["fiber"], 0),
    }
    target_calories = min(max(gaps["calories"] / remaining_meals, 250), min(calorie_goal * 0.4, 750))
    priority = sorted(("protein", "fiber"), key=lambda key: gaps[f"{key}_g"], reverse=True)
    return MealTarget(
        calories=round(target_calories, 1),
        protein_g=round(min(gaps["protein_g"] / remaining_meals, 55), 1),
        carbs_g=round(min(gaps["carbs_g"] / remaining_meals, 90), 1),
        fat_g=round(min(gaps["fat_g"] / remaining_meals, 30), 1),
        fiber_g=round(min(gaps["fiber_g"] / remaining_meals, 12), 1),
        remaining_meals=remaining_meals,
        priority_nutrients=tuple(priority),
    )


def _fit(actual: float, target: float) -> float:
    if target <= 0:
        return 100.0 if actual <= 2 else max(0, 100 - actual * 3)
    return max(0, 100 * (1 - abs(actual - target) / max(target, 1)))


def score_candidate(
    candidate: CandidateMeal,
    target: MealTarget,
    context: PersonalizationContext,
    session: CoachSessionContext,
    meal_context: str = "lunch",
    recent_food_classes: set[str] | None = None,
) -> tuple[float, dict[str, float], list[str]]:
    nutrition_fit = (
        _fit(candidate.calories, target.calories) * 0.30
        + _fit(candidate.protein_g, target.protein_g) * 0.35
        + _fit(candidate.carbs_g, target.carbs_g) * 0.10
        + _fit(candidate.fat_g, target.fat_g) * 0.15
        + _fit(candidate.fiber_g, target.fiber_g) * 0.10
    )
    if "lower_calorie" in session.include_tags:
        nutrition_fit = nutrition_fit * 0.8 + (100 if candidate.calories <= target.calories * 0.85 else 20) * 0.2
    if "higher_protein" in session.include_tags:
        nutrition_fit = nutrition_fit * 0.8 + min(100, candidate.protein_g / max(target.protein_g, 1) * 100) * 0.2
    if "low_carb" in context.dietary_rules:
        nutrition_fit = nutrition_fit * 0.85 + (100 if candidate.carbs_g <= 35 else 30) * 0.15
    if context.goal == "gain_muscle":
        nutrition_fit = nutrition_fit * 0.7 + min(100, candidate.protein_g / max(target.protein_g, 1) * 100) * 0.3
    elif context.goal == "lose_weight":
        nutrition_fit = nutrition_fit * 0.7 + (_fit(candidate.calories, target.calories) + min(candidate.fiber_g * 12, 100)) * 0.15
    health_fit = 100.0 if not context.health_conditions else 70.0
    wanted = set(context.food_preferences) | set(session.include_tags)
    preference_fit = 70.0 if not wanted else min(100, 40 + 30 * len(wanted & set(candidate.preference_tags)))
    recent_classes = recent_food_classes or set()
    variety = 25.0 if candidate.id in session.last_recommendation_ids else 55.0 if recent_classes & set(candidate.source_class_names) else 100.0
    breakdown = {
        "nutrition_fit": round(nutrition_fit, 1),
        "health_fit": round(health_fit, 1),
        "preference_fit": round(preference_fit, 1),
        "meal_context": 100.0 if meal_context in candidate.meal_contexts else 55.0,
        "variety": round(variety, 1),
    }
    score = sum(breakdown[key] * float(_config()["weights"][key]) for key in breakdown)
    codes = ["SAFE_HARD_FILTERS", "TARGET_CALORIE_FIT"]
    if candidate.protein_g >= target.protein_g * 0.8:
        codes.append("PROTEIN_GAP_SUPPORT")
    if candidate.fiber_g >= max(target.fiber_g * 0.8, 3):
        codes.append("FIBER_GAP_SUPPORT")
    if wanted & set(candidate.preference_tags):
        codes.append("PREFERENCE_MATCH")
    return round(min(max(score, 0), 100), 1), breakdown, codes


def rank_candidates(
    candidates: list[CandidateMeal],
    target: MealTarget,
    context: PersonalizationContext,
    session: CoachSessionContext | None = None,
    meal_context: str = "lunch",
    recent_food_classes: set[str] | None = None,
) -> list[tuple[CandidateMeal, float, dict[str, float], list[str]]]:
    active_session = session or CoachSessionContext()
    safe = [candidate for candidate in candidates if candidate_is_safe(candidate, context, active_session.exclude_tags)]
    if meal_context == "snack":
        safe = [candidate for candidate in safe if "snack" in candidate.meal_contexts]
    scored = [(candidate, *score_candidate(candidate, target, context, active_session, meal_context, recent_food_classes)) for candidate in safe]
    return sorted(scored, key=lambda item: (-item[1], item[0].id))[: int(_config()["result_limit"])]


async def _hydrate_candidates(db: AsyncSession) -> list[CandidateMeal]:
    catalog = _catalog()[: int(_config()["candidate_limit"])]
    class_names = {component[0] for item in catalog for component in item["components"]}
    rows = (await db.execute(select(FoodDatabaseVN).where(FoodDatabaseVN.pth_class_name.in_(class_names), FoodDatabaseVN.is_active.is_(True)))).scalars().all()
    foods = {row.pth_class_name: row for row in rows}
    candidates: list[CandidateMeal] = []
    for item in catalog:
        if any(name not in foods for name, _ in item["components"]):
            continue
        macros = {"calories": 0.0, "protein_g": 0.0, "carbs_g": 0.0, "fat_g": 0.0, "fiber_g": 0.0}
        total_grams = 0.0
        for name, grams in item["components"]:
            food, multiplier = foods[name], float(grams) / 100
            total_grams += float(grams)
            macros["calories"] += food.calories_per_100g * multiplier
            for key in ("protein_g", "carbs_g", "fat_g", "fiber_g"):
                macros[key] += getattr(food, key) * multiplier
        preference_tags = tuple(item["preference_tags"])
        meal_contexts = tuple(item.get("meal_contexts") or (("breakfast", "dinner") if set(preference_tags) & {"light", "soup", "fresh"} else ("lunch", "dinner")))
        candidates.append(CandidateMeal(
            id=item["id"], name_vi=item["name_vi"], name_en=item["name_en"],
            ingredient_tags=tuple(item["ingredient_tags"]), allergen_tags=tuple(item["allergen_tags"]),
            diet_tags=tuple(item["diet_tags"]), preference_tags=preference_tags,
            health_tags=tuple(item["health_tags"]), serving_label=f"{round(total_grams)} g",
            source_class_names=tuple(name for name, _ in item["components"]), meal_contexts=meal_contexts,
            **{key: round(value, 1) for key, value in macros.items()},
        ))
    return candidates


def _reason_text(codes: list[str], vi: bool) -> list[str]:
    labels = {
        "SAFE_HARD_FILTERS": ("Đã qua bộ lọc dị ứng và chế độ ăn", "Passed allergy and diet safety filters"),
        "TARGET_CALORIE_FIT": ("Phù hợp mục tiêu năng lượng bữa kế tiếp", "Fits the next-meal energy target"),
        "PROTEIN_GAP_SUPPORT": ("Hỗ trợ khoảng thiếu protein hiện tại", "Supports the current protein gap"),
        "FIBER_GAP_SUPPORT": ("Hỗ trợ khoảng thiếu chất xơ hiện tại", "Supports the current fiber gap"),
        "PREFERENCE_MATCH": ("Khớp sở thích đã chọn", "Matches saved or session preferences"),
        "HEALTH_CONTEXT_MATCH": ("Phù hợp lưu ý sức khỏe có nguồn", "Matches a sourced health consideration"),
    }
    return [labels[code][0 if vi else 1] for code in codes]


async def recommend_next_meal(
    db: AsyncSession,
    user,
    selected_date: date,
    session: CoachSessionContext | None = None,
    meal_context_override: str | None = None,
) -> RecommendationResult:
    active_session = session or CoachSessionContext()
    profile = user.profile
    context = build_personalization_context(profile) if profile else PersonalizationContext()
    start, end = day_bounds(selected_date)
    today_logs = await get_logs_between(db, user.id, start, end)
    history_start, _ = day_bounds(selected_date - timedelta(days=7))
    history_logs = await get_logs_between(db, user.id, history_start, end)
    scan_confidence = (await db.execute(
        select(AIScan.confidence)
        .where(AIScan.user_id == user.id, AIScan.is_confirmed.is_(True), AIScan.scanned_at >= start, AIScan.scanned_at < end)
        .order_by(AIScan.scanned_at.desc())
        .limit(1)
    )).scalar_one_or_none()
    hour = datetime.now(APP_TIMEZONE).hour if selected_date == datetime.now(APP_TIMEZONE).date() else 12
    meal_context = meal_context_override if meal_context_override in {"breakfast", "lunch", "dinner", "snack"} else "breakfast" if hour < 10 else "lunch" if hour < 16 else "dinner"
    gender = getattr(getattr(user, "gender", None), "value", getattr(user, "gender", None))
    fiber_goal = daily_reference("fiber", gender, getattr(user, "age", None)) or 25
    target = calculate_next_meal_target(profile, sum_macros(today_logs), hour, fiber_goal)
    recent_vn_ids = {log.food.vn_food_id for log in history_logs if log.food and log.food.vn_food_id}
    recent_food_classes = set()
    if recent_vn_ids:
        recent_food_classes = set((await db.execute(
            select(FoodDatabaseVN.pth_class_name).where(FoodDatabaseVN.id.in_(recent_vn_ids))
        )).scalars().all())
    ranked = rank_candidates(await _hydrate_candidates(db), target, context, active_session, meal_context, recent_food_classes)
    vi = normalize_auth_locale(getattr(user, "locale", "en")) == "vi"
    notices = []
    if context.unresolved_hard_constraints:
        notices.append("Không thể xác minh an toàn cho ràng buộc tùy chỉnh; vui lòng chuẩn hóa trong Hồ sơ." if vi else "A custom hard constraint could not be verified; normalize it in Profile.")
    elif not ranked:
        notices.append("Không tìm thấy món đã xác minh phù hợp mọi ràng buộc." if vi else "No verified meal matches every constraint.")
    if scan_confidence is not None and scan_confidence < 0.65:
        notices.append("Các gợi ý dựa trên ước tính scan có độ tin cậy thấp; hãy kiểm tra lại món và khẩu phần." if vi else "Suggestions use a low-confidence scan estimate; verify the food and portion.")
    sourced_health_rules = [
        rule for rule in load_health_considerations()
        if set(rule["condition_tags"]) & {item.replace(" ", "_") for item in context.health_conditions}
    ]
    watch_nutrients = (["fat"] if target.fat_g <= 8 else []) + list(dict.fromkeys(rule["nutrient"] for rule in sourced_health_rules))
    if sourced_health_rules:
        notices.append("Dữ liệu món hiện chưa có đủ vi chất để chấm điểm sức khỏe mạnh; hệ thống chỉ đưa điều chỉnh thận trọng." if vi else "Meal data lacks enough micronutrients for a strong health score; only cautious adjustments are shown.")
    adjustments = (["Giảm nước chấm mặn" if vi else "Use less salty dipping sauce"] if "sodium" in watch_nutrients else [])
    return RecommendationResult(
        date=selected_date,
        meal_context=meal_context,
        target={**target.__dict__, "priority_nutrients": list(target.priority_nutrients)},
        context_summary={"priority_nutrients": list(target.priority_nutrients), "watch_nutrients": watch_nutrients},
        recommendations=[{
            "id": candidate.id, "name": candidate.name_vi if vi else candidate.name_en,
            "serving_label": candidate.serving_label,
            "nutrition": {key: getattr(candidate, key) for key in ("calories", "protein_g", "carbs_g", "fat_g", "fiber_g")},
            "score": score, "score_breakdown": breakdown, "reason_codes": codes,
            "reasons": _reason_text(codes, vi), "why": _reason_text(codes, vi),
            "adjustments": adjustments, "ingredient_tags": list(candidate.ingredient_tags),
        } for candidate, score, breakdown, codes in ranked],
        applied_personalization={
            "hard_constraints": [*context.allergies, *context.dietary_rules],
            "allergies": context.allergies,
            "diet_rules": context.dietary_rules,
            "health_considerations": context.health_conditions,
            "preferences": context.food_preferences,
            "preference_tags": context.food_preferences,
            "session_constraints": [*active_session.include_tags, *active_session.exclude_tags],
        },
        safety_notices=notices,
        data_confidence="low" if scan_confidence is not None and scan_confidence < 0.65 else "high" if today_logs and len(history_logs) >= 5 else "medium" if today_logs else "low",
        based_on=["saved_profile", "today_diary", "seven_day_history", "food_database_vn", *(["scientific_rules"] if load_scientific_rules() else [])],
    )


def update_session_from_message(message: str, session: CoachSessionContext) -> tuple[CoachSessionContext, list[str]]:
    text = normalize_text(message)
    include, exclude = list(session.include_tags), list(session.exclude_tags)
    offer: list[str] = []
    if any(token in text for token in ("cay", "spicy")):
        include.append("spicy")
    if any(token in text for token in ("it calo", "less calorie", "lower calorie")):
        include.append("lower_calorie")
    if any(token in text for token in ("nhieu protein", "more protein", "higher protein")):
        include.append("higher_protein")
    if any(token in text for token in ("khong muon an com", "no rice")):
        exclude.append("rice")
    if any(token in text for token in ("khong thich ca", "dislike fish")):
        exclude.append("fish")
        offer.append("fish")
    if any(token in text for token in ("mon khac", "different", "doi mon")):
        exclude.extend(session.last_recommendation_ids)
    return CoachSessionContext(
        include_tags=list(dict.fromkeys(include)),
        exclude_tags=list(dict.fromkeys(exclude)),
        last_recommendation_ids=session.last_recommendation_ids,
    ), offer


def confidence_notice(confidence: float | None, vi: bool = True) -> str | None:
    if confidence is None or confidence >= 0.65:
        return None
    return (
        "Dựa trên ước tính scan có độ tin cậy thấp; hãy kiểm tra lại món và khẩu phần."
        if vi else "Based on a low-confidence scan estimate; verify the food and portion."
    )


def is_meal_list_followup(message: str) -> bool:
    normalized = normalize_text(message)
    return any(value in normalized for value in ("mon nao", "nhung mon nao", "which dishes"))
