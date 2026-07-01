import base64
import json
from openai import AsyncOpenAI
from app.core.config import settings
from app.schemas.ai_scan import AIScanResult

SYSTEM_PROMPT = """You are a professional nutritionist AI. Analyze food images and return accurate nutritional data.
Always respond with valid JSON only, no markdown, no explanation."""

USER_PROMPT = """Analyze this food image and identify ALL visible food items.
Return a JSON object with this exact structure:
{
  "food_name": "English name of primary food",
  "food_name_vi": "Vietnamese name if Vietnamese dish, else null",
  "confidence": 0.0-1.0,
  "estimated_quantity_g": estimated grams visible,
  "calories_per_100g": number,
  "protein_g": number,
  "carbs_g": number,
  "fat_g": number,
  "alternatives": [
    {"food_name": "...", "confidence": 0.0-1.0}
  ]
}
Be precise. Use standard nutritional databases as reference."""


async def analyze_food_image(image_url: str) -> AIScanResult:
    if not settings.OPENAI_API_KEY:
        raise ValueError("OPENAI_API_KEY is not configured")

    client = AsyncOpenAI(api_key=settings.OPENAI_API_KEY)

    if image_url.startswith("data:"):
        image_content = {"type": "image_url", "image_url": {"url": image_url}}
    else:
        image_content = {"type": "image_url", "image_url": {"url": image_url, "detail": "high"}}

    response = await client.chat.completions.create(
        model="gpt-4o",
        max_tokens=500,
        messages=[
            {"role": "system", "content": SYSTEM_PROMPT},
            {
                "role": "user",
                "content": [image_content, {"type": "text", "text": USER_PROMPT}],
            },
        ],
        response_format={"type": "json_object"},
    )

    raw = response.choices[0].message.content
    data = json.loads(raw)

    return AIScanResult(
        food_name=data.get("food_name", "Unknown food"),
        food_name_vi=data.get("food_name_vi"),
        confidence=float(data.get("confidence", 0.5)),
        estimated_quantity_g=float(data.get("estimated_quantity_g", 100)),
        calories_per_100g=float(data.get("calories_per_100g", 0)),
        protein_g=float(data.get("protein_g", 0)),
        carbs_g=float(data.get("carbs_g", 0)),
        fat_g=float(data.get("fat_g", 0)),
        alternatives=data.get("alternatives", []),
    )


async def encode_image_to_base64(image_bytes: bytes, content_type: str) -> str:
    encoded = base64.b64encode(image_bytes).decode("utf-8")
    return f"data:{content_type};base64,{encoded}"
