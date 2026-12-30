import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/storage/app_database.dart';
import '../../dashboard/domain/dashboard_models.dart';
import '../domain/diary_models.dart';

abstract interface class DiaryRepository {
  Future<List<DateLogStats>> fetchDatesWithLogs({
    required String monthIso,
    CancelToken? cancelToken,
  });

  Future<FoodSearchOutcome> searchFoods({
    required String query,
    required String langCode,
    int limit = 20,
    CancelToken? cancelToken,
  });

  Future<String> createFood(ManualFoodDraft draft);

  Future<DiaryMutationOutcome> logSearchResult({
    required String userId,
    required FoodSearchItem food,
    required double quantityG,
    required MealType mealType,
    required String dateIso,
    String? note,
  });

  Future<DiaryMutationOutcome> logManualFood({
    required String userId,
    required ManualFoodDraft draft,
    required String dateIso,
  });

  Future<void> updateFoodLog({
    required String userId,
    required FoodLogEditDraft draft,
  });

  Future<DiaryMutationOutcome> deleteFoodLog({
    required String userId,
    required String logId,
  });

  Future<OfflineSyncResult> flushOfflineQueue(String userId);

  Future<int> countPendingOfflineMutations(String userId);
}

class ApiDiaryRepository implements DiaryRepository {
  ApiDiaryRepository({
    required this._dio,
    required AppDatabase database,
    Uuid? uuid,
  }) : _db = database,
       _uuid = uuid ?? const Uuid();

  final Dio _dio;
  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Future<List<DateLogStats>> fetchDatesWithLogs({
    required String monthIso,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/food-logs/dates-with-logs',
        queryParameters: <String, dynamic>{'month': monthIso},
        cancelToken: cancelToken,
      );
      final rawDates = response.data?['dates'];
      if (rawDates is! List<Object?>) return const <DateLogStats>[];
      return rawDates
          .whereType<Map<Object?, Object?>>()
          .map(
            (entry) => DateLogStats.fromJson(
              Map<String, dynamic>.from(
                entry.map((k, v) => MapEntry<String, dynamic>('$k', v)),
              ),
            ),
          )
          .where((item) => item.dateIso.isNotEmpty)
          .toList(growable: false);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<FoodSearchOutcome> searchFoods({
    required String query,
    required String langCode,
    int limit = 20,
    CancelToken? cancelToken,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const FoodSearchOutcome(
        items: <FoodSearchItem>[],
        isFromCache: false,
      );
    }
    final queryNorm = trimmed.toLowerCase();
    final lang = langCode.startsWith('en') ? 'en' : 'vi';

    try {
      final response = await _dio.get<List<Object?>>(
        '/foods/search',
        queryParameters: <String, dynamic>{'q': trimmed, 'limit': limit},
        cancelToken: cancelToken,
      );
      final rawList = response.data ?? const <Object?>[];
      final items = rawList
          .whereType<Map<Object?, Object?>>()
          .map(
            (entry) => FoodSearchItem.fromJson(
              Map<String, dynamic>.from(
                entry.map((k, v) => MapEntry<String, dynamic>('$k', v)),
              ),
            ),
          )
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false);

      await _db.putFoodSearchCache(
        queryNorm: queryNorm,
        lang: lang,
        resultsJson: jsonEncode(
          items.map((item) => item.toJson()).toList(growable: false),
        ),
      );
      return FoodSearchOutcome(items: items, isFromCache: false);
    } on DioException catch (error) {
      final failure = mapDioExceptionToFailure(error);
      if (failure is NetworkFailure || failure is TimeoutFailure) {
        final cached = await _db.getFoodSearchCache(queryNorm, lang);
        if (cached != null) {
          final decoded = jsonDecode(cached.resultsJson);
          if (decoded is List<Object?>) {
            final items = decoded
                .whereType<Map<Object?, Object?>>()
                .map(
                  (entry) => FoodSearchItem.fromJson(
                    Map<String, dynamic>.from(
                      entry.map((k, v) => MapEntry<String, dynamic>('$k', v)),
                    ),
                  ),
                )
                .toList(growable: false);
            return FoodSearchOutcome(items: items, isFromCache: true);
          }
        }
      }
      throw failure;
    }
  }

  @override
  Future<String> createFood(ManualFoodDraft draft) async {
    return _postCreateFood(draft.toFoodCreateJson());
  }

  Future<String> _postCreateFood(Map<String, dynamic> payload) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/foods/',
        data: payload,
      );
      final id = response.data?['id'] as String?;
      if (id == null || id.isEmpty) {
        throw const UnknownFailure();
      }
      return id;
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  Future<String> _materializeVnFood(FoodSearchItem food) async {
    final payload = <String, dynamic>{
      'name': food.name.trim().isNotEmpty
          ? food.name.trim()
          : (food.nameVi?.trim() ?? 'Food'),
      if (food.nameVi != null && food.nameVi!.trim().isNotEmpty)
        'name_vi': food.nameVi!.trim(),
      'calories_per_100g': food.caloriesPer100g,
      'protein_g': food.proteinG,
      'carbs_g': food.carbsG,
      'fat_g': food.fatG,
      'fiber_g': food.fiberG,
      'serving_size_g': food.servingSizeG,
      if (food.vnFoodId != null) 'vn_food_id': food.vnFoodId,
      'source': 'vn_database',
    };
    return _postCreateFood(payload);
  }

  Future<void> _postCreateFoodLog(Map<String, dynamic> payload) async {
    try {
      await _dio.post<Map<String, dynamic>>('/food-logs', data: payload);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<DiaryMutationOutcome> logSearchResult({
    required String userId,
    required FoodSearchItem food,
    required double quantityG,
    required MealType mealType,
    required String dateIso,
    String? note,
  }) async {
    final trimmedNote = note?.trim();
    final loggedAt = loggedAtUtcForDateIso(dateIso);
    try {
      final resolvedFoodId = food.isVnDatabaseEntry
          ? await _materializeVnFood(food)
          : food.id;
      await _postCreateFoodLog(<String, dynamic>{
        'food_id': resolvedFoodId,
        'quantity_g': quantityG,
        'meal_type': mealType.wireValue,
        'logged_at': loggedAt,
        if (trimmedNote != null && trimmedNote.isNotEmpty) 'note': trimmedNote,
      });
      return const DiaryMutationOutcome(queuedOffline: false);
    } on AppFailure catch (failure) {
      if (failure is NetworkFailure || failure is TimeoutFailure) {
        final queuePayload = <String, dynamic>{
          'kind': food.isVnDatabaseEntry ? 'vn_food_log' : 'food_log',
          if (food.isVnDatabaseEntry) 'vn_food': food.toJson(),
          if (!food.isVnDatabaseEntry) 'food_id': food.id,
          'quantity_g': quantityG,
          'meal_type': mealType.wireValue,
          'logged_at': loggedAt,
          if (trimmedNote != null && trimmedNote.isNotEmpty)
            'note': trimmedNote,
        };
        await _db.enqueueFoodLogMutation(
          clientRequestId: _uuid.v4(),
          userId: userId,
          opType: 'create',
          payloadJson: jsonEncode(queuePayload),
        );
        return const DiaryMutationOutcome(queuedOffline: true);
      }
      rethrow;
    }
  }

  @override
  Future<DiaryMutationOutcome> logManualFood({
    required String userId,
    required ManualFoodDraft draft,
    required String dateIso,
  }) async {
    final foodPayload = draft.toFoodCreateJson();
    final trimmedNote = draft.note?.trim();
    try {
      final createdFoodId = await _postCreateFood(foodPayload);
      await _postCreateFoodLog(<String, dynamic>{
        'food_id': createdFoodId,
        'quantity_g': draft.quantityG,
        'meal_type': draft.mealType.wireValue,
        'logged_at': draft.loggedAtIso,
        if (trimmedNote != null && trimmedNote.isNotEmpty) 'note': trimmedNote,
      });
      return const DiaryMutationOutcome(queuedOffline: false);
    } on AppFailure catch (failure) {
      if (failure is NetworkFailure || failure is TimeoutFailure) {
        final queuePayload = <String, dynamic>{
          'kind': 'manual_food_log',
          'food': foodPayload,
          'quantity_g': draft.quantityG,
          'meal_type': draft.mealType.wireValue,
          'logged_at': draft.loggedAtIso,
          if (trimmedNote != null && trimmedNote.isNotEmpty)
            'note': trimmedNote,
        };
        await _db.enqueueFoodLogMutation(
          clientRequestId: _uuid.v4(),
          userId: userId,
          opType: 'create',
          payloadJson: jsonEncode(queuePayload),
        );
        return const DiaryMutationOutcome(queuedOffline: true);
      }
      rethrow;
    }
  }

  @override
  Future<void> updateFoodLog({
    required String userId,
    required FoodLogEditDraft draft,
  }) async {
    try {
      await _dio.patch<Map<String, dynamic>>(
        '/food-logs/${draft.logId}',
        data: draft.toPatchJson(),
      );
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<DiaryMutationOutcome> deleteFoodLog({
    required String userId,
    required String logId,
  }) async {
    try {
      await _dio.delete<void>('/food-logs/$logId');
      return const DiaryMutationOutcome(queuedOffline: false);
    } on DioException catch (error) {
      final failure = mapDioExceptionToFailure(error);
      if (failure is NetworkFailure || failure is TimeoutFailure) {
        await _db.enqueueFoodLogMutation(
          clientRequestId: _uuid.v4(),
          userId: userId,
          opType: 'delete',
          targetLogId: logId,
          payloadJson: jsonEncode(<String, dynamic>{'log_id': logId}),
        );
        return const DiaryMutationOutcome(queuedOffline: true);
      }
      throw failure;
    }
  }

  @override
  Future<OfflineSyncResult> flushOfflineQueue(String userId) async {
    final pending = await _db.getPendingFoodLogMutations(userId);
    var synced = 0;

    for (final entry in pending) {
      try {
        if (entry.opType == 'delete') {
          final logId = entry.targetLogId;
          if (logId != null && logId.isNotEmpty) {
            try {
              await _dio.delete<void>('/food-logs/$logId');
            } on DioException catch (error) {
              if (error.response?.statusCode != 404) {
                throw mapDioExceptionToFailure(error);
              }
            }
          }
          await _db.removeFoodLogMutation(entry.clientRequestId);
          synced++;
        } else if (entry.opType == 'create') {
          final payload = jsonDecode(entry.payloadJson) as Map<String, dynamic>;
          final kind = payload['kind'] as String?;
          String foodId;
          if (kind == 'vn_food_log') {
            final rawFood = payload['vn_food'] as Map<String, dynamic>;
            foodId = await _materializeVnFood(FoodSearchItem.fromJson(rawFood));
          } else if (kind == 'manual_food_log') {
            final rawFood = payload['food'] as Map<String, dynamic>;
            foodId = await _postCreateFood(rawFood);
          } else {
            foodId = (payload['food_id'] as String?) ?? '';
          }
          if (foodId.isNotEmpty) {
            await _postCreateFoodLog(<String, dynamic>{
              'food_id': foodId,
              'quantity_g': payload['quantity_g'],
              'meal_type': payload['meal_type'],
              'logged_at': payload['logged_at'],
              if (payload['note'] != null) 'note': payload['note'],
            });
          }
          await _db.removeFoodLogMutation(entry.clientRequestId);
          synced++;
        } else {
          await _db.removeFoodLogMutation(entry.clientRequestId);
        }
      } on AppFailure catch (failure) {
        if (failure is NetworkFailure || failure is TimeoutFailure) {
          break;
        }
        // Leave non-retryable entries removed only if 404/invalid? Keep for
        // visibility on unexpected 5xx; skip ahead cleanly on 4xx validation.
        if (failure.statusCode != null &&
            failure.statusCode! >= 400 &&
            failure.statusCode! < 500 &&
            failure.statusCode != 401) {
          await _db.removeFoodLogMutation(entry.clientRequestId);
        } else {
          break;
        }
      }
    }

    final remaining = (await _db.getPendingFoodLogMutations(userId)).length;
    return OfflineSyncResult(syncedCount: synced, remainingCount: remaining);
  }

  @override
  Future<int> countPendingOfflineMutations(String userId) async {
    final rows = await _db.getPendingFoodLogMutations(userId);
    return rows.length;
  }
}
