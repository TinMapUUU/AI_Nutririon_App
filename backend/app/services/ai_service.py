import base64
import json
import logging
import math

from openai import AsyncOpenAI
from app.core.config import settings
from app.schemas.ai_scan import AIScanResult

logger = logging.getLogger(__name__)
OPENAI_AUTH_ERROR_MESSAGE = "OPENAI_API_KEY is invalid or expired. Create a new key in OpenAI dashboard and update backend/.env."


class AINotRecognizedError(ValueError):
    pass


class AINutritionIncompleteError(ValueError):
    pass


class AITimeoutError(RuntimeError):
    pass


class AIProcessingError(RuntimeError):
    pass

SYSTEM_PROMPT = """You are a professional nutritionist AI. Analyze food images and return accurate nutritional data.
Always respond with valid JSON only, no markdown, no explanation.
Return food_name in the requested output language. Always include food_name_vi in Vietnamese. food_name_vi must never be null."""

USER_PROMPT = """Analyze this food image and identify ALL visible food items.
Return a JSON object with this exact structure:
{
  "food_name": "Localized display name of primary food",
  "food_name_vi": "Vietnamese translation of primary food name",
  "confidence": 0.0-1.0,
  "estimated_quantity_g": estimated grams visible,
  "calories_per_100g": number,
  "protein_g": number,
  "carbs_g": number,
  "fat_g": number,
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
  },
  "alternatives": [
    {"food_name": "Localized display name", "food_name_vi": "Vietnamese alternative name", "confidence": 0.0-1.0}
  ]
}
Use Vietnamese for food_name_vi even when the dish is not Vietnamese.
All macro and micronutrient values must be per 100 grams; estimated_quantity_g describes the visible portion.
Provide estimated micronutrient values based on standard nutritional databases (USDA, FoodData Central).
Use null if data is not reliably known for this food.
Do not fabricate values — use established reference data only.
Be precise. Use standard nutritional databases as reference."""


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
        image_content = {"type": "image_url", "image_url": {"url": image_url}}
    else:
        image_content = {"type": "image_url", "image_url": {"url": image_url, "detail": "high"}}

    try:
        response = await client.chat.completions.create(
            model="gpt-4o",
            max_tokens=500,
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

    food_name = str(data.get("food_name") or "").strip()
    if not food_name or food_name.casefold() in {
        "unknown",
        "unknown food",
        "not recognized",
        "not food",
        "không xác định",
        "không nhận diện được",
        "không nhận diện được món ăn",
    }:
        raise AINotRecognizedError("No food was recognized in the image")

    def required_number(key: str, *, positive: bool = False) -> float:
        value = data.get(key)
        if isinstance(value, bool) or not isinstance(value, (int, float)):
            raise AINutritionIncompleteError(f"AI nutrition field is missing or invalid: {key}")
        parsed = float(value)
        if not math.isfinite(parsed) or parsed < 0 or (positive and parsed <= 0):
            raise AINutritionIncompleteError(f"AI nutrition field is missing or invalid: {key}")
        return parsed

    return AIScanResult(
        food_name=food_name,
        food_name_vi=data.get("food_name_vi"),
        confidence=required_number("confidence"),
        estimated_quantity_g=required_number("estimated_quantity_g", positive=True),
        calories_per_100g=required_number("calories_per_100g", positive=True),
        protein_g=required_number("protein_g"),
        carbs_g=required_number("carbs_g"),
        fat_g=required_number("fat_g"),
        vitamins=data.get("vitamins"),
        minerals=data.get("minerals"),
        alternatives=data.get("alternatives", []),
    )


async def encode_image_to_base64(image_bytes: bytes, content_type: str) -> str:
    encoded = base64.b64encode(image_bytes).decode("utf-8")
    return f"data:{content_type};base64,{encoded}"
