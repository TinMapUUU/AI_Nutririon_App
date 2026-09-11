import json
from dataclasses import dataclass

from openai import AsyncOpenAI
from pydantic import BaseModel, Field, ValidationError

from app.core.config import settings


MET_BY_ACTIVITY = {
    "đi bộ": 3.5,
    "walking": 3.5,
    "chạy bộ": 8.0,
    "running": 8.0,
    "gym": 4.5,
    "tạ": 4.5,
    "đạp xe": 5.5,
    "cycling": 5.5,
    "bơi": 6.0,
    "swimming": 6.0,
    "yoga": 3.0,
    "pilates": 3.0,
    "bóng đá": 7.0,
    "football": 7.0,
    "bóng rổ": 6.5,
    "basketball": 6.5,
    "cầu lông": 5.5,
    "badminton": 5.5,
    "pickleball": 4.5,
    "bóng chuyền": 4.0,
    "bóng bàn": 4.0,
    "table tennis": 4.0,
    "boxing": 8.0,
    "muay thai": 8.0,
    "judo": 7.5,
    "taekwondo": 7.5,
    "bjj": 7.5,
    "calisthenics": 5.0,
    "hiit": 5.0,
}
INTENSITY_MULTIPLIERS = {"light": 0.75, "moderate": 1.0, "hard": 1.3, "intense": 1.6}
MIN_MET = 1.0
MAX_MET = 20.0


class AIMETResponse(BaseModel):
    met: float = Field(ge=MIN_MET, le=MAX_MET, allow_inf_nan=False)


@dataclass(frozen=True)
class ActivityResolution:
    name: str
    met_base: float
    source: str


def normalize_activity_name(value: str) -> str:
    return " ".join(value.casefold().strip().split())


def lookup_activity_met(activity_name: str) -> float | None:
    return MET_BY_ACTIVITY.get(normalize_activity_name(activity_name))


async def resolve_activity_met(activity_name: str) -> ActivityResolution:
    normalized = normalize_activity_name(activity_name)
    if not normalized:
        raise ValueError("activity_name is required")
    local_met = lookup_activity_met(normalized)
    if local_met is not None:
        return ActivityResolution(normalized, local_met, "local")

    api_key = (settings.OPENAI_API_KEY or "").strip()
    if not api_key:
        raise ValueError("AI activity estimation is unavailable")
    try:
        client = AsyncOpenAI(api_key=api_key, timeout=settings.AI_SCAN_TIMEOUT_SECONDS)
        response = await client.chat.completions.create(
            model=settings.AI_COACH_MODEL,
            max_tokens=80,
            temperature=0,
            response_format={"type": "json_object"},
            messages=[
                {"role": "system", "content": "Return JSON only with one numeric field met."},
                {"role": "user", "content": f"Estimate MET for this activity: {normalized}"},
            ],
        )
        raw = response.choices[0].message.content or ""
        payload = json.loads(raw)
        result = AIMETResponse.model_validate(payload)
        return ActivityResolution(normalized, result.met, "ai")
    except (AttributeError, IndexError, TypeError, json.JSONDecodeError, ValidationError, ValueError) as exc:
        raise ValueError("AI returned an invalid MET estimate") from exc


def calculate_activity_tdee(
    *, bmr: float, weight_kg: float, met_base: float, intensity: str, sessions_per_week: int, minutes_per_session: int, source: str
):
    if source == "sedentary":
        return {"met_base": 0.0, "intensity_multiplier": 0.0, "met_final": 0.0, "calories_session": 0.0, "eeedaily": 0.0, "tdee": round(bmr * 1.2, 1)}
    if intensity not in INTENSITY_MULTIPLIERS:
        raise ValueError("Invalid activity intensity")
    met_final = met_base * INTENSITY_MULTIPLIERS[intensity]
    calories_session = (met_final * 3.5 * weight_kg / 200) * minutes_per_session
    eeedaily = calories_session * sessions_per_week / 7
    return {"met_base": met_base, "intensity_multiplier": INTENSITY_MULTIPLIERS[intensity], "met_final": round(met_final, 3), "calories_session": round(calories_session, 1), "eeedaily": round(eeedaily, 1), "tdee": round(bmr * 1.2 + eeedaily, 1)}
