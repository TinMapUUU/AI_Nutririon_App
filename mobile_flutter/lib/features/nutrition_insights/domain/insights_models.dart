import 'package:flutter/foundation.dart';

import '../../../core/errors/app_failure.dart';

enum InsightsRange {
  days7(7, false),
  days30(30, true),
  days90(90, true);

  const InsightsRange(this.days, this.isPremium);

  final int days;
  final bool isPremium;
}

/// Mirrors `backend/app/schemas/nutrition.py::TrendDayPoint` (zero water fields).
@immutable
class TrendDayPointModel {
  const TrendDayPointModel({
    required this.dateIso,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.goalHit,
    this.calorieGoal,
  });

  factory TrendDayPointModel.fromJson(Map<String, dynamic> json) {
    return TrendDayPointModel(
      dateIso: (json['date'] as String?) ?? '',
      calories: _asDouble(json['calories']),
      calorieGoal: _asNullableInt(json['calorie_goal']),
      proteinG: _asDouble(json['protein_g']),
      carbsG: _asDouble(json['carbs_g']),
      fatG: _asDouble(json['fat_g']),
      goalHit: (json['goal_hit'] as bool?) ?? false,
    );
  }

  final String dateIso;
  final double calories;
  final int? calorieGoal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final bool goalHit;
}

/// Mirrors `backend/app/schemas/nutrition.py::NutritionTrendsResponse`.
@immutable
class NutritionTrendsModel {
  const NutritionTrendsModel({
    required this.fromDateIso,
    required this.toDateIso,
    required this.timezone,
    required this.days,
  });

  factory NutritionTrendsModel.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'];
    final days = rawDays is List<Object?>
        ? rawDays
              .whereType<Map<Object?, Object?>>()
              .map(
                (entry) => TrendDayPointModel.fromJson(
                  Map<String, dynamic>.from(
                    entry.map((k, v) => MapEntry<String, dynamic>('$k', v)),
                  ),
                ),
              )
              .toList(growable: false)
        : const <TrendDayPointModel>[];

    return NutritionTrendsModel(
      fromDateIso: (json['from'] as String?) ?? '',
      toDateIso: (json['to'] as String?) ?? '',
      timezone: (json['timezone'] as String?) ?? 'Asia/Ho_Chi_Minh',
      days: days,
    );
  }

  final String fromDateIso;
  final String toDateIso;
  final String timezone;
  final List<TrendDayPointModel> days;

  List<TrendDayPointModel> get loggedDays =>
      days.where((d) => d.calories > 0).toList(growable: false);

  int get loggedDaysCount => loggedDays.length;

  double get avgCalories {
    if (loggedDays.isEmpty) return 0;
    return loggedDays.fold<double>(0, (s, d) => s + d.calories) /
        loggedDays.length;
  }

  double get avgProteinG {
    if (loggedDays.isEmpty) return 0;
    return loggedDays.fold<double>(0, (s, d) => s + d.proteinG) /
        loggedDays.length;
  }

  double get avgCarbsG {
    if (loggedDays.isEmpty) return 0;
    return loggedDays.fold<double>(0, (s, d) => s + d.carbsG) /
        loggedDays.length;
  }

  double get avgFatG {
    if (loggedDays.isEmpty) return 0;
    return loggedDays.fold<double>(0, (s, d) => s + d.fatG) / loggedDays.length;
  }

  int get goalHitDays => days.where((d) => d.goalHit).length;

  int get adherencePercent => loggedDays.isEmpty
      ? 0
      : ((goalHitDays / loggedDays.length) * 100).round();

  int? get referenceCalorieGoal {
    for (final day in days.reversed) {
      if (day.calorieGoal != null && day.calorieGoal! > 0) {
        return day.calorieGoal;
      }
    }
    return null;
  }
}

/// Mirrors `backend/app/schemas/nutrition.py::WeeklyNutritionReport`.
@immutable
class WeeklyReportModel {
  const WeeklyReportModel({
    required this.weekStartIso,
    required this.weekEndIso,
    required this.daysLogged,
    required this.averageCalories,
    required this.averageProteinG,
    required this.averageCarbsG,
    required this.averageFatG,
    required this.averageFiberG,
    required this.daysWithinCalorieTarget,
    required this.micronutrientCoverageRatio,
    required this.note,
  });

  factory WeeklyReportModel.fromJson(Map<String, dynamic> json) {
    return WeeklyReportModel(
      weekStartIso: (json['week_start'] as String?) ?? '',
      weekEndIso: (json['week_end'] as String?) ?? '',
      daysLogged: _asNullableInt(json['days_logged']) ?? 0,
      averageCalories: _asDouble(json['average_calories']),
      averageProteinG: _asDouble(json['average_protein_g']),
      averageCarbsG: _asDouble(json['average_carbs_g']),
      averageFatG: _asDouble(json['average_fat_g']),
      averageFiberG: _asDouble(json['average_fiber_g']),
      daysWithinCalorieTarget:
          _asNullableInt(json['days_within_calorie_target']) ?? 0,
      micronutrientCoverageRatio: _asDouble(
        json['micronutrient_coverage_ratio'],
      ).clamp(0.0, 1.0),
      note: (json['note'] as String?) ?? '',
    );
  }

  final String weekStartIso;
  final String weekEndIso;
  final int daysLogged;
  final double averageCalories;
  final double averageProteinG;
  final double averageCarbsG;
  final double averageFatG;
  final double averageFiberG;
  final int daysWithinCalorieTarget;
  final double micronutrientCoverageRatio;
  final String note;
}

@immutable
class InsightsState {
  const InsightsState({
    this.selectedRange = InsightsRange.days7,
    this.trends,
    this.weeklyReport,
    this.isLoading = false,
    this.isPremiumLocked = false,
    this.errorFailure,
  });

  final InsightsRange selectedRange;
  final NutritionTrendsModel? trends;
  final WeeklyReportModel? weeklyReport;
  final bool isLoading;
  final bool isPremiumLocked;
  final AppFailure? errorFailure;

  InsightsState copyWith({
    InsightsRange? selectedRange,
    Object? trends = _unset,
    Object? weeklyReport = _unset,
    bool? isLoading,
    bool? isPremiumLocked,
    Object? errorFailure = _unset,
  }) {
    return InsightsState(
      selectedRange: selectedRange ?? this.selectedRange,
      trends: identical(trends, _unset)
          ? this.trends
          : trends as NutritionTrendsModel?,
      weeklyReport: identical(weeklyReport, _unset)
          ? this.weeklyReport
          : weeklyReport as WeeklyReportModel?,
      isLoading: isLoading ?? this.isLoading,
      isPremiumLocked: isPremiumLocked ?? this.isPremiumLocked,
      errorFailure: identical(errorFailure, _unset)
          ? this.errorFailure
          : errorFailure as AppFailure?,
    );
  }
}

const Object _unset = Object();

double _asDouble(Object? raw) {
  if (raw is double) return raw.isFinite ? raw : 0;
  if (raw is int) return raw.toDouble();
  if (raw is String) {
    final parsed = double.tryParse(raw);
    return parsed != null && parsed.isFinite ? parsed : 0;
  }
  return 0;
}

int? _asNullableInt(Object? raw) {
  if (raw is int) return raw;
  if (raw is double && raw.isFinite) return raw.round();
  if (raw is String) {
    final parsed = num.tryParse(raw);
    return parsed != null && parsed.isFinite ? parsed.round() : null;
  }
  return null;
}
