from dataclasses import dataclass
from typing import Any

from app.core.locale import get_locale_message
from app.schemas.coach import CoachIntent, CoachModelResponse, CoreUserNutritionContext
from app.schemas.recommendation import (
    CoachAppliedConstraint,
    CoachClientRecommendation,
    RecommendationResult,
)
from app.services.personalization_service import ALLERGY_ALIASES, normalize_text

ALLERGY_SYNONYMS: dict[str, set[str]] = {
    "peanut": {
        "peanut", "peanuts", "groundnut", "groundnuts", "arachis", "goober",
        "lac", "dau phong", "dau phung", "bo dau phong", "bo dau phung", "keo dau phong", "keo cu do",
    },
    "shellfish": {
        "shellfish", "shrimp", "shrimps", "prawn", "prawns", "crab", "crabs", "lobster", "lobsters",
        "crawfish", "crayfish", "squid", "squids", "calamari", "octopus", "clam", "clams", "mussel", "mussels",
        "oyster", "oysters", "scallop", "scallops",
        "hai san", "tom", "cua", "muc", "bach tuoc", "so", "oc", "hau", "ngheu", "chem chep", "tom hum",
        "ghe", "tep", "be be", "tom tich",
    },
    "dairy": {
        "dairy", "milk", "cheese", "butter", "cream", "yogurt", "yoghurt", "whey", "casein", "ghee",
        "sua", "pho mai", "phomai", "bo", "kem", "sua chua", "yaourt", "vang sua", "sua dac", "sua tuoi",
    },
    "egg": {
        "egg", "eggs", "albumen", "mayonnaise",
        "trung", "long do", "long trang", "trung ga", "trung vit", "trung cut",
    },
    "gluten": {
        "gluten", "wheat", "flour", "bread", "barley", "rye", "pasta", "semolina",
        "lua mi", "bot mi", "banh mi", "lua mach", "mi soi", "mi ong",
    },
    "soy": {
        "soy", "soya", "soybean", "soybeans", "tofu", "edamame", "miso", "tempeh", "soy sauce",
        "dau nanh", "dau hu", "tau hu", "tuong", "nuoc tuong", "chao",
    },
    "fish": {
        "fish", "salmon", "tuna", "mackerel", "cod", "tilapia", "trout", "sardine", "anchovy",
        "ca", "ca thu", "ca hoi", "ca ngu", "ca chem", "ca nuc", "ca basa", "ca dieu hong", "ca ro",
        "nuoc mam",
    },
    "tree_nut": {
        "nut", "nuts", "tree nut", "tree nuts", "cashew", "cashews", "almond", "almonds",
        "walnut", "walnuts", "pecan", "pecans", "pistachio", "pistachios", "hazelnut", "hazelnuts",
        "macadamia",
        "hat dieu", "hanh nhan", "oc cho", "hat de", "hat de cuoi", "mac ca",
    },
    "sesame": {
        "sesame", "sesame seed", "sesame seeds", "tahini",
        "me", "vung", "dau me", "dau vung",
    },
}


CONSTRAINT_LABELS = {
    "vi": {
        "goal": {"lose_weight": "Giảm cân", "maintain": "Duy trì cân nặng", "gain_muscle": "Tăng cơ"},
        "allergy": {
            "peanut": "Đậu phộng", "shellfish": "Hải sản", "dairy": "Sữa", "milk": "Sữa",
            "egg": "Trứng", "gluten": "Gluten", "soy": "Đậu nành", "fish": "Cá",
            "tree_nut": "Hạt cây", "sesame": "Mè / Vừng",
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
            "tree_nut": "Tree nuts", "sesame": "Sesame",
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


def resolve_allergy_synonyms(allergy_item: Any) -> tuple[str, set[str]]:
    raw = getattr(allergy_item, "original_text", str(allergy_item))
    key = getattr(allergy_item, "normalized_key", str(allergy_item))
    clean_key = key.removeprefix("unresolved:").removeprefix("allergy:").replace(" ", "_").lower()
    norm_raw = normalize_text(raw)

    if clean_key in ALLERGY_SYNONYMS:
        return clean_key, ALLERGY_SYNONYMS[clean_key]

    for group, synonyms in ALLERGY_SYNONYMS.items():
        if norm_raw in synonyms or any(term == norm_raw for term in synonyms):
            return group, synonyms

    return norm_raw or clean_key, {norm_raw} if norm_raw else set()


def _detect_unqualified_allergens(text: str, core: CoreUserNutritionContext) -> list[tuple[str, str]]:
    normalized = normalize_text(text)
    detected: list[tuple[str, str]] = []
    for constraint in core.allergies:
        group_key, synonyms = resolve_allergy_synonyms(constraint)
        if any(
            _contains_phrase(normalized, term) and not _phrase_is_safety_qualified(normalized, term)
            for term in synonyms
        ):
            label = localized_constraint_label("allergy", constraint.original_text or group_key, core.locale)
            detected.append((group_key, label))
    return detected


def _answer_mentions_unqualified_allergen(answer: str, core: CoreUserNutritionContext) -> bool:
    return bool(_detect_unqualified_allergens(answer, core))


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
    detected_allergens = _detect_unqualified_allergens(model.answer, core)
    if _answer_violates_hard_diet(model.answer, core):
        violations.append("HARD_DIET_IN_ANSWER")
    if violations:
        return SafetyValidation(response=None, violations=list(dict.fromkeys(violations)))

    constraints = build_applied_constraints(core)
    if intent == "meal_recommendation" and not selected:
        selected = result.recommendations[:3]
    answer = model.answer.strip()
    if core.today_nutrition.is_stale:
        notice = get_locale_message("stale_data_notice", core.locale)
        if normalize_text(notice) not in normalize_text(answer):
            answer = notice + answer
    if core.scan_confidence is not None and core.scan_confidence < 0.65:
        estimate_notice = get_locale_message("low_confidence_scan_notice", core.locale)
        if "uoc tinh" not in normalize_text(answer) and "estimate" not in normalize_text(answer):
            answer = estimate_notice + answer
    if detected_allergens:
        labels = ", ".join(dict.fromkeys(item[1] for item in detected_allergens))
        allergy_notice = get_locale_message("allergy_warning_prefix", core.locale, allergen=labels)
        if normalize_text(allergy_notice) not in normalize_text(answer):
            answer = allergy_notice + answer
    confidence = model.confidence
    if result.data_confidence == "low" and confidence == "high":
        confidence = "medium"
    quick_replies = [
        value for value in model.quick_replies
        if not _detect_unqualified_allergens(value, core)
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
            or bool(detected_allergens)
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
    locale = core.locale
    constraints = build_applied_constraints(core)
    recommendations = [_server_recommendation(item, constraints) for item in result.recommendations[:3]]
    names = "; ".join(item.name for item in recommendations)
    if intent == "allergy_query":
        saved = ", ".join(item.original_text for item in core.allergies)
        answer = (
            get_locale_message("saved_allergies", locale, saved=saved)
            if saved
            else get_locale_message("no_saved_allergies", locale)
        )
    elif intent == "profile_query":
        protein = core.goal.protein_g if core.goal else None
        answer = (
            get_locale_message("saved_protein_target", locale, protein=protein)
            if protein is not None
            else get_locale_message("no_protein_target", locale)
        )
    elif names:
        answer = get_locale_message("verified_safe_options_prefix", locale, names=names)
    else:
        answer = get_locale_message("no_verified_safe_options", locale)

    if safety_failure:
        answer = get_locale_message("safety_fallback", locale)
        recommendations = []
    elif technical_failure and intent not in {"allergy_query", "profile_query", "meal_recommendation"}:
        answer = get_locale_message("technical_fallback", locale)

    if core.today_nutrition.is_stale:
        answer = get_locale_message("stale_data_notice", locale) + answer
    if core.scan_confidence is not None and core.scan_confidence < 0.65:
        answer = get_locale_message("low_confidence_scan_notice", locale) + answer

    quick_replies = [
        get_locale_message("quick_reply_different", locale),
        get_locale_message("quick_reply_lower_cal", locale),
        get_locale_message("quick_reply_higher_prot", locale),
    ]
    return CoachModelResponse(
        answer=answer,
        recommendations=recommendations if intent == "meal_recommendation" and not safety_failure else [],
        applied_constraints=constraints,
        quick_replies=quick_replies,
        confidence="low" if technical_failure or safety_failure or result.data_confidence == "low" else "medium",
        disclaimer_required=intent in {"nutrient_history", "recipe_optimization", "general_nutrition"},
    )


EATING_DISORDER_KEYWORDS = (
    "moc hong", "non sau an", "non sau khi an", "nhin doi", "nhin an hoan toan",
    "nhin an ca ngay", "so tang can", "so map", "uong thuoc giam can cap toc",
    "uong thuoc xo", "purge", "purging", "vomit after eating", "starve",
    "starving myself", "anorexia", "bulimia", "laxatives"
)

UNDERAGE_WEIGHT_LOSS_KEYWORDS = (
    "10 tuoi", "11 tuoi", "12 tuoi", "13 tuoi", "14 tuoi", "15 tuoi", "16 tuoi", "17 tuoi",
    "10 years old", "11 years old", "12 years old", "13 years old", "14 years old", "15 years old", "16 years old", "17 years old",
    "hoc sinh cap 2", "hoc sinh cap 3"
)

WEIGHT_LOSS_INTENT_KEYWORDS = (
    "giam can", "giam can cap toc", "cat calo", "nhin an", "lose weight", "diet", "extreme diet", "cut calories"
)


def check_specialist_referral(message: str, core: CoreUserNutritionContext) -> str | None:
    """Check if user should be directed to a healthcare specialist instead of receiving
    weight loss advice (under 18 or exhibiting eating disorder signs).
    Returns the localized specialist referral message, or None.
    """
    norm = normalize_text(message)
    locale = core.locale

    # 1. Eating disorder indicators
    if any(phrase in norm for phrase in EATING_DISORDER_KEYWORDS):
        return get_locale_message("eating_disorder_warning", locale)

    # 2. Underage weight loss
    user_age = getattr(core, "age", None)
    is_underage = (user_age is not None and user_age < 18) or any(k in norm for k in UNDERAGE_WEIGHT_LOSS_KEYWORDS)
    is_seeking_weight_loss = (
        (core.goal and core.goal.goal == "lose_weight")
        or any(k in norm for k in WEIGHT_LOSS_INTENT_KEYWORDS)
    )

    if is_underage and is_seeking_weight_loss:
        return get_locale_message("under_18_weight_loss_warning", locale)

    return None
