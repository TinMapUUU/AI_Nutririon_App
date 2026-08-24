import json
from functools import lru_cache
from pathlib import Path


DATA_DIR = Path(__file__).resolve().parent.parent / "data"


@lru_cache(maxsize=1)
def load_scientific_rules() -> list[dict]:
    return json.loads((DATA_DIR / "scientific_rules.json").read_text(encoding="utf-8"))


@lru_cache(maxsize=1)
def load_health_considerations() -> list[dict]:
    return json.loads((DATA_DIR / "health_considerations.json").read_text(encoding="utf-8"))


def reference_status(amount: float, rule: dict) -> str:
    """Only a documented UL can yield an upper-limit warning."""
    ratio = amount / max(float(rule["value"]), 1e-9)
    if rule["reference_type"] == "UL":
        return "above_ul" if ratio > 1 else "approaching_ul" if ratio >= 0.9 else "below_ul"
    if ratio < 0.75:
        return "below_recommended"
    if ratio < 1:
        return "approaching_recommendation"
    return "within_recommended_range"


def daily_reference(nutrient: str, gender: str | None, age: int | None) -> float | None:
    if age is not None and not 19 <= age <= 50:
        return None
    gender_value = gender or "female"
    population = f"adult_{gender_value}_19_50"
    for rule in load_scientific_rules():
        if rule["nutrient"] == nutrient and rule["population"] == population and rule["reference_type"] in {"RDA", "AI"}:
            return float(rule["value"])
    return None
