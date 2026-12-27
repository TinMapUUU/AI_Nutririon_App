import 'package:flutter/foundation.dart';

import '../../../core/errors/app_failure.dart';

enum MealType {
  breakfast('breakfast'),
  lunch('lunch'),
  dinner('dinner'),
  snack('snack');

  const MealType(this.wireValue);
  final String wireValue;

  static MealType parse(String? raw) {
    for (final value in MealType.values) {
      if (value.wireValue == raw) return value;
    }
    return MealType.snack;
  }
}

@immutable
class FoodLogEntryModel {
  const FoodLogEntryModel({
    required this.id,
    required this.mealType,
    required this.caloriesTotal,
    required this.proteinTotalG,
    required this.carbsTotalG,
    required this.fatTotalG,
    required this.quantityG,
    required this.loggedAt,
    this.displayName,
    this.foodId,
    this.recipeId,
    this.note,
  });

  factory FoodLogEntryModel.fromJson(Map<String, dynamic> json) {
    final foodMap = _asMap(json['food']);
    final recipeMap = _asMap(json['recipe']);
    final name =
        (foodMap?['name_vi'] as String?) ??
        (foodMap?['name'] as String?) ??
        (foodMap?['name_en'] as String?) ??
        (recipeMap?['title'] as String?) ??
        (recipeMap?['name'] as String?);
    return FoodLogEntryModel(
      id: (json['id'] as String?) ?? '',
      mealType: MealType.parse(json['meal_type'] as String?),
      caloriesTotal: _asDouble(json['calories_total']),
      proteinTotalG: _asDouble(json['protein_total_g']),
      carbsTotalG: _asDouble(json['carbs_total_g']),
      fatTotalG: _asDouble(json['fat_total_g']),
      quantityG: _asDouble(json['quantity_g']),
      loggedAt: (json['logged_at'] as String?) ?? '',
      displayName: name,
      foodId: json['food_id'] as String?,
      recipeId: json['recipe_id'] as String?,
      note: json['note'] as String?,
    );
  }

  final String id;
  final MealType mealType;
  final double caloriesTotal;
  final double proteinTotalG;
  final double carbsTotalG;
  final double fatTotalG;
  final double quantityG;
  final String loggedAt;
  final String? displayName;
  final String? foodId;
  final String? recipeId;
  final String? note;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'meal_type': mealType.wireValue,
    'calories_total': caloriesTotal,
    'protein_total_g': proteinTotalG,
    'carbs_total_g': carbsTotalG,
    'fat_total_g': fatTotalG,
    'quantity_g': quantityG,
    'logged_at': loggedAt,
    if (foodId != null) 'food_id': foodId,
    if (recipeId != null) 'recipe_id': recipeId,
    if (note != null) 'note': note,
    if (displayName != null) 'food': <String, dynamic>{'name': displayName},
  };
}

/// Mirrors `backend/app/schemas/food_log.py::DailySummary`.
@immutable
class DailySummaryModel {
  const DailySummaryModel({
    required this.dateIso,
    required this.totalCalories,
    required this.totalProteinG,
    required this.totalCarbsG,
    required this.totalFatG,
    this.totalFiberG = 0,
    this.calorieGoal,
    this.proteinGoalG,
    this.carbsGoalG,
    this.fatGoalG,
    this.remainingCalories,
    this.logs = const <FoodLogEntryModel>[],
  });

  factory DailySummaryModel.empty(
    String dateIso, {
    int? calorieGoal,
    int? proteinGoalG,
    int? carbsGoalG,
    int? fatGoalG,
  }) => DailySummaryModel(
    dateIso: dateIso,
    totalCalories: 0,
    totalProteinG: 0,
    totalCarbsG: 0,
    totalFatG: 0,
    calorieGoal: calorieGoal,
    proteinGoalG: proteinGoalG,
    carbsGoalG: carbsGoalG,
    fatGoalG: fatGoalG,
    remainingCalories: calorieGoal?.toDouble(),
  );

  factory DailySummaryModel.fromJson(Map<String, dynamic> json) {
    final rawLogs = json['logs'];
    final logs = rawLogs is List<Object?>
        ? rawLogs
              .whereType<Map<Object?, Object?>>()
              .map(
                (item) => FoodLogEntryModel.fromJson(
                  Map<String, dynamic>.from(
                    item.map((k, v) => MapEntry<String, dynamic>('$k', v)),
                  ),
                ),
              )
              .toList(growable: false)
        : const <FoodLogEntryModel>[];

    return DailySummaryModel(
      dateIso: (json['date'] as String?) ?? '',
      totalCalories: _asDouble(json['total_calories']),
      totalProteinG: _asDouble(json['total_protein_g']),
      totalCarbsG: _asDouble(json['total_carbs_g']),
      totalFatG: _asDouble(json['total_fat_g']),
      totalFiberG: _asDouble(json['total_fiber_g']),
      calorieGoal: _asNullableInt(json['calorie_goal']),
      proteinGoalG: _asNullableInt(json['protein_goal_g']),
      carbsGoalG: _asNullableInt(json['carbs_goal_g']),
      fatGoalG: _asNullableInt(json['fat_goal_g']),
      remainingCalories: _asNullableDouble(json['remaining_calories']),
      logs: logs,
    );
  }

  final String dateIso;
  final double totalCalories;
  final double totalProteinG;
  final double totalCarbsG;
  final double totalFatG;
  final double totalFiberG;
  final int? calorieGoal;
  final int? proteinGoalG;
  final int? carbsGoalG;
  final int? fatGoalG;
  final double? remainingCalories;
  final List<FoodLogEntryModel> logs;

  double caloriesForMeal(MealType type) {
    var total = 0.0;
    for (final entry in logs) {
      if (entry.mealType == type) {
        total += entry.caloriesTotal;
      }
    }
    return total;
  }

  int countForMeal(MealType type) =>
      logs.where((entry) => entry.mealType == type).length;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'date': dateIso,
    'total_calories': totalCalories,
    'total_protein_g': totalProteinG,
    'total_carbs_g': totalCarbsG,
    'total_fat_g': totalFatG,
    'total_fiber_g': totalFiberG,
    'calorie_goal': calorieGoal,
    'protein_goal_g': proteinGoalG,
    'carbs_goal_g': carbsGoalG,
    'fat_goal_g': fatGoalG,
    'remaining_calories': remainingCalories,
    'logs': logs.map((e) => e.toJson()).toList(growable: false),
  };
}

@immutable
class WaterLogEntryModel {
  const WaterLogEntryModel({
    required this.id,
    required this.amountMl,
    required this.loggedAt,
    this.clientRequestId,
    this.pendingSync = false,
  });

  factory WaterLogEntryModel.fromJson(Map<String, dynamic> json) {
    return WaterLogEntryModel(
      id: (json['id'] as String?) ?? '',
      amountMl: _asNullableInt(json['amount_ml']) ?? 0,
      loggedAt: (json['logged_at'] as String?) ?? '',
      clientRequestId: json['client_request_id'] as String?,
    );
  }

  final String id;
  final int amountMl;
  final String loggedAt;
  final String? clientRequestId;
  final bool pendingSync;
}

@immutable
class DailyWaterSummaryModel {
  const DailyWaterSummaryModel({
    required this.dateIso,
    required this.totalMl,
    required this.goalMl,
    this.logs = const <WaterLogEntryModel>[],
  });

  factory DailyWaterSummaryModel.empty(String dateIso, {int goalMl = 2000}) =>
      DailyWaterSummaryModel(dateIso: dateIso, totalMl: 0, goalMl: goalMl);

  factory DailyWaterSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawLogs = json['logs'];
    final logs = rawLogs is List<Object?>
        ? rawLogs
              .whereType<Map<Object?, Object?>>()
              .map(
                (item) => WaterLogEntryModel.fromJson(
                  Map<String, dynamic>.from(
                    item.map((k, v) => MapEntry<String, dynamic>('$k', v)),
                  ),
                ),
              )
              .toList(growable: false)
        : const <WaterLogEntryModel>[];
    return DailyWaterSummaryModel(
      dateIso: (json['date'] as String?) ?? '',
      totalMl: _asNullableInt(json['total_ml']) ?? 0,
      goalMl: _asNullableInt(json['goal_ml']) ?? 2000,
      logs: logs,
    );
  }

  final String dateIso;
  final int totalMl;
  final int goalMl;
  final List<WaterLogEntryModel> logs;

  double get progress => goalMl <= 0 ? 0 : (totalMl / goalMl).clamp(0.0, 1.0);
}

@immutable
class DashboardSummaryResult {
  const DashboardSummaryResult({
    required this.summary,
    required this.isFromCache,
  });

  final DailySummaryModel summary;
  final bool isFromCache;
}

@immutable
class WaterLogWriteResult {
  const WaterLogWriteResult({
    required this.clientRequestId,
    required this.synced,
  });

  final String clientRequestId;
  final bool synced;
}

@immutable
class DashboardState {
  const DashboardState({
    required this.selectedDateIso,
    this.summary,
    this.waterSummary,
    this.isLoading = false,
    this.isRefreshing = false,
    this.isFromCache = false,
    this.pendingWaterCount = 0,
    this.errorFailure,
  });

  final String selectedDateIso;
  final DailySummaryModel? summary;
  final DailyWaterSummaryModel? waterSummary;
  final bool isLoading;
  final bool isRefreshing;
  final bool isFromCache;
  final int pendingWaterCount;
  final AppFailure? errorFailure;

  DashboardState copyWith({
    String? selectedDateIso,
    Object? summary = _unset,
    Object? waterSummary = _unset,
    bool? isLoading,
    bool? isRefreshing,
    bool? isFromCache,
    int? pendingWaterCount,
    Object? errorFailure = _unset,
  }) {
    return DashboardState(
      selectedDateIso: selectedDateIso ?? this.selectedDateIso,
      summary: identical(summary, _unset)
          ? this.summary
          : summary as DailySummaryModel?,
      waterSummary: identical(waterSummary, _unset)
          ? this.waterSummary
          : waterSummary as DailyWaterSummaryModel?,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isFromCache: isFromCache ?? this.isFromCache,
      pendingWaterCount: pendingWaterCount ?? this.pendingWaterCount,
      errorFailure: identical(errorFailure, _unset)
          ? this.errorFailure
          : errorFailure as AppFailure?,
    );
  }
}

const Object _unset = Object();

Map<String, dynamic>? _asMap(Object? raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map<Object?, Object?>) {
    return Map<String, dynamic>.from(
      raw.map((k, v) => MapEntry<String, dynamic>('$k', v)),
    );
  }
  return null;
}

double _asDouble(Object? raw) => _asNullableDouble(raw) ?? 0;

double? _asNullableDouble(Object? raw) {
  if (raw is double) return raw.isFinite ? raw : null;
  if (raw is int) return raw.toDouble();
  if (raw is String) {
    final parsed = double.tryParse(raw);
    return parsed != null && parsed.isFinite ? parsed : null;
  }
  return null;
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
