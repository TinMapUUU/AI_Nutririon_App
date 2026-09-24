import re
import unicodedata
from collections.abc import Iterable

from fastapi import HTTPException, status

from app.schemas.personalization import PersonalizationContext


ALLERGY_ALIASES = {
    "peanut": {"peanut", "lac", "dau phong"},
    "shellfish": {"shellfish", "shrimp", "crab", "squid", "tom", "cua", "muc", "hai san"},
    "dairy": {"milk", "dairy", "sua"},
    "egg": {"egg", "trung"},
    "gluten": {"gluten", "wheat", "lua mi", "flour", "bot mi"},
    "soy": {"soy", "soya", "dau nanh"},
    "fish": {"fish", "ca", "mackerel", "ca thu"},
}
DIET_ALIASES = {
    "vegan": {"vegan", "thuan chay"},
    "vegetarian": {"vegetarian", "chay", "an chay"},
    "pescatarian": {"pescatarian", "chay co ca"},
    "halal": {"halal"},
    "gluten_free": {"gluten free", "khong gluten"},
    "low_carb": {"lowcarb", "low carb", "it carb"},
    "unrestricted": {"unrestricted", "khong han che"},
    "exclude:pork": {"no pork", "khong an thit heo", "khong thit heo"},
}


def normalize_text(value: str) -> str:
    folded = unicodedata.normalize("NFKD", value.casefold().replace("đ", "d"))
    ascii_text = "".join(char for char in folded if not unicodedata.combining(char))
    return re.sub(r"[^a-z0-9]+", " ", ascii_text).strip()


def normalize_preference_tags(value: str) -> list[str]:
    text = normalize_text(value)
    mappings = {
        "vietnamese": ("vietnamese", "viet nam", "mon viet"),
        "korean": ("korean", "han quoc", "mon han"),
        "asian": ("asian", "chau a"),
        "spicy": ("spicy", "cay"),
        "home_cooking": ("home cooking", "com nha"),
        "central_vietnam": ("central vietnam", "mien trung"),
        "light": ("light", "thanh dam", "nhe"),
    }
    return [tag for tag, terms in mappings.items() if any(term in text for term in terms)]


def normalize_food_preference_items(items: list[dict]) -> list[dict]:
    normalized: list[dict] = []
    for item in items:
        original = str(item.get("original_text") or "").strip()
        if not original:
            continue
        supplied = [normalize_text(str(tag)).replace(" ", "_") for tag in item.get("normalized_tags") or []]
        normalized.append({"original_text": original, "normalized_tags": list(dict.fromkeys([*supplied, *normalize_preference_tags(original)]))})
    return normalized


def _match_alias(value: str, aliases: dict[str, set[str]]) -> str | None:
    normalized = normalize_text(value)
    for tag, values in aliases.items():
        if normalized in values:
            return tag
    return None


def _original_text(item) -> str:
    if isinstance(item, str):
        return item
    if isinstance(item, dict):
        return str(item.get("original_text") or item.get("condition") or "")
    return str(getattr(item, "original_text", "") or getattr(item, "condition", ""))


def _contains_any_phrase(text: str, phrases: Iterable[str]) -> bool:
    return any(re.search(rf"\b{re.escape(normalize_text(phrase))}\b", text) for phrase in phrases)


def build_personalization_context(profile) -> PersonalizationContext:
    allergies: list[str] = []
    diets: list[str] = []
    unresolved: list[str] = []
    for item in profile.allergies or []:
        text = _original_text(item)
        tag = _match_alias(text, ALLERGY_ALIASES)
        if tag:
            allergies.append(tag)
        elif text:
            unresolved.append(f"allergy:{normalize_text(text)}")
    for item in profile.dietary_preferences or []:
        text = _original_text(item)
        tag = _match_alias(text, DIET_ALIASES)
        if tag and tag != "unrestricted":
            diets.append(tag)
        elif text and not tag:
            unresolved.append(f"diet:{normalize_text(text)}")
    health = [normalize_text(_original_text(item)) for item in (profile.health_conditions or []) if _original_text(item)]
    preference_items = profile.food_preferences or profile.cuisine_preferences or []
    preferences: list[str] = []
    for item in preference_items:
        if isinstance(item, dict) and item.get("normalized_tags"):
            preferences.extend(normalize_text(str(tag)).replace(" ", "_") for tag in item["normalized_tags"])
        else:
            text = _original_text(item)
            if text:
                inferred = normalize_preference_tags(text)
                preferences.extend(inferred or [normalize_text(text).replace(" ", "_")])
    goal = profile.goal.value if getattr(profile, "goal", None) else None
    return PersonalizationContext(
        allergies=allergies,
        dietary_rules=diets,
        health_conditions=health,
        food_preferences=preferences,
        goal=goal,
        unresolved_hard_constraints=unresolved,
    )


def candidate_is_safe(candidate, context: PersonalizationContext, session_excludes: Iterable[str] = ()) -> bool:
    if context.unresolved_hard_constraints:
        return False
    candidate_tags = set(candidate.ingredient_tags) | set(candidate.allergen_tags)
    if set(context.allergies) & candidate_tags:
        return False
    for rule in context.dietary_rules:
        if rule.startswith("exclude:") and rule.removeprefix("exclude:") in candidate_tags:
            return False
        if rule in {"vegan", "vegetarian", "pescatarian", "halal", "gluten_free"} and rule not in candidate.diet_tags:
            return False
    normalized_excludes = {normalize_text(value).replace(" ", "_") for value in session_excludes}
    candidate_id = normalize_text(candidate.id).replace(" ", "_")
    return candidate_id not in normalized_excludes and not bool(normalized_excludes & candidate_tags)


def assert_recipe_ingredients_safe(ingredients, context: PersonalizationContext) -> None:
    if context.unresolved_hard_constraints:
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="Cannot verify recipe against every saved hard constraint")
    normalized = " ".join(normalize_text(getattr(item, "name", str(item))) for item in ingredients)
    for allergy in context.allergies:
        if _contains_any_phrase(normalized, ALLERGY_ALIASES.get(allergy, {allergy})):
            raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="Optimized recipe conflicts with saved allergy")
    if "exclude:pork" in context.dietary_rules and _contains_any_phrase(normalized, ("pork", "heo")):
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="Optimized recipe conflicts with saved diet")
    if "vegan" in context.dietary_rules and _contains_any_phrase(normalized, ("meat", "beef", "pork", "chicken", "fish", "shrimp", "squid", "crab", "egg", "milk", "thit", "ca", "tom", "muc", "cua", "trung", "sua")):
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="Optimized recipe conflicts with saved diet")
    if "vegetarian" in context.dietary_rules and _contains_any_phrase(normalized, ("meat", "beef", "pork", "chicken", "fish", "shrimp", "squid", "crab", "thit", "ca", "tom", "muc", "cua")):
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="Optimized recipe conflicts with saved diet")
    if "pescatarian" in context.dietary_rules and _contains_any_phrase(normalized, ("meat", "beef", "pork", "chicken", "frog", "thit", "heo", "bo", "ga", "ech")):
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="Optimized recipe conflicts with saved diet")
    if "gluten_free" in context.dietary_rules and _contains_any_phrase(normalized, ("gluten", "wheat", "flour", "bread", "noodle", "bot mi", "lua mi", "banh mi", "mi soi")):
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="Optimized recipe conflicts with saved diet")
    if "halal" in context.dietary_rules and _contains_any_phrase(normalized, ("pork", "heo", "meat", "beef", "chicken", "thit", "bo", "ga", "alcohol", "wine", "beer", "ruou", "bia")):
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="Optimized recipe conflicts with saved diet")
