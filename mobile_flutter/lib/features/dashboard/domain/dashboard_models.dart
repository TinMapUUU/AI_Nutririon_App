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
    this.fiberTotalG,
    this.servingsLogged,
    this.imageUrl,
    this.displayName,
    this.foodId,
    this.recipeId,
    this.note,
    this.vitamins,
    this.minerals,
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
      fiberTotalG: _asNullableDouble(json['fiber_total_g']),
      servingsLogged: _asNullableDouble(json['servings_logged']),
      imageUrl: json['image_url'] as String?,
      quantityG: _asDouble(json['quantity_g']),
      loggedAt: (json['logged_at'] as String?) ?? '',
      displayName: name,
      foodId: json['food_id'] as String?,
      recipeId: json['recipe_id'] as String?,
      note: json['note'] as String?,
      vitamins: _asDoubleMap(json['vitamins']),
      minerals: _asDoubleMap(json['minerals']),
    );
  }

  final String id;
  final MealType mealType;
  final double caloriesTotal;
  final double proteinTotalG;
  final double carbsTotalG;
  final double fatTotalG;
  final double? fiberTotalG;
  final double? servingsLogged;
  final String? imageUrl;
  final double quantityG;
  final String loggedAt;
  final String? displayName;
  final String? foodId;
  final String? recipeId;
  final String? note;
  final Map<String, double>? vitamins;
  final Map<String, double>? minerals;

  bool get isRecipeBacked =>
      recipeId != null || (foodId == null && servingsLogged != null);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'meal_type': mealType.wireValue,
    'calories_total': caloriesTotal,
    'protein_total_g': proteinTotalG,
    'carbs_total_g': carbsTotalG,
    'fat_total_g': fatTotalG,
    if (fiberTotalG != null) 'fiber_total_g': fiberTotalG,
    if (servingsLogged != null) 'servings_logged': servingsLogged,
    if (imageUrl != null) 'image_url': imageUrl,
    'quantity_g': quantityG,
    'logged_at': loggedAt,
    if (foodId != null) 'food_id': foodId,
    if (recipeId != null) 'recipe_id': recipeId,
    if (note != null) 'note': note,
    if (displayName != null) 'food': <String, dynamic>{'name': displayName},
    if (vitamins != null) 'vitamins': vitamins,
    if (minerals != null) 'minerals': minerals,
  };
}

/// Default daily reference goals matching `backend/app/api/v1/food_logs.py`.
const Map<String, double> kDefaultMicronutrientGoals = <String, double>{
  'vitamin_c_mg': 90.0,
  'iron_mg': 18.0,
  'calcium_mg': 1000.0,
  'magnesium_mg': 400.0,
  'zinc_mg': 11.0,
  'potassium_mg': 3500.0,
};

const double kDefaultFiberGoalG = 30.0;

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
    this.totalVitamins,
    this.totalMinerals,
    this.referenceGoals = kDefaultMicronutrientGoals,
    this.micronutrientCoveredLogs = 0,
    this.micronutrientSources = const <String>[],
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

    final parsedGoals = _asDoubleMap(json['reference_goals']);
    final rawSources = json['micronutrient_sources'];
    final sources = rawSources is List<Object?>
        ? rawSources.whereType<String>().toList(growable: false)
        : const <String>[];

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
      totalVitamins: _asDoubleMap(json['total_vitamins']),
      totalMinerals: _asDoubleMap(json['total_minerals']),
      referenceGoals: parsedGoals != null && parsedGoals.isNotEmpty
          ? parsedGoals
          : kDefaultMicronutrientGoals,
      micronutrientCoveredLogs:
          _asNullableInt(json['micronutrient_covered_logs']) ?? 0,
      micronutrientSources: sources,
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
  final Map<String, double>? totalVitamins;
  final Map<String, double>? totalMinerals;
  final Map<String, double> referenceGoals;
  final int micronutrientCoveredLogs;
  final List<String> micronutrientSources;
  final List<FoodLogEntryModel> logs;

  bool get hasMicronutrientData =>
      (totalVitamins?.isNotEmpty ?? false) ||
      (totalMinerals?.isNotEmpty ?? false);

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
    if (totalVitamins != null) 'total_vitamins': totalVitamins,
    if (totalMinerals != null) 'total_minerals': totalMinerals,
    'reference_goals': referenceGoals,
    'micronutrient_covered_logs': micronutrientCoveredLogs,
    'micronutrient_sources': micronutrientSources,
    'logs': logs.map((e) => e.toJson()).toList(growable: false),
  };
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
class DashboardState {
  const DashboardState({
    required this.selectedDateIso,
    this.summary,
    this.isLoading = false,
    this.isRefreshing = false,
    this.isFromCache = false,
    this.errorFailure,
  });

  final String selectedDateIso;
  final DailySummaryModel? summary;
  final bool isLoading;
  final bool isRefreshing;
  final bool isFromCache;
  final AppFailure? errorFailure;

  DashboardState copyWith({
    String? selectedDateIso,
    Object? summary = _unset,
    bool? isLoading,
    bool? isRefreshing,
    bool? isFromCache,
    Object? errorFailure = _unset,
  }) {
    return DashboardState(
      selectedDateIso: selectedDateIso ?? this.selectedDateIso,
      summary: identical(summary, _unset)
          ? this.summary
          : summary as DailySummaryModel?,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isFromCache: isFromCache ?? this.isFromCache,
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

Map<String, double>? _asDoubleMap(Object? raw) {
  final map = _asMap(raw);
  if (map == null) return null;
  final out = <String, double>{};
  for (final entry in map.entries) {
    final val = _asNullableDouble(entry.value);
    if (val != null && val >= 0) {
      out[entry.key] = val;
    }
  }
  return out.isEmpty ? null : out;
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
