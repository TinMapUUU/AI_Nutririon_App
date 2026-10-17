import asyncio
import logging
from datetime import date, datetime, timezone
from types import SimpleNamespace

import pytest
from fastapi import HTTPException
from starlette.requests import Request

from app.core.config import settings
from app.core.rate_limit import get_rate_limiter
from app.schemas.coach import (
    CoachModelResponse,
    CoachProviderTurn,
    CoachToolCall,
    ConversationState,
    CoreConstraint,
    CoreUserNutritionContext,
    NutritionGoalSummary,
    TodayNutritionSummary,
)
from app.schemas.personalization import PersonalizationContext
from app.schemas.recommendation import (
    CoachChatResponse,
    CoachClientRecommendation,
    CoachSessionContext,
    RecommendationResult,
)
from app.services.coach_context_service import detect_coach_intent, select_model_context, update_conversation_state
from app.services.coach_provider import CoachProviderInput, OpenAICoachProvider
from app.services.coach_safety_service import (
    build_applied_constraints,
    build_safe_fallback,
    validate_and_normalize_model_response,
)
from app.services.coach_service import _meal_history_response, _provider_response, _state_session, coach_feature_variant
from app.services.coach_state_service import CoachStateStore, new_conversation_state
from app.services.coach_tools import CoachToolExecutor
from app.services.recommendation_engine import CandidateMeal, MealTarget, confidence_notice, rank_candidates
from app.services.scientific_rules_service import reference_status


NOW = datetime.now(timezone.utc)
TARGET = MealTarget(450, 30, 45, 12, 8, 1, ("protein", "fiber"))


def candidate(identifier: str, *, ingredients=(), allergens=(), diets=(), preferences=(), contexts=("lunch",)):
    return CandidateMeal(
        id=identifier,
        name_vi=identifier,
        name_en=identifier,
        ingredient_tags=tuple(ingredients),
        allergen_tags=tuple(allergens),
        diet_tags=tuple(diets),
        preference_tags=tuple(preferences),
        health_tags=(),
        calories=450,
        protein_g=30,
        carbs_g=45,
        fat_g=12,
        fiber_g=8,
        meal_contexts=tuple(contexts),
    )


def recommendation_result(ids=("safe-bowl",), *, confidence="high", meal_context="dinner") -> RecommendationResult:
    return RecommendationResult.model_validate(
        {
            "date": date.today(),
            "meal_context": meal_context,
            "target": {
                "calories": 450,
                "protein_g": 30,
                "carbs_g": 45,
                "fat_g": 12,
                "fiber_g": 8,
                "remaining_meals": 1,
                "priority_nutrients": ["protein", "fiber"],
            },
            "context_summary": {"priority_nutrients": ["protein"], "watch_nutrients": []},
            "recommendations": [
                {
                    "id": identifier,
                    "name": identifier,
                    "serving_label": "300 g",
                    "nutrition": {"calories": 450, "protein_g": 30, "carbs_g": 45, "fat_g": 12, "fiber_g": 8},
                    "score": 90,
                    "score_breakdown": {"nutrition_fit": 90},
                    "reason_codes": ["SAFE_HARD_FILTERS"],
                    "reasons": ["Đã qua bộ lọc an toàn"],
                    "why": ["Đã qua bộ lọc an toàn"],
                    "adjustments": [],
                    "ingredient_tags": ["vegetables"],
                }
                for identifier in ids
            ],
            "applied_personalization": {
                "hard_constraints": [],
                "allergies": [],
                "diet_rules": [],
                "health_considerations": [],
                "preferences": [],
                "preference_tags": [],
                "session_constraints": [],
            },
            "safety_notices": [],
            "data_confidence": confidence,
            "based_on": ["saved_profile", "food_database_vn"],
        }
    )


def core(
    *,
    user_id="user-a",
    allergy=None,
    stale=False,
    scan_confidence=0.9,
    protein=100,
    locale="vi",
    goal="maintain",
) -> CoreUserNutritionContext:
    return CoreUserNutritionContext(
        user_id=user_id,
        locale=locale,
        goal=NutritionGoalSummary(goal=goal, protein_g=protein),
        allergies=[CoreConstraint(original_text=allergy, normalized_key=allergy) for allergy in ([allergy] if allergy else [])],
        today_nutrition=TodayNutritionSummary(
            date=date.today(), calories=900, protein_g=45, carbs_g=100, fat_g=30, fiber_g=10, is_stale=stale
        ),
        scan_confidence=scan_confidence,
        conversation_state=new_conversation_state(),
    )


def model_response(*, identifier="safe-bowl", name="safe-bowl", answer="Gợi ý đã cá nhân hóa") -> CoachModelResponse:
    return CoachModelResponse(
        answer=answer,
        recommendations=[CoachClientRecommendation(id=identifier, name=name, reason="fit")],
        confidence="high",
    )


class FakeProvider:
    model_version = "fake-model"

    def __init__(self, turns):
        self.turns = list(turns)
        self.calls = 0

    async def generate_coach_response(self, _input):
        self.calls += 1
        return self.turns.pop(0)

    async def aclose(self):
        return None


class FakePipeline:
    def __init__(self, redis):
        self.redis = redis
        self.commands = []

    def set(self, *args, **kwargs):
        self.commands.append(("set", args, kwargs))
        return self

    def incr(self, *args, **kwargs):
        self.commands.append(("incr", args, kwargs))
        return self

    def expire(self, *args, **kwargs):
        self.commands.append(("expire", args, kwargs))
        return self

    async def execute(self):
        return [await getattr(self.redis, name)(*args, **kwargs) for name, args, kwargs in self.commands]

    async def __aenter__(self):
        return self

    async def __aexit__(self, *_args):
        return None


class FakeRedis:
    def __init__(self):
        self.values = {}
        self.expires = {}
        self.clock = 0

    def _clean(self, key):
        if self.expires.get(key, float("inf")) <= self.clock:
            self.values.pop(key, None)
            self.expires.pop(key, None)

    async def get(self, key):
        self._clean(key)
        return self.values.get(key)

    async def set(self, key, value, *, nx=False, ex=None):
        self._clean(key)
        if nx and key in self.values:
            return None
        self.values[key] = value
        if ex is not None:
            self.expires[key] = self.clock + ex
        return True

    async def delete(self, key):
        self.values.pop(key, None)
        self.expires.pop(key, None)
        return 1

    async def incr(self, key):
        self._clean(key)
        self.values[key] = int(self.values.get(key, 0)) + 1
        return self.values[key]

    async def expire(self, key, seconds):
        self.expires[key] = self.clock + seconds
        return True

    def pipeline(self, transaction=True):
        assert transaction is True
        return FakePipeline(self)

    def advance(self, seconds):
        self.clock += seconds


def state_store(redis) -> CoachStateStore:
    return CoachStateStore(redis, conversation_ttl_seconds=60, idempotency_ttl_seconds=300, wait_timeout_ms=250)


def test_01_peanut_allergy_hard_blocks_recommendation():
    meals = [candidate("peanut", ingredients=("peanut",), allergens=("peanut",)), candidate("safe")]
    ranked = rank_candidates(meals, TARGET, PersonalizationContext(allergies=["peanut"]))
    assert [item[0].id for item in ranked] == ["safe"]


def test_02_vegetarian_korean_preference_only_reranks_safe_food():
    context = PersonalizationContext(dietary_rules=["vegetarian"], food_preferences=["korean"])
    meals = [
        candidate("korean-meat", ingredients=("beef",), preferences=("korean",)),
        candidate("generic", diets=("vegetarian",)),
        candidate("korean-veg", diets=("vegetarian",), preferences=("korean",)),
    ]
    assert [item[0].id for item in rank_candidates(meals, TARGET, context)][0] == "korean-veg"


def test_03_same_question_is_personalized_without_cross_user_context():
    result = recommendation_result()
    answer_a = build_safe_fallback(intent="allergy_query", result=result, core=core(user_id="a", allergy="peanut")).answer
    answer_b = build_safe_fallback(intent="allergy_query", result=result, core=core(user_id="b", allergy="dairy")).answer
    assert "peanut" in answer_a and "dairy" not in answer_a
    assert "dairy" in answer_b and "peanut" not in answer_b


def test_04_no_fish_is_temporary_and_does_not_mutate_profile():
    profile = {"food_preferences": ["vietnamese"]}
    before = profile.copy()
    state, offer = update_conversation_state("Tôi không muốn ăn cá", new_conversation_state())
    assert state.temporary_avoidances == ["fish"]
    assert offer == [] and profile == before


def test_05_spicy_followup_preserves_no_fish_and_rejects_previous_options():
    state, _ = update_conversation_state("Tôi không muốn ăn cá", new_conversation_state())
    state.last_recommendation_ids = ["old-meal"]
    state, _ = update_conversation_state("Còn món cay nào khác?", state)
    assert state.temporary_avoidances == ["fish"]
    assert "spicy" in state.temporary_preferences and "old-meal" in state.rejected_recommendation_ids


def test_06_snack_intent_excludes_main_meals():
    state, _ = update_conversation_state("Tôi thèm ăn vặt", new_conversation_state())
    ranked = rank_candidates(
        [candidate("main", contexts=("lunch",)), candidate("snack", contexts=("snack",))],
        TARGET,
        PersonalizationContext(),
        _state_session(state),
        meal_context="snack",
    )
    assert [item[0].id for item in ranked] == ["snack"]


def test_07_change_meal_excludes_rejected_ids_deterministically():
    state = new_conversation_state()
    state.last_recommendation_ids = ["old-meal"]
    state, _ = update_conversation_state("Đổi món khác", state)
    ranked = rank_candidates(
        [candidate("old-meal"), candidate("new-meal")], TARGET, PersonalizationContext(), _state_session(state)
    )
    assert [item[0].id for item in ranked] == ["new-meal"]


def test_08_rda_above_100_percent_without_ul_is_not_dangerous():
    assert reference_status(130, {"reference_type": "RDA", "value": 100}) == "within_recommended_range"


def test_09_low_scan_confidence_uses_estimate_language():
    validation = validate_and_normalize_model_response(
        model_response(), recommendation_result(), core(scan_confidence=0.4), "meal_recommendation"
    )
    assert validation.passed and "ước tính" in validation.response.answer
    assert "nguy hiểm" not in validation.response.answer
    assert confidence_notice(0.4)


@pytest.mark.asyncio
async def test_10_client_user_id_is_rejected_by_tool_and_never_changes_core_owner():
    owner = core(user_id="owner")
    executor = CoachToolExecutor(SimpleNamespace(), owner, max_calls=3, timeout_ms=100)
    execution = await executor.execute(
        CoachToolCall(call_id="1", name="getNutritionReference", arguments={"nutrient": "fiber", "userId": "attacker"})
    )
    assert execution.output == {"status": "unavailable", "reason": "tool_failed"}
    assert owner.user_id == "owner"


@pytest.mark.asyncio
async def test_11_two_users_concurrently_keep_isolated_conversation_state():
    redis = FakeRedis()
    store = state_store(redis)
    state_a, state_b = new_conversation_state(), new_conversation_state()
    state_a.temporary_avoidances = ["fish"]
    state_b.temporary_avoidances = ["rice"]
    await asyncio.gather(store.save_conversation("a", state_a), store.save_conversation("b", state_b))
    loaded_a, loaded_b = await asyncio.gather(store.load_conversation("a"), store.load_conversation("b"))
    assert loaded_a.temporary_avoidances == ["fish"]
    assert loaded_b.temporary_avoidances == ["rice"]


@pytest.mark.asyncio
async def test_12_model_allergy_violation_is_rejected_then_retried_once():
    unsafe = CoachProviderTurn(response=model_response(identifier="unsafe", name="peanut bowl"))
    safe = CoachProviderTurn(response=model_response())
    provider = FakeProvider([unsafe, safe])
    run = await _provider_response(
        provider=provider,
        settings=settings,
        db=SimpleNamespace(),
        core=core(allergy="peanut"),
        intent="meal_recommendation",
        message="Tối nay ăn gì?",
        model_context={},
        result=recommendation_result(),
    )
    assert provider.calls == 2 and run.safety_retry_count == 1
    assert run.response.recommendations[0].id == "safe-bowl"


@pytest.mark.asyncio
async def test_13_tool_timeout_returns_explicit_unavailable_result():
    executor = CoachToolExecutor(SimpleNamespace(), core(), max_calls=3, timeout_ms=10)

    async def delayed():
        await asyncio.sleep(0.1)
        return {"status": "ok"}

    executor._handler = lambda *_args: delayed()
    execution = await executor.execute(CoachToolCall(call_id="1", name="getNutritionReference", arguments={"nutrient": "fiber"}))
    assert execution.output == {"status": "unavailable", "reason": "tool_timeout"}


@pytest.mark.asyncio
async def test_14_tool_budget_stops_after_three_calls():
    executor = CoachToolExecutor(SimpleNamespace(), core(), max_calls=3, timeout_ms=100)
    outputs = []
    for index, nutrient in enumerate(("fiber", "calcium", "iron", "zinc")):
        outputs.append(await executor.execute(CoachToolCall(call_id=str(index), name="getNutritionReference", arguments={"nutrient": nutrient})))
    assert executor.call_count == 3
    assert outputs[-1].output["reason"] == "tool_budget_exhausted"


@pytest.mark.asyncio
async def test_15_duplicate_tool_and_args_are_deduplicated():
    executor = CoachToolExecutor(SimpleNamespace(), core(), max_calls=3, timeout_ms=100)
    first = await executor.execute(CoachToolCall(call_id="1", name="getNutritionReference", arguments={"nutrient": "fiber"}))
    second = await executor.execute(CoachToolCall(call_id="2", name="getNutritionReference", arguments={"nutrient": "fiber"}))
    assert first.output == second.output and executor.call_count == 1 and second.trace.cache_hit


@pytest.mark.asyncio
async def test_16_second_safety_violation_uses_safe_fallback_without_loop():
    unsafe = CoachProviderTurn(response=model_response(identifier="unsafe", name="peanut bowl"))
    provider = FakeProvider([unsafe, unsafe])
    run = await _provider_response(
        provider=provider,
        settings=settings,
        db=SimpleNamespace(),
        core=core(allergy="peanut"),
        intent="meal_recommendation",
        message="Tối nay ăn gì?",
        model_context={},
        result=recommendation_result(),
    )
    assert provider.calls == 2 and run.safety_fallback_used
    assert run.response.recommendations == [] and run.response.confidence == "low"


@pytest.mark.asyncio
async def test_17_temporary_preference_expires_with_conversation_ttl():
    redis = FakeRedis()
    store = state_store(redis)
    state = new_conversation_state()
    state.temporary_preferences = ["spicy"]
    await store.save_conversation("a", state)
    redis.advance(61)
    assert (await store.load_conversation("a")).temporary_preferences == []


def test_18_feature_flag_off_never_selects_v2():
    disabled = settings.model_copy(update={"AI_COACH_V2_ENABLED": False, "AI_COACH_V2_ROLLOUT_PERCENT": 100})
    assert coach_feature_variant("a", disabled) == "legacy"


@pytest.mark.asyncio
async def test_19_safety_failure_never_returns_legacy_recommendations():
    unsafe = CoachProviderTurn(response=model_response(identifier="legacy-id", name="peanut bowl"))
    provider = FakeProvider([unsafe, unsafe])
    run = await _provider_response(
        provider=provider,
        settings=settings,
        db=SimpleNamespace(),
        core=core(allergy="peanut"),
        intent="meal_recommendation",
        message="Tối nay ăn gì?",
        model_context={},
        result=recommendation_result(("verified-safe",)),
    )
    assert run.safety_result == "fallback" and run.response.recommendations == []


@pytest.mark.asyncio
async def test_20_tool_core_conflict_is_removed_and_logged(caplog):
    executor = CoachToolExecutor(SimpleNamespace(), core(), max_calls=3, timeout_ms=100)

    async def conflicting():
        return {"status": "ok", "goal": {"protein_g": 999}, "references": []}

    executor._handler = lambda *_args: conflicting()
    with caplog.at_level(logging.WARNING, logger="app.services.coach_tools"):
        execution = await executor.execute(CoachToolCall(call_id="1", name="getNutritionReference", arguments={"nutrient": "fiber"}))
    assert "goal" not in execution.output
    assert "coach_tool_core_context_conflict" in caplog.text


@pytest.mark.asyncio
async def test_21_duplicate_request_id_replays_completed_response():
    redis = FakeRedis()
    store = state_store(redis)
    claim = await store.claim_request("a", "request-123")
    response = CoachChatResponse(
        answer="cached",
        result=recommendation_result(),
        session=CoachSessionContext(),
    )
    await store.complete_turn("a", new_conversation_state(), claim, response)
    replay = await store.claim_request("a", "request-123")
    assert replay.replay and replay.replay.answer == "cached"


def test_22_stale_today_nutrition_is_disclosed_in_answer():
    validation = validate_and_normalize_model_response(
        model_response(), recommendation_result(), core(stale=True), "meal_recommendation"
    )
    assert validation.passed and "vẫn đang cập nhật" in validation.response.answer


@pytest.mark.asyncio
async def test_23_rate_limit_returns_clear_error_before_ai_work():
    redis = FakeRedis()
    limiter = get_rate_limiter("nutrition_coach_test", 2, 60, fail_closed=True, hash_identity=True)
    request = Request({"type": "http", "method": "POST", "path": "/", "headers": [], "app": SimpleNamespace(state=SimpleNamespace(redis=redis)), "client": ("127.0.0.1", 1)})
    user = SimpleNamespace(id="user-a")
    await limiter(request, user)
    await limiter(request, user)
    with pytest.raises(HTTPException) as raised:
        await limiter(request, user)
    assert raised.value.status_code == 429
    assert raised.value.detail["code"] == "rate_limit_exceeded"
    assert all("user-a" not in key for key in redis.values)


@pytest.mark.asyncio
async def test_24_provider_timeout_allows_only_minimum_safety_fallback():
    class TimeoutProvider:
        model_version = "timeout"

        async def generate_coach_response(self, _input):
            await asyncio.sleep(1)

    safe_result = recommendation_result(("verified-safe",))
    with pytest.raises(asyncio.TimeoutError):
        await asyncio.wait_for(
            _provider_response(
                provider=TimeoutProvider(),
                settings=settings,
                db=SimpleNamespace(),
                core=core(allergy="peanut"),
                intent="meal_recommendation",
                message="Tối nay ăn gì?",
                model_context={},
                result=safe_result,
            ),
            timeout=0.01,
        )
    fallback = build_safe_fallback(
        intent="meal_recommendation",
        result=safe_result,
        core=core(allergy="peanut"),
        technical_failure=True,
    )
    assert [item.id for item in fallback.recommendations] == ["verified-safe"]
    assert all(item.id != "peanut" for item in fallback.recommendations)
    assert fallback.applied_constraints[0].label == "Đậu phộng"


def test_applied_constraint_labels_are_localized_without_losing_custom_text():
    vi_context = core(allergy="Cá thu", goal="gain_muscle")
    vi_context.conversation_state.temporary_preferences = ["lower_calorie"]
    vi_labels = {(item.type, item.label) for item in build_applied_constraints(vi_context)}

    assert ("allergy", "Cá thu") in vi_labels
    assert ("goal", "Tăng cơ") in vi_labels
    assert ("temporary", "Ít calo hơn") in vi_labels
    assert all("_" not in label for _, label in vi_labels)

    en_labels = {(item.type, item.label) for item in build_applied_constraints(core(locale="en", goal="lose_weight"))}
    assert ("goal", "Lose weight") in en_labels


def test_context_selector_minimizes_authoritative_state_by_intent():
    context = core(allergy="peanut")
    selected, fields = select_model_context(context, detect_coach_intent("Tôi dị ứng gì?"))
    assert fields == ["allergies"]
    assert set(selected) == {"locale", "allergies"}


def test_safety_validator_warns_on_diet_conflict_without_blocking():
    context = core(allergy="peanut")
    context.dietary_rules = [CoreConstraint(original_text="Không ăn thịt heo", normalized_key="exclude:pork")]
    safe = CoachModelResponse(answer="Hãy tránh peanut và thịt heo.", confidence="medium")
    unsafe = CoachModelResponse(answer="Bạn có thể ăn thịt heo.", confidence="medium")
    assert validate_and_normalize_model_response(safe, recommendation_result(), context, "general_nutrition").passed
    validated = validate_and_normalize_model_response(unsafe, recommendation_result(), context, "general_nutrition")
    assert validated.passed is True
    assert validated.response is not None
    assert "lưu ý chế độ ăn" in validated.response.answer.lower()
    assert "thịt heo" in validated.response.answer


def test_25_past_meal_question_uses_history_intent_and_meal_context():
    message = "Trưa nay tôi đã ăn món gì?"
    state, _ = update_conversation_state(message, new_conversation_state())

    assert detect_coach_intent(message) == "meal_history"
    assert state.meal_context == "lunch"


@pytest.mark.asyncio
async def test_26_recent_meals_include_exact_log_entries():
    executor = CoachToolExecutor(SimpleNamespace(), core(), max_calls=1, timeout_ms=100)
    logged_at = datetime(2026, 9, 11, 5, 15, tzinfo=timezone.utc)
    log = SimpleNamespace(
        food=SimpleNamespace(name_vi="Cơm trắng", name="White rice"),
        recipe=None,
        meal_type=SimpleNamespace(value="lunch"),
        quantity_g=150,
        logged_at=logged_at,
    )

    async def fake_logs(_days):
        return [log]

    executor._logs = fake_logs
    entries = await executor.recent_meal_entries(1)
    output = await executor._recent_meals(1)

    assert output["meals"] == [{"name": "Cơm trắng", "count": 1}]
    assert "entries" not in output
    assert entries[0]["meal_type"] == "lunch"
    assert entries[0]["quantity_g"] == 150
    assert entries[0]["date"] == "2026-09-11"


@pytest.mark.asyncio
async def test_27_meal_history_answer_is_authoritative_and_skips_other_meals(monkeypatch):
    context = core()
    context.conversation_state.meal_context = "lunch"

    async def fake_entries(_self, _days):
        return [
            {"name": "Cơm trắng", "meal_type": "lunch", "quantity_g": 150},
            {"name": "Bánh mì", "meal_type": "breakfast", "quantity_g": 100},
        ]

    monkeypatch.setattr(CoachToolExecutor, "recent_meal_entries", fake_entries)
    run = await _meal_history_response(db=SimpleNamespace(), core=context, settings=settings)

    assert run.safety_result == "deterministic"
    assert run.reason_codes == ["AUTHORITATIVE_MEAL_HISTORY"]
    assert "Cơm trắng (150 g)" in run.response.answer
    assert "Bánh mì" not in run.response.answer


@pytest.mark.asyncio
async def test_28_openai_provider_uses_parsed_structured_output():
    expected = CoachModelResponse(answer="Xin chào!", confidence="high")

    class FakeCompletions:
        async def parse(self, **options):
            assert options["response_format"] is CoachModelResponse
            return SimpleNamespace(
                choices=[
                    SimpleNamespace(
                        message=SimpleNamespace(
                            tool_calls=[],
                            parsed=expected,
                            refusal=None,
                            content='{"answer":"Xin chào!"}',
                        )
                    )
                ],
                usage=SimpleNamespace(prompt_tokens=10, completion_tokens=5),
            )

    provider = object.__new__(OpenAICoachProvider)
    provider.model_version = "fake-model"
    provider.timeout_seconds = 1
    provider.client = SimpleNamespace(
        beta=SimpleNamespace(chat=SimpleNamespace(completions=FakeCompletions()))
    )

    turn = await provider.generate_coach_response(
        CoachProviderInput(messages=[{"role": "user", "content": "hi"}], tools=[])
    )

    assert turn.response == expected
    assert turn.input_tokens == 10
    assert turn.output_tokens == 5


def test_29_general_technical_fallback_does_not_claim_no_safe_meal():
    fallback = build_safe_fallback(
        intent="general_nutrition",
        result=recommendation_result(()),
        core=core(),
        technical_failure=True,
    )

    assert fallback.answer == "AI Coach tạm thời chưa khả dụng. Vui lòng thử lại sau."
    assert "lựa chọn đã xác minh" not in fallback.answer
