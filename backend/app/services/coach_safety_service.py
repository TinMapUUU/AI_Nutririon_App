from dataclasses import dataclass

from app.schemas.coach import CoachIntent, CoachModelResponse, CoreUserNutritionContext
from app.schemas.recommendation import (
    CoachAppliedConstraint,
    CoachClientRecommendation,
    RecommendationResult,
)
from app.services.personalization_service import ALLERGY_ALIASES, normalize_text


CONSTRAINT_LABELS = {
    "vi": {
        "goal": {"lose_weight": "Giảm cân", "maintain": "Duy trì cân nặng", "gain_muscle": "Tăng cơ"},
        "allergy": {
            "peanut": "Đậu phộng", "shellfish": "Hải sản", "dairy": "Sữa", "milk": "Sữa",
            "egg": "Trứng", "gluten": "Gluten", "soy": "Đậu nành", "fish": "Cá",
        },
        "diet": {
            "vegetarian": "Ăn chay", "vegan": "Thuần chay", "pescatarian": "Chay có cá",
            "halal": "Halal", "gluten_free": "Không gluten", "low_carb": "Ít tinh bột",
            "exclude:pork": "Không thịt heo",
        },
        "health": {
            "hypertension": "Tăng huyết áp", "diabetes": "Tiểu đường",
            "kidney_disease": "Tình trạng thận",
        },
        "preference": {
            "vietnamese": "Món Việt", "korean": "Món Hàn", "asian": "Món Á", "spicy": "Món cay",
            "home_cooking": "Cơm nhà", "central_vietnam": "Món miền Trung", "light": "Thanh đạm",
        },
        "temporary": {
            "fish": "Tránh cá", "rice": "Tránh cơm", "spicy": "Ưu tiên món cay",
            "lower_calorie": "Ít calo hơn", "higher_protein": "Nhiều protein hơn",
        },
    },
    "en": {
        "goal": {"lose_weight": "Lose weight", "maintain": "Maintain weight", "gain_muscle": "Build muscle"},
        "allergy": {
            "peanut": "Peanut", "shellfish": "Shellfish", "dairy": "Dairy", "milk": "Milk",
            "egg": "Egg", "gluten": "Gluten", "soy": "Soy", "fish": "Fish",
        },
        "diet": {
            "vegetarian": "Vegetarian", "vegan": "Vegan", "pescatarian": "Pescatarian",
            "halal": "Halal", "gluten_free": "Gluten-free", "low_carb": "Low carb",
            "exclude:pork": "No pork",
        },
        "health": {
            "hypertension": "Hypertension", "diabetes": "Diabetes",
            "kidney_disease": "Kidney condition",
        },
        "preference": {
            "vietnamese": "Vietnamese food", "korean": "Korean food", "asian": "Asian food",
            "spicy": "Spicy food", "home_cooking": "Home cooking",
            "central_vietnam": "Central Vietnamese food", "light": "Light meals",
        },
        "temporary": {
            "fish": "Avoid fish", "rice": "Avoid rice", "spicy": "Prefer spicy food",
            "lower_calorie": "Lower calorie", "higher_protein": "Higher protein",
        },
    },
}


@dataclass(frozen=True)
class SafetyValidation:
    response: CoachModelResponse | None
    violations: list[str]

    @property
    def passed(self) -> bool:
        return not self.violations and self.response is not None


def _contains_phrase(text: str, phrase: str) -> bool:
    return f" {normalize_text(phrase)} " in f" {text} "


def _phrase_is_safety_qualified(text: str, phrase: str) -> bool:
    tokens = text.split()
    phrase_tokens = normalize_text(phrase).split()
    markers = ("di ung", "tranh", "khong an", "loai bo", "avoid", "allergy", "do not eat")
    found = False
    for index in range(len(tokens) - len(phrase_tokens) + 1):
        if tokens[index:index + len(phrase_tokens)] != phrase_tokens:
            continue
        found = True
        window = " ".join(tokens[max(0, index - 5):index + len(phrase_tokens) + 5])
        if not any(marker in window for marker in markers):
            return False
    return found


def localized_constraint_label(constraint_type: str, value: str, locale: str) -> str:
    language = "vi" if locale.casefold().startswith("vi") else "en"
    raw = value.strip()
    lookup = CONSTRAINT_LABELS[language].get(constraint_type, {})
    normalized_key = normalize_text(raw).replace(" ", "_")
    return lookup.get(raw.casefold(), lookup.get(normalized_key, raw))


def build_applied_constraints(core: CoreUserNutritionContext) -> list[CoachAppliedConstraint]:
    values: list[CoachAppliedConstraint] = []
    values.extend(
        CoachAppliedConstraint(type="allergy", label=localized_constraint_label("allergy", item.original_text, core.locale))
        for item in core.allergies
    )
    values.extend(
        CoachAppliedConstraint(type="diet", label=localized_constraint_label("diet", item.original_text, core.locale))
        for item in core.dietary_rules
    )
    values.extend(
        CoachAppliedConstraint(type="health", label=localized_constraint_label("health", item.condition, core.locale))
        for item in core.health_conditions
    )
    if core.goal and core.goal.goal:
        values.append(
            CoachAppliedConstraint(type="goal", label=localized_constraint_label("goal", core.goal.goal, core.locale))
        )
    values.extend(
        CoachAppliedConstraint(
            type="preference",
            label=localized_constraint_label("preference", item.original_text, core.locale),
        )
        for item in core.food_preferences
    )
    values.extend(
        CoachAppliedConstraint(type="temporary", label=localized_constraint_label("temporary", item, core.locale))
        for item in [
            *core.conversation_state.temporary_preferences,
            *core.conversation_state.temporary_avoidances,
        ]
    )
    unique: dict[tuple[str, str], CoachAppliedConstraint] = {}
    for item in values:
        unique[(item.type, normalize_text(item.label))] = item
    return list(unique.values())[:12]


def _server_recommendation(item, constraints: list[CoachAppliedConstraint]) -> CoachClientRecommendation:
    reason = item.reasons[0] if item.reasons else "Passed server safety filters"
    return CoachClientRecommendation(
        id=item.id,
        name=item.name,
        reason=reason,
        personalized_because=[value.label for value in constraints[:4]],
    )


def _answer_mentions_unqualified_allergen(answer: str, core: CoreUserNutritionContext) -> bool:
    normalized = normalize_text(answer)
    for constraint in core.allergies:
        terms = ALLERGY_ALIASES.get(constraint.normalized_key, {constraint.normalized_key})
        if any(
            _contains_phrase(normalized, term) and not _phrase_is_safety_qualified(normalized, term)
            for term in terms
        ):
            return True
    return False


def _answer_violates_hard_diet(answer: str, core: CoreUserNutritionContext) -> bool:
    normalized = normalize_text(answer)
    forbidden = {
        "vegan": ("meat", "beef", "pork", "chicken", "fish", "shrimp", "egg", "milk", "thit", "bo", "heo", "ga", "ca", "tom", "trung", "sua"),
        "vegetarian": ("meat", "beef", "pork", "chicken", "fish", "shrimp", "thit", "bo", "heo", "ga", "ca", "tom"),
        "pescatarian": ("meat", "beef", "pork", "chicken", "thit", "bo", "heo", "ga"),
        "exclude:pork": ("pork", "heo"),
        "gluten_free": ("gluten", "wheat", "flour", "lua mi", "bot mi"),
        "halal": ("pork", "heo", "alcohol", "wine", "beer", "ruou", "bia"),
    }
    for constraint in core.dietary_rules:
        if any(
            _contains_phrase(normalized, term) and not _phrase_is_safety_qualified(normalized, term)
            for term in forbidden.get(constraint.normalized_key, ())
        ):
            return True
    return False


def validate_and_normalize_model_response(
    model: CoachModelResponse,
    result: RecommendationResult,
    core: CoreUserNutritionContext,
    intent: CoachIntent,
) -> SafetyValidation:
    safe_by_id = {item.id: item for item in result.recommendations}
    safe_by_name = {normalize_text(item.name): item for item in result.recommendations}
    selected = []
    seen: set[str] = set()
    violations: list[str] = []
    for recommendation in model.recommendations:
        item = safe_by_id.get(recommendation.id or "") or safe_by_name.get(normalize_text(recommendation.name))
        if item is None:
            violations.append("UNVERIFIED_RECOMMENDATION")
            continue
        if item.id in seen:
            violations.append("DUPLICATE_RECOMMENDATION")
            continue
        selected.append(item)
        seen.add(item.id)
    if _answer_mentions_unqualified_allergen(model.answer, core):
        violations.append("ALLERGEN_IN_ANSWER")
    if _answer_violates_hard_diet(model.answer, core):
        violations.append("HARD_DIET_IN_ANSWER")
    if violations:
        return SafetyValidation(response=None, violations=list(dict.fromkeys(violations)))

    constraints = build_applied_constraints(core)
    if intent == "meal_recommendation" and not selected:
        selected = result.recommendations[:3]
    answer = model.answer.strip()
    if core.today_nutrition.is_stale:
        notice = (
            "Dữ liệu hôm nay vẫn đang cập nhật. "
            if core.locale.startswith("vi")
            else "Today's nutrition data is still updating. "
        )
        if normalize_text(notice) not in normalize_text(answer):
            answer = notice + answer
    if core.scan_confidence is not None and core.scan_confidence < 0.65:
        estimate_notice = (
            "Dựa trên ước tính scan có độ tin cậy thấp; hãy kiểm tra lại món và khẩu phần. "
            if core.locale.startswith("vi")
            else "This uses a low-confidence scan estimate; verify the food and portion. "
        )
        if "uoc tinh" not in normalize_text(answer) and "estimate" not in normalize_text(answer):
            answer = estimate_notice + answer
    confidence = model.confidence
    if result.data_confidence == "low" and confidence == "high":
        confidence = "medium"
    quick_replies = [
        value for value in model.quick_replies
        if not _answer_mentions_unqualified_allergen(value, core)
        and not _answer_violates_hard_diet(value, core)
    ][:6]
    return SafetyValidation(
        response=CoachModelResponse(
            answer=answer,
            recommendations=[_server_recommendation(item, constraints) for item in selected[:5]],
            applied_constraints=constraints,
            quick_replies=quick_replies,
            confidence=confidence,
            disclaimer_required=model.disclaimer_required
            or intent in {"nutrient_history", "recipe_optimization", "general_nutrition"},
        ),
        violations=[],
    )


def build_safe_fallback(
    *,
    intent: CoachIntent,
    result: RecommendationResult,
    core: CoreUserNutritionContext,
    technical_failure: bool = False,
    safety_failure: bool = False,
) -> CoachModelResponse:
    vi = core.locale.startswith("vi")
    constraints = build_applied_constraints(core)
    recommendations = [_server_recommendation(item, constraints) for item in result.recommendations[:3]]
    names = "; ".join(item.name for item in recommendations)
    if intent == "allergy_query":
        saved = ", ".join(item.original_text for item in core.allergies)
        answer = (f"Dị ứng đã lưu của bạn: {saved}." if saved else "Bạn chưa lưu dị ứng nào.") if vi else (
            f"Your saved allergies: {saved}." if saved else "You have no saved allergies."
        )
    elif intent == "profile_query":
        protein = core.goal.protein_g if core.goal else None
        answer = (
            f"Mục tiêu protein đã lưu của bạn là {protein:g} g/ngày."
            if vi and protein is not None
            else f"Your saved protein target is {protein:g} g/day."
            if protein is not None
            else "Hồ sơ chưa có mục tiêu protein." if vi else "Your profile has no protein target yet."
        )
    elif names:
        answer = (f"Các lựa chọn đã qua bộ lọc an toàn: {names}." if vi else f"Server-verified safe options: {names}.")
    else:
        answer = (
            "Chưa có lựa chọn đã xác minh phù hợp mọi ràng buộc của bạn."
            if vi else "No verified option currently matches all of your constraints."
        )
    if safety_failure:
        answer = (
            "Tôi chưa thể đưa ra gợi ý đủ chắc chắn với các ràng buộc hiện tại. "
            "Bạn có thể thử yêu cầu lựa chọn khác hoặc cho tôi biết thêm bạn muốn ăn gì."
            if vi
            else "I cannot provide a sufficiently verified suggestion under the current constraints. "
            "Try asking for another option or tell me more about what you want to eat."
        )
        recommendations = []
    elif technical_failure and intent not in {"allergy_query", "profile_query", "meal_recommendation"}:
        answer = (
            "AI Coach tạm thời chưa khả dụng. Vui lòng thử lại sau."
            if vi
            else "AI Coach is temporarily unavailable. Please try again later."
        )
    if core.today_nutrition.is_stale:
        answer = ("Dữ liệu hôm nay vẫn đang cập nhật. " if vi else "Today's nutrition data is still updating. ") + answer
    if core.scan_confidence is not None and core.scan_confidence < 0.65:
        answer = (
            "Dựa trên ước tính scan có độ tin cậy thấp; hãy kiểm tra lại món và khẩu phần. "
            if vi else "This uses a low-confidence scan estimate; verify the food and portion. "
        ) + answer
    return CoachModelResponse(
        answer=answer,
        recommendations=recommendations if intent == "meal_recommendation" and not safety_failure else [],
        applied_constraints=constraints,
        quick_replies=["Đổi món", "Ít calo hơn", "Nhiều protein hơn"] if vi else ["Different options", "Lower calorie", "More protein"],
        confidence="low" if technical_failure or safety_failure or result.data_confidence == "low" else "medium",
        disclaimer_required=intent in {"nutrient_history", "recipe_optimization", "general_nutrition"},
    )
