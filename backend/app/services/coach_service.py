import asyncio
import hashlib
import json
import logging
from dataclasses import dataclass
from datetime import date, datetime, timedelta, timezone
from time import perf_counter
from uuid import uuid4

APP_TIMEZONE = timezone(timedelta(hours=7))

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings
from app.core.locale import get_locale_message, normalize_auth_locale
from app.schemas.coach import CoachIntent, CoachModelResponse, CoachTrace, ConversationState, ToolTrace
from app.services.calorie_calculator import evaluate_calorie_safety
from app.schemas.recommendation import (
    CoachAppliedConstraint,
    CoachChatRequest,
    CoachChatResponse,
    CoachClientRecommendation,
    CoachSessionContext,
)
from app.services.coach_context_service import (
    build_core_user_context,
    detect_coach_intent,
    select_model_context,
    update_conversation_state,
)
from app.services.coach_provider import AIProvider, CoachProviderInput, initial_provider_messages
from app.services.coach_safety_service import (
    _detect_unqualified_allergens,
    build_applied_constraints,
    build_safe_fallback,
    check_specialist_referral,
    validate_and_normalize_model_response,
)
from app.services.coach_state_service import CoachStateStore, IdempotencyClaim
from app.services.coach_tools import TOOL_DEFINITIONS, CoachToolExecutor, tool_result_message
from app.services.recommendation_engine import recommend_next_meal, update_session_from_message


logger = logging.getLogger(__name__)


@dataclass(frozen=True)
class ProviderRun:
    response: CoachModelResponse
    safety_result: str
    reason_codes: list[str]
    safety_retry_count: int
    safety_fallback_used: bool
    tool_traces: list
    input_tokens: int | None
    output_tokens: int | None


def coach_feature_variant(user_id: str, settings: Settings) -> str:
    if not settings.AI_COACH_V2_ENABLED:
        return "legacy"
    if user_id in settings.ai_coach_allowlist:
        selected = True
    else:
        rollout = min(max(settings.AI_COACH_V2_ROLLOUT_PERCENT, 0), 100)
        bucket = int(hashlib.sha256(user_id.encode("utf-8")).hexdigest()[:8], 16) % 100
        selected = bucket < rollout
    if not selected:
        return "legacy"
    return "shadow" if settings.AI_COACH_SHADOW_MODE else "v2"


def _state_session(state: ConversationState) -> CoachSessionContext:
    return CoachSessionContext(
        include_tags=state.temporary_preferences,
        exclude_tags=[*state.temporary_avoidances, *state.rejected_recommendation_ids],
        last_recommendation_ids=state.last_recommendation_ids,
        meal_context=state.meal_context,
    )


def _client_recommendations(result) -> list[CoachClientRecommendation]:
    return [
        CoachClientRecommendation(
            id=item.id,
            name=item.name,
            reason=item.reasons[0] if item.reasons else "Passed server safety filters",
            personalized_because=result.applied_personalization.hard_constraints[:4],
        )
        for item in result.recommendations[:3]
    ]


async def build_legacy_coach_response(
    db: AsyncSession,
    user,
    body: CoachChatRequest,
    locale: str | None = None,
) -> CoachChatResponse:
    eff_locale = locale or normalize_auth_locale(getattr(user, "locale", "en"))
    eff_date = body.date or datetime.now(APP_TIMEZONE).date()
    core = await build_core_user_context(
        db,
        user,
        eff_date,
        ConversationState(updated_at=datetime.now(timezone.utc)),
        locale=eff_locale,
    )
    specialist_msg = check_specialist_referral(body.message, core)
    unspecified_age_msg = get_locale_message("cautious_unspecified_age_warning", core.locale)
    is_only_unspecified_age_notice = (specialist_msg is not None and specialist_msg == unspecified_age_msg)

    calorie_safety_warning: str | None = None
    if core.goal and core.goal.calories and core.tdee:
        calorie_eval = evaluate_calorie_safety(
            daily_calories=int(round(core.goal.calories)),
            tdee=core.tdee,
            gender=core.gender,
            weight_kg=core.current_weight_kg,
            height_cm=getattr(getattr(user, "profile", None), "height_cm", None),
            age=core.age,
            goal=core.goal.goal,
            target_date=core.target_date,
            target_weight_kg=core.target_weight_kg,
            locale=core.locale,
        )
        if not calorie_eval.is_safe and calorie_eval.warnings:
            shown_warnings = getattr(core.conversation_state, "health_warnings_shown", [])
            expired_msg = get_locale_message("target_date_expired_warning", locale=core.locale)
            active_warnings = []
            for w in calorie_eval.warnings:
                if w == expired_msg:
                    if "target_date_expired" not in shown_warnings:
                        active_warnings.append(w)
                        if hasattr(core.conversation_state, "health_warnings_shown"):
                            core.conversation_state.health_warnings_shown.append("target_date_expired")
                else:
                    active_warnings.append(w)
            if active_warnings:
                calorie_safety_warning = " ".join(active_warnings)

    if is_only_unspecified_age_notice:
        if calorie_safety_warning:
            if normalize_text(unspecified_age_msg) not in normalize_text(calorie_safety_warning):
                calorie_safety_warning = unspecified_age_msg + "\n\n" + calorie_safety_warning
        else:
            calorie_safety_warning = unspecified_age_msg

    session, offer_profile_save = update_session_from_message(body.message, body.session)
    result = await recommend_next_meal(
        db,
        user,
        eff_date,
        session,
        meal_context_override=session.meal_context,
    )
    if specialist_msg and not is_only_unspecified_age_notice:
        detected_allergens = _detect_unqualified_allergens(body.message, core)
        if detected_allergens:
            labels = ", ".join(dict.fromkeys(item[1] for item in detected_allergens))
            allergy_notice = get_locale_message("allergy_warning_prefix", core.locale, allergen=labels)
            specialist_msg = allergy_notice + specialist_msg
        return CoachChatResponse(
            answer=specialist_msg,
            result=result,
            session=session,
            offer_profile_save=[],
            recommendations=[],
            applied_constraints=build_applied_constraints(core),
            quick_replies=[],
            confidence="high",
            disclaimer_required=True,
        )

    session.last_recommendation_ids = [item.id for item in result.recommendations]
    recommendations = _client_recommendations(result)
    names = "; ".join(item.name for item in recommendations)
    has_real_goal = (
        core.goal is not None
        and core.goal.calories is not None
        and not getattr(core, "is_provisional", False)
        and not getattr(core.goal, "is_provisional", False)
    )
    if names:
        answer = get_locale_message("suitable_meals_prefix", core.locale, names=names)
    elif result.safety_notices:
        answer = result.safety_notices[0]
    elif has_real_goal:
        daily_cal = core.goal.calories
        rem_cal = core.remaining_calories if core.remaining_calories is not None else daily_cal
        answer = get_locale_message(
            "direct_calorie_answer",
            core.locale,
            daily_calories=daily_cal,
            remaining_calories=rem_cal,
        )
    else:
        answer = get_locale_message("direct_calorie_answer_provisional", core.locale)
    if calorie_safety_warning:
        cal_notice = calorie_safety_warning if calorie_safety_warning.endswith(("\n\n", "\n")) else (calorie_safety_warning + "\n\n")
        if normalize_text(cal_notice) not in normalize_text(answer):
            answer = cal_notice + answer
    constraints = [
        CoachAppliedConstraint(type="allergy", label=value)
        for value in result.applied_personalization.allergies
    ] + [
        CoachAppliedConstraint(type="diet", label=value)
        for value in result.applied_personalization.diet_rules
    ]
    quick_replies = [
        get_locale_message("quick_reply_different", core.locale),
        get_locale_message("quick_reply_lower_cal", core.locale),
        get_locale_message("quick_reply_higher_prot", core.locale),
    ]
    return CoachChatResponse(
        answer=answer,
        result=result,
        session=session,
        offer_profile_save=offer_profile_save,
        recommendations=recommendations,
        applied_constraints=constraints,
        quick_replies=quick_replies,
        confidence=result.data_confidence,
        disclaimer_required=False,
    )


def _tools_for_intent(intent: CoachIntent) -> list[dict]:
    allowed = {
        "meal_history": {"getRecentMealsSummary"},
        "meal_recommendation": {"getRecentMealsSummary"},
        "nutrient_history": {"getNutrientHistory", "getFoodContributors", "getNutritionReference"},
        "recipe_optimization": {"getNutritionReference", "getRecentMealsSummary"},
        "general_nutrition": {"getNutritionReference"},
    }.get(intent, set())
    return [tool for tool in TOOL_DEFINITIONS if tool["function"]["name"] in allowed]


async def _meal_history_response(
    *,
    db: AsyncSession,
    core,
    settings: Settings,
) -> ProviderRun:
    executor = CoachToolExecutor(
        db,
        core,
        max_calls=1,
        timeout_ms=settings.AI_COACH_TOOL_TIMEOUT_MS,
    )
    history_started = perf_counter()
    try:
        entries = await asyncio.wait_for(
            executor.recent_meal_entries(1),
            timeout=max(0.05, settings.AI_COACH_TOOL_TIMEOUT_MS / 1000),
        )
        history_available = True
    except Exception:
        entries = []
        history_available = False
    history_trace = ToolTrace(
        name="getMealHistory",
        latency_ms=round((perf_counter() - history_started) * 1000),
        success=history_available,
    )
    vi = core.locale.startswith("vi")
    if not history_available:
        answer = (
            "Chưa thể đọc nhật ký món ăn lúc này. Vui lòng thử lại sau."
            if vi
            else "I couldn't read your food diary right now. Please try again later."
        )
        return ProviderRun(
            response=CoachModelResponse(answer=answer, confidence="low"),
            safety_result="technical_fallback",
            reason_codes=["MEAL_HISTORY_UNAVAILABLE"],
            safety_retry_count=0,
            safety_fallback_used=False,
            tool_traces=[history_trace],
            input_tokens=None,
            output_tokens=None,
        )

    meal_context = core.conversation_state.meal_context
    if meal_context != "unknown":
        entries = [entry for entry in entries if entry.get("meal_type") == meal_context]
    meal_labels = {
        "breakfast": ("bữa sáng", "breakfast"),
        "lunch": ("bữa trưa", "lunch"),
        "dinner": ("bữa tối", "dinner"),
        "snack": ("bữa phụ", "snacks"),
        "unknown": ("hôm nay", "today"),
    }
    meal_label = meal_labels[meal_context][0 if vi else 1]
    if entries:
        foods = ", ".join(
            f"{entry['name']} ({float(entry['quantity_g']):g} g)"
            for entry in entries
        )
        answer = (
            f"{meal_label.capitalize()} bạn đã ghi: {foods}."
            if vi
            else f"For {meal_label}, you logged: {foods}."
        )
    else:
        answer = (
            f"Bạn chưa ghi món nào cho {meal_label}."
            if vi
            else f"You haven't logged any food for {meal_label}."
        )
    quick_replies = (
        ["Bữa sáng thì sao?", "Bữa trưa thì sao?", "Bữa tối thì sao?"]
        if vi
        else ["What about breakfast?", "What about lunch?", "What about dinner?"]
    )
    return ProviderRun(
        response=CoachModelResponse(
            answer=answer,
            quick_replies=quick_replies,
            confidence="high",
        ),
        safety_result="deterministic",
        reason_codes=["AUTHORITATIVE_MEAL_HISTORY"],
        safety_retry_count=0,
        safety_fallback_used=False,
        tool_traces=[history_trace],
        input_tokens=None,
        output_tokens=None,
    )


async def _provider_response(
    *,
    provider: AIProvider,
    settings: Settings,
    db: AsyncSession,
    core,
    intent: CoachIntent,
    message: str,
    model_context: dict,
    result,
    calorie_safety_warning: str | None = None,
) -> ProviderRun:
    safe_recommendations = [
        {
            "id": item.id,
            "name": item.name,
            "serving_label": item.serving_label,
            "nutrition": item.nutrition.model_dump(mode="json"),
            "reasons": item.reasons,
        }
        for item in result.recommendations
    ]
    messages = initial_provider_messages(
        message=message,
        model_context=model_context,
        safe_recommendations=safe_recommendations,
    )
    tools = _tools_for_intent(intent)
    executor = CoachToolExecutor(
        db,
        core,
        max_calls=settings.AI_COACH_MAX_TOOL_CALLS,
        timeout_ms=settings.AI_COACH_TOOL_TIMEOUT_MS,
    )
    tool_traces = []
    input_tokens = 0
    output_tokens = 0
    model_response = None
    for _ in range(settings.AI_COACH_MAX_TOOL_CALLS + 2):
        turn = await provider.generate_coach_response(CoachProviderInput(messages=messages, tools=tools))
        input_tokens += turn.input_tokens or 0
        output_tokens += turn.output_tokens or 0
        if turn.response is not None:
            model_response = turn.response
            break
        if not turn.tool_calls or turn.assistant_message is None:
            raise ValueError("Coach provider did not return a response or valid tool call")
        messages.append(turn.assistant_message)
        for call in turn.tool_calls:
            execution = await executor.execute(call)
            tool_traces.append(execution.trace)
            messages.append(tool_result_message(execution))
        if executor.call_count >= settings.AI_COACH_MAX_TOOL_CALLS:
            tools = []
    if model_response is None:
        raise ValueError("Coach provider exhausted its tool loop")

    validation = validate_and_normalize_model_response(
        model_response,
        result,
        core,
        intent,
        user_message=message,
        calorie_safety_warning=calorie_safety_warning,
    )
    retries = 0
    while not validation.passed and retries < settings.AI_COACH_MAX_SAFETY_RETRIES:
        retries += 1
        messages.append(
            {
                "role": "system",
                "content": "Safety validation failed. Correct the answer using only safe_recommendations. Violations: "
                + json.dumps(validation.violations),
            }
        )
        turn = await provider.generate_coach_response(CoachProviderInput(messages=messages, tools=[]))
        input_tokens += turn.input_tokens or 0
        output_tokens += turn.output_tokens or 0
        if turn.response is None:
            break
        validation = validate_and_normalize_model_response(
            turn.response,
            result,
            core,
            intent,
            user_message=message,
            calorie_safety_warning=calorie_safety_warning,
        )
    if validation.passed:
        response = validation.response
        reason_codes: list[str] = []
        if any(not trace.success for trace in tool_traces):
            unavailable_notice = get_locale_message("tool_data_unavailable", core.locale)
            normalized_answer = response.answer.casefold()
            if not any(value in normalized_answer for value in ("chưa khả dụng", "chưa lấy được", "unavailable")):
                response = response.model_copy(
                    update={"answer": unavailable_notice + response.answer, "confidence": "low"}
                )
            reason_codes.append("TOOL_DATA_UNAVAILABLE")
        return ProviderRun(
            response=response,
            safety_result="passed",
            reason_codes=reason_codes,
            safety_retry_count=retries,
            safety_fallback_used=False,
            tool_traces=tool_traces,
            input_tokens=input_tokens or None,
            output_tokens=output_tokens or None,
        )
    return ProviderRun(
        response=build_safe_fallback(
            intent=intent,
            result=result,
            core=core,
            safety_failure=True,
            calorie_safety_warning=calorie_safety_warning,
        ),
        safety_result="fallback",
        reason_codes=validation.violations or ["INVALID_PROVIDER_TURN"],
        safety_retry_count=retries,
        safety_fallback_used=True,
        tool_traces=tool_traces,
        input_tokens=input_tokens or None,
        output_tokens=output_tokens or None,
    )


async def run_coach_v2(
    *,
    db: AsyncSession,
    user,
    body: CoachChatRequest,
    state_store: CoachStateStore,
    provider: AIProvider | None,
    settings: Settings,
    variant: str = "v2",
    persist: bool = True,
    locale: str | None = None,
) -> CoachChatResponse:
    started = perf_counter()
    trace_id = str(uuid4())
    eff_locale = locale or normalize_auth_locale(getattr(user, "locale", "en"))
    claim: IdempotencyClaim | None = None
    if persist and body.request_id:
        claim = await state_store.claim_request(str(user.id), body.request_id, locale=eff_locale)
        if claim.replay is not None:
            return claim.replay
    try:
        conversation = await state_store.load_conversation(str(user.id))
        conversation, offer_profile_save = update_conversation_state(body.message, conversation)
        intent = detect_coach_intent(body.message)
        context_started = perf_counter()
        eff_date = body.date or datetime.now(APP_TIMEZONE).date()
        core = await build_core_user_context(db, user, eff_date, conversation, locale=eff_locale)
        model_context, context_used = select_model_context(core, intent)
        context_latency_ms = round((perf_counter() - context_started) * 1000)
        session = _state_session(conversation)
        result = await recommend_next_meal(
            db,
            user,
            eff_date,
            session,
            meal_context_override=conversation.meal_context,
        )

        specialist_msg = check_specialist_referral(body.message, core)
        unspecified_age_msg = get_locale_message("cautious_unspecified_age_warning", core.locale)
        is_only_unspecified_age_notice = (specialist_msg is not None and specialist_msg == unspecified_age_msg)

        calorie_safety_warning: str | None = None
        if core.goal and core.goal.calories and core.tdee:
            calorie_eval = evaluate_calorie_safety(
                daily_calories=int(round(core.goal.calories)),
                tdee=core.tdee,
                gender=core.gender,
                weight_kg=core.current_weight_kg,
                height_cm=getattr(getattr(user, "profile", None), "height_cm", None),
                age=core.age,
                goal=core.goal.goal,
                target_date=core.target_date,
                target_weight_kg=core.target_weight_kg,
                locale=core.locale,
            )
            if not calorie_eval.is_safe and calorie_eval.warnings:
                shown_warnings = getattr(core.conversation_state, "health_warnings_shown", [])
                expired_msg = get_locale_message("target_date_expired_warning", locale=core.locale)
                active_warnings = []
                for w in calorie_eval.warnings:
                    if w == expired_msg:
                        if "target_date_expired" not in shown_warnings:
                            active_warnings.append(w)
                            if hasattr(core.conversation_state, "health_warnings_shown"):
                                core.conversation_state.health_warnings_shown.append("target_date_expired")
                    else:
                        active_warnings.append(w)
                if active_warnings:
                    calorie_safety_warning = " ".join(active_warnings)

        if is_only_unspecified_age_notice:
            if calorie_safety_warning:
                if normalize_text(unspecified_age_msg) not in normalize_text(calorie_safety_warning):
                    calorie_safety_warning = unspecified_age_msg + "\n\n" + calorie_safety_warning
            else:
                calorie_safety_warning = unspecified_age_msg

        if specialist_msg and not is_only_unspecified_age_notice:
            detected_allergens = _detect_unqualified_allergens(body.message, core)
            if detected_allergens:
                labels = ", ".join(dict.fromkeys(item[1] for item in detected_allergens))
                allergy_notice = get_locale_message("allergy_warning_prefix", core.locale, allergen=labels)
                specialist_msg = allergy_notice + specialist_msg
            if calorie_safety_warning:
                cal_notice = calorie_safety_warning if calorie_safety_warning.endswith(("\n\n", "\n")) else (calorie_safety_warning + "\n\n")
                if normalize_text(cal_notice) not in normalize_text(specialist_msg):
                    specialist_msg = cal_notice + specialist_msg
            referral_response = CoachModelResponse(
                answer=specialist_msg,
                recommendations=[],
                applied_constraints=build_applied_constraints(core),
                quick_replies=[],
                confidence="high",
                disclaimer_required=True,
            )
            provider_run = ProviderRun(
                response=referral_response,
                safety_result="specialist_referral",
                reason_codes=["SPECIALIST_REFERRAL_REQUIRED"],
                safety_retry_count=0,
                safety_fallback_used=False,
                tool_traces=[],
                input_tokens=None,
                output_tokens=None,
            )
        elif intent in {"allergy_query", "profile_query"}:
            provider_run = ProviderRun(
                response=build_safe_fallback(
                    intent=intent,
                    result=result,
                    core=core,
                    calorie_safety_warning=calorie_safety_warning,
                ),
                safety_result="deterministic",
                reason_codes=["AUTHORITATIVE_DIRECT_ANSWER"],
                safety_retry_count=0,
                safety_fallback_used=False,
                tool_traces=[],
                input_tokens=None,
                output_tokens=None,
            )
        elif intent == "meal_history":
            provider_run = await _meal_history_response(
                db=db,
                core=core,
                settings=settings,
            )
        elif provider is None:
            provider_run = ProviderRun(
                response=build_safe_fallback(
                    intent=intent,
                    result=result,
                    core=core,
                    technical_failure=True,
                    calorie_safety_warning=calorie_safety_warning,
                ),
                safety_result="technical_fallback",
                reason_codes=["PROVIDER_UNAVAILABLE"],
                safety_retry_count=0,
                safety_fallback_used=False,
                tool_traces=[],
                input_tokens=None,
                output_tokens=None,
            )
        else:
            try:
                provider_run = await asyncio.wait_for(
                    _provider_response(
                        provider=provider,
                        settings=settings,
                        db=db,
                        core=core,
                        intent=intent,
                        message=body.message,
                        model_context=model_context,
                        result=result,
                        calorie_safety_warning=calorie_safety_warning,
                    ),
                    timeout=max(1.0, settings.AI_COACH_TOTAL_TIMEOUT_MS / 1000),
                )
            except Exception as exc:
                logger.warning("coach_provider_failed", extra={"trace_id": trace_id, "error_type": type(exc).__name__})
                provider_run = ProviderRun(
                    response=build_safe_fallback(
                        intent=intent,
                        result=result,
                        core=core,
                        technical_failure=True,
                        calorie_safety_warning=calorie_safety_warning,
                    ),
                    safety_result="technical_fallback",
                    reason_codes=["PROVIDER_TECHNICAL_FAILURE"],
                    safety_retry_count=0,
                    safety_fallback_used=False,
                    tool_traces=[],
                    input_tokens=None,
                    output_tokens=None,
                )

        model = provider_run.response
        conversation.last_recommendation_ids = [
            item.id for item in model.recommendations if item.id
        ]
        conversation.health_warnings_shown = list(dict.fromkeys(core.conversation_state.health_warnings_shown))
        response = CoachChatResponse(
            answer=model.answer,
            result=result,
            session=_state_session(conversation),
            offer_profile_save=offer_profile_save,
            recommendations=model.recommendations,
            applied_constraints=model.applied_constraints,
            quick_replies=model.quick_replies,
            confidence=model.confidence,
            disclaimer_required=model.disclaimer_required,
        )
        if persist:
            await state_store.complete_turn(str(user.id), conversation, claim, response)
        trace = CoachTrace(
            trace_id=trace_id,
            context_used=context_used,
            tool_calls=provider_run.tool_traces,
            safety_result=provider_run.safety_result,
            reason_codes=provider_run.reason_codes,
            applied_constraint_types=list(dict.fromkeys(item.type for item in model.applied_constraints)),
            applied_constraint_count=len(model.applied_constraints),
            prompt_version=settings.AI_COACH_PROMPT_VERSION,
            context_schema_version=settings.AI_COACH_CONTEXT_SCHEMA_VERSION,
            tool_schema_version=settings.AI_COACH_TOOL_SCHEMA_VERSION,
            safety_rule_version=settings.AI_COACH_SAFETY_RULE_VERSION,
            model_version=(
                "deterministic-v1"
                if intent in {"allergy_query", "profile_query", "meal_history"}
                else provider.model_version if provider else "deterministic-v1"
            ),
            feature_flag_variant=variant,
            safety_retry_count=provider_run.safety_retry_count,
            safety_fallback_used=provider_run.safety_fallback_used,
            total_latency_ms=round((perf_counter() - started) * 1000),
            context_latency_ms=context_latency_ms,
            input_tokens=provider_run.input_tokens,
            output_tokens=provider_run.output_tokens,
        )
        logger.info("coach_turn_completed", extra={"coach_trace": trace.model_dump(mode="json")})
        return response
    except Exception:
        await state_store.abandon_request(claim)
        raise
