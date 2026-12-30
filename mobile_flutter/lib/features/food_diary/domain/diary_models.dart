import 'package:flutter/foundation.dart';

import '../../../core/errors/app_failure.dart';
import '../../dashboard/domain/dashboard_models.dart';

/// Mirrors `backend/app/schemas/food.py::FoodSearchResult`.
@immutable
class FoodSearchItem {
  const FoodSearchItem({
    required this.id,
    required this.name,
    required this.caloriesPer100g,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.servingSizeG,
    required this.source,
    this.nameVi,
    this.fiberG = 0,
  });

  factory FoodSearchItem.fromJson(Map<String, dynamic> json) {
    return FoodSearchItem(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      nameVi: json['name_vi'] as String?,
      caloriesPer100g: _asDouble(json['calories_per_100g']),
      proteinG: _asDouble(json['protein_g']),
      carbsG: _asDouble(json['carbs_g']),
      fatG: _asDouble(json['fat_g']),
      fiberG: _asDouble(json['fiber_g']),
      servingSizeG: _positiveOrDefault(_asDouble(json['serving_size_g']), 100),
      source: (json['source'] as String?) ?? 'custom',
    );
  }

  final String id;
  final String name;
  final String? nameVi;
  final double caloriesPer100g;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;
  final double servingSizeG;
  final String source;

  bool get isVnDatabaseEntry => id.startsWith('vn-');

  int? get vnFoodId {
    if (!isVnDatabaseEntry) return null;
    return int.tryParse(id.substring(3));
  }

  String displayNameForLocale(String langCode) {
    final vi = nameVi?.trim() ?? '';
    final en = name.trim();
    if (langCode.startsWith('en')) {
      return en.isNotEmpty ? en : vi;
    }
    return vi.isNotEmpty ? vi : en;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    if (nameVi != null) 'name_vi': nameVi,
    'calories_per_100g': caloriesPer100g,
    'protein_g': proteinG,
    'carbs_g': carbsG,
    'fat_g': fatG,
    if (fiberG > 0) 'fiber_g': fiberG,
    'serving_size_g': servingSizeG,
    'source': source,
  };
}

@immutable
class FoodSearchOutcome {
  const FoodSearchOutcome({required this.items, required this.isFromCache});

  final List<FoodSearchItem> items;
  final bool isFromCache;
}

/// Mirrors `backend/app/schemas/food_log.py::DateWithLogStats`.
@immutable
class DateLogStats {
  const DateLogStats({
    required this.dateIso,
    required this.totalCalories,
    required this.ratio,
    this.calorieGoal,
  });

  factory DateLogStats.fromJson(Map<String, dynamic> json) {
    return DateLogStats(
      dateIso: (json['date'] as String?) ?? '',
      totalCalories: _asDouble(json['total_calories']),
      calorieGoal: _asNullableInt(json['calorie_goal']),
      ratio: _asDouble(json['ratio']),
    );
  }

  final String dateIso;
  final double totalCalories;
  final int? calorieGoal;
  final double ratio;
}

@immutable
class ManualFoodDraft {
  const ManualFoodDraft({
    required this.name,
    required this.caloriesPer100g,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.quantityG,
    required this.mealType,
    required this.loggedAtIso,
    this.fiberG = 0,
    this.note,
  });

  final String name;
  final double caloriesPer100g;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;
  final double quantityG;
  final MealType mealType;
  final String loggedAtIso;
  final String? note;

  Map<String, dynamic> toFoodCreateJson() => <String, dynamic>{
    'name': name.trim(),
    'name_vi': name.trim(),
    'calories_per_100g': caloriesPer100g,
    'protein_g': proteinG,
    'carbs_g': carbsG,
    'fat_g': fatG,
    'fiber_g': fiberG,
    'serving_size_g': quantityG,
    'source': 'user_created',
  };
}

/// Edit draft enforcing backend `FoodLogUpdate(extra="forbid")` rules:
/// food-backed logs ONLY send `quantity_g`; recipe-backed logs ONLY send
/// `servings_logged`.
@immutable
class FoodLogEditDraft {
  const FoodLogEditDraft({
    required this.logId,
    required this.isRecipeBacked,
    required this.mealType,
    this.quantityG,
    this.servingsLogged,
    this.note,
  }) : assert(
         !isRecipeBacked || quantityG == null,
         'Recipe-backed logs must not send quantity_g',
       ),
       assert(
         isRecipeBacked || servingsLogged == null,
         'Food-backed logs must not send servings_logged',
       );

  final String logId;
  final bool isRecipeBacked;
  final double? quantityG;
  final double? servingsLogged;
  final MealType mealType;
  final String? note;

  Map<String, dynamic> toPatchJson() {
    final trimmedNote = note?.trim();
    return <String, dynamic>{
      if (!isRecipeBacked && quantityG != null) 'quantity_g': quantityG,
      if (isRecipeBacked && servingsLogged != null)
        'servings_logged': servingsLogged,
      'meal_type': mealType.wireValue,
      'note': (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
    };
  }
}

@immutable
class DiaryMutationOutcome {
  const DiaryMutationOutcome({required this.queuedOffline});

  final bool queuedOffline;
}

@immutable
class OfflineSyncResult {
  const OfflineSyncResult({
    required this.syncedCount,
    required this.remainingCount,
  });

  final int syncedCount;
  final int remainingCount;
}

@immutable
class DiaryState {
  const DiaryState({
    required this.selectedDateIso,
    required this.monthIso,
    this.datesWithLogs = const <String, DateLogStats>{},
    this.pendingOfflineCount = 0,
    this.isLoadingMonth = false,
    this.isMutating = false,
    this.isSyncingOffline = false,
    this.errorFailure,
    this.lastSyncedCount,
  });

  final String selectedDateIso;
  final String monthIso;
  final Map<String, DateLogStats> datesWithLogs;
  final int pendingOfflineCount;
  final bool isLoadingMonth;
  final bool isMutating;
  final bool isSyncingOffline;
  final AppFailure? errorFailure;
  final int? lastSyncedCount;

  DiaryState copyWith({
    String? selectedDateIso,
    String? monthIso,
    Map<String, DateLogStats>? datesWithLogs,
    int? pendingOfflineCount,
    bool? isLoadingMonth,
    bool? isMutating,
    bool? isSyncingOffline,
    Object? errorFailure = _unset,
    Object? lastSyncedCount = _unset,
  }) {
    return DiaryState(
      selectedDateIso: selectedDateIso ?? this.selectedDateIso,
      monthIso: monthIso ?? this.monthIso,
      datesWithLogs: datesWithLogs ?? this.datesWithLogs,
      pendingOfflineCount: pendingOfflineCount ?? this.pendingOfflineCount,
      isLoadingMonth: isLoadingMonth ?? this.isLoadingMonth,
      isMutating: isMutating ?? this.isMutating,
      isSyncingOffline: isSyncingOffline ?? this.isSyncingOffline,
      errorFailure: identical(errorFailure, _unset)
          ? this.errorFailure
          : errorFailure as AppFailure?,
      lastSyncedCount: identical(lastSyncedCount, _unset)
          ? this.lastSyncedCount
          : lastSyncedCount as int?,
    );
  }
}

const Object _unset = Object();

String monthIsoFromDateIso(String dateIso) =>
    dateIso.length >= 7 ? dateIso.substring(0, 7) : dateIso;

String loggedAtUtcForDateIso(String dateIso) => '${dateIso}T12:00:00.000Z';

double _positiveOrDefault(double value, double fallback) =>
    value.isFinite && value > 0 ? value : fallback;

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
