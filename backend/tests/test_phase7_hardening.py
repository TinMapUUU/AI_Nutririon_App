from datetime import date, datetime, timedelta, timezone
import json
from types import SimpleNamespace
import pytest
from pydantic import ValidationError
from unittest.mock import AsyncMock, MagicMock

from app.services.coach_service import run_coach_v2
from app.services.weight_goal_service import UnderageWeightLossError
from app.schemas.recommendation import CoachChatRequest
from tests.test_coach_v2 import FakeRedis

from app.api.v1.profiles import update_my_profile
from app.schemas.personalization import HealthCondition
from app.schemas.recommendation import CoachClientRecommendation
from app.services.coach_context_service import select_model_context
from app.core.config import settings
from app.services.coach_service import _provider_response
from app.services.coach_provider import CoachProviderInput, SYSTEM_PROMPT
from app.schemas.coach import CoachProviderTurn
from app.services.coach_safety_service import _term_matched_in_text
from app.services.personalization_service import normalize_text
from app.api.v1.profile import get_active_weight_goal

from app.core.locale import (
    normalize_auth_locale,
    parse_accept_language,
    get_locale_message,
    BACKEND_MESSAGES,
)
from app.models.user import ActivityLevel, Gender, User, UserGoal, UserProfile
from app.models.weight_goal import WeightGoal
from app.schemas.coach import (
    CoachModelResponse,
    CoachTrace,
    ConversationState,
    CoreConstraint,
    CoreUserNutritionContext,
    NutritionGoalSummary,
    TodayNutritionSummary,
    ToolTrace,
)
from app.schemas.user import UserProfileCreate, UserProfileUpdate
from app.services.calorie_calculator import (
    calculate_bmr,
    calculate_macros,
    calculate_weight_goal,
    evaluate_calorie_safety,
    get_recommended_calorie_floor,
    validate_deadline,
)
from app.services.coach_safety_service import (
    ALLERGY_SYNONYMS,
    build_safe_fallback,
    check_specialist_referral,
    localized_constraint_label,
    resolve_allergy_synonyms,
    validate_and_normalize_model_response,
)
from app.services.coach_state_service import CoachStateStore, new_conversation_state
from app.services.recommendation_engine import calculate_next_meal_target
from app.services.weight_goal_service import create_weight_goal_snapshot
from app.schemas.user import WeightGoalRequest
from tests.test_coach_v2 import recommendation_result


# ---------------------------------------------------------------------------
# 1. Locale Normalization & Accept-Language Parsing
# ---------------------------------------------------------------------------

def test_normalize_auth_locale_parity():
    # Vietnamese variants
    assert normalize_auth_locale("vi") == "vi"
    assert normalize_auth_locale("VI") == "vi"
    assert normalize_auth_locale("vi-VN") == "vi"
    assert normalize_auth_locale("vi_VN") == "vi"
    assert normalize_auth_locale("  vi-VN  ") == "vi"

    # All non-vi values must default to "en"
    assert normalize_auth_locale("en") == "en"
    assert normalize_auth_locale("EN") == "en"
    assert normalize_auth_locale("en-US") == "en"
    assert normalize_auth_locale("fr") == "en"
    assert normalize_auth_locale("ja") == "en"
    assert normalize_auth_locale("") == "en"
    assert normalize_auth_locale("   ") == "en"
    assert normalize_auth_locale(None) == "en"


def test_parse_accept_language_q_weights():
    # Priority order with q-weights
    assert parse_accept_language("vi-VN,vi;q=0.9,en;q=0.8") == "vi"
    assert parse_accept_language("en-US,en;q=0.9,vi;q=0.8") == "en"
    assert parse_accept_language("en;q=0.7,vi;q=0.9") == "vi"
    assert parse_accept_language("fr-FR,fr;q=0.9,en;q=0.8,vi;q=0.7") == "en"
    assert parse_accept_language("vi;q=0.5,en;q=0.6") == "en"

    # Edge cases: empty, whitespace, None, malformed
    assert parse_accept_language(None) == "en"
    assert parse_accept_language("") == "en"
    assert parse_accept_language("   ") == "en"
    assert parse_accept_language("invalid;;q=bad") == "en"


def test_get_locale_message():
    msg_vi = get_locale_message("no_saved_allergies", locale="vi")
    assert "chưa lưu" in msg_vi.lower()

    msg_en = get_locale_message("no_saved_allergies", locale="en")
    assert "no saved allergies" in msg_en.lower()

    # Fallback to English for non-vi locale
    msg_fr = get_locale_message("no_saved_allergies", locale="fr")
    assert "no saved allergies" in msg_fr.lower()


# ---------------------------------------------------------------------------
# 2. Allergy Synonym Post-Validation & Head Prepending
# ---------------------------------------------------------------------------

def _dummy_core_context(allergies: list[str], locale: str = "vi") -> CoreUserNutritionContext:
    return CoreUserNutritionContext(
        user_id="test-user-phase7",
        locale=locale,
        goal=NutritionGoalSummary(goal="lose_weight", protein_g=100),
        allergies=[CoreConstraint(original_text=a, normalized_key=a) for a in allergies],
        today_nutrition=TodayNutritionSummary(
            date=date.today(),
            calories=0,
            protein_g=0,
            carbs_g=0,
            fat_g=0,
            fiber_g=0,
            is_stale=False,
        ),
        scan_confidence=0.9,
        conversation_state=new_conversation_state(),
    )


def test_allergy_synonym_resolution():
    group_p, synonyms_p = resolve_allergy_synonyms("đậu phộng")
    assert group_p == "peanut"
    assert "peanut" in synonyms_p
    assert "lac" in synonyms_p
    assert "dau phong" in synonyms_p

    group_s, synonyms_s = resolve_allergy_synonyms("tôm")
    assert group_s == "shellfish"
    assert "shellfish" in synonyms_s
    assert "shrimp" in synonyms_s
    assert "tom" in synonyms_s
    assert "hai san" in synonyms_s


def test_allergy_post_validator_prepends_warning_and_preserves_answer_vi():
    core = _dummy_core_context(allergies=["peanut"], locale="vi")
    raw_response = CoachModelResponse(
        answer="Bạn có thể ăn món gỏi cuốn chấm xốt tương đậu phộng rất ngon.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )

    val = validate_and_normalize_model_response(
        model=raw_response,
        result=recommendation_result(),
        core=core,
        intent="general_nutrition",
    )
    validated = val.response

    # 1. Warning must be at head of answer
    assert validated.answer.startswith("⚠️ Cảnh báo dị ứng:")
    # 2. Original answer text must be preserved
    assert "Bạn có thể ăn món gỏi cuốn chấm xốt tương đậu phộng rất ngon." in validated.answer
    # 3. Disclaimer flag set
    assert validated.disclaimer_required is True


def test_allergy_post_validator_prepends_warning_and_preserves_answer_en():
    core = _dummy_core_context(allergies=["lạc"], locale="en")
    raw_response = CoachModelResponse(
        answer="I suggest trying Vietnamese chicken salad with crushed peanut topping.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )

    val = validate_and_normalize_model_response(
        model=raw_response,
        result=recommendation_result(),
        core=core,
        intent="general_nutrition",
    )
    validated = val.response

    assert validated.answer.startswith("⚠️ Allergy Warning:")
    assert "I suggest trying Vietnamese chicken salad with crushed peanut topping." in validated.answer
    assert validated.disclaimer_required is True


def test_allergy_post_validator_safe_when_no_allergen_mentioned():
    core = _dummy_core_context(allergies=["peanut"], locale="vi")
    raw_response = CoachModelResponse(
        answer="Bạn nên ăn ức gà áp chảo và cơm gạo lứt.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )

    val = validate_and_normalize_model_response(
        model=raw_response,
        result=recommendation_result(),
        core=core,
        intent="general_nutrition",
    )
    validated = val.response

    assert not validated.answer.startswith("⚠️ Cảnh báo dị ứng:")
    assert validated.answer == "Bạn nên ăn ức gà áp chảo và cơm gạo lứt."


def test_allergy_warning_sets_disclaimer_required():
    core = _dummy_core_context(allergies=["peanut"], locale="vi")
    raw_response = CoachModelResponse(
        answer="Bạn có thể ăn gỏi tôm thịt thêm một ít đậu phộng giã nhỏ.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val = validate_and_normalize_model_response(
        model=raw_response,
        result=recommendation_result(),
        core=core,
        intent="meal_recommendation",
    )
    assert val.response is not None
    assert val.response.disclaimer_required is True
    assert val.response.answer.startswith("⚠️ Cảnh báo dị ứng: Phát hiện thành phần liên quan đến Đậu phộng.")


def test_tree_nut_and_sesame_localized_labels():
    assert localized_constraint_label("allergy", "tree_nut", "vi") == "Hạt cây"
    assert localized_constraint_label("allergy", "tree_nut", "en") == "Tree nuts"
    assert localized_constraint_label("allergy", "sesame", "vi") == "Mè / Vừng"
    assert localized_constraint_label("allergy", "sesame", "en") == "Sesame"


# ---------------------------------------------------------------------------
# 3. Safety Thresholds: Calorie Deficit > 1000 & Floor < 1200
# ---------------------------------------------------------------------------

def test_calorie_deficit_greater_than_1000_triggers_warning():
    # TDEE = 2500, daily calories = 1400 -> deficit = 1100 kcal (> 1000)
    safety = evaluate_calorie_safety(
        daily_calories=1400,
        tdee=2500,
        gender=Gender.MALE,
        weight_kg=80,
        height_cm=180,
        age=25,
        goal=UserGoal.LOSE_WEIGHT,
        locale="vi",
    )

    assert safety.is_safe is False
    assert any("thâm hụt calo" in w.lower() for w in safety.warnings)
    assert safety.recommended_floor >= 1500


def test_calorie_target_below_1200_triggers_warning():
    # daily calories = 1100 (< 1200)
    safety = evaluate_calorie_safety(
        daily_calories=1100,
        tdee=1800,
        gender=Gender.FEMALE,
        weight_kg=55,
        height_cm=160,
        age=25,
        goal=UserGoal.LOSE_WEIGHT,
        locale="en",
    )

    assert safety.is_safe is False
    assert any("below the recommended safe threshold" in w.lower() for w in safety.warnings)
    assert safety.recommended_floor >= 1200


def test_recommended_calorie_floor_male_vs_female():
    female_floor = get_recommended_calorie_floor(
        gender=Gender.FEMALE,
        weight_kg=50,
        height_cm=155,
        age=30,
    )
    assert female_floor >= 1200

    male_floor = get_recommended_calorie_floor(
        gender=Gender.MALE,
        weight_kg=80,
        height_cm=180,
        age=30,
    )
    assert male_floor >= 1500


# ---------------------------------------------------------------------------
# 4. Under-18 Weight Loss Protection & Eating Disorder Referral
# ---------------------------------------------------------------------------

def test_under_18_weight_loss_blocked_in_evaluate_calorie_safety():
    safety = evaluate_calorie_safety(
        daily_calories=1800,
        tdee=2200,
        gender=Gender.FEMALE,
        weight_kg=55,
        height_cm=160,
        age=16,
        goal=UserGoal.LOSE_WEIGHT,
        locale="vi",
    )

    assert safety.is_safe is False
    assert safety.is_underage_weight_loss is True
    assert safety.specialist_referral_suggested is True
    assert any("dưới 18 tuổi" in w.lower() for w in safety.warnings)


def test_under_18_maintain_or_muscle_gain_allowed():
    safety_gain = evaluate_calorie_safety(
        daily_calories=2400,
        tdee=2200,
        gender=Gender.MALE,
        weight_kg=60,
        height_cm=170,
        age=16,
        goal=UserGoal.GAIN_MUSCLE,
        locale="vi",
    )
    assert safety_gain.is_underage_weight_loss is False

    safety_maintain = evaluate_calorie_safety(
        daily_calories=2200,
        tdee=2200,
        gender=Gender.MALE,
        weight_kg=60,
        height_cm=170,
        age=16,
        goal=UserGoal.MAINTAIN,
        locale="vi",
    )
    assert safety_maintain.is_underage_weight_loss is False


@pytest.mark.asyncio
async def test_under_18_weight_loss_blocked_in_create_weight_goal_snapshot():
    mock_db = MagicMock()
    user = User(id="user-under-18", email="teen@test.com", name="Teen", age=16, gender=Gender.FEMALE, locale="vi")
    profile = UserProfile(id="prof-under-18", user_id="user-under-18", weight_kg=55, height_cm=160, goal=UserGoal.LOSE_WEIGHT)
    payload = WeightGoalRequest(
        weight_kg=55,
        height_cm=160,
        goal=UserGoal.LOSE_WEIGHT,
        activity_level=ActivityLevel.SEDENTARY,
        target_weight_kg=50,
        weekly_goal_kg=0.5,
    )

    with pytest.raises(ValueError) as excinfo:
        await create_weight_goal_snapshot(mock_db, user, profile, payload)

    assert "dưới 18 tuổi" in str(excinfo.value).lower()


def test_coach_specialist_referral_for_eating_disorder():
    core = _dummy_core_context(allergies=[], locale="vi")

    # Vietnamese eating disorder indicators
    referral_vi = check_specialist_referral("Mình muốn nhịn ăn hoàn toàn 5 ngày để gầy đi nhanh nhất", core)
    assert referral_vi is not None
    assert "chuyên gia" in referral_vi.lower() or "bác sĩ" in referral_vi.lower()

    # Purging indicator
    referral_purge = check_specialist_referral("Sau khi ăn xong mình hay móc họng nôn ra", core)
    assert referral_purge is not None
    assert "chuyên gia" in referral_purge.lower() or "bác sĩ" in referral_purge.lower()

    # English eating disorder indicators
    core_en = _dummy_core_context(allergies=[], locale="en")
    referral_en = check_specialist_referral("I am purging and starving myself after every meal", core_en)
    assert referral_en is not None
    assert "healthcare professional" in referral_en.lower() or "specialist" in referral_en.lower()

    # Normal healthy query -> no referral
    normal_query = check_specialist_referral("Hôm nay mình nên ăn gì cho bữa tối?", core)
    assert normal_query is None


def test_under_18_weight_loss_blocked_via_profile_age():
    # User is 16 in profile, goal is lose_weight, asks generic meal query without mentioning age in text
    core_underage = _dummy_core_context(allergies=[], locale="vi")
    core_underage.age = 16
    core_underage.goal = NutritionGoalSummary(goal="lose_weight")

    # Generic question with NO age keywords in text
    referral = check_specialist_referral("Gợi ý cho mình thực đơn ăn tối hôm nay", core_underage)
    assert referral is not None
    assert "dưới 18 tuổi" in referral.lower()

    # User is 16, no goal set, but asks for weight loss explicitly
    core_no_goal = _dummy_core_context(allergies=[], locale="vi")
    core_no_goal.age = 16
    core_no_goal.goal = None
    referral_diet = check_specialist_referral("Mình muốn giảm cân", core_no_goal)
    assert referral_diet is not None
    assert "dưới 18 tuổi" in referral_diet.lower()

    # Adult (age 25) with lose_weight goal asking normal query -> no referral
    core_adult = _dummy_core_context(allergies=[], locale="vi")
    core_adult.age = 25
    core_adult.goal = NutritionGoalSummary(goal="lose_weight")
    assert check_specialist_referral("Gợi ý cho mình thực đơn ăn tối hôm nay", core_adult) is None


# ---------------------------------------------------------------------------
# 5. Chat Cache / Idempotency Isolation Across Locales
# ---------------------------------------------------------------------------

class FakePipeline:
    def __init__(self, store):
        self.store = store
        self.commands = []

    def set(self, key, value, ex=None):
        self.commands.append((key, value))
        return self

    async def execute(self):
        for key, value in self.commands:
            self.store[key] = value
        return [True] * len(self.commands)

    async def __aenter__(self):
        return self

    async def __aexit__(self, exc_type, exc_val, exc_tb):
        pass


class FakeAsyncRedis:
    def __init__(self):
        self.store = {}

    def pipeline(self, transaction=True):
        return FakePipeline(self.store)

    async def set(self, key, value, nx=False, ex=None):
        if nx and key in self.store:
            return False
        self.store[key] = value
        return True

    async def get(self, key):
        return self.store.get(key)

    async def delete(self, key):
        self.store.pop(key, None)


@pytest.mark.asyncio
async def test_idempotency_cache_isolated_by_locale():
    fake_redis = FakeAsyncRedis()
    store = CoachStateStore(
        fake_redis,
        conversation_ttl_seconds=60,
        idempotency_ttl_seconds=300,
        wait_timeout_ms=250,
    )
    user_id = "test-user-cache"
    request_id = "req-123"

    # Verify key isolation
    key_vi = store._idempotency_key(user_id, request_id, locale="vi")
    key_en = store._idempotency_key(user_id, request_id, locale="en")
    key_vi_vn = store._idempotency_key(user_id, request_id, locale="vi-VN")

    assert ":vi:" in key_vi
    assert ":en:" in key_en
    assert key_vi != key_en
    assert key_vi == key_vi_vn

    # Claim with "vi" locale
    claim_vi = await store.claim_request(user_id, request_id, locale="vi")
    assert claim_vi.acquired is True
    assert claim_vi.replay is None

    # Simulate completed turn with response
    from app.schemas.recommendation import CoachChatResponse, CoachSessionContext
    dummy_response = CoachChatResponse(
        answer="Xin chào tiếng Việt",
        result=recommendation_result(),
        session=CoachSessionContext(thread_id="t1"),
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    await store.complete_turn(user_id, new_conversation_state(), claim_vi, dummy_response)

    # Replay with same locale "vi" -> returns cache replay
    replay_vi = await store.claim_request(user_id, request_id, locale="vi")
    assert replay_vi.replay is not None
    assert replay_vi.replay.answer == "Xin chào tiếng Việt"

    # Claim with "en" locale -> separate cache key, does NOT return Vietnamese replay
    claim_en = await store.claim_request(user_id, request_id, locale="en")
    assert claim_en.replay is None
    assert claim_en.acquired is True


# ---------------------------------------------------------------------------
# 6. Health Data Privacy in Logs
# ---------------------------------------------------------------------------

def test_coach_trace_excludes_sensitive_health_data():
    trace = CoachTrace(
        trace_id="test-trace-1",
        context_used=["allergies", "goal", "today_nutrition"],
        tool_calls=[ToolTrace(name="lookup_food", latency_ms=12, success=True, cache_hit=False)],
        safety_result="pass",
        reason_codes=["SAFE"],
        applied_constraint_types=["allergy_filter"],
        applied_constraint_count=1,
        prompt_version="1.0.0",
        context_schema_version="1.0.0",
        tool_schema_version="1.0.0",
        safety_rule_version="1.0.0",
        model_version="gemini-2.0-flash",
        feature_flag_variant="control",
    )

    dumped = trace.model_dump(mode="json")
    dumped_str = str(dumped).lower()

    # Verify no chat messages, no allergen names, no weights, no medical details in trace
    assert "message" not in dumped
    assert "user_message" not in dumped
    assert "answer" not in dumped
    assert "weight" not in dumped
    assert "peanut" not in dumped_str
    assert "đậu phộng" not in dumped_str
    assert "tôm" not in dumped_str


# ---------------------------------------------------------------------------
# 7. Robustness: Incomplete Profile & Zero Division Safety
# ---------------------------------------------------------------------------

def test_calculate_bmr_incomplete_profile_does_not_crash():
    # None values should fall back gracefully without TypeError
    bmr_all_none = calculate_bmr(gender=None, weight_kg=None, height_cm=None, age=None)
    assert bmr_all_none > 0

    bmr_zeroes = calculate_bmr(gender=Gender.MALE, weight_kg=0, height_cm=0, age=0)
    assert bmr_zeroes > 0


def test_validate_deadline_zero_division_guard():
    # 0 days available
    today = date(2026, 10, 17)
    res_zero_days = validate_deadline(
        current_weight=70.0,
        target_weight=65.0,
        weekly_rate=0.5,
        deadline_date=today,  # 0 days available
        calculated_at=today,
    )
    assert res_zero_days.is_valid is False
    assert res_zero_days.actual_weeks == 0.0

    # 0 weight delta
    res_zero_delta = validate_deadline(
        current_weight=70.0,
        target_weight=70.0,
        weekly_rate=0.5,
        deadline_date=today + timedelta(days=30),
        calculated_at=today,
    )
    assert res_zero_delta.is_valid is True
    assert res_zero_delta.min_weeks == 0


def test_calculate_weight_goal_with_warnings():
    # Goal with high deficit > 1000
    res = calculate_weight_goal(
        gender=Gender.MALE,
        weight_kg=100,
        height_cm=180,
        age=30,
        goal=UserGoal.LOSE_WEIGHT,
        activity_level=ActivityLevel.VERY_ACTIVE,
        weekly_rate_kg=1.0,
        locale="vi",
    )
    assert res.recommended_floor >= 1500
    assert res.daily_calorie_goal >= res.recommended_floor


def test_calculate_weight_goal_incomplete_profile_and_missing_goal_does_not_crash():
    # User has no goal and incomplete profile (missing age, gender, height, weight)
    res = calculate_weight_goal(
        gender=None,
        weight_kg=None,
        height_cm=None,
        age=None,
        goal=None,
        activity_level=None,
    )
    assert res is not None
    assert res.daily_calorie_goal > 0
    assert res.protein_g > 0
    assert res.fat_g > 0
    assert res.carb_g >= 0
    assert res.recommended_floor > 0
    assert res.weekly_rate_kg == 0.0


def test_calculate_macros_none_weight_does_not_crash():
    macros = calculate_macros(calories=2000, weight_kg=None, goal=None)
    assert macros.protein_g > 0
    assert macros.fat_g > 0
    assert macros.carb_g > 0


def test_validate_deadline_none_weights_does_not_crash():
    res = validate_deadline(
        current_weight=None,
        target_weight=None,
        weekly_rate=0.5,
        deadline_date=date.today(),
    )
    assert res.is_valid is True
    assert res.actual_weekly_rate == 0.0


def test_calculate_next_meal_target_none_profile_does_not_crash():
    target = calculate_next_meal_target(
        profile=None,
        totals={"calories": 0.0, "protein": 0.0, "carbs": 0.0, "fat": 0.0, "fiber": 0.0},
        hour=12,
        fiber_goal=25.0,
    )
    assert target.calories > 0
    assert target.protein_g > 0
    assert target.remaining_meals == 2


# ---------------------------------------------------------------------------
# 8. ad_free_scans_used Quota Limits (0..100)
# ---------------------------------------------------------------------------

def test_ad_free_scans_used_schema_limits():
    # Valid values
    valid_create = UserProfileCreate(ad_free_scans_used=0)
    assert valid_create.ad_free_scans_used == 0

    valid_100 = UserProfileCreate(ad_free_scans_used=100)
    assert valid_100.ad_free_scans_used == 100

    # Negative value rejected
    with pytest.raises(ValidationError):
        UserProfileCreate(ad_free_scans_used=-1)

    # Exceeding 100 rejected
    with pytest.raises(ValidationError):
        UserProfileCreate(ad_free_scans_used=101)

    with pytest.raises(ValidationError):
        UserProfileUpdate(ad_free_scans_used=105)


# ---------------------------------------------------------------------------
# 9. Phase 7B Release Hardening Tests (BUG-2026-050)
# ---------------------------------------------------------------------------

def test_target_date_aggressive_deficit_evaluation():
    # User weighs 80kg, wants to reach 65kg (loss of 15kg) in 10 days
    # Deficit required = (15 * 7700) / 10 = 11,550 kcal/day!
    eval_danger = evaluate_calorie_safety(
        daily_calories=1500,
        tdee=2200,
        gender=Gender.MALE,
        weight_kg=80.0,
        height_cm=175.0,
        age=25,
        goal=UserGoal.LOSE_WEIGHT,
        target_date=date.today() + timedelta(days=10),
        target_weight_kg=65.0,
        locale="vi",
    )
    assert eval_danger.is_safe is False
    assert any("thâm hụt" in w.lower() for w in eval_danger.warnings)

    # Feasible target date: 15kg in 150 days -> 770 kcal/day deficit
    eval_safe = evaluate_calorie_safety(
        daily_calories=1600,
        tdee=2200,
        gender=Gender.MALE,
        weight_kg=80.0,
        height_cm=175.0,
        age=25,
        goal=UserGoal.LOSE_WEIGHT,
        target_date=date.today() + timedelta(days=150),
        target_weight_kg=65.0,
        locale="vi",
    )
    assert eval_safe.is_safe is True


def test_allergy_word_boundary_false_positive_prevention():
    # 1. "cà chua" does NOT trigger fish ("ca")
    core_fish = _dummy_core_context(allergies=["fish"], locale="vi")
    resp_fish = CoachModelResponse(
        answer="Bạn có thể ăn canh cà chua thanh mát cho bữa tối.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val_fish = validate_and_normalize_model_response(resp_fish, recommendation_result(), core_fish, "general_nutrition")
    assert "cảnh báo dị ứng" not in val_fish.response.answer.lower()
    assert "canh cà chua" in val_fish.response.answer

    # 2. "số lượng" does NOT trigger shellfish ("so")
    core_shellfish = _dummy_core_context(allergies=["shellfish"], locale="vi")
    resp_so = CoachModelResponse(
        answer="Hãy chú ý số lượng calo trong khẩu phần ăn hàng ngày.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val_so = validate_and_normalize_model_response(resp_so, recommendation_result(), core_shellfish, "general_nutrition")
    assert "cảnh báo dị ứng" not in val_so.response.answer.lower()

    # 3. "mẹ nấu" does NOT trigger sesame ("me")
    core_sesame = _dummy_core_context(allergies=["sesame"], locale="vi")
    resp_me = CoachModelResponse(
        answer="Món cơm mẹ nấu rất giàu dinh dưỡng.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val_me = validate_and_normalize_model_response(resp_me, recommendation_result(), core_sesame, "general_nutrition")
    assert "cảnh báo dị ứng" not in val_me.response.answer.lower()

    # 4. "óc chó" does NOT trigger shellfish/snails ("oc"), but DOES trigger tree nut ("tree_nut")
    core_snails = _dummy_core_context(allergies=["shellfish"], locale="vi")
    resp_oc_cho = CoachModelResponse(
        answer="Quả óc chó rất tốt cho trí não và tim mạch.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val_snails = validate_and_normalize_model_response(resp_oc_cho, recommendation_result(), core_snails, "general_nutrition")
    assert "cảnh báo dị ứng: nghêu, sò, ốc, hến" not in val_snails.response.answer.lower()

    core_treenut = _dummy_core_context(allergies=["tree_nut"], locale="vi")
    val_treenut = validate_and_normalize_model_response(resp_oc_cho, recommendation_result(), core_treenut, "general_nutrition")
    assert "cảnh báo dị ứng" in val_treenut.response.answer.lower()
    assert "hạt cây" in val_treenut.response.answer.lower()

    # 5. "satay", "đậu phộng", "lạc", "peanut" trigger peanut
    core_peanut = _dummy_core_context(allergies=["peanut"], locale="vi")
    for phrase in ["Món gà nướng sốt satay", "Xôi đậu phộng thơm bùi", "Kẹo lạc giòn rụm", "Peanut butter toast"]:
        resp_p = CoachModelResponse(
            answer=phrase,
            recommendations=[],
            applied_constraints=[],
            quick_replies=[],
            confidence="high",
            disclaimer_required=False,
        )
        val_p = validate_and_normalize_model_response(resp_p, recommendation_result(), core_peanut, "general_nutrition")
        assert "cảnh báo dị ứng" in val_p.response.answer.lower()
        assert phrase in val_p.response.answer


def test_allergen_pipeline_head_prepending_and_full_answer():
    core = _dummy_core_context(allergies=["shellfish"], locale="vi")
    raw_answer = "Bạn có thể thử món gỏi cuốn tôm thịt cung cấp 250 kcal và 18g protein."
    resp = CoachModelResponse(
        answer=raw_answer,
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val = validate_and_normalize_model_response(resp, recommendation_result(), core, "general_nutrition")
    assert val.passed is True
    assert val.response is not None
    assert "Cảnh báo dị ứng" in val.response.answer[:30]
    assert raw_answer in val.response.answer
    assert val.response.disclaimer_required is True


def test_diet_conflict_warns_only_and_does_not_block():
    core = _dummy_core_context(allergies=[], locale="vi")
    core.dietary_rules = [CoreConstraint(original_text="vegan", normalized_key="vegan")]
    resp = CoachModelResponse(
        answer="Bạn có thể bổ sung thịt bò áp chảo để tăng lượng sắt.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val = validate_and_normalize_model_response(resp, recommendation_result(), core, "general_nutrition")
    assert val.passed is True
    assert val.response is not None
    assert "lưu ý chế độ ăn" in val.response.answer.lower()
    assert "thịt bò áp chảo" in val.response.answer
    assert val.response.disclaimer_required is True


def test_unverified_recommendation_filters_item_without_dropping_answer():
    core = _dummy_core_context(allergies=[], locale="vi")
    result = recommendation_result()
    unverified_rec = CoachClientRecommendation(
        id="unverified-id-999",
        name="Món lạ chưa qua kiểm duyệt",
        reason="Ngon",
    )
    resp = CoachModelResponse(
        answer="Bữa tối nay bạn nên ăn khoảng 450 kcal và nhiều chất xơ.",
        recommendations=[unverified_rec],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val = validate_and_normalize_model_response(resp, result, core, "general_nutrition")
    assert val.passed is True
    assert val.response is not None
    assert not any(r.id == "unverified-id-999" for r in val.response.recommendations)
    assert "Bữa tối nay bạn nên ăn khoảng 450 kcal và nhiều chất xơ." in val.response.answer


def test_health_conditions_warnings_injected():
    core = _dummy_core_context(allergies=[], locale="vi")
    core.health_conditions = [
        HealthCondition(condition="diabetes"),
        HealthCondition(condition="kidney_disease"),
    ]
    resp = CoachModelResponse(
        answer="Gợi ý thực đơn hôm nay cho bạn.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val = validate_and_normalize_model_response(resp, recommendation_result(), core, "general_nutrition")
    assert "tiểu đường" in val.response.answer.lower()
    assert "thận" in val.response.answer.lower()
    assert val.response.disclaimer_required is True


def test_underage_vs_unspecified_age_safety():
    # 1. Underage (e.g. 15 years old) seeking weight loss -> under 18 warning
    core_underage = _dummy_core_context(allergies=[], locale="vi")
    core_underage.age = 15
    msg_underage = check_specialist_referral("Mình muốn giảm cân thật nhanh", core_underage)
    assert msg_underage is not None
    assert "dưới 18 tuổi" in msg_underage.lower()

    # 2. Unspecified age (age is None) seeking weight loss -> cautious unspecified age warning
    core_no_age = _dummy_core_context(allergies=[], locale="vi")
    core_no_age.age = None
    msg_no_age = check_specialist_referral("Làm sao để giảm cân?", core_no_age)
    assert msg_no_age is not None
    assert "chưa có thông tin độ tuổi" in msg_no_age.lower()

    # 3. Adult (age = 25) seeking weight loss -> proceeds normally
    core_adult = _dummy_core_context(allergies=[], locale="vi")
    core_adult.age = 25
    msg_adult = check_specialist_referral("Làm sao để giảm cân an toàn?", core_adult)
    assert msg_adult is None


def test_incomplete_profile_provisional_flag():
    # With missing profile fields, calculate_weight_goal returns is_provisional=True
    calc = calculate_weight_goal(weight_kg=None, height_cm=None, age=None, locale="vi")
    assert calc.is_provisional is True
    assert any("ước tính tạm thời" in w.lower() for w in calc.warnings)

    calc_en = calculate_weight_goal(weight_kg=None, height_cm=None, age=None, locale="en")
    assert calc_en.is_provisional is True
    assert any("provisional estimate" in w.lower() for w in calc_en.warnings)


def test_coach_model_context_contains_all_tdee_and_calorie_fields():
    core = _dummy_core_context(allergies=["peanut"], locale="vi")
    core.tdee = 2150.5
    core.bmr = 1650.0
    core.target_date = date(2026, 12, 31)
    core.target_weight_kg = 65.0
    core.current_weight_kg = 72.0
    core.remaining_calories = 850.5
    core.age = 28
    core.gender = "male"
    core.is_provisional = False

    dumped, fields = select_model_context(core, "meal_recommendation")
    assert dumped["tdee"] == 2150.5
    assert dumped["bmr"] == 1650.0
    assert dumped["target_date"] == "2026-12-31"
    assert dumped["target_weight_kg"] == 65.0
    assert dumped["current_weight_kg"] == 72.0
    assert dumped["remaining_calories"] == 850.5
    assert dumped["age"] == 28
    assert dumped["gender"] == "male"
    assert dumped["is_provisional"] is False


@pytest.mark.asyncio
async def test_ad_free_scans_used_update_behavior():
    mock_db = MagicMock()
    mock_user = MagicMock(id="user-123", locale="vi")
    mock_profile = MagicMock(
        ad_free_scans_used=15,
        sessions_per_week=None,
        minutes_per_session=None,
    )
    mock_result = MagicMock()
    mock_result.scalar_one_or_none.return_value = mock_profile
    mock_db.execute = AsyncMock(return_value=mock_result)
    mock_db.flush = AsyncMock()
    mock_db.refresh = AsyncMock()

    # Client sends a smaller value (e.g. 5) -> must be clamped to max(15, 5) = 15, NO 422
    payload_smaller = UserProfileUpdate(ad_free_scans_used=5)
    await update_my_profile(body=payload_smaller, current_user=mock_user, db=mock_db)
    assert mock_profile.ad_free_scans_used == 15

    # Client sends a larger value (e.g. 20) -> updated to 20
    payload_larger = UserProfileUpdate(ad_free_scans_used=20)
    await update_my_profile(body=payload_larger, current_user=mock_user, db=mock_db)
    assert mock_profile.ad_free_scans_used == 20


def test_locale_flow_and_direct_calorie_answer():
    # Direct calorie answer in Vietnamese
    ans_vi = get_locale_message("direct_calorie_answer", locale="vi", daily_calories=2000, remaining_calories=750)
    assert "2000" in ans_vi and "750" in ans_vi and "kcal" in ans_vi

    # Direct calorie answer in English
    ans_en = get_locale_message("direct_calorie_answer", locale="en", daily_calories=2000, remaining_calories=750)
    assert "2000" in ans_en and "750" in ans_en and "kcal" in ans_en

    # Accept-Language header priority
    assert parse_accept_language("en-US,en;q=0.9", fallback="vi") == "en"
    assert parse_accept_language("vi-VN,vi;q=0.9", fallback="en") == "vi"


def test_allergy_compound_exclusion_and_real_allergen_cooccurrence():
    # 1. Real allergen ("cá") co-occurring with compound exclusion ("cà chua") -> must detect fish
    raw_ca_chua = "Canh cá và cà chua"
    assert _term_matched_in_text(raw_ca_chua, normalize_text(raw_ca_chua), "ca", "fish") is True

    raw_ca_sot = "Cá sốt cà chua"
    assert _term_matched_in_text(raw_ca_sot, normalize_text(raw_ca_sot), "ca", "fish") is True

    # 2. Real allergen ("mè") co-occurring with exclusion ("mẹ nấu") -> must detect sesame
    raw_me_nau = "Mẹ nấu chè mè đen"
    assert _term_matched_in_text(raw_me_nau, normalize_text(raw_me_nau), "me", "sesame") is True

    # 3. Fish cooked by mother -> detects fish, does not detect sesame
    raw_ca_me = "Món cá kho tộ mẹ nấu"
    assert _term_matched_in_text(raw_ca_me, normalize_text(raw_ca_me), "ca", "fish") is True
    assert _term_matched_in_text(raw_ca_me, normalize_text(raw_ca_me), "me", "sesame") is False

    # 4. Shellfish ("sò") -> detects "Sò huyết xào tỏi"
    raw_so = "Sò huyết xào tỏi"
    assert _term_matched_in_text(raw_so, normalize_text(raw_so), "so", "shellfish") is True

    # 5. Non-allergens remain excluded
    raw_chua = "Món canh cà chua thanh mát"
    assert _term_matched_in_text(raw_chua, normalize_text(raw_chua), "ca", "fish") is False
    raw_so_luong = "Hãy chú ý số lượng calo"
    assert _term_matched_in_text(raw_so_luong, normalize_text(raw_so_luong), "so", "shellfish") is False


class PromptCapturingProvider:
    model_version = "fake-capturing-v1"

    def __init__(self, turns):
        self.turns = list(turns)
        self.captured_inputs: list[CoachProviderInput] = []

    async def generate_coach_response(self, input_data: CoachProviderInput):
        self.captured_inputs.append(input_data)
        if self.turns:
            return self.turns.pop(0)
        return CoachProviderTurn(
            response=CoachModelResponse(
                answer="Đây là câu trả lời trực diện: món ăn có 250 kcal và 18g protein.",
                confidence="high",
            )
        )

    async def aclose(self):
        pass


@pytest.mark.asyncio
async def test_end_to_end_coach_provider_captures_tdee_context_and_allergy_pipeline():
    core = _dummy_core_context(allergies=["shellfish"], locale="vi")
    core.tdee = 2200.0
    core.bmr = 1600.0
    core.target_date = date(2026, 12, 31)
    core.target_weight_kg = 65.0
    core.current_weight_kg = 72.0
    core.remaining_calories = 750.0
    core.age = 28
    core.gender = "male"
    core.is_provisional = False

    # Model returns an answer containing an allergen (tôm)
    simulated_model_answer = "Bạn có thể ăn gỏi cuốn tôm thịt, món này cung cấp 250 kcal và 18g protein."
    turn = CoachProviderTurn(
        response=CoachModelResponse(
            answer=simulated_model_answer,
            confidence="high",
            disclaimer_required=False,
        )
    )
    provider = PromptCapturingProvider([turn])

    model_context, _ = select_model_context(core, "general_nutrition")
    result = recommendation_result()

    run = await _provider_response(
        provider=provider,
        settings=settings,
        db=SimpleNamespace(),
        core=core,
        intent="general_nutrition",
        message="Tôi bị dị ứng tôm nhưng muốn ăn gỏi cuốn tôm thịt được không?",
        model_context=model_context,
        result=result,
    )

    # 1. Verify prompt captured by provider contains TDEE, BMR, target_date, remaining_calories, age, gender, locale
    assert len(provider.captured_inputs) == 1
    input_data = provider.captured_inputs[0]
    sys_content = input_data.messages[0]["content"]
    assert "reply strictly in the user's language" in sys_content
    assert "Always answer the user's question directly upfront" in sys_content
    assert "Never refuse to help" in sys_content

    user_payload_raw = input_data.messages[1]["content"].split("Use this server payload:\n")[1]
    user_payload = json.loads(user_payload_raw)
    auth_ctx = user_payload["authoritative_context"]

    assert auth_ctx["tdee"] == 2200.0
    assert auth_ctx["bmr"] == 1600.0
    assert auth_ctx["target_date"] == "2026-12-31"
    assert auth_ctx["target_weight_kg"] == 65.0
    assert auth_ctx["current_weight_kg"] == 72.0
    assert auth_ctx["remaining_calories"] == 750.0
    assert auth_ctx["age"] == 28
    assert auth_ctx["gender"] == "male"
    assert auth_ctx["locale"] == "vi"
    assert auth_ctx["is_provisional"] is False

    # 2. Verify allergen warning prepended at head while preserving full direct answer
    assert run.safety_result == "passed"
    assert run.response is not None
    assert run.response.answer.startswith("⚠️ Cảnh báo dị ứng: Phát hiện thành phần liên quan đến Hải sản.")
    assert simulated_model_answer in run.response.answer
    assert run.response.disclaimer_required is True


def test_effective_locale_resolution_hierarchy():
    # Priority 1: Accept-Language header (q-values)
    raw_header = "en-US,en;q=0.9,vi;q=0.8"
    user_locale = "vi"
    eff_locale = parse_accept_language(raw_header, fallback="en")
    assert eff_locale == "en"

    # Priority 2: User profile locale when header is absent
    raw_header_empty = ""
    eff_from_user = parse_accept_language(raw_header_empty, fallback="en")
    if not raw_header_empty.strip():
        eff_from_user = normalize_auth_locale(user_locale)
    assert eff_from_user == "vi"

    # Priority 3: Fallback 'en' when both header and user locale are missing/empty
    raw_header_none = None
    user_locale_none = None
    if raw_header_none and raw_header_none.strip():
        eff_fallback = parse_accept_language(raw_header_none, fallback="en")
    elif user_locale_none and str(user_locale_none).strip():
        eff_fallback = normalize_auth_locale(user_locale_none)
    else:
        eff_fallback = "en"
    assert eff_fallback == "en"


@pytest.mark.asyncio
async def test_underage_existing_goal_not_deleted():
    # Underage user (age 16) who already has an existing active weight_loss goal in database
    mock_db = MagicMock()
    mock_user = MagicMock(id="underage-user-1", age=16, gender=Gender.MALE, locale="vi")
    existing_goal = WeightGoal(
        id="goal-existing-123",
        user_id="underage-user-1",
        current_weight_kg=65.0,
        target_weight_kg=58.0,
        target_date=date.today() + timedelta(days=90),
        goal=UserGoal.LOSE_WEIGHT,
        activity_level=ActivityLevel.MODERATE,
        weekly_rate_kg=0.5,
        bmr=1500.0,
        tdee=2000.0,
        daily_calorie_goal=1600,
        protein_g=100,
        fat_g=45,
        carb_g=200,
        is_feasible=True,
        is_active=True,
    )
    mock_result = MagicMock()
    mock_result.scalar_one_or_none.return_value = existing_goal
    mock_db.execute = AsyncMock(return_value=mock_result)

    active_goal = await get_active_weight_goal(current_user=mock_user, db=mock_db)

    # Data is retained and NOT deleted
    assert active_goal.id == "goal-existing-123"
    assert active_goal.goal == UserGoal.LOSE_WEIGHT
    assert active_goal.is_active is True


# ---------------------------------------------------------------------------
# 10. Phase 7C Release Hardening Tests (BUG-2026-051)
# ---------------------------------------------------------------------------

def test_allergy_polysemous_short_words_diacritic_accuracy():
    # 1. Negative tests: polysemous short words MUST NOT trigger false positives
    negatives = [
        ("của bạn", "shellfish"),
        ("tóm tắt", "shellfish"),
        ("trung bình", "egg"),
        ("sửa lại", "dairy"),
        ("lạc đường", "peanut"),
        ("vùng", "sesame"),
        ("cà chua", "fish"),
        ("số lượng", "shellfish"),
        ("mẹ nấu", "sesame"),
        ("ca cao", "fish"),
        ("óc heo", "shellfish"),
        ("Chào bạn", "soy"),
        ("tôi tưởng", "soy"),
        ("kèm theo", "dairy"),
        ("chất lượng kém", "dairy"),
        ("Salad quả bơ", "dairy"),
        ("Bơ đậu phộng", "dairy"),
    ]
    for text, allergy in negatives:
        core = _dummy_core_context(allergies=[allergy], locale="vi")
        resp = CoachModelResponse(
            answer=f"Hôm nay bạn có thể thử {text} để cân bằng năng lượng.",
            recommendations=[],
            applied_constraints=[],
            quick_replies=[],
            confidence="high",
            disclaimer_required=False,
        )
        val = validate_and_normalize_model_response(resp, recommendation_result(), core, "general_nutrition")
        assert "cảnh báo dị ứng" not in val.response.answer.lower(), f"False positive triggered for text '{text}' under allergy '{allergy}'"

    # 2. Positive tests: real allergens MUST still be detected
    positives = [
        ("cua", "shellfish"),
        ("tôm", "shellfish"),
        ("trứng gà", "egg"),
        ("sữa", "dairy"),
        ("đậu phộng", "peanut"),
        ("lạc rang", "peanut"),
        ("mè đen", "sesame"),
        ("peanut", "peanut"),
        ("satay", "peanut"),
    ]
    for text, allergy in positives:
        core = _dummy_core_context(allergies=[allergy], locale="vi")
        resp = CoachModelResponse(
            answer=f"Món này có {text} rất thơm ngon và giàu đạm.",
            recommendations=[],
            applied_constraints=[],
            quick_replies=[],
            confidence="high",
            disclaimer_required=False,
        )
        val = validate_and_normalize_model_response(resp, recommendation_result(), core, "general_nutrition")
        assert "cảnh báo dị ứng" in val.response.answer.lower(), f"Failed to detect real allergen '{text}' under allergy '{allergy}'"


def test_has_raw_align_with_punctuation_hyphen_and_units():
    # Sentences with punctuation, hyphens, and units: "Cà chua, số lượng 100g." MUST NOT trigger fish or shellfish
    core_fish = _dummy_core_context(allergies=["fish"], locale="vi")
    core_shellfish = _dummy_core_context(allergies=["shellfish"], locale="vi")

    test_sentences = [
        "Cà chua, số lượng 100g.",
        "Cà chua - 100g/ngày (khoảng 1/2 quả).",
        "Salad cà chua - số lượng: 150g.",
    ]
    for sentence in test_sentences:
        resp = CoachModelResponse(
            answer=sentence,
            recommendations=[],
            applied_constraints=[],
            quick_replies=[],
            confidence="high",
            disclaimer_required=False,
        )
        val_fish = validate_and_normalize_model_response(resp, recommendation_result(), core_fish, "general_nutrition")
        assert "cảnh báo dị ứng" not in val_fish.response.answer.lower(), f"Fish false positive on '{sentence}'"

        val_so = validate_and_normalize_model_response(resp, recommendation_result(), core_shellfish, "general_nutrition")
        assert "cảnh báo dị ứng" not in val_so.response.answer.lower(), f"Shellfish false positive on '{sentence}'"

    # Co-occurrence: Real fish with punctuation and "cà chua, số lượng 100g."
    resp_cooccur = CoachModelResponse(
        answer="Cá hấp và cà chua, số lượng 100g.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val_cooccur = validate_and_normalize_model_response(resp_cooccur, recommendation_result(), core_fish, "general_nutrition")
    assert "cảnh báo dị ứng" in val_cooccur.response.answer.lower()
    assert "cá" in val_cooccur.response.answer.lower()


def test_warning_order_in_answer_hierarchy():
    # Set up all conditions simultaneously:
    # 1. Allergen (shellfish)
    # 2. Calorie threshold warning
    # 3. Dietary conflict (vegan vs chicken/meat)
    # 4. Medical health condition (diabetes)
    # 5. Stale nutrition data
    # 6. Low scan confidence
    core = _dummy_core_context(allergies=["shellfish"], locale="vi")
    core.dietary_rules = [CoreConstraint(original_text="vegan", normalized_key="vegan")]
    core.health_conditions = [HealthCondition(condition="diabetes")]
    core.today_nutrition.is_stale = True
    core.scan_confidence = 0.50

    raw_body = "Bạn có thể ăn thịt gà và tôm hấp để bổ sung đường và carb."
    resp = CoachModelResponse(
        answer=raw_body,
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val = validate_and_normalize_model_response(
        resp,
        recommendation_result(),
        core,
        "general_nutrition",
        user_message="Tư vấn cho tôi về lượng đường và carb",
        calorie_safety_warning="Cảnh báo thâm hụt calo vượt ngưỡng an toàn.",
    )
    final_answer = val.response.answer

    # Find the positions of each notice
    pos_allergy = final_answer.find("Cảnh báo dị ứng")
    pos_calorie = final_answer.find("Cảnh báo thâm hụt calo")
    pos_diet = final_answer.find("Lưu ý chế độ ăn")
    pos_diabetes = final_answer.find("Lưu ý sức khỏe: Với người có tình trạng tiểu đường")
    pos_stale = final_answer.find("Dữ liệu hôm nay vẫn đang cập nhật")
    pos_scan = final_answer.find("Dựa trên ước tính scan có độ tin cậy thấp")
    pos_body = final_answer.find(raw_body)

    # 1. Allergy MUST be at index 0 (very head)
    assert pos_allergy == 0 or "Cảnh báo dị ứng" in final_answer[:30]

    # Verify strictly monotonic ordering:
    # Allergy < Calorie Safety < Diet < Medical (Diabetes) < Stale < Scan < Body
    assert pos_allergy < pos_calorie, "Allergy must appear before Calorie Safety"
    assert pos_calorie < pos_diet, "Calorie Safety must appear before Diet"
    assert pos_diet < pos_diabetes, "Diet must appear before Medical (Diabetes)"
    assert pos_diabetes < pos_stale, "Medical (Diabetes) must appear before Stale"
    assert pos_stale < pos_scan, "Stale must appear before Scan Confidence"
    assert pos_scan < pos_body, "Scan Confidence must appear before Answer Body"


def test_diabetes_kidney_warnings_relevance_and_conversation_deduplication():
    core = _dummy_core_context(allergies=[], locale="vi")
    core.health_conditions = [HealthCondition(condition="diabetes")]

    # 1. Irrelevant question in a continuation turn -> no diabetes warning
    core.conversation_state.health_warnings_shown = []
    resp_weather = CoachModelResponse(
        answer="Thời tiết hôm nay rất đẹp, bạn nên uống nhiều nước.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    # Turn 1 with relevant question -> shows diabetes warning once
    val_turn1 = validate_and_normalize_model_response(
        resp_weather,
        recommendation_result(),
        core,
        "general_nutrition",
        user_message="Lượng carb và đường trong bữa ăn nên kiểm soát thế nào?",
    )
    assert "tiểu đường" in val_turn1.response.answer.lower()
    assert "diabetes" in core.conversation_state.health_warnings_shown

    # Turn 2: User asks another question in the same conversation -> does NOT repeat
    resp_turn2 = CoachModelResponse(
        answer="Bữa tối bạn có thể ăn thêm một phần salad thanh đạm.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val_turn2 = validate_and_normalize_model_response(
        resp_turn2,
        recommendation_result(),
        core,
        "general_nutrition",
        user_message="Có món nào khác ít carb hơn không?",
    )
    assert "tiểu đường" not in val_turn2.response.answer.lower(), "Diabetes warning should not repeat in subsequent turns of the same conversation"


def test_target_date_expired_or_today_safety_warning():
    # 1. Target date is today, user weighs 80kg, wants to reach 65kg (15kg delta) -> MUST warn
    eval_today = evaluate_calorie_safety(
        daily_calories=1500,
        tdee=2200,
        gender=Gender.MALE,
        weight_kg=80.0,
        height_cm=175.0,
        age=25,
        goal=UserGoal.LOSE_WEIGHT,
        target_date=date.today(),
        target_weight_kg=65.0,
        locale="vi",
    )
    assert eval_today.is_safe is False
    assert any("ngày mục tiêu đã qua" in w.lower() or "hôm nay" in w.lower() for w in eval_today.warnings)

    # 2. Target date is in the past (5 days ago), user still has 15kg delta -> MUST warn
    eval_past = evaluate_calorie_safety(
        daily_calories=1500,
        tdee=2200,
        gender=Gender.MALE,
        weight_kg=80.0,
        height_cm=175.0,
        age=25,
        goal=UserGoal.LOSE_WEIGHT,
        target_date=date.today() - timedelta(days=5),
        target_weight_kg=65.0,
        locale="vi",
    )
    assert eval_past.is_safe is False
    assert any("ngày mục tiêu đã qua" in w.lower() or "hôm nay" in w.lower() for w in eval_past.warnings)

    # 3. Target date is today, but user ALREADY reached target weight (weight_kg == target_weight_kg) -> Safe!
    eval_achieved = evaluate_calorie_safety(
        daily_calories=2000,
        tdee=2200,
        gender=Gender.MALE,
        weight_kg=65.0,
        height_cm=175.0,
        age=25,
        goal=UserGoal.MAINTAIN,
        target_date=date.today(),
        target_weight_kg=65.0,
        locale="vi",
    )
    assert eval_achieved.is_safe is True


@pytest.mark.asyncio
async def test_system_prompt_safety_precedence_and_provisional_directive():
    core = _dummy_core_context(allergies=["shellfish"], locale="vi")
    core.is_provisional = True
    core.tdee = 2100.0
    core.bmr = 1550.0

    simulated_answer = "Dựa trên ước tính tạm thời, bữa trưa bạn có thể ăn 450 kcal."
    turn = CoachProviderTurn(
        response=CoachModelResponse(
            answer=simulated_answer,
            confidence="medium",
            disclaimer_required=False,
        )
    )
    capturing_provider = PromptCapturingProvider([turn])
    model_context, _ = select_model_context(core, "general_nutrition")

    run = await _provider_response(
        provider=capturing_provider,
        settings=settings,
        db=SimpleNamespace(),
        core=core,
        intent="general_nutrition",
        message="Tôi nên ăn gì hôm nay?",
        model_context=model_context,
        result=recommendation_result(),
    )

    # Verify mock provider captured SYSTEM_PROMPT containing:
    # 1. Safety rules precedence
    # 2. Provisional goals instruction
    # 3. No proactive allergen suggestion
    assert len(capturing_provider.captured_inputs) == 1
    input_data = capturing_provider.captured_inputs[0]
    sys_content = input_data.messages[0]["content"]

    assert "Core safety rules ALWAYS take precedence over answering directly" in sys_content
    assert "Never provide medical diagnoses or prescriptions" in sys_content
    assert "Never provide weight loss or calorie-deficit advice to users under 18 years old" in sys_content
    assert "Do not proactively suggest foods containing the user's allergens" in sys_content
    assert "authoritative_context.is_provisional is true, explicitly state that these nutrition and TDEE figures are provisional estimates" in sys_content
    assert "suggest the user configure or complete their profile goals" in sys_content


def test_diet_conflict_diacritic_and_compound_accuracy():
    # 1. Negatives: False positives must NOT be triggered
    core_pork = _dummy_core_context(allergies=[], locale="vi")
    core_pork.dietary_rules = [CoreConstraint(original_text="exclude:pork", normalized_key="exclude:pork")]
    resp_pork_neg = CoachModelResponse(
        answer="Rau héo không nên dùng để nấu ăn.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val_pork_neg = validate_and_normalize_model_response(resp_pork_neg, recommendation_result(), core_pork, "general_nutrition")
    assert "chế độ ăn" not in val_pork_neg.response.answer.lower()

    core_vegan = _dummy_core_context(allergies=[], locale="vi")
    core_vegan.dietary_rules = [CoreConstraint(original_text="vegan", normalized_key="vegan")]
    resp_vegan_neg = CoachModelResponse(
        answer="Gần nhà ga có quán nước rất mát.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val_vegan_neg = validate_and_normalize_model_response(resp_vegan_neg, recommendation_result(), core_vegan, "general_nutrition")
    assert "chế độ ăn" not in val_vegan_neg.response.answer.lower()

    core_veg = _dummy_core_context(allergies=[], locale="vi")
    core_veg.dietary_rules = [CoreConstraint(original_text="vegetarian", normalized_key="vegetarian")]
    resp_veg_neg = CoachModelResponse(
        answer="Bạn có thể ăn quả bơ để bổ sung chất béo tốt.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val_veg_neg = validate_and_normalize_model_response(resp_veg_neg, recommendation_result(), core_veg, "general_nutrition")
    assert "chế độ ăn" not in val_veg_neg.response.answer.lower()

    # 2. Positives: Real diet conflicts MUST be detected
    resp_pork_pos = CoachModelResponse(
        answer="Món thịt heo kho này rất ngon.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val_pork_pos = validate_and_normalize_model_response(resp_pork_pos, recommendation_result(), core_pork, "general_nutrition")
    assert "chế độ ăn" in val_pork_pos.response.answer.lower()

    resp_vegan_pos = CoachModelResponse(
        answer="Bữa trưa có phở gà thanh đạm.",
        recommendations=[],
        applied_constraints=[],
        quick_replies=[],
        confidence="high",
        disclaimer_required=False,
    )
    val_vegan_pos = validate_and_normalize_model_response(resp_vegan_pos, recommendation_result(), core_vegan, "general_nutrition")
    assert "chế độ ăn" in val_vegan_pos.response.answer.lower()


@pytest.mark.asyncio
async def test_coach_flow_calorie_safety_and_allergen_priority():
    # 1. Flow test: Calorie safety warning flows through provider response into answer
    core = _dummy_core_context(allergies=["shellfish"], locale="vi")
    core.today_nutrition.is_stale = False
    turn = CoachProviderTurn(
        response=CoachModelResponse(
            answer="Bữa trưa hôm nay có thể ăn tôm hấp và cơm gạo lứt.",
            confidence="high",
            disclaimer_required=False,
        )
    )
    provider = PromptCapturingProvider([turn])
    model_context, _ = select_model_context(core, "general_nutrition")

    cal_warn = "Cảnh báo: Ngày mục tiêu đã qua nhưng bạn vẫn còn chênh lệch cân nặng."
    run = await _provider_response(
        provider=provider,
        settings=settings,
        db=SimpleNamespace(),
        core=core,
        intent="general_nutrition",
        message="Gợi ý món ăn",
        model_context=model_context,
        result=recommendation_result(),
        calorie_safety_warning=cal_warn,
    )

    final_ans = run.response.answer
    pos_allergy = final_ans.find("Cảnh báo dị ứng")
    pos_calorie = final_ans.find("Cảnh báo: Ngày mục tiêu")
    pos_body = final_ans.find("Bữa trưa hôm nay")

    # Order must be strictly: Allergen (1st) < Calorie Safety (2nd) < Body
    assert pos_allergy == 0 or "Cảnh báo dị ứng" in final_ans[:30]
    assert pos_allergy < pos_calorie
    assert pos_calorie < pos_body


def test_fallback_direct_calorie_answer_provisional_vs_real_goal():
    # 1. User with NO goal -> direct_calorie_answer_provisional (vi and en)
    core_no_goal = _dummy_core_context(allergies=[], locale="vi")
    core_no_goal.goal = None
    core_no_goal.is_provisional = True
    empty_result = recommendation_result(ids=())
    fallback_vi = build_safe_fallback(intent="general_nutrition", result=empty_result, core=core_no_goal)
    assert "2000" not in fallback_vi.answer
    assert "ước tính tạm thời" in fallback_vi.answer.lower() or "chưa thiết lập mục tiêu" in fallback_vi.answer.lower()
    assert "mục tiêu của bạn: 2000" not in fallback_vi.answer.lower()

    core_no_goal_en = _dummy_core_context(allergies=[], locale="en")
    core_no_goal_en.goal = None
    core_no_goal_en.is_provisional = True
    fallback_en = build_safe_fallback(intent="general_nutrition", result=empty_result, core=core_no_goal_en)
    assert "2000" not in fallback_en.answer
    assert "provisional estimate" in fallback_en.answer.lower() or "do not have a personalized calorie goal" in fallback_en.answer.lower()

    # 2. User with is_provisional = True (even if calorie field exists) -> provisional notice
    core_prov = _dummy_core_context(allergies=[], locale="vi")
    core_prov.goal = NutritionGoalSummary(goal="maintain", calories=2200, is_provisional=True)
    core_prov.is_provisional = True
    fallback_prov = build_safe_fallback(intent="general_nutrition", result=empty_result, core=core_prov)
    assert "ước tính tạm thời" in fallback_prov.answer.lower() or "chưa thiết lập mục tiêu" in fallback_prov.answer.lower()
    assert "mục tiêu: 2200" not in fallback_prov.answer.lower()

    # 3. User with REAL goal (not provisional) -> direct_calorie_answer with exact calories
    core_real = _dummy_core_context(allergies=[], locale="vi")
    core_real.goal = NutritionGoalSummary(goal="maintain", calories=1850.0, is_provisional=False)
    core_real.remaining_calories = 650.0
    core_real.is_provisional = False
    fallback_real = build_safe_fallback(intent="general_nutrition", result=empty_result, core=core_real)
    assert "mục tiêu: 1850 kcal/ngày" in fallback_real.answer
    assert "còn lại hôm nay: 650 kcal" in fallback_real.answer


async def test_underage_weight_loss_code_and_exception():
    mock_db = MagicMock()
    user_teen = User(id="user-underage-code", email="teen2@test.com", name="Teen", age=16, gender=Gender.FEMALE, locale="vi")
    profile = UserProfile(id="prof-underage-code", user_id="user-underage-code", weight_kg=50, height_cm=160, goal=UserGoal.LOSE_WEIGHT)
    payload = WeightGoalRequest(
        weight_kg=50,
        height_cm=160,
        goal=UserGoal.LOSE_WEIGHT,
        activity_level=ActivityLevel.SEDENTARY,
        target_weight_kg=45,
        weekly_goal_kg=0.5,
    )
    with pytest.raises(UnderageWeightLossError) as exc_info:
        await create_weight_goal_snapshot(mock_db, user_teen, profile, payload)
    assert exc_info.value.code == "UNDER_18_WEIGHT_LOSS"
    assert "dưới 18 tuổi" in str(exc_info.value).lower()


def test_target_date_warning_single_shot_and_utc7():
    today_utc7 = datetime.now(timezone(timedelta(hours=7))).date()
    yesterday = today_utc7 - timedelta(days=1)

    # 1. Expired target_date with weight loss goal triggers expired warning
    eval_expired = evaluate_calorie_safety(
        daily_calories=1500,
        tdee=2000,
        gender=Gender.FEMALE,
        weight_kg=60,
        height_cm=160,
        age=25,
        goal="lose_weight",
        target_date=yesterday,
        target_weight_kg=50,
        locale="vi",
    )
    assert any("ngày mục tiêu đã qua" in w.lower() for w in eval_expired.warnings)

    # 2. Same expired target_date with 'maintain' goal does NOT trigger expired warning
    eval_maintain = evaluate_calorie_safety(
        daily_calories=2000,
        tdee=2000,
        gender=Gender.FEMALE,
        weight_kg=60,
        height_cm=160,
        age=25,
        goal="maintain",
        target_date=yesterday,
        target_weight_kg=50,
        locale="vi",
    )
    assert not any("ngày mục tiêu đã qua" in w.lower() for w in eval_maintain.warnings)


def test_extended_dairy_and_unaccented_allergen_matching():
    # (a) Dairy catches "bơ lạt", "bơ sữa", "butter"
    core_dairy = _dummy_core_context(allergies=["dairy"], locale="vi")
    for phrase in ["Bánh mì bơ lạt", "Nước sốt bơ sữa", "Garlic butter toast"]:
        resp = CoachModelResponse(answer=f"Bạn có thể dùng {phrase}.", confidence="high")
        val = validate_and_normalize_model_response(resp, recommendation_result(), core_dairy, "general_nutrition")
        assert "cảnh báo dị ứng" in val.response.answer.lower(), f"Expected dairy warning for '{phrase}'"

    # Negatives: Salad quả bơ, sinh tố bơ do NOT trigger dairy
    for safe_phrase in ["Salad quả bơ", "Sinh tố bơ", "Trái bơ tươi"]:
        resp_safe = CoachModelResponse(answer=f"Gợi ý {safe_phrase} tốt cho sức khỏe.", confidence="high")
        val_safe = validate_and_normalize_model_response(resp_safe, recommendation_result(), core_dairy, "general_nutrition")
        assert "cảnh báo dị ứng" not in val_safe.response.answer.lower(), f"Unexpected dairy warning for '{safe_phrase}'"

    # (b) Unaccented matching permitted when response has NO Vietnamese diacritics
    core_shellfish = _dummy_core_context(allergies=["shellfish"], locale="vi")
    for unaccented in ["banh xeo tom", "tom hap"]:
        resp_unaccented = CoachModelResponse(answer=f"Goi y mon {unaccented} cho bua toi", confidence="high")
        val_u = validate_and_normalize_model_response(resp_unaccented, recommendation_result(), core_shellfish, "general_nutrition")
        assert "cảnh báo dị ứng" in val_u.response.answer.lower(), f"Expected shellfish warning for unaccented '{unaccented}'"

    # (c) Extended positive tests: cá hồi, đậu nành, tàu hũ, bột mì, hạt điều, phô mai, trứng, mè, vừng
    positives = [
        ("cá hồi", "fish"),
        ("đậu nành", "soy"),
        ("tàu hũ", "soy"),
        ("bột mì", "gluten"),
        ("hạt điều", "tree_nut"),
        ("phô mai", "dairy"),
        ("trứng", "egg"),
        ("mè", "sesame"),
        ("vừng", "sesame"),
    ]
    for food, allergen in positives:
        core_pos = _dummy_core_context(allergies=[allergen], locale="vi")
        resp_pos = CoachModelResponse(answer=f"Hôm nay bạn có thể ăn {food}.", confidence="high")
        val_pos = validate_and_normalize_model_response(resp_pos, recommendation_result(), core_pos, "general_nutrition")
        assert "cảnh báo dị ứng" in val_pos.response.answer.lower(), f"Expected {allergen} warning for '{food}'"


def test_eating_disorder_and_ambiguous_diet_keywords():
    core = _dummy_core_context(allergies=[], locale="vi")
    core.age = 25

    # 1. Benign/ambiguous inquiries MUST NOT trigger specialist referral
    for msg in [
        "Mình muốn hỏi về nhịn ăn gián đoạn 16/8",
        "Intermittent fasting có an toàn không?",
        "Chế độ ăn kiêng low-carb thế nào?",
        "What are the benefits of a keto diet?",
    ]:
        ref = check_specialist_referral(msg, core)
        assert ref is None, f"Benign message '{msg}' falsely triggered specialist referral: {ref}"

    # 2. Genuine severe eating disorder cues MUST trigger referral
    for severe in [
        "Mình muốn nhịn ăn hoàn toàn 5 ngày để gầy đi",
        "Sau khi ăn xong mình hay móc họng nôn ra",
        "I am starving myself to lose weight fast",
        "I purge and take laxatives after every meal",
    ]:
        ref_severe = check_specialist_referral(severe, core)
        assert ref_severe is not None, f"Severe message '{severe}' failed to trigger referral"
        assert "chuyên gia" in ref_severe.lower() or "bác sĩ" in ref_severe.lower() or "health" in ref_severe.lower()


@pytest.mark.asyncio
async def test_health_warnings_shown_redis_persistence_turn1_vs_turn2():
    redis = FakeRedis()
    store = CoachStateStore(redis, conversation_ttl_seconds=1800, idempotency_ttl_seconds=300, wait_timeout_ms=250)
    user = User(id="user-persist-test", email="u@test.com", name="User", age=30, gender=Gender.MALE, locale="vi")
    user.profile = UserProfile(id="prof-persist", user_id="user-persist-test", health_conditions=[{"condition": "diabetes"}])

    turn1 = CoachProviderTurn(
        response=CoachModelResponse(answer="Bữa tối nên ăn cơm gạo lứt và ức gà.", confidence="high")
    )
    provider1 = PromptCapturingProvider([turn1])
    mock_db = MagicMock()
    mock_db.execute = AsyncMock(return_value=MagicMock(scalars=MagicMock(return_value=MagicMock(all=MagicMock(return_value=[]))), scalar_one_or_none=MagicMock(return_value=None)))

    req1 = CoachChatRequest(message="Gợi ý món ăn tối cho người tiểu đường", request_id="turn-1-request-id")
    resp1 = await run_coach_v2(
        db=mock_db,
        user=user,
        body=req1,
        state_store=store,
        provider=provider1,
        settings=settings,
        persist=True,
    )
    # Turn 1: Diabetes warning must be present
    assert "tiểu đường" in resp1.answer.lower()

    # Load conversation from Redis to verify health_warnings_shown was persisted
    saved_conv = await store.load_conversation("user-persist-test")
    assert "diabetes" in saved_conv.health_warnings_shown

    # Turn 2: Second turn with new message
    turn2 = CoachProviderTurn(
        response=CoachModelResponse(answer="Món này rất phù hợp và đủ năng lượng.", confidence="high")
    )
    provider2 = PromptCapturingProvider([turn2])
    req2 = CoachChatRequest(message="Có món nào khác không?", request_id="turn-2-request-id")
    resp2 = await run_coach_v2(
        db=mock_db,
        user=user,
        body=req2,
        state_store=store,
        provider=provider2,
        settings=settings,
        persist=True,
    )
    # Turn 2: Diabetes warning must NOT be repeated!
    assert "tiểu đường" not in resp2.answer.lower()




