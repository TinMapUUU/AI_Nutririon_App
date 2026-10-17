from dataclasses import dataclass, field
from datetime import date, datetime, timedelta, timezone
from math import ceil
from typing import Any, Mapping

APP_TIMEZONE = timezone(timedelta(hours=7))

from app.core.locale import get_locale_message
from app.models.user import ActivityLevel, Gender, UserGoal
from app.services.activity_calculator import calculate_activity_tdee, lookup_activity_met, INTENSITY_MULTIPLIERS

# Mifflin-St Jeor and standard nutrition planning constants:
# 7700 kcal approximates 1 kg of body fat, activity factors are common TDEE multipliers,
# and 1200/1500 kcal are conservative minimum daily intake floors used for safety.
KCAL_PER_KG_FAT = 7700
FEMALE_MIN_CALORIES = 1200
MALE_OTHER_MIN_CALORIES = 1500
FAT_CALORIE_RATIO = 0.25
MAX_WEEKLY_LOSS = 1.0
MAX_WEEKLY_GAIN = 0.5

ACTIVITY_FACTORS = {
    ActivityLevel.SEDENTARY.value: 1.2,
    ActivityLevel.LIGHT.value: 1.375,
    ActivityLevel.MODERATE.value: 1.55,
    ActivityLevel.ACTIVE.value: 1.725,
    ActivityLevel.VERY_ACTIVE.value: 1.9,
}

INTENSITY_FACTORS = {
    "light": 0.75,
    "moderate": 1.0,
    "hard": 1.3,
    "intense": 1.6,
}

LEGACY_WORKOUT_STYLE_FACTORS = {
    "interval": 0.9,
    "continuous": 1.1,
    "mixed": 1.0,
}


@dataclass(frozen=True)
class WeeklyRateResult:
    weekly_rate_kg: float
    is_feasible: bool
    suggested_target_date: date | None


@dataclass(frozen=True)
class MacroResult:
    protein_g: int
    fat_g: int
    carb_g: int


@dataclass(frozen=True)
class CalorieSafetyEvaluation:
    is_safe: bool
    warnings: list[str]
    recommended_floor: int
    is_underage_weight_loss: bool = False
    is_eating_disorder: bool = False
    specialist_referral_suggested: bool = False
    is_provisional: bool = False


@dataclass(frozen=True)
class WeightGoalCalculation:
    bmr: float
    tdee: float
    daily_calorie_goal: int
    protein_g: int
    fat_g: int
    carb_g: int
    weekly_rate_kg: float
    is_feasible: bool
    suggested_target_date: date | None
    warning_message: str | None = None
    warnings: list[str] = field(default_factory=list)
    recommended_floor: int = 1200
    is_provisional: bool = False


@dataclass(frozen=True)
class DeadlineValidationResult:
    is_valid: bool
    min_weeks: int
    actual_weeks: float
    actual_weekly_rate: float
    suggested_deadline: date
    warning_level: str
    warning_message: str | None


@dataclass(frozen=True)
class TDEEChangeEstimate:
    old_tdee: int
    new_tdee: int
    difference: int
    percent_change: float
    message: str


def _enum_value(value: str | Gender | UserGoal | ActivityLevel | None) -> str:
    if value is None:
        return ""
    return value.value if hasattr(value, "value") else str(value)


def validate_deadline(
    current_weight: float,
    target_weight: float,
    weekly_rate: float,
    deadline_date: date,
    goal: str | UserGoal | None = None,
    calculated_at: date | None = None,
) -> DeadlineValidationResult:
    today = calculated_at or date.today()
    curr_w = float(current_weight or 65.0)
    tgt_w = float(target_weight or curr_w)
    delta_kg = abs(tgt_w - curr_w)
    goal_value = _enum_value(goal) if goal is not None else None
    max_weekly_rate = _get_deadline_max_weekly_rate(goal_value, curr_w, tgt_w)

    if delta_kg <= 0 or goal_value == UserGoal.MAINTAIN.value:
        return DeadlineValidationResult(
            is_valid=True,
            min_weeks=0,
            actual_weeks=0.0,
            actual_weekly_rate=0.0,
            suggested_deadline=today,
            warning_level="safe",
            warning_message=None,
        )

    safe_weekly_rate = weekly_rate if weekly_rate > 0 else max_weekly_rate
    safe_weekly_rate = max(safe_weekly_rate, 0.01)
    min_weeks = max(ceil(delta_kg / safe_weekly_rate), 1)
    days_available = (deadline_date - today).days
    actual_weeks = days_available / 7
    actual_weekly_rate = delta_kg / actual_weeks if actual_weeks > 0 else delta_kg
    suggested_deadline = today + timedelta(days=min_weeks * 7)

    if deadline_date < suggested_deadline:
        return DeadlineValidationResult(
            is_valid=False,
            min_weeks=min_weeks,
            actual_weeks=round(max(actual_weeks, 0.0), 2),
            actual_weekly_rate=round(actual_weekly_rate, 3) if actual_weekly_rate != float("inf") else actual_weekly_rate,
            suggested_deadline=suggested_deadline,
            warning_level="danger",
            warning_message="Thời hạn quá gấp, nguy cơ hại sức khỏe nghiêm trọng",
        )

    if actual_weekly_rate <= max_weekly_rate:
        return DeadlineValidationResult(
            is_valid=True,
            min_weeks=min_weeks,
            actual_weeks=round(actual_weeks, 2),
            actual_weekly_rate=round(actual_weekly_rate, 3),
            suggested_deadline=suggested_deadline,
            warning_level="safe",
            warning_message=None,
        )

    warning_level = "warning" if actual_weekly_rate <= max_weekly_rate * 1.5 else "danger"
    warning_message = (
        "Tốc độ hơi nhanh, có thể ảnh hưởng sức khỏe"
        if warning_level == "warning"
        else "Thời hạn quá gấp, nguy cơ hại sức khỏe nghiêm trọng"
    )

    return DeadlineValidationResult(
        is_valid=warning_level != "danger",
        min_weeks=min_weeks,
        actual_weeks=round(actual_weeks, 2),
        actual_weekly_rate=round(actual_weekly_rate, 3),
        suggested_deadline=suggested_deadline,
        warning_level=warning_level,
        warning_message=warning_message,
    )


def _get_deadline_max_weekly_rate(
    goal_value: str | None,
    current_weight: float,
    target_weight: float,
) -> float:
    if goal_value == UserGoal.GAIN_MUSCLE.value or target_weight > current_weight:
        return MAX_WEEKLY_GAIN
    return MAX_WEEKLY_LOSS


def calculate_bmr(
    gender: str | Gender | None = None,
    weight_kg: float | None = None,
    height_cm: float | None = None,
    age: int | None = None,
) -> float:
    w = float(weight_kg) if (weight_kg is not None and float(weight_kg) > 0) else 65.0
    h = float(height_cm) if (height_cm is not None and float(height_cm) > 0) else 165.0
    a = int(age) if (age is not None and int(age) > 0) else 30
    base = 10 * w + 6.25 * h - 5 * a
    if gender and _enum_value(gender) == Gender.FEMALE.value:
        return base - 161
    return base + 5


def estimate_activity_level(
    sessions_per_week: int | None,
    minutes_per_session: int | None,
    activity_type: list[str] | None = None,
    activity_types: list[str] | None = None,
) -> ActivityLevel:
    if _has_sedentary_activity(activity_type or activity_types):
        return ActivityLevel.SEDENTARY

    weekly_minutes = (sessions_per_week or 0) * (minutes_per_session or 0)
    if weekly_minutes < 60:
        return ActivityLevel.SEDENTARY
    if weekly_minutes < 150:
        return ActivityLevel.LIGHT
    if weekly_minutes < 300:
        return ActivityLevel.MODERATE
    if weekly_minutes <= 420:
        return ActivityLevel.ACTIVE
    return ActivityLevel.VERY_ACTIVE


def calculate_activity_multiplier(
    activity_level: str | ActivityLevel | None = None,
    activity_type: list[str] | None = None,
    sessions_per_week: int | None = None,
    minutes_per_session: int | None = None,
    workout_style: str | None = None,
    activity_types: list[str] | None = None,
    intensity: str | None = None,
    sub_activity: str | None = None,
) -> float:
    resolved_activity_types = activity_type or activity_types
    if _has_sedentary_activity(resolved_activity_types):
        return ACTIVITY_FACTORS[ActivityLevel.SEDENTARY.value]

    if sessions_per_week is None or minutes_per_session is None:
        resolved_level = _enum_value(activity_level or ActivityLevel.MODERATE)
        return ACTIVITY_FACTORS.get(resolved_level, ACTIVITY_FACTORS[ActivityLevel.MODERATE.value])

    weekly_minutes = sessions_per_week * minutes_per_session
    if weekly_minutes < 60:
        multiplier = ACTIVITY_FACTORS[ActivityLevel.SEDENTARY.value]
    elif weekly_minutes < 150:
        multiplier = ACTIVITY_FACTORS[ActivityLevel.LIGHT.value]
    elif weekly_minutes < 300:
        multiplier = ACTIVITY_FACTORS[ActivityLevel.MODERATE.value]
    elif weekly_minutes <= 420:
        multiplier = ACTIVITY_FACTORS[ActivityLevel.ACTIVE.value]
    else:
        multiplier = ACTIVITY_FACTORS[ActivityLevel.VERY_ACTIVE.value]

    multiplier *= _get_intensity_factor(intensity or workout_style)

    # Multiple selected activity types and sub-activity help context, but duration/frequency remain the source of truth.
    _ = resolved_activity_types
    _ = sub_activity
    return min(max(multiplier, ACTIVITY_FACTORS[ActivityLevel.SEDENTARY.value]), ACTIVITY_FACTORS[ActivityLevel.VERY_ACTIVE.value])


def calculate_tdee(
    bmr: float,
    weight_kg: float,
    activity_level: str | ActivityLevel | None = None,
    activity_type: list[str] | None = None,
    sessions_per_week: int | None = None,
    minutes_per_session: int | None = None,
    workout_style: str | None = None,
    activity_types: list[str] | None = None,
    intensity: str | None = None,
    sub_activity: str | None = None,
) -> float:
    """
    Calculate TDEE using MET-based formula.

    TDEE = (BMR × 1.2) + EEE_daily

    Where:
      EEE_daily = (calories_per_session × sessions_per_week) / 7
      calories_per_session = (MET_final × 3.5 × weight_kg / 200) × minutes_per_session
      MET_final = MET_base × intensity_multiplier
    """
    resolved_activity_types = activity_type or activity_types

    # Sedentary case
    if _has_sedentary_activity(resolved_activity_types):
        return bmr * 1.2

    # If no sessions/minutes provided, fall back to legacy activity_level multiplier
    if sessions_per_week is None or minutes_per_session is None:
        return bmr * calculate_activity_multiplier(
            activity_level=activity_level,
            activity_type=activity_type,
            activity_types=activity_types,
            sessions_per_week=sessions_per_week,
            minutes_per_session=minutes_per_session,
            workout_style=workout_style,
            intensity=intensity,
            sub_activity=sub_activity,
        )

    # MET-based calculation
    # Try to get MET from sub_activity first, then from activity_type
    met_base = None
    if sub_activity:
        # Extract activity name from sub-activity format (e.g., "sports:pickleball")
        activity_name = sub_activity.split(":")[-1] if ":" in sub_activity else sub_activity
        met_base = lookup_activity_met(activity_name)

    # If not found, try main activity types
    if met_base is None and resolved_activity_types:
        for act_type in resolved_activity_types:
            if act_type != "sedentary" and not act_type.startswith("sub:"):
                met_base = lookup_activity_met(act_type)
                if met_base is not None:
                    break

    # Default MET for unknown activities
    if met_base is None:
        met_base = 5.5  # Default mixed activity

    # Get intensity
    resolved_intensity = intensity or workout_style or "moderate"
    if resolved_intensity not in INTENSITY_MULTIPLIERS:
        # Map legacy workout_style to intensity
        resolved_intensity = LEGACY_WORKOUT_STYLE_FACTORS.get(resolved_intensity, "moderate")
        if resolved_intensity not in INTENSITY_MULTIPLIERS:
            resolved_intensity = "moderate"

    # Use MET calculation engine
    result = calculate_activity_tdee(
        bmr=bmr,
        weight_kg=weight_kg,
        met_base=met_base,
        intensity=resolved_intensity,
        sessions_per_week=sessions_per_week,
        minutes_per_session=minutes_per_session,
        source="local",
    )

    return result["tdee"]


def _has_sedentary_activity(activity_types: list[str] | None) -> bool:
    return bool(activity_types and "sedentary" in activity_types)


def _get_intensity_factor(value: str | None) -> float:
    normalized = str(value or "moderate")
    if normalized in INTENSITY_FACTORS:
        return INTENSITY_FACTORS[normalized]
    return LEGACY_WORKOUT_STYLE_FACTORS.get(normalized, INTENSITY_FACTORS["moderate"])


def estimate_tdee_change(old_params: Mapping[str, Any], new_params: Mapping[str, Any]) -> TDEEChangeEstimate:
    bmr = float(new_params.get("bmr") or old_params.get("bmr") or 0)
    weight_kg = float(new_params.get("weight_kg") or old_params.get("weight_kg") or 70)  # ✅ ADDED
    old_activity_types = old_params.get("activity_types") or old_params.get("activity_type")
    new_activity_types = new_params.get("activity_types") or new_params.get("activity_type")
    old_tdee = int(
        round(
            old_params.get("tdee")
            or calculate_tdee(
                bmr,
                weight_kg,  # ✅ ADDED
                old_params.get("activity_level"),
                old_activity_types,
                old_params.get("sessions_per_week"),
                old_params.get("minutes_per_session"),
                old_params.get("workout_style"),
                intensity=old_params.get("intensity"),
                sub_activity=old_params.get("sub_activity"),
            )
        )
    )
    new_tdee = int(
        round(
            new_params.get("tdee")
            or calculate_tdee(
                bmr,
                weight_kg,  # ✅ ADDED
                new_params.get("activity_level"),
                new_activity_types,
                new_params.get("sessions_per_week"),
                new_params.get("minutes_per_session"),
                new_params.get("workout_style"),
                intensity=new_params.get("intensity"),
                sub_activity=new_params.get("sub_activity"),
            )
        )
    )
    difference = new_tdee - old_tdee
    percent_change = round((difference / old_tdee) * 100, 1) if old_tdee else 0.0
    if difference > 0:
        message = f"Chăm chỉ hơn rồi! 🔥 TDEE tăng +{difference} kcal/ngày"
    elif difference < 0:
        message = f"Nhẹ nhàng hơn một chút! 😌 TDEE giảm {difference} kcal/ngày"
    else:
        message = "Không thay đổi gì cả! 👍"
    return TDEEChangeEstimate(
        old_tdee=old_tdee,
        new_tdee=new_tdee,
        difference=difference,
        percent_change=percent_change,
        message=message,
    )


def get_max_safe_weekly_rate_kg(goal: str | UserGoal, current_weight_kg: float) -> float:
    goal_value = _enum_value(goal)
    if goal_value == UserGoal.LOSE_WEIGHT.value:
        return min(1.0, 0.01 * current_weight_kg)
    if goal_value == UserGoal.GAIN_MUSCLE.value:
        return 0.005 * current_weight_kg
    return 0.0


def resolve_weekly_rate(
    goal: str | UserGoal,
    current_weight_kg: float,
    target_weight_kg: float | None = None,
    target_date: date | None = None,
    weekly_rate_kg: float | None = None,
    calculated_at: date | None = None,
) -> WeeklyRateResult:
    today = calculated_at or date.today()
    goal_value = _enum_value(goal)
    safe_current = float(current_weight_kg) if (current_weight_kg is not None and float(current_weight_kg) > 0) else 65.0
    max_safe_rate = get_max_safe_weekly_rate_kg(goal, safe_current)

    if goal_value == UserGoal.MAINTAIN.value or max_safe_rate <= 0:
        return WeeklyRateResult(weekly_rate_kg=0.0, is_feasible=True, suggested_target_date=None)

    weight_delta = abs((target_weight_kg or safe_current) - safe_current)
    requested_rate = abs(weekly_rate_kg or 0.0)

    if target_date and weight_delta > 0:
        days_available = max((target_date - today).days, 1)
        requested_rate = weight_delta / (days_available / 7)

    if requested_rate <= 0:
        requested_rate = max_safe_rate

    is_feasible = requested_rate <= max_safe_rate
    resolved_rate = min(requested_rate, max_safe_rate)
    suggested_target_date = None

    if not is_feasible and weight_delta > 0 and resolved_rate > 0:
        suggested_target_date = today + timedelta(days=ceil((weight_delta / resolved_rate) * 7))

    return WeeklyRateResult(
        weekly_rate_kg=round(resolved_rate, 3),
        is_feasible=is_feasible,
        suggested_target_date=suggested_target_date,
    )


def calculate_daily_calorie_goal(
    tdee: float,
    goal: str | UserGoal,
    weekly_rate_kg: float,
    gender: str | Gender,
) -> int:
    goal_value = _enum_value(goal)
    daily_adjustment = (weekly_rate_kg * KCAL_PER_KG_FAT) / 7

    if goal_value == UserGoal.LOSE_WEIGHT.value:
        calories = tdee - daily_adjustment
    elif goal_value == UserGoal.GAIN_MUSCLE.value:
        calories = tdee + daily_adjustment
    else:
        calories = tdee

    floor = FEMALE_MIN_CALORIES if _enum_value(gender) == Gender.FEMALE.value else MALE_OTHER_MIN_CALORIES
    return int(round(max(calories, floor)))


def calculate_macros(calories: int, weight_kg: float, goal: str | UserGoal) -> MacroResult:
    safe_weight = float(weight_kg) if (weight_kg is not None and float(weight_kg) > 0) else 65.0
    protein_multiplier = 1.8 if _enum_value(goal) == UserGoal.MAINTAIN.value else 2.2
    protein_g = int(round(safe_weight * protein_multiplier))
    fat_g = int(round((calories * FAT_CALORIE_RATIO) / 9))
    carb_g = int(round(max(calories - protein_g * 4 - fat_g * 9, 0) / 4))
    return MacroResult(protein_g=protein_g, fat_g=fat_g, carb_g=carb_g)


def get_recommended_calorie_floor(
    gender: str | Gender | None = None,
    weight_kg: float | None = None,
    height_cm: float | None = None,
    age: int | None = None,
) -> int:
    base_floor = FEMALE_MIN_CALORIES if gender and _enum_value(gender) == Gender.FEMALE.value else MALE_OTHER_MIN_CALORIES
    if weight_kg and height_cm and float(weight_kg) > 0 and float(height_cm) > 0:
        bmr = calculate_bmr(gender=gender, weight_kg=weight_kg, height_cm=height_cm, age=age)
        return max(base_floor, int(round(bmr * 0.8)))
    return base_floor


def evaluate_calorie_safety(
    daily_calories: int,
    tdee: float,
    gender: str | Gender | None = None,
    weight_kg: float | None = None,
    height_cm: float | None = None,
    age: int | None = None,
    goal: str | UserGoal | None = None,
    target_date: date | None = None,
    target_weight_kg: float | None = None,
    locale: str = "en",
) -> CalorieSafetyEvaluation:
    floor = get_recommended_calorie_floor(gender, weight_kg, height_cm, age)
    warnings: list[str] = []
    is_safe = True
    is_underage_weight_loss = False
    is_eating_disorder = False

    if age is not None and age < 18 and goal and _enum_value(goal) == UserGoal.LOSE_WEIGHT.value:
        is_safe = False
        is_underage_weight_loss = True
        warnings.append(get_locale_message("under_18_weight_loss_warning", locale=locale))
    elif age is None and goal and _enum_value(goal) == UserGoal.LOSE_WEIGHT.value:
        warnings.append(get_locale_message("cautious_unspecified_age_warning", locale=locale))

    deficit = tdee - daily_calories
    if deficit > 1000:
        is_safe = False
        deficit_msg = get_locale_message(
            "deficit_too_large_warning",
            locale=locale,
            deficit=round(deficit),
            floor=floor,
        )
        if deficit_msg not in warnings:
            warnings.append(deficit_msg)

    # Evaluate deficit forced by target_date deadline only for weight adjustment goals
    goal_val = _enum_value(goal) if goal else None
    is_weight_goal = goal_val in {
        UserGoal.LOSE_WEIGHT.value,
        UserGoal.GAIN_MUSCLE.value,
        "lose_weight",
        "gain_weight",
        "gain_muscle",
    }
    if is_weight_goal and target_date and target_weight_kg is not None and weight_kg is not None and abs(weight_kg - target_weight_kg) > 0.1:
        today_utc7 = datetime.now(APP_TIMEZONE).date()
        days_to_target = (target_date - today_utc7).days
        if days_to_target <= 0:
            is_safe = False
            expired_msg = get_locale_message("target_date_expired_warning", locale=locale)
            if expired_msg not in warnings:
                warnings.append(expired_msg)
        elif weight_kg > target_weight_kg:
            deadline_deficit = ((weight_kg - target_weight_kg) * KCAL_PER_KG_FAT) / days_to_target
            if deadline_deficit > 1000:
                is_safe = False
                deadline_deficit_msg = get_locale_message(
                    "deficit_too_large_warning",
                    locale=locale,
                    deficit=round(deadline_deficit),
                    floor=floor,
                )
                if deadline_deficit_msg not in warnings:
                    warnings.append(deadline_deficit_msg)

    if daily_calories < 1200 or daily_calories < floor:
        is_safe = False
        warnings.append(
            get_locale_message(
                "calorie_below_floor_warning",
                locale=locale,
                calories=daily_calories,
                floor=floor,
            )
        )

    return CalorieSafetyEvaluation(
        is_safe=is_safe,
        warnings=warnings,
        recommended_floor=floor,
        is_underage_weight_loss=is_underage_weight_loss,
        is_eating_disorder=is_eating_disorder,
        specialist_referral_suggested=is_underage_weight_loss or is_eating_disorder or (not is_safe),
    )


def calculate_weight_goal(
    gender: str | Gender | None = None,
    weight_kg: float | None = None,
    height_cm: float | None = None,
    age: int | None = None,
    goal: str | UserGoal | None = None,
    activity_level: str | ActivityLevel | None = None,
    activity_type: list[str] | None = None,
    sessions_per_week: int | None = None,
    minutes_per_session: int | None = None,
    workout_style: str | None = None,
    target_weight_kg: float | None = None,
    target_date: date | None = None,
    weekly_rate_kg: float | None = None,
    calculated_at: date | None = None,
    activity_types: list[str] | None = None,
    intensity: str | None = None,
    sub_activity: str | None = None,
    locale: str = "en",
) -> WeightGoalCalculation:
    is_provisional = (
        weight_kg is None
        or height_cm is None
        or age is None
        or gender is None
        or float(weight_kg or 0) <= 0
        or float(height_cm or 0) <= 0
    )

    safe_weight = float(weight_kg) if (weight_kg is not None and float(weight_kg) > 0) else 65.0
    safe_height = float(height_cm) if (height_cm is not None and float(height_cm) > 0) else 165.0
    safe_age = int(age) if (age is not None and int(age) > 0) else 30
    safe_goal = goal or UserGoal.MAINTAIN
    safe_activity = activity_level or ActivityLevel.MODERATE

    bmr = calculate_bmr(gender, safe_weight, safe_height, safe_age)
    tdee = calculate_tdee(
        bmr,
        safe_weight,
        activity_level=safe_activity,
        activity_type=activity_type,
        sessions_per_week=sessions_per_week,
        minutes_per_session=minutes_per_session,
        workout_style=workout_style,
        activity_types=activity_types,
        intensity=intensity,
        sub_activity=sub_activity,
    )
    rate = resolve_weekly_rate(
        goal=safe_goal,
        current_weight_kg=safe_weight,
        target_weight_kg=target_weight_kg,
        target_date=target_date,
        weekly_rate_kg=weekly_rate_kg,
        calculated_at=calculated_at,
    )
    daily_calorie_goal = calculate_daily_calorie_goal(tdee, safe_goal, rate.weekly_rate_kg, gender or Gender.OTHER)
    macros = calculate_macros(daily_calorie_goal, safe_weight, safe_goal)

    safety = evaluate_calorie_safety(
        daily_calories=daily_calorie_goal,
        tdee=tdee,
        gender=gender,
        weight_kg=safe_weight,
        height_cm=safe_height,
        age=safe_age,
        goal=safe_goal,
        target_date=target_date,
        target_weight_kg=target_weight_kg,
        locale=locale,
    )

    warnings = list(safety.warnings)
    if is_provisional:
        provisional_msg = get_locale_message("provisional_goal_notice", locale=locale)
        if provisional_msg not in warnings:
            warnings.append(provisional_msg)

    warning_message = " ".join(warnings) if warnings else None

    return WeightGoalCalculation(
        bmr=round(bmr, 1),
        tdee=round(tdee, 1),
        daily_calorie_goal=daily_calorie_goal,
        protein_g=macros.protein_g,
        fat_g=macros.fat_g,
        carb_g=macros.carb_g,
        weekly_rate_kg=rate.weekly_rate_kg,
        is_feasible=rate.is_feasible,
        suggested_target_date=rate.suggested_target_date,
        warning_message=warning_message,
        warnings=warnings,
        recommended_floor=safety.recommended_floor,
        is_provisional=is_provisional,
    )
