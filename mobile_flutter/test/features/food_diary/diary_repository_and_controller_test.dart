import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/core/storage/app_database.dart';
import 'package:mupy/features/dashboard/domain/dashboard_models.dart';
import 'package:mupy/features/food_diary/data/diary_repository.dart';
import 'package:mupy/features/food_diary/domain/diary_models.dart';

class _CapturedRequest {
  _CapturedRequest(this.method, this.path, this.data, this.queryParameters);
  final String method;
  final String path;
  final Object? data;
  final Map<String, dynamic> queryParameters;
}

class _StubHttpAdapter implements HttpClientAdapter {
  _StubHttpAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;
  final List<_CapturedRequest> requests = <_CapturedRequest>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(
      _CapturedRequest(
        options.method,
        options.path,
        options.data,
        Map<String, dynamic>.from(options.queryParameters),
      ),
    );
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('searchFoods caches results in Drift and falls back offline on NetworkFailure', () async {
    var failNetwork = false;
    final adapter = _StubHttpAdapter((options) {
      if (failNetwork) {
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'offline',
        );
      }
      return _jsonResponse(<Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'vn-42',
          'name': 'Chicken Pho',
          'name_vi': 'Phở Gà Ta',
          'calories_per_100g': 112.0,
          'protein_g': 8.5,
          'carbs_g': 12.2,
          'fat_g': 2.8,
          'serving_size_g': 400.0,
          'source': 'food_database_vn',
        },
      ]);
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = adapter;
    final repo = ApiDiaryRepository(dio: dio, database: db);

    final online = await repo.searchFoods(query: 'phở', langCode: 'vi');
    expect(online.isFromCache, isFalse);
    expect(online.items.single.id, 'vn-42');
    expect(online.items.single.isVnDatabaseEntry, isTrue);
    expect(online.items.single.vnFoodId, 42);

    failNetwork = true;
    final cached = await repo.searchFoods(query: 'PHỞ', langCode: 'vi');
    expect(cached.isFromCache, isTrue);
    expect(cached.items.single.nameVi, 'Phở Gà Ta');
  });

  test('logSearchResult materializes vn-{id} via POST /foods/ before POST /food-logs', () async {
    final adapter = _StubHttpAdapter((options) {
      if (options.path == '/foods/') {
        return _jsonResponse(<String, dynamic>{
          'id': 'uuid-vn-42',
        }, status: 201);
      }
      return _jsonResponse(<String, dynamic>{'id': 'log-1'}, status: 201);
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = adapter;
    final repo = ApiDiaryRepository(dio: dio, database: db);

    final outcome = await repo.logSearchResult(
      userId: 'u1',
      food: const FoodSearchItem(
        id: 'vn-42',
        name: 'Chicken Pho',
        nameVi: 'Phở Gà Ta',
        caloriesPer100g: 112,
        proteinG: 8.5,
        carbsG: 12.2,
        fatG: 2.8,
        servingSizeG: 400,
        source: 'food_database_vn',
      ),
      quantityG: 350,
      mealType: MealType.breakfast,
      dateIso: '2026-12-30',
    );

    expect(outcome.queuedOffline, isFalse);
    expect(
      adapter.requests.map((r) => '${r.method} ${r.path}').toList(),
      <String>['POST /foods/', 'POST /food-logs'],
    );
    final createFoodBody = adapter.requests[0].data! as Map<String, dynamic>;
    expect(createFoodBody['source'], 'vn_database');
    expect(createFoodBody['vn_food_id'], 42);
    final logBody = adapter.requests[1].data! as Map<String, dynamic>;
    expect(logBody['food_id'], 'uuid-vn-42');
    expect(logBody['quantity_g'], 350);
  });

  test('updateFoodLog strictly enforces FoodLogUpdate mutual exclusivity (food vs recipe)', () async {
    final adapter = _StubHttpAdapter((_) => _jsonResponse(<String, dynamic>{}));
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = adapter;
    final repo = ApiDiaryRepository(dio: dio, database: db);

    await repo.updateFoodLog(
      userId: 'u1',
      draft: const FoodLogEditDraft(
        logId: 'log-food',
        isRecipeBacked: false,
        quantityG: 250,
        mealType: MealType.lunch,
        note: 'ít cơm',
      ),
    );
    await repo.updateFoodLog(
      userId: 'u1',
      draft: const FoodLogEditDraft(
        logId: 'log-recipe',
        isRecipeBacked: true,
        servingsLogged: 1.5,
        mealType: MealType.dinner,
      ),
    );

    final foodPatch = adapter.requests[0].data! as Map<String, dynamic>;
    expect(foodPatch.containsKey('quantity_g'), isTrue);
    expect(foodPatch.containsKey('servings_logged'), isFalse);
    expect(foodPatch['note'], 'ít cơm');

    final recipePatch = adapter.requests[1].data! as Map<String, dynamic>;
    expect(recipePatch.containsKey('servings_logged'), isTrue);
    expect(recipePatch.containsKey('quantity_g'), isFalse);
  });

  test('offline create and delete mutations queue in Drift and flush in FIFO order', () async {
    var offline = true;
    final adapter = _StubHttpAdapter((options) {
      if (offline) {
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'offline',
        );
      }
      if (options.method == 'DELETE') {
        return ResponseBody.fromString('', 204);
      }
      return _jsonResponse(<String, dynamic>{'id': 'log-new'}, status: 201);
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = adapter;
    final repo = ApiDiaryRepository(dio: dio, database: db);

    final createOutcome = await repo.logSearchResult(
      userId: 'u1',
      food: const FoodSearchItem(
        id: 'food-1',
        name: 'Salmon',
        caloriesPer100g: 206,
        proteinG: 22,
        carbsG: 0,
        fatG: 12.5,
        servingSizeG: 150,
        source: 'usda',
      ),
      quantityG: 150,
      mealType: MealType.dinner,
      dateIso: '2026-12-30',
    );
    final deleteOutcome = await repo.deleteFoodLog(
      userId: 'u1',
      logId: 'log-old',
    );

    expect(createOutcome.queuedOffline, isTrue);
    expect(deleteOutcome.queuedOffline, isTrue);
    expect(await repo.countPendingOfflineMutations('u1'), 2);

    adapter.requests.clear();
    offline = false;
    final sync = await repo.flushOfflineQueue('u1');
    expect(sync.syncedCount, 2);
    expect(sync.remainingCount, 0);
    expect(
      adapter.requests.map((r) => '${r.method} ${r.path}').toList(),
      <String>['POST /food-logs', 'DELETE /food-logs/log-old'],
    );
  });
}
