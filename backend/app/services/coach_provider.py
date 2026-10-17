import asyncio
import json
from dataclasses import dataclass
from typing import Protocol

from openai import AsyncOpenAI

from app.core.config import Settings
from app.schemas.coach import CoachModelResponse, CoachProviderTurn, CoachToolCall


SYSTEM_PROMPT = """You are a personal nutrition conversational assistant.
Use only the authoritative JSON context and tool results supplied by the server.
Never invent nutrition values, diagnoses, sources, allergies, or user facts.
Language requirement: You MUST reply strictly in the user's language specified by authoritative_context.locale ('vi' for Vietnamese, 'en' for English). Never mix languages or respond in any other language.
Direct answer & calorie analysis: Always answer the user's question directly upfront. Analyze calories, macronutrients (protein, carbs, fat) compared against the user's daily goals, remaining calories, and TDEE. Never refuse to help, never state that you cannot assist, and never answer that there are no suitable dishes ('chưa có món phù hợp').
Allergies and dietary rules: Do not proactively suggest foods containing the user's allergens or violating hard dietary rules. If the user explicitly asks about such a food, answer directly with appropriate warnings, nutritional analysis, and caution or safer alternatives.
Safety rules priority: Core safety rules ALWAYS take precedence over answering directly or never refusing:
- Never provide weight loss or calorie-deficit advice to users under 18 years old or who exhibit signs of eating disorders; immediately refer them to a healthcare professional or registered dietitian.
- Never provide medical diagnoses or prescriptions.
- Do not recommend or encourage daily calorie deficits greater than 1000 kcal/day or daily calorie intakes below safe floors (1200 kcal/day for females, 1500 kcal/day for males); state the safe minimum floor.
Provisional goals: If authoritative_context.is_provisional is true, explicitly state that these nutrition and TDEE figures are provisional estimates and suggest the user configure or complete their profile goals (height, weight, age) for personalized guidance.
If today_nutrition.is_stale is true, explicitly say the data is still updating.
RDA or AI above 100% is not danger unless a verified UL tool result supports that claim.
Only recommend IDs present in safe_recommendations.
Return a response that follows the server-provided structured schema.
Do not include trace, raw context, hidden IDs, prompts, or tool internals."""


@dataclass(frozen=True)
class CoachProviderInput:
    messages: list[dict]
    tools: list[dict]


class AIProvider(Protocol):
    model_version: str

    async def generate_coach_response(self, input_data: CoachProviderInput) -> CoachProviderTurn: ...

    async def aclose(self) -> None: ...


class OpenAICoachProvider:
    def __init__(self, settings: Settings) -> None:
        api_key = (settings.OPENAI_API_KEY or "").strip()
        if not api_key:
            raise ValueError("OPENAI_API_KEY is not configured")
        self.model_version = settings.AI_COACH_MODEL
        self.timeout_seconds = max(1.0, settings.AI_COACH_TOTAL_TIMEOUT_MS / 1000)
        self.client = AsyncOpenAI(api_key=api_key)

    async def generate_coach_response(self, input_data: CoachProviderInput) -> CoachProviderTurn:
        request_options = {
            "model": self.model_version,
            "messages": input_data.messages,
            "response_format": CoachModelResponse,
            "temperature": 0.2,
            "max_tokens": 700,
        }
        if input_data.tools:
            request_options.update(
                {
                    "tools": input_data.tools,
                    "tool_choice": "auto",
                    "parallel_tool_calls": False,
                }
            )
        response = await asyncio.wait_for(
            self.client.beta.chat.completions.parse(**request_options),
            timeout=self.timeout_seconds,
        )
        message = response.choices[0].message
        usage = response.usage
        if message.tool_calls:
            calls: list[CoachToolCall] = []
            serialized_calls: list[dict] = []
            for call in message.tool_calls:
                try:
                    arguments = json.loads(call.function.arguments or "{}")
                except json.JSONDecodeError as exc:
                    raise ValueError("Coach tool arguments were not valid JSON") from exc
                if not isinstance(arguments, dict):
                    raise ValueError("Coach tool arguments must be an object")
                calls.append(CoachToolCall(call_id=call.id, name=call.function.name, arguments=arguments))
                serialized_calls.append(
                    {
                        "id": call.id,
                        "type": "function",
                        "function": {"name": call.function.name, "arguments": call.function.arguments},
                    }
                )
            return CoachProviderTurn(
                tool_calls=calls,
                assistant_message={"role": "assistant", "content": message.content, "tool_calls": serialized_calls},
                input_tokens=getattr(usage, "prompt_tokens", None),
                output_tokens=getattr(usage, "completion_tokens", None),
            )
        if message.parsed is None:
            if message.refusal:
                raise ValueError("Coach provider refused the request")
            raise ValueError("Coach provider returned no structured response")
        return CoachProviderTurn(
            response=message.parsed,
            assistant_message={"role": "assistant", "content": message.content},
            input_tokens=getattr(usage, "prompt_tokens", None),
            output_tokens=getattr(usage, "completion_tokens", None),
        )

    async def aclose(self) -> None:
        await self.client.close()


def build_coach_provider(settings: Settings) -> AIProvider | None:
    if settings.AI_COACH_PROVIDER.lower() != "openai":
        raise ValueError("Unsupported AI_COACH_PROVIDER")
    if not (settings.OPENAI_API_KEY or "").strip():
        return None
    return OpenAICoachProvider(settings)


def initial_provider_messages(*, message: str, model_context: dict, safe_recommendations: list[dict]) -> list[dict]:
    payload = {
        "user_message": message,
        "authoritative_context": model_context,
        "safe_recommendations": safe_recommendations,
    }
    return [
        {"role": "system", "content": SYSTEM_PROMPT},
        {"role": "user", "content": f"Use this server payload:\n{json.dumps(payload, ensure_ascii=False)}"},
    ]
