import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'onboarding_models.dart';

/// Exact port of `mobile/constants/metCatalog.ts`.
///
/// Simplified client-side mappings for instant live preview; backend
/// `activity_calculator.py` remains the authoritative source of truth.
const Map<String, double> kMetCatalog = <String, double>{
  'walking': 3.5,
  'đi bộ': 3.5,
  'running': 8.0,
  'chạy bộ': 8.0,
  'gym': 4.5,
  'strength': 4.5,
  'tạ': 4.5,
  'cycling': 5.5,
  'đạp xe': 5.5,
  'swimming': 6.0,
  'bơi': 6.0,
  'yoga': 3.0,
  'pilates': 3.0,
  'football': 7.0,
  'bóng đá': 7.0,
  'soccer': 7.0,
  'basketball': 6.5,
  'bóng rổ': 6.5,
  'badminton': 5.5,
  'cầu lông': 5.5,
  'pickleball': 4.5,
  'volleyball': 4.0,
  'bóng chuyền': 4.0,
  'table_tennis': 4.0,
  'table tennis': 4.0,
  'bóng bàn': 4.0,
  'boxing': 8.0,
  'muay_thai': 8.0,
  'muay thai': 8.0,
  'judo': 7.5,
  'taekwondo': 7.5,
  'jiu_jitsu': 7.5,
  'bjj': 7.5,
  'jiu-jitsu': 7.5,
  'home_workout': 5.0,
  'calisthenics': 5.0,
  'hiit': 5.0,
  'home workout': 5.0,
  'sedentary': 0.0,
};

const double kDefaultActivityMet = 5.5;
const double kMaxWeeklyLossKg = 1.0;
const double kMaxWeeklyGainKg = 0.5;
const List<int> kWorkoutMinuteOptions = <int>[30, 60, 90, 120, 150];
const List<double> kWeeklyRateOptions = <double>[0.25, 0.5, 0.75, 1.0];

enum WorkoutStyle {
  light('light', 0.75),
  moderate('moderate', 1.0),
  hard('hard', 1.3),
  intense('intense', 1.6);

  const WorkoutStyle(this.wireValue, this.multiplier);
  final String wireValue;
  final double multiplier;
}

const Map<String, double> kIntensityMultipliers = <String, double>{
  'light': 0.75,
  'moderate': 1.0,
  'hard': 1.3,
  'intense': 1.6,
};

/// Returns the base MET for a single activity key, `sub:...` key, or list.
double getActivityMet({String? subActivity, List<String>? activityTypes}) {
  if (subActivity != null && subActivity.trim().isNotEmpty) {
    final normalized = subActivity
        .trim()
        .toLowerCase()
        .replaceFirst(RegExp(r'^sub:(?:sports|martial_arts):'), '')
        .replaceFirst(RegExp(r'^(?:sports|martial_arts):'), '');
    final subMet = kMetCatalog[normalized];
    if (subMet != null) return subMet;
  }

  final types = activityTypes ?? const <String>[];
  final mainActivity = types.cast<String?>().firstWhere(
    (type) => type != null && type != 'sedentary' && !type.startsWith('sub:'),
    orElse: () => null,
  );
  if (mainActivity == null) return 0.0;
  return kMetCatalog[mainActivity.toLowerCase()] ?? kDefaultActivityMet;
}

@immutable
class ActivityHabitInfo {
  const ActivityHabitInfo({
    this.activityTypes = const <String>['walking'],
    this.subActivity,
    this.sessionsPerWeek = 3,
    this.minutesPerSession = 60,
    this.workoutStyle = WorkoutStyle.moderate,
  });

  final List<String> activityTypes;
  final String? subActivity;
  final int sessionsPerWeek;
  final int minutesPerSession;
  final WorkoutStyle workoutStyle;

  bool get isSedentary => activityTypes.contains('sedentary');

  int get weeklyMinutes =>
      isSedentary ? 0 : sessionsPerWeek * minutesPerSession;

  List<String> toWireActivityTypes() {
    final cleaned = activityTypes
        .where((item) => !item.startsWith('sub:'))
        .toList();
    if (subActivity != null && subActivity!.trim().isNotEmpty) {
      final raw = subActivity!.trim();
      cleaned.add(raw.startsWith('sub:') ? raw : 'sub:$raw');
    }
    return cleaned;
  }

  ActivityHabitInfo copyWith({
    List<String>? activityTypes,
    Object? subActivity = _unset,
    int? sessionsPerWeek,
    int? minutesPerSession,
    WorkoutStyle? workoutStyle,
  }) {
    return ActivityHabitInfo(
      activityTypes: activityTypes ?? this.activityTypes,
      subActivity: identical(subActivity, _unset)
          ? this.subActivity
          : subActivity as String?,
      sessionsPerWeek: sessionsPerWeek ?? this.sessionsPerWeek,
      minutesPerSession: minutesPerSession ?? this.minutesPerSession,
      workoutStyle: workoutStyle ?? this.workoutStyle,
    );
  }
}

const Object _unset = Object();

/// Mifflin-St Jeor preview BMR matching `ActivityHabitPicker.tsx`.
double? calculatePreviewBmr({
  required UserGender gender,
  required double? weightKg,
  required double? heightCm,
  required int? age,
}) {
  if (weightKg == null ||
      heightCm == null ||
      age == null ||
      weightKg <= 0 ||
      heightCm <= 0 ||
      age <= 0) {
    return null;
  }
  final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
  return switch (gender) {
    UserGender.male => base + 5,
    UserGender.female => base - 161,
    UserGender.other => base - 78,
  };
}

/// Maps weekly workout minutes to backend `ActivityLevel`.
ActivityLevel getActivityLevelFromInfo(ActivityHabitInfo info) {
  if (info.isSedentary) return ActivityLevel.sedentary;
  final weeklyMinutes = info.weeklyMinutes;
  if (weeklyMinutes < 60) return ActivityLevel.sedentary;
  if (weeklyMinutes < 150) return ActivityLevel.light;
  if (weeklyMinutes < 300) return ActivityLevel.moderate;
  if (weeklyMinutes <= 420) return ActivityLevel.active;
  return ActivityLevel.veryActive;
}

@immutable
class TdeeBreakdown {
  const TdeeBreakdown({
    required this.bmr,
    required this.baselineSedentary,
    required this.eeeDaily,
    required this.tdee,
    required this.metFinal,
    required this.level,
  });

  final double bmr;
  final double baselineSedentary;
  final double eeeDaily;
  final double tdee;
  final double metFinal;
  final ActivityLevel level;
}

/// Exact MET-based TDEE formula ported from `ActivityHabitPicker.tsx:259-288`.
///
/// `TDEE = (BMR * 1.2) + EEE_daily`, where
/// `EEE_daily = ((MET_base * intensity * 3.5 * weight_kg / 200) * minutes * sessions) / 7`.
TdeeBreakdown estimateActivityTdee({
  required double bmr,
  required double weightKg,
  required ActivityHabitInfo info,
}) {
  final baseline = bmr * 1.2;
  final level = getActivityLevelFromInfo(info);
  if (info.isSedentary) {
    return TdeeBreakdown(
      bmr: bmr,
      baselineSedentary: baseline,
      eeeDaily: 0,
      tdee: baseline,
      metFinal: 0,
      level: ActivityLevel.sedentary,
    );
  }

  final metBase = getActivityMet(
    subActivity: info.subActivity,
    activityTypes: info.activityTypes,
  );
  final metFinal = metBase * info.workoutStyle.multiplier;
  final caloriesPerSession =
      (metFinal * 3.5 * weightKg / 200.0) * info.minutesPerSession;
  final eeeDaily = (caloriesPerSession * info.sessionsPerWeek) / 7.0;

  return TdeeBreakdown(
    bmr: bmr,
    baselineSedentary: baseline,
    eeeDaily: eeeDaily,
    tdee: baseline + eeeDaily,
    metFinal: metFinal,
    level: level,
  );
}

enum DeadlineValidationStatus { safe, warning, danger }

@immutable
class DeadlineValidationResult {
  const DeadlineValidationResult({
    required this.status,
    required this.minWeeks,
    required this.minDateIso,
    required this.actualWeeks,
    required this.actualRate,
    required this.deltaKg,
    required this.maxWeeklyRate,
    required this.requestedWeeklyRate,
  });

  final DeadlineValidationStatus status;
  final int minWeeks;
  final String minDateIso;
  final double actualWeeks;
  final double actualRate;
  final double deltaKg;
  final double maxWeeklyRate;
  final double requestedWeeklyRate;
}

double getSuggestedWeeklyRate(double? targetWeightKg, double currentWeightKg) {
  final delta = ((targetWeightKg ?? currentWeightKg) - currentWeightKg).abs();
  final safeRate = (delta / 10.0).clamp(0.25, 1.0);
  return (safeRate * 100).round() / 100.0;
}

/// Exact port of `validateTargetDeadline` from `mobile/app/(auth)/onboarding.tsx`.
DeadlineValidationResult? validateTargetDeadline({
  required double? currentWeightKg,
  required double? targetWeightKg,
  required double weeklyRate,
  required DateTime targetDate,
  required UserGoal goal,
  DateTime? todayOverride,
}) {
  if (goal == UserGoal.maintain ||
      currentWeightKg == null ||
      targetWeightKg == null ||
      weeklyRate <= 0) {
    return null;
  }

  final delta = (targetWeightKg - currentWeightKg).abs();
  if (delta <= 0) return null;

  final baseToday = todayOverride ?? DateTime.now();
  final today = DateTime(baseToday.year, baseToday.month, baseToday.day);
  final selected = DateTime(targetDate.year, targetDate.month, targetDate.day);

  final minWeeks = math.max((delta / weeklyRate).ceil(), 1);
  final minDate = today.add(Duration(days: minWeeks * 7));
  final daysAvailable = math.max(selected.difference(today).inDays, 0);
  final actualWeeks = daysAvailable / 7.0;
  final actualRate = actualWeeks > 0 ? delta / actualWeeks : delta;
  final maxWeeklyRate =
      (goal == UserGoal.gainMuscle || targetWeightKg > currentWeightKg)
      ? kMaxWeeklyGainKg
      : kMaxWeeklyLossKg;

  final minDateIso =
      '${minDate.year.toString().padLeft(4, '0')}-${minDate.month.toString().padLeft(2, '0')}-${minDate.day.toString().padLeft(2, '0')}';

  DeadlineValidationStatus status = DeadlineValidationStatus.safe;
  if (selected.isBefore(minDate)) {
    status = DeadlineValidationStatus.danger;
  } else if (actualRate > maxWeeklyRate) {
    status = actualRate <= maxWeeklyRate * 1.5
        ? DeadlineValidationStatus.warning
        : DeadlineValidationStatus.danger;
  }

  return DeadlineValidationResult(
    status: status,
    minWeeks: minWeeks,
    minDateIso: minDateIso,
    actualWeeks: actualWeeks,
    actualRate: actualRate,
    deltaKg: delta,
    maxWeeklyRate: maxWeeklyRate,
    requestedWeeklyRate: weeklyRate,
  );
}

/// Computes a client-side fallback [WeightGoalSnapshot] matching backend
/// macro proportions (`30% P / 40% C / 30% F` around target calories).
WeightGoalSnapshot buildPreviewWeightGoalSnapshot({
  required double bmr,
  required double tdee,
  required UserGoal goal,
  required double weeklyRateKg,
  bool isFeasible = true,
  String? suggestedTargetDate,
}) {
  final dailyAdjustment = switch (goal) {
    UserGoal.loseWeight => -(weeklyRateKg * 7700 / 7.0),
    UserGoal.gainMuscle => weeklyRateKg * 7700 / 7.0,
    UserGoal.maintain => 0.0,
  };
  final rawTarget = tdee + dailyAdjustment;
  final dailyCalorieGoal = math.max(1200, rawTarget.round());
  final proteinG = ((dailyCalorieGoal * 0.28) / 4.0).round();
  final fatG = ((dailyCalorieGoal * 0.27) / 9.0).round();
  final carbG = math.max(
    0,
    ((dailyCalorieGoal - proteinG * 4 - fatG * 9) / 4.0).round(),
  );

  return WeightGoalSnapshot(
    bmr: bmr.roundToDouble(),
    tdee: tdee.roundToDouble(),
    dailyCalorieGoal: dailyCalorieGoal,
    proteinG: proteinG,
    carbG: carbG,
    fatG: fatG,
    weeklyRateKg: goal == UserGoal.maintain ? 0 : weeklyRateKg,
    isFeasible: isFeasible,
    suggestedTargetDate: suggestedTargetDate,
  );
}
