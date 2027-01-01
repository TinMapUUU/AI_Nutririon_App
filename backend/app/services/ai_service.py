import base64
import json
import logging
import math

from openai import AsyncOpenAI
from app.core.config import settings
from app.schemas.ai_scan import AIScanDetectedItem, AIScanResult

logger = logging.getLogger(__name__)
OPENAI_AUTH_ERROR_MESSAGE = "OPENAI_API_KEY is invalid or expired. Create a new key in OpenAI dashboard and update backend/.env."
MAX_DETECTED_ITEMS = 8
UNKNOWN_FOOD_NAMES = {
    "unknown",
    "unknown food",
    "not recognized",
    "not food",
    "không xác định",
    "không nhận diện được",
    "không nhận diện được món ăn",
}
VITAMIN_KEYS = (
    "vitamin_a_mcg",
    "vitamin_c_mg",
    "vitamin_d_mcg",
    "vitamin_e_mg",
    "vitamin_b12_mcg",
)
MINERAL_KEYS = (
    "calcium_mg",
    "iron_mg",
    "magnesium_mg",
    "potassium_mg",
    "zinc_mg",
    "phosphorus_mg",
)


class AINotRecognizedError(ValueError):
    pass


class AINutritionIncompleteError(ValueError):
    pass


class AITimeoutError(RuntimeError):
    pass


class AIProcessingError(RuntimeError):
    pass


SYSTEM_PROMPT = """You are a professional nutritionist AI. Analyze food images, separate EVERY distinct visible food item, count visible pieces/units accurately, locate each item's visual center, and return accurate nutritional data.
Always respond with valid JSON only, no markdown, no explanation.
Return food_name and unit_label in the requested output language. Always include food_name_vi and unit_label_vi in Vietnamese. food_name_vi must never be null."""

USER_PROMPT = """Analyze this food image and identify ALL distinct visible food items (up to 8 separate items).
IMPORTANT:
- Do NOT merge distinct dishes/sides into one item (e.g., if a plate has mac & cheese, Korean glazed chicken, sweet potato fries, and an egg tart, list all 4 separately in `items`).
- For each item, count the visible identical pieces/units (`count` integer >= 1, e.g., 2 pieces of chicken, 3 spring rolls, 1 egg tart, 1 serving of mac & cheese).
- Provide `unit_label` (singular, localized) and `unit_label_vi` (Vietnamese natural unit such as "miếng", "cái", "cuốn", "lát", "quả", "chén", "tô", "phần").
- `estimated_quantity_g` MUST be the TOTAL grams across ALL `count` visible units of that item (e.g., 2 pieces of chicken at ~90g each -> estimated_quantity_g: 180).
- Estimate normalized visual center coordinates (`anchor_x`, `anchor_y`) directly on the item in the image: `anchor_x` in 0.0 (left edge) to 1.0 (right edge), `anchor_y` in 0.0 (top edge) to 1.0 (bottom edge).
- All macro and micronutrient values MUST be per 100 grams.
- Provide estimated micronutrient values based on standard nutritional databases (USDA, FoodData Central). Use null if data is not reliably known for this food. Do not fabricate values — use established reference data only.

Return a JSON object with this exact structure:
{
  "items": [
    {
      "item_id": "item_1",
      "food_name": "Localized display name of this item",
      "food_name_vi": "Vietnamese name of this item",
      "count": 1,
      "unit_label": "serving",
      "unit_label_vi": "phần",
      "confidence": 0.0-1.0,
      "estimated_quantity_g": number,
      "calories_per_100g": number,
      "protein_g": number,
      "carbs_g": number,
      "fat_g": number,
      "fiber_g": number,
      "anchor_x": 0.0-1.0,
      "anchor_y": 0.0-1.0,
      "vitamins": {
        "vitamin_a_mcg": number | null,
        "vitamin_c_mg": number | null,
        "vitamin_d_mcg": number | null,
        "vitamin_e_mg": number | null,
        "vitamin_b12_mcg": number | null
      },
      "minerals": {
        "calcium_mg": number | null,
        "iron_mg": number | null,
        "magnesium_mg": number | null,
        "potassium_mg": number | null,
        "zinc_mg": number | null,
        "phosphorus_mg": number | null
      }
    }
  ],
  "alternatives": [
    {"food_name": "Localized display name", "food_name_vi": "Vietnamese alternative name", "confidence": 0.0-1.0}
  ]
}
If the image does not contain recognizable food, return {"items": [], "food_name": "not recognized"}.
Use Vietnamese for food_name_vi even when the dish is not Vietnamese."""


def _language_instruction(locale: str) -> str:
    language_names = {
        "vi": "Vietnamese",
        "en": "English",
        "ja": "Japanese",
        "ko": "Korean",
        "zh": "Chinese",
        "th": "Thai",
    }
    normalized = (locale or "vi").lower().split("-")[0]
    language_name = language_names.get(normalized, "Vietnamese")
    if normalized != "vi":
        return (
            f"Respond entirely in {language_name} for food_name and alternative food_name. "
            f"All user-visible descriptions must be in {language_name}. "
            "Still include food_name_vi as a Vietnamese translation."
        )
    return (
        "Use Vietnamese with full diacritics for food_name and alternative food_name. "
        "Also set food_name_vi to the same Vietnamese food name."
    )


async def analyze_food_image(image_url: str, locale: str = "vi") -> AIScanResult:
    if not settings.AI_SCAN_OPENAI_FALLBACK_ENABLED:
        raise RuntimeError("AI image analysis is disabled")

    api_key = (settings.OPENAI_API_KEY or "").strip()
    if not api_key:
        raise ValueError("OPENAI_API_KEY is not configured for AI image analysis.")

    if api_key.startswith("sk-sk-"):
        raise ValueError("OPENAI_API_KEY is invalid: remove the duplicate 'sk-' prefix or create a new key.")

    client = AsyncOpenAI(api_key=api_key)
    language_prompt = _language_instruction(locale)

    if image_url.startswith("data:"):
        image_content = {"type": "image_url", "image_url": {"url": image_url, "detail": "high"}}
    else:
        image_content = {"type": "image_url", "image_url": {"url": image_url, "detail": "high"}}

    try:
        response = await client.chat.completions.create(
            model="gpt-4o",
            max_tokens=2200,
            messages=[
                {"role": "system", "content": SYSTEM_PROMPT},
                {
                    "role": "user",
                    "content": [
                        image_content,
                        {"type": "text", "text": f"{USER_PROMPT}\n\nOutput language:\n{language_prompt}"},
                    ],
                },
            ],
            response_format={"type": "json_object"},
        )
    except Exception as exc:
        logger.exception("OpenAI food image analysis failed")
        status_code = getattr(exc, "status_code", None)
        if status_code == 401 or exc.__class__.__name__ == "AuthenticationError":
            raise ValueError(OPENAI_AUTH_ERROR_MESSAGE) from exc
        if exc.__class__.__name__ in {"APITimeoutError", "TimeoutException", "ReadTimeout"}:
            raise AITimeoutError("AI image analysis timed out") from exc
        raise AIProcessingError("OpenAI image analysis request failed") from exc

    raw = response.choices[0].message.content
    try:
        data = json.loads(raw)
    except (TypeError, json.JSONDecodeError) as exc:
        raise AIProcessingError("AI returned an invalid response") from exc

    raw_items = data.get("items")
    if isinstance(raw_items, list):
        return _parse_multi_item_result(data, raw_items)

    return _parse_legacy_single_result(data)


def _required_number(payload: dict, key: str, *, positive: bool = False) -> float:
    value = payload.get(key)
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise AINutritionIncompleteError(f"AI nutrition field is missing or invalid: {key}")
    parsed = float(value)
    if not math.isfinite(parsed) or parsed < 0 or (positive and parsed <= 0):
        raise AINutritionIncompleteError(f"AI nutrition field is missing or invalid: {key}")
    return parsed


def _optional_non_negative_float(value: object, *, default: float = 0.0) -> float:
    if value is None or isinstance(value, bool) or not isinstance(value, (int, float)):
        return default
    parsed = float(value)
    if not math.isfinite(parsed) or parsed < 0:
        return default
    return parsed


def _parse_positive_int(value: object, *, default: int = 1) -> int:
    if value is None or isinstance(value, bool):
        return default
    if isinstance(value, (int, float)) and math.isfinite(float(value)):
        return max(1, min(50, int(round(float(value)))))
    return default


def _clamp_anchor(value: object, *, default: float = 0.5) -> float:
    if value is None or isinstance(value, bool) or not isinstance(value, (int, float)):
        return default
    parsed = float(value)
    if not math.isfinite(parsed):
        return default
    return max(0.06, min(0.94, round(parsed, 4)))


def _normalize_micronutrient_group(raw: object, keys: tuple[str, ...]) -> dict[str, float | None]:
    source = raw if isinstance(raw, dict) else {}
    normalized: dict[str, float | None] = {}
    for key in keys:
        val = source.get(key)
        if val is None or isinstance(val, bool) or not isinstance(val, (int, float)):
            normalized[key] = None
            continue
        parsed = float(val)
        normalized[key] = round(parsed, 3) if math.isfinite(parsed) and parsed >= 0 else None
    return normalized


def _resolve_anchor_collisions(items: list[AIScanDetectedItem]) -> list[AIScanDetectedItem]:
    if len(items) <= 1:
        return items
    placed: list[tuple[float, float]] = []
    adjusted: list[AIScanDetectedItem] = []
    offsets = (
        (0.07, 0.0),
        (-0.07, 0.0),
        (0.0, 0.07),
        (0.0, -0.07),
        (0.06, 0.06),
        (-0.06, 0.06),
        (0.06, -0.06),
        (-0.06, -0.06),
    )
    for item in items:
        x, y = item.anchor_x, item.anchor_y
        if any(math.hypot(x - px, y - py) < 0.065 for px, py in placed):
            for dx, dy in offsets:
                nx = max(0.06, min(0.94, round(x + dx, 4)))
                ny = max(0.06, min(0.94, round(y + dy, 4)))
                if all(math.hypot(nx - px, ny - py) >= 0.065 for px, py in placed):
                    x, y = nx, ny
                    break
        placed.append((x, y))
        adjusted.append(item.model_copy(update={"anchor_x": x, "anchor_y": y}))
    return adjusted


def _merge_weighted_micronutrients(
    items: list[AIScanDetectedItem],
    attr: str,
    keys: tuple[str, ...],
) -> dict[str, float | None]:
    total_qty = sum(item.estimated_quantity_g for item in items)
    merged: dict[str, float | None] = {}
    for key in keys:
        weighted_sum = 0.0
        has_known = False
        for item in items:
            group = getattr(item, attr) or {}
            value = group.get(key)
            if isinstance(value, (int, float)) and math.isfinite(float(value)) and value >= 0:
                weighted_sum += float(value) * (item.estimated_quantity_g / 100.0)
                has_known = True
        if has_known and total_qty > 0:
            merged[key] = round((weighted_sum / total_qty) * 100.0, 3)
        else:
            merged[key] = None
    return merged


def _parse_multi_item_result(data: dict, raw_items: list) -> AIScanResult:
    parsed_items: list[AIScanDetectedItem] = []
    for index, raw_item in enumerate(raw_items[:MAX_DETECTED_ITEMS]):
        if not isinstance(raw_item, dict):
            continue
        item_name = str(raw_item.get("food_name") or "").strip()
        if not item_name or item_name.casefold() in UNKNOWN_FOOD_NAMES:
            continue
        item_name_vi = str(raw_item.get("food_name_vi") or item_name).strip() or item_name
        raw_id = str(raw_item.get("item_id") or f"item_{index + 1}").strip()
        item_id = raw_id[:64] if raw_id else f"item_{index + 1}"
        unit_label = str(raw_item.get("unit_label") or "").strip()[:40] or None
        unit_label_vi = str(raw_item.get("unit_label_vi") or "").strip()[:40] or None
        confidence = max(0.0, min(1.0, _required_number(raw_item, "confidence")))

        parsed_items.append(
            AIScanDetectedItem(
                item_id=item_id,
                food_name=item_name,
                food_name_vi=item_name_vi,
                count=_parse_positive_int(raw_item.get("count"), default=1),
                unit_label=unit_label,
                unit_label_vi=unit_label_vi,
                confidence=confidence,
                estimated_quantity_g=_required_number(raw_item, "estimated_quantity_g", positive=True),
                calories_per_100g=_required_number(raw_item, "calories_per_100g", positive=True),
                protein_g=_required_number(raw_item, "protein_g"),
                carbs_g=_required_number(raw_item, "carbs_g"),
                fat_g=_required_number(raw_item, "fat_g"),
                fiber_g=_optional_non_negative_float(raw_item.get("fiber_g"), default=0.0),
                vitamins=_normalize_micronutrient_group(raw_item.get("vitamins"), VITAMIN_KEYS),
                minerals=_normalize_micronutrient_group(raw_item.get("minerals"), MINERAL_KEYS),
                anchor_x=_clamp_anchor(raw_item.get("anchor_x"), default=0.5),
                anchor_y=_clamp_anchor(raw_item.get("anchor_y"), default=0.5),
            )
        )

    if not parsed_items:
        raise AINotRecognizedError("No food was recognized in the image")

    parsed_items = _resolve_anchor_collisions(parsed_items)
    total_qty = sum(item.estimated_quantity_g for item in parsed_items)

    def weighted_per_100g(attr: str) -> float:
        total_amount = sum(
            getattr(item, attr) * (item.estimated_quantity_g / 100.0)
            for item in parsed_items
        )
        return round((total_amount / total_qty) * 100.0, 2)

    avg_confidence = round(
        sum(item.confidence * item.estimated_quantity_g for item in parsed_items) / total_qty,
        4,
    )

    if len(parsed_items) == 1:
        primary = parsed_items[0]
        summary_name = primary.food_name
        summary_name_vi = primary.food_name_vi
    else:
        top_names = [item.food_name for item in parsed_items[:2]]
        top_names_vi = [item.food_name_vi or item.food_name for item in parsed_items[:2]]
        extra_count = len(parsed_items) - 2
        summary_name = (
            f"{', '.join(top_names)} +{extra_count} more" if extra_count > 0 else " & ".join(top_names)
        )
        summary_name_vi = (
            f"{', '.join(top_names_vi)} +{extra_count} món" if extra_count > 0 else " & ".join(top_names_vi)
        )

    return AIScanResult(
        food_name=summary_name[:200],
        food_name_vi=(summary_name_vi or summary_name)[:200],
        confidence=max(0.0, min(1.0, avg_confidence)),
        estimated_quantity_g=round(total_qty, 1),
        serving_size_g=round(total_qty, 1),
        calories_per_100g=weighted_per_100g("calories_per_100g"),
        protein_g=weighted_per_100g("protein_g"),
        carbs_g=weighted_per_100g("carbs_g"),
        fat_g=weighted_per_100g("fat_g"),
        fiber_g=weighted_per_100g("fiber_g"),
        vitamins=_merge_weighted_micronutrients(parsed_items, "vitamins", VITAMIN_KEYS),
        minerals=_merge_weighted_micronutrients(parsed_items, "minerals", MINERAL_KEYS),
        alternatives=data.get("alternatives", []),
        items=parsed_items,
    )


def _parse_legacy_single_result(data: dict) -> AIScanResult:
    food_name = str(data.get("food_name") or "").strip()
    if not food_name or food_name.casefold() in UNKNOWN_FOOD_NAMES:
        raise AINotRecognizedError("No food was recognized in the image")

    return AIScanResult(
        food_name=food_name,
        food_name_vi=data.get("food_name_vi"),
        confidence=_required_number(data, "confidence"),
        estimated_quantity_g=_required_number(data, "estimated_quantity_g", positive=True),
        calories_per_100g=_required_number(data, "calories_per_100g", positive=True),
        protein_g=_required_number(data, "protein_g"),
        carbs_g=_required_number(data, "carbs_g"),
        fat_g=_required_number(data, "fat_g"),
        fiber_g=_optional_non_negative_float(data.get("fiber_g"), default=0.0),
        vitamins=data.get("vitamins"),
        minerals=data.get("minerals"),
        alternatives=data.get("alternatives", []),
    )


async def encode_image_to_base64(image_bytes: bytes, content_type: str) -> str:
    encoded = base64.b64encode(image_bytes).decode("utf-8")
    return f"data:{content_type};base64,{encoded}"
