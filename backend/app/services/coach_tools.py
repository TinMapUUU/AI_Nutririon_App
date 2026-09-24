import asyncio
import json
import logging
from collections import defaultdict
from dataclasses import dataclass
from datetime import timedelta
from time import perf_counter
from typing import Awaitable

from sqlalchemy.ext.asyncio import AsyncSession

from app.schemas.coach import CoachToolCall, CoreUserNutritionContext, ToolTrace
from app.services.nutrition_service import APP_TIMEZONE, day_bounds, get_log_nutrients, get_logs_between
from app.services.personalization_service import normalize_text
from app.services.scientific_rules_service import load_scientific_rules


logger = logging.getLogger(__name__)
CORE_CONTEXT_FIELDS = {
    "allergies",
    "dietary_rules",
    "health_conditions",
    "goal",
    "today_nutrition",
    "conversation_state",
}


TOOL_DEFINITIONS = [
    {
        "type": "function",
        "function": {
            "name": "getNutrientHistory",
            "description": "Get verified nutrient totals by day for the authenticated user.",
            "strict": True,
            "parameters": {
                "type": "object",
                "properties": {"nutrient": {"type": "string"}, "days": {"type": "integer", "minimum": 1, "maximum": 30}},
                "required": ["nutrient", "days"],
                "additionalProperties": False,
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "getFoodContributors",
            "description": "Get foods contributing most to a verified nutrient total.",
            "strict": True,
            "parameters": {
                "type": "object",
                "properties": {"nutrient": {"type": "string"}, "days": {"type": "integer", "minimum": 1, "maximum": 30}},
                "required": ["nutrient", "days"],
                "additionalProperties": False,
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "getRecentMealsSummary",
            "description": "Get a compact recent meal summary for variety-aware recommendations.",
            "strict": True,
            "parameters": {
                "type": "object",
                "properties": {"days": {"type": "integer", "minimum": 1, "maximum": 14}},
                "required": ["days"],
                "additionalProperties": False,
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "getNutritionReference",
            "description": "Get verified RDA, AI, or UL references from the server registry.",
            "strict": True,
            "parameters": {
                "type": "object",
                "properties": {"nutrient": {"type": "string"}},
                "required": ["nutrient"],
                "additionalProperties": False,
            },
        },
    },
]


@dataclass(frozen=True)
class ToolExecution:
    call_id: str
    name: str
    output: dict
    trace: ToolTrace


class CoachToolExecutor:
    def __init__(self, db: AsyncSession, core: CoreUserNutritionContext, *, max_calls: int, timeout_ms: int) -> None:
        self.db = db
        self.core = core
        self.max_calls = max(0, max_calls)
        self.timeout_seconds = max(0.05, timeout_ms / 1000)
        self.call_count = 0
        self.cache: dict[str, dict] = {}

    async def execute(self, call: CoachToolCall) -> ToolExecution:
        cache_key = json.dumps([call.name, call.arguments], ensure_ascii=True, sort_keys=True, separators=(",", ":"))
        started = perf_counter()
        if cache_key in self.cache:
            return ToolExecution(
                call_id=call.call_id,
                name=call.name,
                output=self.cache[cache_key],
                trace=ToolTrace(name=call.name, latency_ms=0, success=True, cache_hit=True),
            )
        if self.call_count >= self.max_calls:
            output = {"status": "unavailable", "reason": "tool_budget_exhausted"}
            return ToolExecution(
                call_id=call.call_id,
                name=call.name,
                output=output,
                trace=ToolTrace(name=call.name, latency_ms=0, success=False),
            )
        self.call_count += 1
        try:
            handler = self._handler(call.name, call.arguments)
            output = await asyncio.wait_for(handler, timeout=self.timeout_seconds)
            conflicts = sorted(CORE_CONTEXT_FIELDS & output.keys())
            if conflicts:
                output = {key: value for key, value in output.items() if key not in CORE_CONTEXT_FIELDS}
                logger.warning(
                    "coach_tool_core_context_conflict",
                    extra={"tool_name": call.name, "conflict_fields": conflicts},
                )
            success = True
        except asyncio.TimeoutError:
            output = {"status": "unavailable", "reason": "tool_timeout"}
            success = False
        except Exception:
            output = {"status": "unavailable", "reason": "tool_failed"}
            success = False
        self.cache[cache_key] = output
        return ToolExecution(
            call_id=call.call_id,
            name=call.name,
            output=output,
            trace=ToolTrace(
                name=call.name,
                latency_ms=round((perf_counter() - started) * 1000),
                success=success,
            ),
        )

    def _handler(self, name: str, arguments: dict) -> Awaitable[dict]:
        if any(key.lower().replace("_", "") == "userid" for key in arguments):
            raise ValueError("Tools cannot accept a client user ID")
        if name == "getNutrientHistory":
            return self._nutrient_history(str(arguments.get("nutrient", "")), int(arguments.get("days", 7)))
        if name == "getFoodContributors":
            return self._food_contributors(str(arguments.get("nutrient", "")), int(arguments.get("days", 7)))
        if name == "getRecentMealsSummary":
            return self._recent_meals(int(arguments.get("days", 7)))
        if name == "getNutritionReference":
            return self._nutrition_reference(str(arguments.get("nutrient", "")))
        raise ValueError("Unknown Coach tool")

    async def _logs(self, days: int):
        bounded_days = min(max(days, 1), 30)
        start, _ = day_bounds(self.core.today_nutrition.date - timedelta(days=bounded_days - 1))
        _, end = day_bounds(self.core.today_nutrition.date)
        return await get_logs_between(self.db, self.core.user_id, start, end)

    async def _nutrient_history(self, nutrient: str, days: int) -> dict:
        key = normalize_text(nutrient).replace(" ", "_")[:64]
        by_date: dict[str, float] = defaultdict(float)
        unit: str | None = None
        covered_logs = 0
        logs = await self._logs(days)
        for log in logs:
            value = get_log_nutrients(log).get(key)
            if not value or not isinstance(value.get("amount"), (int, float)):
                continue
            covered_logs += 1
            unit = str(value.get("unit") or unit or "")
            by_date[log.logged_at.astimezone(APP_TIMEZONE).date().isoformat()] += float(value["amount"])
        return {
            "status": "ok",
            "nutrient": key,
            "unit": unit,
            "days": [{"date": value, "amount": round(amount, 2)} for value, amount in sorted(by_date.items())],
            "coverage": round(covered_logs / len(logs), 3) if logs else 0.0,
        }

    async def _food_contributors(self, nutrient: str, days: int) -> dict:
        key = normalize_text(nutrient).replace(" ", "_")[:64]
        contributors: dict[str, float] = defaultdict(float)
        unit: str | None = None
        for log in await self._logs(days):
            value = get_log_nutrients(log).get(key)
            if not value or not isinstance(value.get("amount"), (int, float)):
                continue
            unit = str(value.get("unit") or unit or "")
            name = (log.food.name_vi or log.food.name) if log.food else log.recipe.name if log.recipe else "Unknown"
            contributors[name] += float(value["amount"])
        ranked = sorted(contributors.items(), key=lambda item: (-item[1], item[0]))[:5]
        return {"status": "ok", "nutrient": key, "unit": unit, "contributors": [{"name": name, "amount": round(amount, 2)} for name, amount in ranked]}

    async def recent_meal_entries(self, days: int) -> list[dict]:
        logs = await self._logs(min(max(days, 1), 14))
        entries: list[dict] = []
        for log in logs:
            name = (log.food.name_vi or log.food.name) if log.food else log.recipe.name if log.recipe else "Unknown"
            local_logged_at = log.logged_at.astimezone(APP_TIMEZONE)
            entries.append(
                {
                    "name": name,
                    "date": local_logged_at.date().isoformat(),
                    "logged_at": local_logged_at.isoformat(),
                    "meal_type": getattr(log.meal_type, "value", str(log.meal_type)),
                    "quantity_g": round(float(log.quantity_g), 1),
                }
            )
        return sorted(entries, key=lambda item: item["logged_at"], reverse=True)[:30]

    async def _recent_meals(self, days: int) -> dict:
        counts: dict[str, int] = defaultdict(int)
        for entry in await self.recent_meal_entries(days):
            counts[entry["name"]] += 1
        ranked = sorted(counts.items(), key=lambda item: (-item[1], item[0]))[:10]
        return {"status": "ok", "meals": [{"name": name, "count": count} for name, count in ranked]}

    async def _nutrition_reference(self, nutrient: str) -> dict:
        key = normalize_text(nutrient).replace(" ", "_")[:64]
        references = [rule for rule in load_scientific_rules() if rule["nutrient"] == key]
        return {
            "status": "ok" if references else "unavailable",
            "nutrient": key,
            "references": [
                {
                    "reference_type": rule["reference_type"],
                    "value": rule["value"],
                    "unit": rule["unit"],
                    "population": rule["population"],
                    "source_name": rule["source_name"],
                }
                for rule in references
            ],
        }


def tool_result_message(execution: ToolExecution) -> dict:
    return {
        "role": "tool",
        "tool_call_id": execution.call_id,
        "content": json.dumps(execution.output, ensure_ascii=False, separators=(",", ":")),
    }
