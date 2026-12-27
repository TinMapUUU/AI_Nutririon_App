import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/core/providers/app_providers.dart';
import 'package:mupy/core/storage/app_database.dart';
import 'package:mupy/core/storage/secure_storage_keys.dart';
import 'package:mupy/features/authentication/domain/auth_models.dart';
import 'package:mupy/features/dashboard/data/dashboard_repository.dart';
import 'package:mupy/features/dashboard/domain/dashboard_models.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) => _handler(options);

  @override
  void close({bool force = false}) {}
}

class _TestAuthController extends AuthController {
  @override
  AuthState build() => const AuthState(
    initialized: true,
    session: AuthSessionSnapshot(
      accessToken: 'jwt',
      userId: 'u1',
      email: 'u1@mupy.app',
    ),
    backendUser: BackendUser(
      id: 'u1',
      email: 'u1@mupy.app',
      name: 'Mupy User',
      onboardingCompleted: true,
      profile: BackendUserProfile(
        heightCm: 170,
        weightKg: 65,
        goal: 'maintain',
        activityLevel: 'moderate',
        dailyCalorieGoal: 2000,
        dailyWaterGoalMl: 2000,
      ),
    ),
  );

  @override
  Future<void> initialize() async {}
}

void main() {
  group('ApiDashboardRepository', () {
    test(
      'returns Drift 60s fresh cached summary without hitting network',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        await db.upsertDailySummary(
          userId: 'u1',
          dateIso: '2026-12-27',
          payloadJson: jsonEncode(
            const DailySummaryModel(
              dateIso: '2026-12-27',
              totalCalories: 750,
              totalProteinG: 40,
              totalCarbsG: 90,
              totalFatG: 20,
              calorieGoal: 2000,
            ).toJson(),
          ),
        );

        var networkCalls = 0;
        final dio = Dio()
          ..httpClientAdapter = _StubAdapter((_) async {
            networkCalls += 1;
            throw Exception('should not hit network');
          });
        final repo = ApiDashboardRepository(dio: dio, database: db);

        final result = await repo.loadDailySummary(
          userId: 'u1',
          dateIso: '2026-12-27',
        );
        expect(result.isFromCache, isTrue);
        expect(result.summary.totalCalories, 750);
        expect(networkCalls, 0);
      },
    );

    test('falls back to stale Drift cache on network error', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.upsertDailySummary(
        userId: 'u1',
        dateIso: '2026-12-27',
        fetchedAt: DateTime.now().toUtc().subtract(const Duration(minutes: 10)),
        payloadJson: jsonEncode(
          const DailySummaryModel(
            dateIso: '2026-12-27',
            totalCalories: 500,
            totalProteinG: 25,
            totalCarbsG: 60,
            totalFatG: 15,
          ).toJson(),
        ),
      );

      final dio = Dio()
        ..httpClientAdapter = _StubAdapter((options) async {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        });
      final repo = ApiDashboardRepository(dio: dio, database: db);

      final result = await repo.loadDailySummary(
        userId: 'u1',
        dateIso: '2026-12-27',
      );
      expect(result.isFromCache, isTrue);
      expect(result.summary.totalCalories, 500);
    });

    test('queues offline water logs with strict 3-field schema and flushes idempotently', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      var online = false;
      final postedPayloads = <Map<String, dynamic>>[];

      final dio = Dio()
        ..httpClientAdapter = _StubAdapter((options) async {
          if (!online) {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
            );
          }
          final raw = options.data;
          if (raw is Map<String, dynamic>) {
            postedPayloads.add(raw);
          }
          return ResponseBody.fromString(
            jsonEncode(<String, dynamic>{
              'id': 'srv-1',
              'user_id': 'u1',
              'amount_ml': 250,
              'logged_at': DateTime.now().toUtc().toIso8601String(),
              'client_request_id': 'req-123',
              'created_at': DateTime.now().toUtc().toIso8601String(),
            }),
            201,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        });
      final repo = ApiDashboardRepository(dio: dio, database: db);

      final offlineWrite = await repo.logWater(
        userId: 'u1',
        amountMl: 250,
        loggedAt: DateTime.utc(2026, 12, 27, 8),
        clientRequestId: 'req-123',
      );
      expect(offlineWrite.synced, isFalse);
      expect(await repo.getPendingWaterCount('u1'), 1);

      // Reconnect and flush queued item.
      online = true;
      final syncedCount = await repo.flushPendingWaterLogs('u1');
      expect(syncedCount, 1);
      expect(await repo.getPendingWaterCount('u1'), 0);
      expect(postedPayloads, hasLength(1));
      expect(
        postedPayloads.first.keys.toSet(),
        equals(<String>{'amount_ml', 'logged_at', 'client_request_id'}),
      );
      expect(postedPayloads.first['client_request_id'], 'req-123');
    });
  });

  group('DashboardController race guard', () {
    test('ignores stale response when user quickly switches dates', () async {
      final firstCompleter = Completer<DashboardSummaryResult>();
      final secondCompleter = Completer<DashboardSummaryResult>();

      final container = ProviderContainer(
        overrides: [
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          authControllerProvider.overrideWith(_TestAuthController.new),
          dashboardRepositoryProvider.overrideWithValue(
            _RaceRepo(firstCompleter, secondCompleter),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(dashboardControllerProvider.notifier);
      final firstFuture = notifier.loadDate(DateTime(2026, 12, 26));
      final secondFuture = notifier.loadDate(DateTime(2026, 12, 27));

      secondCompleter.complete(
        const DashboardSummaryResult(
          summary: DailySummaryModel(
            dateIso: '2026-12-27',
            totalCalories: 900,
            totalProteinG: 50,
            totalCarbsG: 100,
            totalFatG: 30,
          ),
          isFromCache: false,
        ),
      );
      await secondFuture;

      firstCompleter.complete(
        const DashboardSummaryResult(
          summary: DailySummaryModel(
            dateIso: '2026-12-26',
            totalCalories: 100,
            totalProteinG: 5,
            totalCarbsG: 10,
            totalFatG: 2,
          ),
          isFromCache: false,
        ),
      );
      await firstFuture;

      expect(
        container.read(dashboardControllerProvider).summary?.dateIso,
        '2026-12-27',
      );
      expect(
        container.read(dashboardControllerProvider).summary?.totalCalories,
        900,
      );
    });
  });
}

class _RaceRepo implements DashboardRepository {
  _RaceRepo(this.first, this.second);

  final Completer<DashboardSummaryResult> first;
  final Completer<DashboardSummaryResult> second;

  @override
  Future<DashboardSummaryResult> loadDailySummary({
    required String userId,
    required String dateIso,
    CancelToken? cancelToken,
    bool forceRefresh = false,
  }) {
    if (dateIso == '2026-12-26') return first.future;
    return second.future;
  }

  @override
  Future<DailyWaterSummaryModel> loadDailyWater({
    required String userId,
    required String dateIso,
    int fallbackGoalMl = 2000,
    CancelToken? cancelToken,
  }) async => DailyWaterSummaryModel.empty(dateIso, goalMl: fallbackGoalMl);

  @override
  Future<WaterLogWriteResult> logWater({
    required String userId,
    required int amountMl,
    required DateTime loggedAt,
    String? clientRequestId,
  }) async => WaterLogWriteResult(
    clientRequestId: clientRequestId ?? 'w',
    synced: true,
  );

  @override
  Future<int> getPendingWaterCount(String userId) async => 0;

  @override
  Future<int> flushPendingWaterLogs(String userId) async => 0;
}
