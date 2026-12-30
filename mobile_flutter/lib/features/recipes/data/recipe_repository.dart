import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/app_database.dart';
import '../../dashboard/domain/dashboard_models.dart';
import '../../food_diary/domain/diary_models.dart';
import '../domain/recipe_models.dart';

abstract interface class RecipeRepository {
  Future<List<RecipeModel>> listRecipes({
    String? query,
    CancelToken? cancelToken,
  });

  Future<RecipeModel> createRecipe(RecipeCreatePayload payload);

  Future<RecipeModel> updateRecipe(
    String recipeId,
    RecipeCreatePayload payload,
  );

  Future<RecipeModel> togglePin(String recipeId, {required bool pinned});

  Future<void> deleteRecipe(String recipeId);

  Future<String> localizeRecipe(String recipeId, String locale);

  Future<GeneratedRecipeDraft> generateFromName({
    required String dishName,
    required String locale,
  });

  Future<GeneratedRecipeDraft> generateFromUrl({
    required String url,
    required String locale,
  });

  Future<RecipeOptimizeResult> optimizeRecipe({
    required String recipeText,
    required double kcal,
    required int servings,
    required List<RecipeIngredientModel> ingredients,
    required String locale,
  });

  Future<void> logRecipeToDiary({
    required String recipeId,
    required double servingsLogged,
    required MealType mealType,
    required String dateIso,
    String? note,
  });

  Future<List<RecipeCollectionModel>> loadCollections(String userId);

  Future<void> saveCollections(
    String userId,
    List<RecipeCollectionModel> collections,
  );
}

class ApiRecipeRepository implements RecipeRepository {
  ApiRecipeRepository({required this._dio, required AppDatabase database})
    : _db = database;

  final Dio _dio;
  final AppDatabase _db;

  @override
  Future<List<RecipeModel>> listRecipes({
    String? query,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<List<Object?>>(
        '/recipes',
        queryParameters: (query != null && query.trim().isNotEmpty)
            ? <String, dynamic>{'q': query.trim()}
            : null,
        cancelToken: cancelToken,
      );
      final raw = response.data ?? const <Object?>[];
      return raw
          .whereType<Map<Object?, Object?>>()
          .map(
            (entry) => RecipeModel.fromJson(
              Map<String, dynamic>.from(
                entry.map((k, v) => MapEntry<String, dynamic>('$k', v)),
              ),
            ),
          )
          .where((recipe) => recipe.id.isNotEmpty)
          .toList(growable: false);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<RecipeModel> createRecipe(RecipeCreatePayload payload) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/recipes',
        data: payload.toJson(),
      );
      final data = response.data;
      if (data == null) throw const UnknownFailure();
      return RecipeModel.fromJson(data);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<RecipeModel> updateRecipe(
    String recipeId,
    RecipeCreatePayload payload,
  ) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/recipes/$recipeId',
        data: payload.toJson(),
      );
      final data = response.data;
      if (data == null) throw const UnknownFailure();
      return RecipeModel.fromJson(data);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<RecipeModel> togglePin(String recipeId, {required bool pinned}) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/recipes/$recipeId/pin',
        data: <String, dynamic>{'pinned': pinned},
      );
      final data = response.data;
      if (data == null) throw const UnknownFailure();
      return RecipeModel.fromJson(data);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<void> deleteRecipe(String recipeId) async {
    try {
      await _dio.delete<void>('/recipes/$recipeId');
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<String> localizeRecipe(String recipeId, String locale) async {
    final normLocale = locale.startsWith('en') ? 'en' : 'vi';
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/recipes/$recipeId/localize',
        data: <String, dynamic>{'locale': normLocale},
        options: Options(
          sendTimeout: ApiTimeouts.aiGeneration,
          receiveTimeout: ApiTimeouts.aiGeneration,
        ),
      );
      final text = response.data?['recipe_text'] as String?;
      if (text == null || text.isEmpty) throw const UnknownFailure();
      return text;
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<GeneratedRecipeDraft> generateFromName({
    required String dishName,
    required String locale,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/recipes/generate-from-name',
        data: <String, dynamic>{
          'dish_name': dishName.trim(),
          'locale': locale.startsWith('en') ? 'en' : 'vi',
        },
        options: Options(
          sendTimeout: ApiTimeouts.aiGeneration,
          receiveTimeout: ApiTimeouts.aiGeneration,
        ),
      );
      final data = response.data;
      if (data == null) throw const UnknownFailure();
      return GeneratedRecipeDraft.fromJson(data);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<GeneratedRecipeDraft> generateFromUrl({
    required String url,
    required String locale,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/recipes/generate-from-url',
        data: <String, dynamic>{
          'url': url.trim(),
          'locale': locale.startsWith('en') ? 'en' : 'vi',
        },
        options: Options(
          sendTimeout: ApiTimeouts.aiGeneration,
          receiveTimeout: ApiTimeouts.aiGeneration,
        ),
      );
      final data = response.data;
      if (data == null) throw const UnknownFailure();
      return GeneratedRecipeDraft.fromJson(data);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<RecipeOptimizeResult> optimizeRecipe({
    required String recipeText,
    required double kcal,
    required int servings,
    required List<RecipeIngredientModel> ingredients,
    required String locale,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/recipes/optimize',
        data: <String, dynamic>{
          'recipe_text': recipeText,
          'kcal': kcal,
          'servings': servings > 0 ? servings : 1,
          'ingredients': ingredients
              .map((item) => item.toJson())
              .toList(growable: false),
          'locale': locale.startsWith('en') ? 'en' : 'vi',
        },
        options: Options(
          sendTimeout: ApiTimeouts.aiGeneration,
          receiveTimeout: ApiTimeouts.aiGeneration,
        ),
      );
      final data = response.data;
      if (data == null) throw const UnknownFailure();
      return RecipeOptimizeResult.fromJson(data);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<void> logRecipeToDiary({
    required String recipeId,
    required double servingsLogged,
    required MealType mealType,
    required String dateIso,
    String? note,
  }) async {
    final trimmedNote = note?.trim();
    try {
      await _dio.post<Map<String, dynamic>>(
        '/food-logs/from-recipe',
        data: <String, dynamic>{
          'recipe_id': recipeId,
          'servings_logged': servingsLogged,
          'meal_type': mealType.wireValue,
          'logged_at': loggedAtUtcForDateIso(dateIso),
          if (trimmedNote != null && trimmedNote.isNotEmpty)
            'note': trimmedNote,
        },
      );
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<List<RecipeCollectionModel>> loadCollections(String userId) async {
    final row = await _db.getRecipeLibraryPrefs(userId);
    if (row == null || row.collectionsJson.trim().isEmpty) {
      return const <RecipeCollectionModel>[];
    }
    try {
      final decoded = jsonDecode(row.collectionsJson);
      if (decoded is! List<Object?>) return const <RecipeCollectionModel>[];
      return decoded
          .whereType<Map<Object?, Object?>>()
          .map(
            (entry) => RecipeCollectionModel.fromJson(
              Map<String, dynamic>.from(
                entry.map((k, v) => MapEntry<String, dynamic>('$k', v)),
              ),
            ),
          )
          .where((col) => col.id.isNotEmpty && col.name.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return const <RecipeCollectionModel>[];
    }
  }

  @override
  Future<void> saveCollections(
    String userId,
    List<RecipeCollectionModel> collections,
  ) {
    return _db.saveRecipeLibraryPrefs(
      userId: userId,
      collectionsJson: jsonEncode(
        collections.map((c) => c.toJson()).toList(growable: false),
      ),
    );
  }
}
