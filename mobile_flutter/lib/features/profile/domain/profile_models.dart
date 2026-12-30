import 'package:flutter/foundation.dart';

import '../../../core/errors/app_failure.dart';
import '../../../shared/utils/semver.dart';

/// Mirrors `backend/app/schemas/personalization.py::HealthCondition`.
@immutable
class HealthConditionItem {
  const HealthConditionItem({required this.condition, this.notes});

  factory HealthConditionItem.fromJson(Object? raw) {
    if (raw is String) {
      return HealthConditionItem(condition: raw.trim());
    }
    if (raw is Map<Object?, Object?>) {
      final condition = (raw['condition'] ?? '').toString().trim();
      final notesRaw = raw['notes'];
      final notes = notesRaw?.toString().trim();
      return HealthConditionItem(
        condition: condition,
        notes: (notes != null && notes.isNotEmpty) ? notes : null,
      );
    }
    return const HealthConditionItem(condition: '');
  }

  final String condition;
  final String? notes;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'condition': condition.trim(),
    if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
  };

  @override
  bool operator ==(Object other) =>
      other is HealthConditionItem &&
      other.condition.toLowerCase() == condition.toLowerCase() &&
      other.notes == notes;

  @override
  int get hashCode => Object.hash(condition.toLowerCase(), notes);
}

/// Mirrors `backend/app/schemas/personalization.py::FoodPreference`.
@immutable
class FoodPreferenceItem {
  const FoodPreferenceItem({
    required this.originalText,
    this.normalizedTags = const <String>[],
  });

  factory FoodPreferenceItem.fromJson(Object? raw) {
    if (raw is String) {
      return FoodPreferenceItem(originalText: raw.trim());
    }
    if (raw is Map<Object?, Object?>) {
      final text = (raw['original_text'] ?? '').toString().trim();
      final rawTags = raw['normalized_tags'];
      final tags = rawTags is List<Object?>
          ? rawTags
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList(growable: false)
          : const <String>[];
      return FoodPreferenceItem(originalText: text, normalizedTags: tags);
    }
    return const FoodPreferenceItem(originalText: '');
  }

  final String originalText;
  final List<String> normalizedTags;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'original_text': originalText.trim(),
    'normalized_tags': normalizedTags,
  };
}

/// Mirrors personalization fields of `backend/app/schemas/user.py::UserProfileUpdate`.
@immutable
class UserPersonalizationModel {
  const UserPersonalizationModel({
    this.allergies = const <String>[],
    this.dietaryPreferences = const <String>[],
    this.cuisinePreferences = const <String>[],
    this.healthConditions = const <HealthConditionItem>[],
    this.foodPreferences = const <FoodPreferenceItem>[],
    this.locale,
  });

  factory UserPersonalizationModel.fromJson(Map<String, dynamic> json) {
    return UserPersonalizationModel(
      allergies: _parseTags(json['allergies']),
      dietaryPreferences: _parseTags(json['dietary_preferences']),
      cuisinePreferences: _parseTags(json['cuisine_preferences']),
      healthConditions: _parseHealthConditions(json['health_conditions']),
      foodPreferences: _parseFoodPreferences(json['food_preferences']),
      locale: json['locale'] as String?,
    );
  }

  static const int maxAllergies = 30;
  static const int maxDietary = 20;
  static const int maxCuisines = 12;
  static const int maxHealthConditions = 12;
  static const int maxTagLength = 64;

  final List<String> allergies;
  final List<String> dietaryPreferences;
  final List<String> cuisinePreferences;
  final List<HealthConditionItem> healthConditions;
  final List<FoodPreferenceItem> foodPreferences;
  final String? locale;

  UserPersonalizationModel copyWith({
    List<String>? allergies,
    List<String>? dietaryPreferences,
    List<String>? cuisinePreferences,
    List<HealthConditionItem>? healthConditions,
    List<FoodPreferenceItem>? foodPreferences,
    String? locale,
  }) {
    return UserPersonalizationModel(
      allergies: allergies ?? this.allergies,
      dietaryPreferences: dietaryPreferences ?? this.dietaryPreferences,
      cuisinePreferences: cuisinePreferences ?? this.cuisinePreferences,
      healthConditions: healthConditions ?? this.healthConditions,
      foodPreferences: foodPreferences ?? this.foodPreferences,
      locale: locale ?? this.locale,
    );
  }

  Map<String, dynamic> toProfileUpdateJson() {
    String cleanTag(String value) {
      final trimmed = value.trim().toLowerCase();
      return trimmed.length > maxTagLength
          ? trimmed.substring(0, maxTagLength)
          : trimmed;
    }

    List<String> normalizeTags(List<String> items, int maxLen) {
      final seen = <String>{};
      final out = <String>[];
      for (final raw in items) {
        final cleaned = cleanTag(raw);
        if (cleaned.isEmpty || !seen.add(cleaned)) continue;
        out.add(cleaned);
        if (out.length >= maxLen) break;
      }
      return out;
    }

    final cleanHealth = <Map<String, dynamic>>[];
    final seenConditions = <String>{};
    for (final item in healthConditions) {
      final cond = item.condition.trim();
      if (cond.isEmpty || !seenConditions.add(cond.toLowerCase())) continue;
      cleanHealth.add(
        HealthConditionItem(
          condition: cond.length > 80 ? cond.substring(0, 80) : cond,
          notes: item.notes,
        ).toJson(),
      );
      if (cleanHealth.length >= maxHealthConditions) break;
    }

    return <String, dynamic>{
      'allergies': normalizeTags(allergies, maxAllergies),
      'dietary_preferences': normalizeTags(dietaryPreferences, maxDietary),
      'cuisine_preferences': normalizeTags(cuisinePreferences, maxCuisines),
      'health_conditions': cleanHealth,
      if (foodPreferences.isNotEmpty)
        'food_preferences': foodPreferences
            .where((e) => e.originalText.trim().isNotEmpty)
            .take(20)
            .map((e) => e.toJson())
            .toList(growable: false),
      if (locale != null && locale!.trim().isNotEmpty) 'locale': locale!.trim(),
    };
  }

  static List<String> _parseTags(Object? raw) {
    if (raw is! List<Object?>) return const <String>[];
    final seen = <String>{};
    final out = <String>[];
    for (final item in raw) {
      final cleaned = item?.toString().trim().toLowerCase() ?? '';
      if (cleaned.isEmpty || !seen.add(cleaned)) continue;
      out.add(cleaned);
    }
    return List<String>.unmodifiable(out);
  }

  static List<HealthConditionItem> _parseHealthConditions(Object? raw) {
    if (raw is! List<Object?>) return const <HealthConditionItem>[];
    final out = <HealthConditionItem>[];
    for (final item in raw) {
      final parsed = HealthConditionItem.fromJson(item);
      if (parsed.condition.isNotEmpty) out.add(parsed);
    }
    return List<HealthConditionItem>.unmodifiable(out);
  }

  static List<FoodPreferenceItem> _parseFoodPreferences(Object? raw) {
    if (raw is! List<Object?>) return const <FoodPreferenceItem>[];
    final out = <FoodPreferenceItem>[];
    for (final item in raw) {
      final parsed = FoodPreferenceItem.fromJson(item);
      if (parsed.originalText.isNotEmpty) out.add(parsed);
    }
    return List<FoodPreferenceItem>.unmodifiable(out);
  }
}

/// Mirrors `GET /api/v1/app/version-check`.
@immutable
class AppVersionCheckModel {
  const AppVersionCheckModel({
    required this.minVersion,
    required this.latestVersion,
    required this.updateUrlAndroid,
    required this.enabled,
  });

  factory AppVersionCheckModel.fromJson(Map<String, dynamic> json) {
    return AppVersionCheckModel(
      minVersion: (json['min_version'] as String?)?.trim() ?? '1.0.0',
      latestVersion: (json['latest_version'] as String?)?.trim() ?? '1.0.0',
      updateUrlAndroid: (json['update_url_android'] as String?)?.trim() ?? '',
      enabled: json['enabled'] == true,
    );
  }

  final String minVersion;
  final String latestVersion;
  final String updateUrlAndroid;
  final bool enabled;
}

enum AppUpdateStatus { upToDate, optionalUpdate, forceUpdate }

AppUpdateStatus evaluateAppVersion({
  required String currentVersion,
  required AppVersionCheckModel serverInfo,
  required bool featureEnabled,
}) {
  if (!featureEnabled || !serverInfo.enabled) {
    return AppUpdateStatus.upToDate;
  }
  if (compareSemver(currentVersion, serverInfo.minVersion) < 0) {
    return AppUpdateStatus.forceUpdate;
  }
  if (compareSemver(currentVersion, serverInfo.latestVersion) < 0) {
    return AppUpdateStatus.optionalUpdate;
  }
  return AppUpdateStatus.upToDate;
}

@immutable
class PreferencesState {
  const PreferencesState({
    this.data = const UserPersonalizationModel(),
    this.isLoading = false,
    this.isSaving = false,
    this.errorFailure,
    this.savedMessage = false,
  });

  final UserPersonalizationModel data;
  final bool isLoading;
  final bool isSaving;
  final AppFailure? errorFailure;
  final bool savedMessage;

  PreferencesState copyWith({
    UserPersonalizationModel? data,
    bool? isLoading,
    bool? isSaving,
    Object? errorFailure = _unset,
    bool? savedMessage,
  }) {
    return PreferencesState(
      data: data ?? this.data,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorFailure: identical(errorFailure, _unset)
          ? this.errorFailure
          : errorFailure as AppFailure?,
      savedMessage: savedMessage ?? this.savedMessage,
    );
  }
}

const Object _unset = Object();
