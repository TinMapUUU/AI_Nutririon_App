from datetime import date, timedelta
import pytest
from pydantic import ValidationError
from unittest.mock import MagicMock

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
