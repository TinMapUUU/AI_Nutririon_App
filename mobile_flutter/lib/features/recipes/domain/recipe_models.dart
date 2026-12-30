import 'package:flutter/foundation.dart';

import '../../../core/config/quota_policy.dart';
import '../../../core/errors/app_failure.dart';

/// Mirrors `backend/app/schemas/recipe.py::RecipeGeneratedIngredient`.
@immutable
class RecipeIngredientModel {
  const RecipeIngredientModel({
    required this.name,
    this.amount,
    this.unit,
    this.isRequired = true,
  });

  factory RecipeIngredientModel.fromJson(Map<String, dynamic> json) {
    return RecipeIngredientModel(
      name: (json['name'] as String?) ?? '',
      amount: json['amount']?.toString(),
      unit: json['unit'] as String?,
      isRequired: (json['is_required'] as bool?) ?? true,
    );
  }

  final String name;
  final String? amount;
  final String? unit;
  final bool isRequired;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    if (amount != null) 'amount': amount,
    if (unit != null) 'unit': unit,
    'is_required': isRequired,
  };
}

/// Mirrors `backend/app/schemas/recipe.py::RecipeResponse`.
@immutable
class RecipeModel {
  const RecipeModel({
    required this.id,
    required this.userId,
    required this.label,
    required this.name,
    required this.pinned,
    required this.source,
    required this.servings,
    required this.kcal,
    required this.recipeText,
    required this.createdAt,
    required this.updatedAt,
    this.originalName,
    this.localizedNames = const <String, String>{},
    this.nameSource,
    this.localizedRecipeTexts = const <String, String>{},
    this.imageUrl,
    this.cookTimeMinutes,
    this.proteinG,
    this.carbsG,
    this.fatG,
    this.fiberG,
    this.note,
  });

  factory RecipeModel.fromJson(Map<String, dynamic> json) {
    return RecipeModel(
      id: (json['id'] as String?) ?? '',
      userId: (json['user_id'] as String?) ?? '',
      label: (json['label'] as String?) ?? '',
      name: (json['name'] as String?) ?? (json['label'] as String?) ?? '',
      originalName: json['original_name'] as String?,
      localizedNames: _asStringMap(json['localized_names']),
      nameSource: json['name_source'] as String?,
      localizedRecipeTexts: _asStringMap(json['localized_recipe_texts']),
      pinned: (json['pinned'] as bool?) ?? false,
      source: (json['source'] as String?) == 'image' ? 'image' : 'url',
      imageUrl: json['image_url'] as String?,
      cookTimeMinutes: _asNullableInt(json['cook_time_minutes']),
      servings: _positiveIntOrOne(json['servings']),
      kcal: _asDouble(json['kcal']),
      proteinG: _asNullableDouble(json['protein_g']),
      carbsG: _asNullableDouble(json['carbs_g']),
      fatG: _asNullableDouble(json['fat_g']),
      fiberG: _asNullableDouble(json['fiber_g']),
      recipeText: (json['recipe_text'] as String?) ?? '',
      note: json['note'] as String?,
      createdAt:
          DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now().toUtc(),
      updatedAt:
          DateTime.tryParse((json['updated_at'] as String?) ?? '') ??
          DateTime.now().toUtc(),
    );
  }

  final String id;
  final String userId;
  final String label;
  final String name;
  final String? originalName;
  final Map<String, String> localizedNames;
  final String? nameSource;
  final Map<String, String> localizedRecipeTexts;
  final bool pinned;
  final String source;
  final String? imageUrl;
  final int? cookTimeMinutes;
  final int servings;
  final double kcal;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;
  final double? fiberG;
  final String recipeText;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  String displayTitle(String langCode) {
    final norm = langCode.startsWith('en') ? 'en' : 'vi';
    if (nameSource != 'USER') {
      final localized = localizedNames[norm]?.trim() ?? '';
      if (localized.isNotEmpty) return localized;
    }
    return label.trim().isNotEmpty ? label.trim() : name.trim();
  }

  String displayBody(String langCode) {
    final norm = langCode.startsWith('en') ? 'en' : 'vi';
    final localized = localizedRecipeTexts[norm]?.trim() ?? '';
    return localized.isNotEmpty ? localized : recipeText;
  }

  RecipeModel copyWith({
    bool? pinned,
    Map<String, String>? localizedRecipeTexts,
    String? recipeText,
    double? kcal,
    DateTime? updatedAt,
  }) {
    return RecipeModel(
      id: id,
      userId: userId,
      label: label,
      name: name,
      originalName: originalName,
      localizedNames: localizedNames,
      nameSource: nameSource,
      localizedRecipeTexts: localizedRecipeTexts ?? this.localizedRecipeTexts,
      pinned: pinned ?? this.pinned,
      source: source,
      imageUrl: imageUrl,
      cookTimeMinutes: cookTimeMinutes,
      servings: servings,
      kcal: kcal ?? this.kcal,
      proteinG: proteinG,
      carbsG: carbsG,
      fatG: fatG,
      fiberG: fiberG,
      recipeText: recipeText ?? this.recipeText,
      note: note,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Mirrors `backend/app/schemas/recipe.py::RecipeGeneratedResponse`.
@immutable
class GeneratedRecipeDraft {
  const GeneratedRecipeDraft({
    required this.label,
    required this.servings,
    required this.kcal,
    required this.recipeText,
    required this.sourceReliability,
    this.originalName,
    this.localizedNames = const <String, String>{},
    this.nameSource = 'AI',
    this.imageUrl,
    this.cookTimeMinutes,
    this.proteinG,
    this.carbsG,
    this.fatG,
    this.fiberG,
    this.ingredients = const <RecipeIngredientModel>[],
    this.lowConfidence = false,
    this.alternatives = const <String>[],
  });

  factory GeneratedRecipeDraft.fromJson(Map<String, dynamic> json) {
    final rawIngredients = json['ingredients'];
    final ingredients = rawIngredients is List<Object?>
        ? rawIngredients
              .whereType<Map<Object?, Object?>>()
              .map(
                (item) => RecipeIngredientModel.fromJson(
                  Map<String, dynamic>.from(
                    item.map((k, v) => MapEntry<String, dynamic>('$k', v)),
                  ),
                ),
              )
              .toList(growable: false)
        : const <RecipeIngredientModel>[];
    final rawAlt = json['alternatives'];
    final alternatives = rawAlt is List<Object?>
        ? rawAlt.whereType<String>().toList(growable: false)
        : const <String>[];

    return GeneratedRecipeDraft(
      label: (json['label'] as String?) ?? '',
      originalName: json['original_name'] as String?,
      localizedNames: _asStringMap(json['localized_names']),
      nameSource: (json['name_source'] as String?) ?? 'AI',
      imageUrl: json['image_url'] as String?,
      cookTimeMinutes: _asNullableInt(json['cook_time_minutes']),
      servings: _positiveIntOrOne(json['servings']),
      kcal: _asDouble(json['kcal']),
      proteinG: _asNullableDouble(json['protein_g']),
      carbsG: _asNullableDouble(json['carbs_g']),
      fatG: _asNullableDouble(json['fat_g']),
      fiberG: _asNullableDouble(json['fiber_g']),
      ingredients: ingredients,
      recipeText: (json['recipe_text'] as String?) ?? '',
      sourceReliability: (json['source_reliability'] as String?) ?? 'medium',
      lowConfidence: (json['low_confidence'] as bool?) ?? false,
      alternatives: alternatives,
    );
  }

  final String label;
  final String? originalName;
  final Map<String, String> localizedNames;
  final String nameSource;
  final String? imageUrl;
  final int? cookTimeMinutes;
  final int servings;
  final double kcal;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;
  final double? fiberG;
  final List<RecipeIngredientModel> ingredients;
  final String recipeText;
  final String sourceReliability;
  final bool lowConfidence;
  final List<String> alternatives;
}

/// Mirrors `backend/app/schemas/recipe.py::RecipeOptimizeResponse`.
@immutable
class RecipeOptimizeResult {
  const RecipeOptimizeResult({
    required this.recipeText,
    required this.kcal,
    required this.changes,
    this.ingredients = const <RecipeIngredientModel>[],
  });

  factory RecipeOptimizeResult.fromJson(Map<String, dynamic> json) {
    final rawChanges = json['changes'];
    final changes = rawChanges is List<Object?>
        ? rawChanges.whereType<String>().toList(growable: false)
        : const <String>[];
    final rawIngredients = json['ingredients'];
    final ingredients = rawIngredients is List<Object?>
        ? rawIngredients
              .whereType<Map<Object?, Object?>>()
              .map(
                (item) => RecipeIngredientModel.fromJson(
                  Map<String, dynamic>.from(
                    item.map((k, v) => MapEntry<String, dynamic>('$k', v)),
                  ),
                ),
              )
              .toList(growable: false)
        : const <RecipeIngredientModel>[];

    return RecipeOptimizeResult(
      recipeText: (json['recipe_text'] as String?) ?? '',
      kcal: _asDouble(json['kcal']),
      ingredients: ingredients,
      changes: changes,
    );
  }

  final String recipeText;
  final double kcal;
  final List<RecipeIngredientModel> ingredients;
  final List<String> changes;
}

/// Mirrors `backend/app/schemas/recipe.py::RecipeCreate`.
///
/// NOTE: Backend `source` accepts strictly `'url'` or `'image'`.
@immutable
class RecipeCreatePayload {
  const RecipeCreatePayload({
    required this.label,
    required this.servings,
    required this.kcal,
    required this.recipeText,
    this.originalName,
    this.localizedNames = const <String, String>{},
    this.nameSource,
    this.localizedRecipeTexts = const <String, String>{},
    this.imageUrl,
    this.cookTimeMinutes,
    this.proteinG,
    this.carbsG,
    this.fatG,
    this.fiberG,
    this.note,
    this.source = 'url',
    this.pinned = false,
  }) : assert(
         source == 'url' || source == 'image',
         'Backend RecipeCreate.source accepts strictly url or image',
       );

  final String label;
  final String? originalName;
  final Map<String, String> localizedNames;
  final String? nameSource;
  final Map<String, String> localizedRecipeTexts;
  final String? imageUrl;
  final int? cookTimeMinutes;
  final int servings;
  final double kcal;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;
  final double? fiberG;
  final String recipeText;
  final String? note;
  final String source;
  final bool pinned;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'label': label.trim(),
    if (originalName != null && originalName!.trim().isNotEmpty)
      'original_name': originalName!.trim(),
    if (localizedNames.isNotEmpty) 'localized_names': localizedNames,
    if (nameSource != null) 'name_source': nameSource,
    if (localizedRecipeTexts.isNotEmpty)
      'localized_recipe_texts': localizedRecipeTexts,
    if (imageUrl != null && imageUrl!.trim().isNotEmpty)
      'image_url': imageUrl!.trim(),
    if (cookTimeMinutes != null && cookTimeMinutes! >= 0)
      'cook_time_minutes': cookTimeMinutes,
    'servings': servings > 0 ? servings : 1,
    'kcal': kcal < 0 ? 0 : kcal,
    if (proteinG != null && proteinG! >= 0) 'protein_g': proteinG,
    if (carbsG != null && carbsG! >= 0) 'carbs_g': carbsG,
    if (fatG != null && fatG! >= 0) 'fat_g': fatG,
    if (fiberG != null && fiberG! >= 0) 'fiber_g': fiberG,
    'recipe_text': recipeText.trim(),
    if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
    'source': source == 'image' ? 'image' : 'url',
    'pinned': pinned,
  };
}

@immutable
class RecipeCollectionModel {
  const RecipeCollectionModel({
    required this.id,
    required this.name,
    this.recipeIds = const <String>[],
  });

  factory RecipeCollectionModel.fromJson(Map<String, dynamic> json) {
    final rawIds = json['recipe_ids'];
    final ids = rawIds is List<Object?>
        ? rawIds.whereType<String>().toList(growable: false)
        : const <String>[];
    return RecipeCollectionModel(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      recipeIds: ids,
    );
  }

  final String id;
  final String name;
  final List<String> recipeIds;

  RecipeCollectionModel copyWith({String? name, List<String>? recipeIds}) {
    return RecipeCollectionModel(
      id: id,
      name: name ?? this.name,
      recipeIds: recipeIds ?? this.recipeIds,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'recipe_ids': recipeIds,
  };
}

@immutable
class RecipesState {
  const RecipesState({
    this.recipes = const <RecipeModel>[],
    this.collections = const <RecipeCollectionModel>[],
    this.searchQuery = '',
    this.selectedCollectionId,
    this.pinnedOnly = false,
    this.isLoading = false,
    this.isGenerating = false,
    this.isSaving = false,
    this.isOptimizing = false,
    this.generatedDraft,
    this.lastOptimizeResult,
    this.errorFailure,
    this.quotaExhaustedDetail,
  });

  final List<RecipeModel> recipes;
  final List<RecipeCollectionModel> collections;
  final String searchQuery;
  final String? selectedCollectionId;
  final bool pinnedOnly;
  final bool isLoading;
  final bool isGenerating;
  final bool isSaving;
  final bool isOptimizing;
  final GeneratedRecipeDraft? generatedDraft;
  final RecipeOptimizeResult? lastOptimizeResult;
  final AppFailure? errorFailure;
  final AiQuotaExhaustedDetail? quotaExhaustedDetail;

  List<RecipeModel> filteredRecipes(String langCode) {
    final q = searchQuery.trim().toLowerCase();
    Set<String>? allowedIds;
    if (selectedCollectionId != null) {
      final collection = collections
          .where((c) => c.id == selectedCollectionId)
          .firstOrNull;
      allowedIds = collection?.recipeIds.toSet() ?? const <String>{};
    }

    return recipes
        .where((recipe) {
          if (pinnedOnly && !recipe.pinned) return false;
          if (allowedIds != null && !allowedIds.contains(recipe.id)) {
            return false;
          }
          if (q.isNotEmpty) {
            final title = recipe.displayTitle(langCode).toLowerCase();
            final label = recipe.label.toLowerCase();
            if (!title.contains(q) && !label.contains(q)) return false;
          }
          return true;
        })
        .toList(growable: false);
  }

  RecipesState copyWith({
    List<RecipeModel>? recipes,
    List<RecipeCollectionModel>? collections,
    String? searchQuery,
    Object? selectedCollectionId = _unset,
    bool? pinnedOnly,
    bool? isLoading,
    bool? isGenerating,
    bool? isSaving,
    bool? isOptimizing,
    Object? generatedDraft = _unset,
    Object? lastOptimizeResult = _unset,
    Object? errorFailure = _unset,
    Object? quotaExhaustedDetail = _unset,
  }) {
    return RecipesState(
      recipes: recipes ?? this.recipes,
      collections: collections ?? this.collections,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCollectionId: identical(selectedCollectionId, _unset)
          ? this.selectedCollectionId
          : selectedCollectionId as String?,
      pinnedOnly: pinnedOnly ?? this.pinnedOnly,
      isLoading: isLoading ?? this.isLoading,
      isGenerating: isGenerating ?? this.isGenerating,
      isSaving: isSaving ?? this.isSaving,
      isOptimizing: isOptimizing ?? this.isOptimizing,
      generatedDraft: identical(generatedDraft, _unset)
          ? this.generatedDraft
          : generatedDraft as GeneratedRecipeDraft?,
      lastOptimizeResult: identical(lastOptimizeResult, _unset)
          ? this.lastOptimizeResult
          : lastOptimizeResult as RecipeOptimizeResult?,
      errorFailure: identical(errorFailure, _unset)
          ? this.errorFailure
          : errorFailure as AppFailure?,
      quotaExhaustedDetail: identical(quotaExhaustedDetail, _unset)
          ? this.quotaExhaustedDetail
          : quotaExhaustedDetail as AiQuotaExhaustedDetail?,
    );
  }
}

const Object _unset = Object();

Map<String, String> _asStringMap(Object? raw) {
  if (raw is! Map<Object?, Object?>) return const <String, String>{};
  final out = <String, String>{};
  for (final entry in raw.entries) {
    final val = entry.value;
    if (val is String && val.trim().isNotEmpty) {
      out['${entry.key}'] = val;
    }
  }
  return out;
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

int _positiveIntOrOne(Object? raw) {
  final parsed = _asNullableInt(raw);
  return (parsed != null && parsed > 0) ? parsed : 1;
}
