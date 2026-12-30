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
      ),
    ),
  );

  @override
  Future<void> initialize() async {}
}

void main() {
  group('ApiDashboardRepository', () {
    test('returns Drift 60s fresh cached summary with unified micronutrients without hitting network', () async {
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
            totalFiberG: 12.5,
            calorieGoal: 2000,
            totalVitamins: <String, double>{'vitamin_c_mg': 45},
            totalMinerals: <String, double>{'iron_mg': 6.2},
            micronutrientCoveredLogs: 2,
            micronutrientSources: <String>['usda', 'ai_estimated'],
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
      expect(result.summary.totalFiberG, 12.5);
      expect(result.summary.totalVitamins?['vitamin_c_mg'], 45);
      expect(result.summary.totalMinerals?['iron_mg'], 6.2);
      expect(result.summary.micronutrientSources, contains('usda'));
      expect(networkCalls, 0);
    });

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
}
