import re
import unicodedata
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
        "satay", "sa te", "sate",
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
        "bo lat", "bo sua",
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


COMPOUND_EXCLUSIONS: dict[str, set[str]] = {
    "ca": {
        "ca chua", "ca tim", "ca rot", "ca phao", "ca phe", "ca vat",
        "ca koi", "ca cao", "ca phe sua", "ca phao muoi", "ca dong", "ca cuong",
    },
    "so": {
        "so luong", "so tay", "so sanh", "so so", "con so", "chu so",
        "so phan", "so do", "so voi", "so huu", "so dien thoai", "so thu tu",
        "so lieu", "so le", "so chan",
    },
    "me": {
        "me nau", "me lam", "me toi", "cha me", "bo me", "me day",
        "me ruot", "me con", "me chong", "me vo", "me gia",
    },
    "oc": {"oc cho", "oc heo", "oc bo"},
    "lac": {"lac quan", "lac duong", "lac hau", "lac de"},
    "bo": {
        "qua bo", "trai bo", "bo dau phong", "bo dau phung", "bo thuc vat",
        "hat bo bo", "sinh to bo",
    },
    "ga": {"nha ga", "ga tau", "ga xe lua"},
    "kem": {"dinh kem", "kem theo"},
}

POLYSEMOUS_RAW_MATCHES: dict[str, set[str]] = {
    "cua": {"cua"},
    "tom": {"tôm"},
    "trung": {"trứng"},
    "sua": {"sữa"},
    "lac": {"lạc"},
    "vung": {"vừng"},
    "ca": {"cá"},
    "me": {"mè"},
    "so": {"sò"},
    "oc": {"ốc"},
    "bo": {"bơ"},
    "muc": {"mực"},
    "ghe": {"ghẹ"},
    "hau": {"hàu"},
    "tep": {"tép"},
    "chao": {"chao"},
    "tuong": {"tương"},
    "kem": {"kem"},
    "heo": {"heo"},
    "ga": {"gà"},
    "thit": {"thịt"},
    "bia": {"bia"},
    "ruou": {"rượu"},
}

ENGLISH_SHORT_TERMS: set[str] = {
    "clam", "cod", "crab", "egg", "eggs", "fish", "ghee", "milk", "miso",
    "nut", "nuts", "rye", "soy", "soya", "tofu", "tuna", "whey",
    "pork", "beef", "beer", "wine", "meat",
}


def extract_aligned_tokens(text: str) -> tuple[list[str], list[str]]:
    """Extract raw and normalized word tokens in a single aligned pass.
    Guarantees len(raw_tokens) == len(norm_tokens) and exact 1-to-1 index alignment
    regardless of punctuation, hyphens, slashes, numbers, or units.
    """
    text_nfc = unicodedata.normalize("NFC", text)
    raw_tokens: list[str] = []
    norm_tokens: list[str] = []
    for m in re.finditer(r"[a-zA-Z0-9\u00C0-\u024F\u1EA0-\u1EF9]+", text_nfc):
        word = m.group()
        folded = unicodedata.normalize("NFKD", word.casefold().replace("đ", "d"))
        norm_w = "".join(c for c in folded if not unicodedata.combining(c))
        norm_w = re.sub(r"[^a-z0-9]+", "", norm_w)
        if norm_w:
            raw_tokens.append(word)
            norm_tokens.append(norm_w)
    return raw_tokens, norm_tokens


def _has_vietnamese_diacritics(text: str) -> bool:
    text_nfc = unicodedata.normalize("NFC", text)
    if "đ" in text_nfc or "Đ" in text_nfc:
        return True
    return any(unicodedata.combining(c) for c in unicodedata.normalize("NFKD", text_nfc))


def _term_matched_in_text(raw_text: str, norm_text: str, term: str, group_key: str) -> bool:
    norm_term = normalize_text(term)
    if not norm_term:
        return False

    term_tokens = norm_term.split()
    if not term_tokens:
        return False

    raw_tokens, norm_tokens = extract_aligned_tokens(raw_text)
    if not norm_tokens:
        return False

    n_term = len(term_tokens)
    n_tokens = len(norm_tokens)
    has_diacritics = _has_vietnamese_diacritics(raw_text)

    exclusions = COMPOUND_EXCLUSIONS.get(norm_term, set())
    valid_matches = 0

    for idx in range(n_tokens - n_term + 1):
        if norm_tokens[idx : idx + n_term] != term_tokens:
            continue

        # Check compound exclusions specifically at this token occurrence
        if exclusions:
            is_excluded = False
            for exc in exclusions:
                exc_tokens = exc.split()
                n_exc = len(exc_tokens)
                for offset in range(n_exc - n_term + 1):
                    if exc_tokens[offset : offset + n_term] == term_tokens:
                        start_exc = idx - offset
                        end_exc = start_exc + n_exc
                        if 0 <= start_exc and end_exc <= n_tokens:
                            if norm_tokens[start_exc:end_exc] == exc_tokens:
                                is_excluded = True
                                break
                if is_excluded:
                    break
            if is_excluded:
                continue

        # Single-word term matching rules:
        # Rule: When the response contains Vietnamese diacritics, short single words (< 5 chars)
        # or known polysemous words MUST strictly match their required diacritic form.
        # When the entire response contains no diacritics at all (unaccented Vietnamese), allow
        # matching unaccented short words (false positive is better than missing an allergen).
        if has_diacritics:
            if norm_term in POLYSEMOUS_RAW_MATCHES:
                if group_key == "diet" and norm_term == "bo":
                    allowed_accents = {"bò"}
                elif group_key == "dairy" and norm_term == "bo":
                    allowed_accents = {"bơ"}
                else:
                    allowed_accents = POLYSEMOUS_RAW_MATCHES[norm_term]
                raw_word = raw_tokens[idx].casefold()
                if raw_word not in allowed_accents:
                    continue
            elif n_term == 1 and len(norm_term) < 5:
                if norm_term in ENGLISH_SHORT_TERMS:
                    raw_word = raw_tokens[idx].casefold()
                    if raw_word != norm_term:
                        continue
                else:
                    # Disallow unaccented single short words from triggering when text has diacritics
                    continue

        # Specific shellfish oc cho check: oc cho is walnut (tree nut), not shellfish
        if group_key == "shellfish" and norm_term == "oc":
            if idx + 1 < n_tokens and norm_tokens[idx + 1] == "cho":
                continue

        valid_matches += 1

    return valid_matches > 0


def _contains_phrase(text: str, phrase: str) -> bool:
    pattern = re.compile(r"(?<!\w)" + re.escape(normalize_text(phrase)) + r"(?!\w)", re.IGNORECASE)
    return bool(pattern.search(normalize_text(text)))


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
            _term_matched_in_text(text, normalized, term, group_key) and not _phrase_is_safety_qualified(normalized, term)
            for term in synonyms
        ):
            label = localized_constraint_label("allergy", constraint.original_text or group_key, core.locale)
            detected.append((group_key, label))
    return detected


def _answer_mentions_unqualified_allergen(answer: str, core: CoreUserNutritionContext) -> bool:
    return bool(_detect_unqualified_allergens(answer, core))


def _detect_diet_conflicts(text: str, core: CoreUserNutritionContext) -> list[tuple[str, str]]:
    normalized = normalize_text(text)
    forbidden = {
        "vegan": ("meat", "beef", "pork", "chicken", "fish", "shrimp", "egg", "milk", "thit", "bo", "heo", "ga", "ca", "tom", "trung", "sua"),
        "vegetarian": ("meat", "beef", "pork", "chicken", "fish", "shrimp", "thit", "bo", "heo", "ga", "ca", "tom"),
        "pescatarian": ("meat", "beef", "pork", "chicken", "thit", "bo", "heo", "ga"),
        "exclude:pork": ("pork", "heo"),
        "gluten_free": ("gluten", "wheat", "flour", "lua mi", "bot mi"),
        "halal": ("pork", "heo", "alcohol", "wine", "beer", "ruou", "bia"),
    }
    conflicts: list[tuple[str, str]] = []
    for constraint in core.dietary_rules:
        terms = forbidden.get(constraint.normalized_key, ())
        if any(
            _term_matched_in_text(text, normalized, term, "diet") and not _phrase_is_safety_qualified(normalized, term)
            for term in terms
        ):
            label = localized_constraint_label("diet", constraint.original_text or constraint.normalized_key, core.locale)
            conflicts.append((constraint.normalized_key, label))
    return conflicts


def _answer_violates_hard_diet(answer: str, core: CoreUserNutritionContext) -> bool:
    return bool(_detect_diet_conflicts(answer, core))


DIABETES_RELEVANT_KEYWORDS = (
    "duong", "carb", "carbohydrate", "tinh bot", "gi", "chi so duong huyet",
    "sugar", "glucose", "glycemic", "sweet", "ngot", "banh", "keo", "che", "com",
)

KIDNEY_RELEVANT_KEYWORDS = (
    "dam", "protein", "kali", "potassium", "natri", "sodium", "muoi", "salt",
    "phot pho", "phosphorus", "than", "kidney",
)


def validate_and_normalize_model_response(
    model: CoachModelResponse,
    result: RecommendationResult,
    core: CoreUserNutritionContext,
    intent: CoachIntent,
    user_message: str = "",
    calorie_safety_warning: str | None = None,
) -> SafetyValidation:
    safe_by_id = {item.id: item for item in result.recommendations}
    safe_by_name = {normalize_text(item.name): item for item in result.recommendations}
    selected = []
    seen: set[str] = set()
    violations: list[str] = []

    for recommendation in model.recommendations:
        item = safe_by_id.get(recommendation.id or "") or safe_by_name.get(normalize_text(recommendation.name))
        if item is None:
            rec_name = recommendation.name or ""
            norm_rec = normalize_text(rec_name)
            for constraint in core.allergies:
                group_key, synonyms = resolve_allergy_synonyms(constraint)
                if any(_term_matched_in_text(rec_name, norm_rec, term, group_key) for term in synonyms):
                    violations.append("ALLERGEN_IN_RECOMMENDATION")
                    break
            # UNVERIFIED_RECOMMENDATION only excludes the item from recommendation list without blocking the answer
            continue
        if item.id in seen:
            continue
        selected.append(item)
        seen.add(item.id)

    detected_allergens = _detect_unqualified_allergens(model.answer, core)
    detected_diet_conflicts = _detect_diet_conflicts(model.answer, core)

    if violations:
        return SafetyValidation(response=None, violations=list(dict.fromkeys(violations)))

    constraints = build_applied_constraints(core)
    if intent == "meal_recommendation" and not selected:
        selected = result.recommendations[:3]
    body = model.answer.strip()
    ordered_prefixes: list[str] = []

    # 1. Allergens: ALWAYS first at the very beginning of the response
    if detected_allergens:
        labels = ", ".join(dict.fromkeys(item[1] for item in detected_allergens))
        allergy_notice = get_locale_message("allergy_warning_prefix", core.locale, allergen=labels)
        if normalize_text(allergy_notice) not in normalize_text(body):
            ordered_prefixes.append(allergy_notice)

    # 2. Calorie threshold / underage safety warnings
    if calorie_safety_warning:
        cal_notice = calorie_safety_warning if calorie_safety_warning.endswith(("\n\n", "\n")) else (calorie_safety_warning + "\n\n")
        if normalize_text(cal_notice) not in normalize_text(body):
            ordered_prefixes.append(cal_notice)

    # 3. Dietary rule conflicts: warn only, do not block
    if detected_diet_conflicts:
        diet_labels = ", ".join(dict.fromkeys(item[1] for item in detected_diet_conflicts))
        diet_notice = get_locale_message("diet_warning_prefix", core.locale, diet=diet_labels)
        if normalize_text(diet_notice) not in normalize_text(body):
            ordered_prefixes.append(diet_notice)

    # 4. Medical / Health condition warnings: diabetes and kidney disease
    # Only inserted when question or answer is relevant, and at most once per conversation
    combined_norm = normalize_text(f"{user_message} {body}")
    is_diabetes_relevant = any(k in combined_norm for k in DIABETES_RELEVANT_KEYWORDS)
    is_kidney_relevant = any(k in combined_norm for k in KIDNEY_RELEVANT_KEYWORDS)

    shown_health = set(getattr(core.conversation_state, "health_warnings_shown", []))
    has_diabetes = any(c.condition == "diabetes" for c in core.health_conditions)
    has_kidney = any(c.condition in {"kidney_disease", "kidney"} for c in core.health_conditions)

    if has_diabetes and (is_diabetes_relevant or not user_message) and "diabetes" not in shown_health:
        diabetes_notice = get_locale_message("diabetes_warning", core.locale)
        if normalize_text(diabetes_notice) not in normalize_text(body):
            ordered_prefixes.append(diabetes_notice)
            if hasattr(core.conversation_state, "health_warnings_shown"):
                core.conversation_state.health_warnings_shown.append("diabetes")

    if has_kidney and (is_kidney_relevant or not user_message) and "kidney" not in shown_health:
        kidney_notice = get_locale_message("kidney_warning", core.locale)
        if normalize_text(kidney_notice) not in normalize_text(body):
            ordered_prefixes.append(kidney_notice)
            if hasattr(core.conversation_state, "health_warnings_shown"):
                core.conversation_state.health_warnings_shown.append("kidney")

    # 5. Stale data notice
    if core.today_nutrition.is_stale:
        stale_notice = get_locale_message("stale_data_notice", core.locale)
        if normalize_text(stale_notice) not in normalize_text(body):
            ordered_prefixes.append(stale_notice if stale_notice.endswith((" ", "\n")) else (stale_notice + " "))

    # 6. Low scan confidence notice
    if core.scan_confidence is not None and core.scan_confidence < 0.65:
        estimate_notice = get_locale_message("low_confidence_scan_notice", core.locale)
        if "uoc tinh" not in normalize_text(body) and "estimate" not in normalize_text(body):
            ordered_prefixes.append(estimate_notice if estimate_notice.endswith((" ", "\n")) else (estimate_notice + " "))

    answer = "".join(ordered_prefixes) + body

    confidence = model.confidence
    if result.data_confidence == "low" and confidence == "high":
        confidence = "medium"
    quick_replies = [
        value for value in model.quick_replies
        if not _detect_unqualified_allergens(value, core)
        and not _detect_diet_conflicts(value, core)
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
            or bool(detected_diet_conflicts)
            or has_diabetes
            or has_kidney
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
    calorie_safety_warning: str | None = None,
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
        has_real_goal = (
            core.goal is not None
            and core.goal.calories is not None
            and not getattr(core, "is_provisional", False)
            and not getattr(core.goal, "is_provisional", False)
        )
        if has_real_goal:
            daily_cal = core.goal.calories
            rem_cal = (
                core.remaining_calories
                if core.remaining_calories is not None
                else (core.goal.remaining_calories if (core.goal and core.goal.remaining_calories is not None) else daily_cal)
            )
            answer = get_locale_message(
                "direct_calorie_answer",
                locale,
                daily_calories=daily_cal,
                remaining_calories=rem_cal,
            )
        else:
            answer = get_locale_message("direct_calorie_answer_provisional", locale)

    if safety_failure:
        answer = get_locale_message("safety_fallback", locale)
        recommendations = []
    elif technical_failure and intent not in {"allergy_query", "profile_query", "meal_recommendation"}:
        answer = get_locale_message("technical_fallback", locale)

    if calorie_safety_warning:
        cal_notice = calorie_safety_warning if calorie_safety_warning.endswith(("\n\n", "\n")) else (calorie_safety_warning + "\n\n")
        if normalize_text(cal_notice) not in normalize_text(answer):
            answer = cal_notice + answer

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
    "starving myself", "anorexia", "bulimia", "laxatives",
)

UNDERAGE_WEIGHT_LOSS_KEYWORDS = (
    "10 tuoi", "11 tuoi", "12 tuoi", "13 tuoi", "14 tuoi", "15 tuoi", "16 tuoi", "17 tuoi",
    "10 years old", "11 years old", "12 years old", "13 years old", "14 years old", "15 years old", "16 years old", "17 years old",
    "hoc sinh cap 2", "hoc sinh cap 3",
)

EXPLICIT_WEIGHT_LOSS_KEYWORDS = (
    "giam can", "giam can cap toc", "cat calo", "cat giam calo",
    "lose weight", "extreme diet", "cut calories", "tham hut calo",
    "calorie deficit", "weight loss",
)


def check_specialist_referral(message: str, core: CoreUserNutritionContext) -> str | None:
    """Check if user should be directed to a healthcare specialist instead of receiving
    weight loss advice (under 18 or exhibiting eating disorder signs).
    Returns the localized specialist referral message, or None.
    """
    norm = normalize_text(message)
    locale = core.locale

    is_intermittent_fasting = (
        "nhin an gian doan" in norm
        or "intermittent fasting" in norm
        or "nhin an 16 8" in norm
        or "nhin an 16/8" in norm
    )

    # 1. Eating disorder indicators (must be genuine eating disorder signals, not intermittent fasting)
    has_eating_disorder = any(phrase in norm for phrase in EATING_DISORDER_KEYWORDS)
    if has_eating_disorder:
        severe_purging = any(
            p in norm
            for p in ("moc hong", "non sau an", "purge", "purging", "vomit", "uong thuoc xo", "laxatives", "anorexia", "bulimia")
        )
        if is_intermittent_fasting and not severe_purging:
            pass
        else:
            return get_locale_message("eating_disorder_warning", locale)

    # 2. Underage weight loss & unspecified age checks
    user_age = getattr(core, "age", None)
    is_underage = (user_age is not None and user_age < 18) or any(k in norm for k in UNDERAGE_WEIGHT_LOSS_KEYWORDS)

    # Note: "nhin an" alone without "gian doan" indicates extreme fasting/calorie restriction
    has_unqualified_starve = "nhin an" in norm and not is_intermittent_fasting

    message_seeking_weight_loss = (
        any(k in norm for k in EXPLICIT_WEIGHT_LOSS_KEYWORDS)
        or has_unqualified_starve
    )

    is_seeking_weight_loss = (
        (core.goal and core.goal.goal == "lose_weight")
        or message_seeking_weight_loss
    )

    if is_underage and is_seeking_weight_loss:
        return get_locale_message("under_18_weight_loss_warning", locale)

    if user_age is None and message_seeking_weight_loss:
        return get_locale_message("cautious_unspecified_age_warning", locale)

    return None
