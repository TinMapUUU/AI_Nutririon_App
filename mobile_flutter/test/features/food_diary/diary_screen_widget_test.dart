import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mupy/core/l10n/generated/app_localizations.dart';
import 'package:mupy/core/providers/app_providers.dart';
import 'package:mupy/core/router/route_paths.dart';
import 'package:mupy/core/storage/secure_storage_keys.dart';
import 'package:mupy/core/theme/app_theme.dart';
import 'package:mupy/features/authentication/domain/auth_models.dart';
import 'package:mupy/features/dashboard/data/dashboard_repository.dart';
import 'package:mupy/features/dashboard/domain/dashboard_models.dart';
import 'package:mupy/features/food_diary/data/diary_repository.dart';
import 'package:mupy/features/food_diary/domain/diary_models.dart';
import 'package:mupy/features/food_diary/presentation/screens/diary_screen.dart';
import 'package:mupy/features/subscription/data/revenuecat_adapter.dart';
import 'package:mupy/features/subscription/domain/subscription_models.dart';
import 'package:mupy/features/virtual_garden/data/garden_repository.dart';
import 'package:mupy/features/virtual_garden/domain/garden_models.dart';

class _FakeDiaryRepo implements DiaryRepository {
  _FakeDiaryRepo(this.logs);

  final List<FoodLogEntryModel> logs;
  String? lastUpdatedLogId;
  String? lastDeletedLogId;
  FoodSearchItem? lastAddedFood;
  ManualFoodDraft? lastManualDraft;

  @override
  Future<int> countPendingOfflineMutations(String userId) async => 0;

  @override
  Future<String> createFood(ManualFoodDraft draft) async => 'manual-1';

  @override
  Future<DiaryMutationOutcome> deleteFoodLog({
    required String userId,
    required String logId,
  }) async {
    lastDeletedLogId = logId;
    logs.removeWhere((item) => item.id == logId);
    return const DiaryMutationOutcome(queuedOffline: false);
  }

  @override
  Future<List<DateLogStats>> fetchDatesWithLogs({
    required String monthIso,
    CancelToken? cancelToken,
  }) async => <DateLogStats>[
    DateLogStats(
      dateIso: '$monthIso-10',
      totalCalories: 1900,
      calorieGoal: 2000,
      ratio: 0.95,
    ),
  ];

  @override
  Future<OfflineSyncResult> flushOfflineQueue(String userId) async =>
      const OfflineSyncResult(syncedCount: 0, remainingCount: 0);

  @override
  Future<DiaryMutationOutcome> logManualFood({
    required String userId,
    required ManualFoodDraft draft,
    required String dateIso,
  }) async {
    lastManualDraft = draft;
    logs.add(
      FoodLogEntryModel(
        id: 'log-manual-1',
        foodId: 'manual-1',
        mealType: draft.mealType,
        caloriesTotal: draft.caloriesPer100g * draft.quantityG / 100,
        proteinTotalG: draft.proteinG * draft.quantityG / 100,
        carbsTotalG: draft.carbsG * draft.quantityG / 100,
        fatTotalG: draft.fatG * draft.quantityG / 100,
        fiberTotalG: draft.fiberG * draft.quantityG / 100,
        quantityG: draft.quantityG,
        loggedAt: draft.loggedAtIso,
        displayName: draft.name,
      ),
    );
    return const DiaryMutationOutcome(queuedOffline: false);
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
    lastAddedFood = food;
    logs.add(
      FoodLogEntryModel(
        id: 'log-search-1',
        foodId: food.id,
        mealType: mealType,
        caloriesTotal: food.caloriesPer100g * quantityG / 100,
        proteinTotalG: food.proteinG * quantityG / 100,
        carbsTotalG: food.carbsG * quantityG / 100,
        fatTotalG: food.fatG * quantityG / 100,
        quantityG: quantityG,
        loggedAt: loggedAtUtcForDateIso(dateIso),
        displayName: food.nameVi ?? food.name,
      ),
    );
    return const DiaryMutationOutcome(queuedOffline: false);
  }

  @override
  Future<FoodSearchOutcome> searchFoods({
    required String query,
    required String langCode,
    int limit = 20,
    CancelToken? cancelToken,
  }) async => const FoodSearchOutcome(
    items: <FoodSearchItem>[
      FoodSearchItem(
        id: 'vn-101',
        name: 'Chicken Pho',
        nameVi: 'Phở Gà Ta',
        caloriesPer100g: 112,
        proteinG: 8.5,
        carbsG: 12.2,
        fatG: 2.8,
        servingSizeG: 400,
        source: 'food_database_vn',
      ),
    ],
    isFromCache: false,
  );

  @override
  Future<void> updateFoodLog({
    required String userId,
    required FoodLogEditDraft draft,
  }) async {
    lastUpdatedLogId = draft.logId;
  }
}

class _FakeDashRepo implements DashboardRepository {
  _FakeDashRepo(this.logs);
  final List<FoodLogEntryModel> logs;

  @override
  Future<DashboardSummaryResult> loadDailySummary({
    required String userId,
    required String dateIso,
    CancelToken? cancelToken,
    bool forceRefresh = false,
  }) async => DashboardSummaryResult(
    summary: DailySummaryModel(
      dateIso: dateIso,
      totalCalories: logs.fold(0, (s, e) => s + e.caloriesTotal),
      totalProteinG: logs.fold(0, (s, e) => s + e.proteinTotalG),
      totalCarbsG: logs.fold(0, (s, e) => s + e.carbsTotalG),
      totalFatG: logs.fold(0, (s, e) => s + e.fatTotalG),
      totalFiberG: logs.fold(0, (s, e) => s + (e.fiberTotalG ?? 0)),
      calorieGoal: 2000,
      logs: List<FoodLogEntryModel>.from(logs),
    ),
    isFromCache: false,
  );
}

class _StubGardenRepo implements GardenRepository {
  @override
  Future<GardenStateModel> fetchGardenState({CancelToken? cancelToken}) async =>
      GardenStateModel.initial();

  @override
  Future<ClaimMilestoneResult> claimMilestone(String achievementCode) async =>
      throw UnimplementedError();

  @override
  Future<GardenStateModel> updateTheme(GardenBiome biome) async =>
      throw UnimplementedError();
}

class _TestAuth extends AuthController {
  @override
  AuthState build() => const AuthState(
    initialized: true,
    session: AuthSessionSnapshot(
      accessToken: 't',
      userId: 'u1',
      email: 'u1@mupy.app',
    ),
    backendUser: BackendUser(
      id: 'u1',
      email: 'u1@mupy.app',
      name: 'Lan',
      onboardingCompleted: true,
      profile: BackendUserProfile(
        heightCm: 162,
        weightKg: 54,
        goal: 'maintain',
        activityLevel: 'moderate',
        dailyCalorieGoal: 2000,
      ),
    ),
  );

  @override
  Future<void> initialize() async {}
}

class _TestSub extends SubscriptionController {
  _TestSub(this._premium);
  final bool _premium;

  @override
  SubscriptionState build() => SubscriptionState(
    isInitialized: true,
    isPremium: _premium,
    guardState: _premium
        ? PurchaseGuardState.active
        : PurchaseGuardState.eligible,
    packages: kFallbackPreviewOffers,
    usage: _premium
        ? UsageSummarySnapshot.defaultPremium
        : UsageSummarySnapshot.defaultFree,
  );

  @override
  Future<void> refresh() async {}
}

Widget _wrap({
  required _FakeDiaryRepo diaryRepo,
  required _FakeDashRepo dashRepo,
  required bool isPremium,
}) {
  final router = GoRouter(
    initialLocation: '/diary',
    routes: <RouteBase>[
      GoRoute(path: '/diary', builder: (_, _) => const DiaryScreen()),
      GoRoute(
        path: RoutePaths.paywall,
        builder: (_, _) => const Scaffold(body: Text('PAYWALL_ROUTE')),
      ),
      GoRoute(
        path: RoutePaths.scan,
        builder: (_, _) => const Scaffold(body: Text('SCAN_ROUTE')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      secureStoreProvider.overrideWithValue(InMemorySecureStore()),
      authControllerProvider.overrideWith(_TestAuth.new),
      subscriptionControllerProvider.overrideWith(() => _TestSub(isPremium)),
      dashboardRepositoryProvider.overrideWithValue(dashRepo),
      diaryRepositoryProvider.overrideWithValue(diaryRepo),
      gardenRepositoryProvider.overrideWithValue(_StubGardenRepo()),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: GreenhouseTheme.light(),
      locale: const Locale('vi'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    ),
  );
}

void main() {
  testWidgets(
    'DiaryScreen renders 4 meal sections, calendar modal, search/add, edit, delete, and Free locked micro',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final logs = <FoodLogEntryModel>[
        const FoodLogEntryModel(
          id: 'log-1',
          foodId: 'f1',
          mealType: MealType.breakfast,
          caloriesTotal: 520,
          proteinTotalG: 32,
          carbsTotalG: 62,
          fatTotalG: 15,
          fiberTotalG: 4.5,
          quantityG: 420,
          loggedAt: '2026-12-30T00:30:00Z',
          displayName: 'Phở Bò Tái',
          vitamins: <String, double>{'vitamin_c_mg': 12.0},
        ),
      ];
      final diaryRepo = _FakeDiaryRepo(logs);
      final dashRepo = _FakeDashRepo(logs);

      await tester.pumpWidget(
        _wrap(diaryRepo: diaryRepo, dashRepo: dashRepo, isPremium: false),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('diary_meal_section_breakfast')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('diary_meal_section_lunch')),
        findsOneWidget,
      );
      expect(find.text('Phở Bò Tái'), findsOneWidget);

      // Expand log to verify Free locked micronutrients teaser
      await tester.tap(find.text('Phở Bò Tái'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('diary_unlock_micro_log-1')),
        findsOneWidget,
      );

      // Open calendar modal
      await tester.tap(
        find.byKey(const ValueKey<String>('diary_calendar_btn')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('diary_calendar_prev_month')),
        findsOneWidget,
      );
      Navigator.of(tester.element(find.byType(DiaryScreen))).pop();
      await tester.pumpAndSettle();

      // Open Add sheet for breakfast & search
      await tester.tap(
        find.byKey(const ValueKey<String>('diary_add_breakfast')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('diary_search_input')),
        'phở',
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('diary_search_item_vn-101')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('diary_search_submit_btn')),
      );
      await tester.pumpAndSettle();
      expect(diaryRepo.lastAddedFood?.id, 'vn-101');
      expect(find.text('Phở Gà Ta'), findsOneWidget);

      // Edit log-1
      await tester.tap(find.byKey(const ValueKey<String>('diary_edit_log-1')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('diary_edit_qty_input')),
        '300',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('diary_edit_save_btn')),
      );
      await tester.pumpAndSettle();
      expect(diaryRepo.lastUpdatedLogId, 'log-1');

      // Delete log-1
      await tester.tap(
        find.byKey(const ValueKey<String>('diary_delete_log-1')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('diary_delete_confirm_btn')),
      );
      await tester.pumpAndSettle();
      expect(diaryRepo.lastDeletedLogId, 'log-1');
    },
  );
}
