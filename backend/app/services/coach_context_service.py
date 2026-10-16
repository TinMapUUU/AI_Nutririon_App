from datetime import date, datetime, timezone

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.ai_scan import AIScan
from app.schemas.coach import (
    CoachIntent,
    ConversationState,
    CoreConstraint,
    CoreUserNutritionContext,
    NutritionGoalSummary,
    TodayNutritionSummary,
)
from app.schemas.personalization import FoodPreference, HealthCondition
from app.services.nutrition_service import day_bounds, get_logs_between, sum_macros
from app.services.personalization_service import build_personalization_context, normalize_text
from app.services.weight_goal_service import get_user_age


def detect_coach_intent(message: str) -> CoachIntent:
    text = normalize_text(message)
    if any(value in text for value in ("toi di ung gi", "di ung cua toi", "my allergies")):
        return "allergy_query"
    if any(value in text for value in ("toi uu cong thuc", "optimize recipe", "cong thuc")):
        return "recipe_optimization"
    if any(value in text for value in ("7 ngay", "tuan nay", "xu huong", "dong gop", "vi sao", "history", "trend")):
        return "nutrient_history"
    if any(value in text for value in ("muc tieu", "bao nhieu protein", "protein goal", "my goal")):
        return "profile_query"
    if any(
        value in text
        for value in (
            "da an gi",
            "da an mon gi",
            "toi da an",
            "hom nay an gi",
            "what did i eat",
            "what have i eaten",
            "what i ate",
        )
    ):
        return "meal_history"
    if any(value in text for value in ("an gi", "mon nao", "mon cay", "mon khac", "doi mon", "an vat", "breakfast", "lunch", "dinner", "snack")):
        return "meal_recommendation"
    return "general_nutrition"


def select_model_context(core: CoreUserNutritionContext, intent: CoachIntent) -> tuple[dict, list[str]]:
    fields: list[str]
    if intent == "allergy_query":
        fields = ["allergies"]
    elif intent == "meal_recommendation":
        fields = [
            "goal",
            "allergies",
            "dietary_rules",
            "health_conditions",
            "food_preferences",
            "today_nutrition",
            "scan_confidence",
            "conversation_state",
        ]
    elif intent == "meal_history":
        fields = ["today_nutrition", "conversation_state"]
    elif intent == "recipe_optimization":
        fields = [
            "goal",
            "allergies",
            "dietary_rules",
            "health_conditions",
            "food_preferences",
            "today_nutrition",
            "scan_confidence",
        ]
    elif intent == "nutrient_history":
        fields = ["goal", "health_conditions", "today_nutrition", "scan_confidence"]
    elif intent == "profile_query":
        fields = ["goal", "today_nutrition"]
    else:
        fields = ["goal", "allergies", "dietary_rules", "today_nutrition", "scan_confidence"]
    dumped = core.model_dump(mode="json", include=set(fields) | {"locale"})
    return dumped, fields


def _original_text(value) -> str:
    if isinstance(value, str):
        return value
    if isinstance(value, dict):
        return str(value.get("original_text") or value.get("condition") or "")
    return str(getattr(value, "original_text", "") or getattr(value, "condition", ""))


def _core_constraints(raw_items: list, normalized: list[str], unresolved: set[str], prefix: str) -> list[CoreConstraint]:
    resolved = iter(normalized)
    constraints: list[CoreConstraint] = []
    for item in raw_items:
        original = _original_text(item).strip()
        if not original:
            continue
        normalized_text = normalize_text(original)
        unresolved_key = f"{prefix}:{normalized_text}"
        if unresolved_key in unresolved:
            key = f"unresolved:{normalized_text}"
        else:
            key = next(resolved, f"unresolved:{normalized_text}")
        constraints.append(CoreConstraint(original_text=original, normalized_key=key))
    return constraints


async def build_core_user_context(
    db: AsyncSession,
    user,
    selected_date: date,
    conversation: ConversationState,
) -> CoreUserNutritionContext:
    profile = user.profile
    personalization = build_personalization_context(profile) if profile else None
    start, end = day_bounds(selected_date)
    logs = await get_logs_between(db, user.id, start, end)
    totals = sum_macros(logs)
    latest_scan = (
        await db.execute(
            select(AIScan)
            .where(AIScan.user_id == user.id, AIScan.scanned_at >= start, AIScan.scanned_at < end)
            .order_by(AIScan.scanned_at.desc())
            .limit(1)
        )
    ).scalar_one_or_none()
    calculated_at = max((log.created_at for log in logs), default=None)
    is_stale = bool(latest_scan and not latest_scan.is_confirmed)
    health = [
        HealthCondition.model_validate(item)
        for item in (getattr(profile, "health_conditions", None) or [])
    ]
    preferences = [
        FoodPreference.model_validate(item)
        for item in (getattr(profile, "food_preferences", None) or [])
    ]
    raw_allergies = getattr(profile, "allergies", None) or []
    raw_diets = getattr(profile, "dietary_preferences", None) or []
    normalized_allergies = personalization.allergies if personalization else []
    normalized_diets = personalization.dietary_rules if personalization else []
    unresolved = set(personalization.unresolved_hard_constraints if personalization else [])
    allergies = _core_constraints(raw_allergies, normalized_allergies, unresolved, "allergy")
    filtered_diets = [
        item for item in raw_diets
        if normalize_text(_original_text(item)) not in {"unrestricted", "khong han che"}
    ]
    diets = _core_constraints(filtered_diets, normalized_diets, unresolved, "diet")
    goal_name = getattr(getattr(profile, "goal", None), "value", getattr(profile, "goal", None))
    goal = NutritionGoalSummary(
        goal=goal_name,
        calories=getattr(profile, "daily_calorie_goal", None),
        protein_g=getattr(profile, "daily_protein_goal_g", None),
        carbs_g=getattr(profile, "daily_carbs_goal_g", None),
        fat_g=getattr(profile, "daily_fat_goal_g", None),
    ) if profile else None
    return CoreUserNutritionContext(
        user_id=user.id,
        locale=user.locale,
        goal=goal,
        allergies=allergies,
        dietary_rules=diets,
        health_conditions=health,
        food_preferences=preferences,
        today_nutrition=TodayNutritionSummary(
            date=selected_date,
            calories=totals["calories"],
            protein_g=totals["protein"],
            carbs_g=totals["carbs"],
            fat_g=totals["fat"],
            fiber_g=totals["fiber"],
            is_stale=is_stale,
            calculated_at=calculated_at.astimezone(timezone.utc) if calculated_at else None,
        ),
        scan_confidence=latest_scan.confidence if latest_scan else None,
        conversation_state=conversation,
        age=get_user_age(user),
        gender=getattr(getattr(user, "gender", None), "value", getattr(user, "gender", None)),
    )


def update_conversation_state(message: str, state: ConversationState) -> tuple[ConversationState, list[str]]:
    text = normalize_text(message)
    preferences = list(state.temporary_preferences)
    avoidances = list(state.temporary_avoidances)
    rejected = list(state.rejected_recommendation_ids)
    meal_context = state.meal_context
    offer_profile_save: list[str] = []

    if any(value in text for value in ("khong muon an ca", "khong thich ca", "no fish", "dislike fish")):
        avoidances.append("fish")
        if any(value in text for value in ("khong thich ca", "dislike fish")):
            offer_profile_save.append("fish")
    if any(value in text for value in ("khong muon an com", "no rice")):
        avoidances.append("rice")
    if any(value in text for value in ("cay", "spicy")):
        preferences.append("spicy")
    if any(value in text for value in ("it calo", "lower calorie")):
        preferences.append("lower_calorie")
    if any(value in text for value in ("nhieu protein", "higher protein", "more protein")):
        preferences.append("higher_protein")
    if any(value in text for value in ("doi mon", "mon khac", "nao khac", "different", "another")):
        rejected.extend(state.last_recommendation_ids)
    if any(value in text for value in ("an vat", "snack")):
        meal_context = "snack"
    elif any(value in text for value in ("bua sang", "sang nay", "breakfast")):
        meal_context = "breakfast"
    elif any(value in text for value in ("bua trua", "trua nay", "lunch")):
        meal_context = "lunch"
    elif any(value in text for value in ("bua toi", "dinner", "toi nay")):
        meal_context = "dinner"

    return ConversationState(
        temporary_preferences=list(dict.fromkeys(preferences))[-12:],
        temporary_avoidances=list(dict.fromkeys(avoidances))[-12:],
        rejected_recommendation_ids=list(dict.fromkeys(rejected))[-12:],
        meal_context=meal_context,
        last_recommendation_ids=state.last_recommendation_ids,
        updated_at=datetime.now(timezone.utc),
    ), offer_profile_save
