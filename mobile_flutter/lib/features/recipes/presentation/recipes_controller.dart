import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/providers/app_providers.dart';
import '../../dashboard/domain/dashboard_models.dart';
import '../../dashboard/domain/home_metrics.dart';
import '../../food_diary/domain/diary_models.dart';
import '../data/recipe_repository.dart';
import '../domain/recipe_models.dart';

class RecipesController extends Notifier<RecipesState> {
  CancelToken? _cancelToken;
  static const Uuid _uuid = Uuid();

  RecipeRepository get _repo => ref.read(recipeRepositoryProvider);

  String? get _userId =>
      ref.read(authControllerProvider).backendUser?.id ??
      ref.read(authControllerProvider).session?.userId;

  @override
  RecipesState build() {
    ref.onDispose(() {
      _cancelToken?.cancel('disposed');
      _cancelToken = null;
    });
    return const RecipesState();
  }

  Future<void> loadLibrary() async {
    _cancelToken?.cancel('superseded');
    final token = CancelToken();
    _cancelToken = token;
    final userId = _userId;

    state = state.copyWith(isLoading: true, errorFailure: null);
    try {
      final recipesFuture = _repo.listRecipes(cancelToken: token);
      final collectionsFuture = (userId != null && userId.isNotEmpty)
          ? _repo.loadCollections(userId)
          : Future<List<RecipeCollectionModel>>.value(
              const <RecipeCollectionModel>[],
            );
      final results = await Future.wait<Object>(<Future<Object>>[
        recipesFuture,
        collectionsFuture,
      ]);
      if (token.isCancelled) return;
      state = state.copyWith(
        recipes: results[0] as List<RecipeModel>,
        collections: results[1] as List<RecipeCollectionModel>,
        isLoading: false,
        errorFailure: null,
      );
    } on CancelledFailure {
      return;
    } on AppFailure catch (failure) {
      if (token.isCancelled) return;
      state = state.copyWith(isLoading: false, errorFailure: failure);
    } catch (_) {
      if (token.isCancelled) return;
      state = state.copyWith(
        isLoading: false,
        errorFailure: const UnknownFailure(),
      );
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setCollectionFilter(String? collectionId) {
    state = state.copyWith(
      selectedCollectionId: collectionId,
      pinnedOnly: false,
    );
  }

  void togglePinnedOnly() {
    state = state.copyWith(
      pinnedOnly: !state.pinnedOnly,
      selectedCollectionId: null,
    );
  }

  void clearGeneratedDraft() {
    state = state.copyWith(
      generatedDraft: null,
      quotaExhaustedDetail: null,
      errorFailure: null,
    );
  }

  Future<void> createCollection(String name) async {
    final trimmed = name.trim();
    final userId = _userId;
    if (trimmed.isEmpty || userId == null || userId.isEmpty) return;
    final next = <RecipeCollectionModel>[
      ...state.collections,
      RecipeCollectionModel(id: _uuid.v4(), name: trimmed),
    ];
    state = state.copyWith(collections: next);
    await _repo.saveCollections(userId, next);
  }

  Future<void> toggleRecipeInCollection(
    String collectionId,
    String recipeId,
  ) async {
    final userId = _userId;
    if (userId == null || userId.isEmpty) return;
    final next = state.collections
        .map((col) {
          if (col.id != collectionId) return col;
          final ids = List<String>.from(col.recipeIds);
          if (ids.contains(recipeId)) {
            ids.remove(recipeId);
          } else {
            ids.add(recipeId);
          }
          return col.copyWith(recipeIds: ids);
        })
        .toList(growable: false);
    state = state.copyWith(collections: next);
    await _repo.saveCollections(userId, next);
  }

  Future<GeneratedRecipeDraft?> generateFromName(String dishName) async {
    final trimmed = dishName.trim();
    if (trimmed.isEmpty || state.isGenerating) return null;
    final locale = ref.read(localeProvider).languageCode;

    state = state.copyWith(
      isGenerating: true,
      errorFailure: null,
      quotaExhaustedDetail: null,
    );
    try {
      final draft = await _repo.generateFromName(
        dishName: trimmed,
        locale: locale,
      );
      state = state.copyWith(isGenerating: false, generatedDraft: draft);
      unawaited(ref.read(subscriptionControllerProvider.notifier).refresh());
      return draft;
    } on AiQuotaExhaustedFailure catch (failure) {
      state = state.copyWith(
        isGenerating: false,
        errorFailure: failure,
        quotaExhaustedDetail: failure.detail,
      );
      unawaited(ref.read(subscriptionControllerProvider.notifier).refresh());
      return null;
    } on AppFailure catch (failure) {
      state = state.copyWith(isGenerating: false, errorFailure: failure);
      return null;
    } catch (_) {
      state = state.copyWith(
        isGenerating: false,
        errorFailure: const UnknownFailure(),
      );
      return null;
    }
  }

  Future<GeneratedRecipeDraft?> generateFromUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty || state.isGenerating) return null;
    final locale = ref.read(localeProvider).languageCode;

    state = state.copyWith(
      isGenerating: true,
      errorFailure: null,
      quotaExhaustedDetail: null,
    );
    try {
      final draft = await _repo.generateFromUrl(url: trimmed, locale: locale);
      state = state.copyWith(isGenerating: false, generatedDraft: draft);
      unawaited(ref.read(subscriptionControllerProvider.notifier).refresh());
      return draft;
    } on AiQuotaExhaustedFailure catch (failure) {
      state = state.copyWith(
        isGenerating: false,
        errorFailure: failure,
        quotaExhaustedDetail: failure.detail,
      );
      unawaited(ref.read(subscriptionControllerProvider.notifier).refresh());
      return null;
    } on AppFailure catch (failure) {
      state = state.copyWith(isGenerating: false, errorFailure: failure);
      return null;
    } catch (_) {
      state = state.copyWith(
        isGenerating: false,
        errorFailure: const UnknownFailure(),
      );
      return null;
    }
  }

  Future<RecipeOptimizeResult?> optimizeRecipe(RecipeModel recipe) async {
    if (state.isOptimizing) return null;
    final locale = ref.read(localeProvider).languageCode;

    state = state.copyWith(
      isOptimizing: true,
      errorFailure: null,
      quotaExhaustedDetail: null,
      lastOptimizeResult: null,
    );
    try {
      final result = await _repo.optimizeRecipe(
        recipeText: recipe.displayBody(locale),
        kcal: recipe.kcal,
        servings: recipe.servings,
        ingredients: const <RecipeIngredientModel>[],
        locale: locale,
      );
      state = state.copyWith(isOptimizing: false, lastOptimizeResult: result);
      unawaited(ref.read(subscriptionControllerProvider.notifier).refresh());
      return result;
    } on PremiumRequiredFailure catch (failure) {
      state = state.copyWith(isOptimizing: false, errorFailure: failure);
      return null;
    } on AiQuotaExhaustedFailure catch (failure) {
      state = state.copyWith(
        isOptimizing: false,
        errorFailure: failure,
        quotaExhaustedDetail: failure.detail,
      );
      unawaited(ref.read(subscriptionControllerProvider.notifier).refresh());
      return null;
    } on AppFailure catch (failure) {
      state = state.copyWith(isOptimizing: false, errorFailure: failure);
      return null;
    } catch (_) {
      state = state.copyWith(
        isOptimizing: false,
        errorFailure: const UnknownFailure(),
      );
      return null;
    }
  }

  Future<RecipeModel?> saveRecipe(RecipeCreatePayload payload) async {
    if (state.isSaving) return null;
    state = state.copyWith(isSaving: true, errorFailure: null);
    try {
      final created = await _repo.createRecipe(payload);
      state = state.copyWith(
        isSaving: false,
        generatedDraft: null,
        recipes: <RecipeModel>[created, ...state.recipes],
      );
      return created;
    } on AppFailure catch (failure) {
      state = state.copyWith(isSaving: false, errorFailure: failure);
      return null;
    } catch (_) {
      state = state.copyWith(
        isSaving: false,
        errorFailure: const UnknownFailure(),
      );
      return null;
    }
  }

  Future<void> togglePin(RecipeModel recipe) async {
    final nextPinned = !recipe.pinned;
    state = state.copyWith(
      recipes: state.recipes
          .map((r) => r.id == recipe.id ? r.copyWith(pinned: nextPinned) : r)
          .toList(growable: false),
    );
    try {
      final updated = await _repo.togglePin(recipe.id, pinned: nextPinned);
      state = state.copyWith(
        recipes: state.recipes
            .map((r) => r.id == recipe.id ? updated : r)
            .toList(growable: false),
      );
    } on AppFailure catch (failure) {
      state = state.copyWith(
        errorFailure: failure,
        recipes: state.recipes
            .map(
              (r) => r.id == recipe.id ? r.copyWith(pinned: recipe.pinned) : r,
            )
            .toList(growable: false),
      );
    }
  }

  Future<bool> deleteRecipe(String recipeId) async {
    try {
      await _repo.deleteRecipe(recipeId);
      state = state.copyWith(
        recipes: state.recipes
            .where((r) => r.id != recipeId)
            .toList(growable: false),
      );
      return true;
    } on AppFailure catch (failure) {
      state = state.copyWith(errorFailure: failure);
      return false;
    }
  }

  Future<String?> localizeRecipe(
    RecipeModel recipe,
    String targetLocale,
  ) async {
    final norm = targetLocale.startsWith('en') ? 'en' : 'vi';
    final cached = recipe.localizedRecipeTexts[norm];
    if (cached != null && cached.trim().isNotEmpty) return cached;
    try {
      final text = await _repo.localizeRecipe(recipe.id, norm);
      state = state.copyWith(
        recipes: state.recipes
            .map((r) {
              if (r.id != recipe.id) return r;
              return r.copyWith(
                localizedRecipeTexts: <String, String>{
                  ...r.localizedRecipeTexts,
                  norm: text,
                },
              );
            })
            .toList(growable: false),
      );
      return text;
    } on AppFailure catch (failure) {
      state = state.copyWith(errorFailure: failure);
      return null;
    }
  }

  Future<bool> logToDiary({
    required RecipeModel recipe,
    required double servings,
    required MealType mealType,
  }) async {
    if (servings <= 0) return false;
    final dateIso = ref.read(dashboardControllerProvider).selectedDateIso;
    try {
      await _repo.logRecipeToDiary(
        recipeId: recipe.id,
        servingsLogged: servings,
        mealType: mealType,
        dateIso: dateIso,
      );
      final targetDate = DateTime.tryParse(dateIso) ?? DateTime.now();
      await Future.wait<void>(<Future<void>>[
        ref
            .read(dashboardControllerProvider.notifier)
            .loadDate(targetDate, forceRefresh: true),
        ref
            .read(diaryControllerProvider.notifier)
            .loadMonth(monthIsoFromDateIso(formatDateIso(targetDate))),
        ref.read(gardenControllerProvider.notifier).loadGarden(),
      ]);
      return true;
    } on AppFailure catch (failure) {
      state = state.copyWith(errorFailure: failure);
      return false;
    }
  }
}

final recipesControllerProvider =
    NotifierProvider<RecipesController, RecipesState>(RecipesController.new);
