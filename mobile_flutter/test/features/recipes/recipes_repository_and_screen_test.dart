import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mupy/core/config/quota_policy.dart';
import 'package:mupy/core/errors/app_failure.dart';
import 'package:mupy/core/l10n/generated/app_localizations.dart';
import 'package:mupy/core/providers/app_providers.dart';
import 'package:mupy/core/router/route_paths.dart';
import 'package:mupy/core/storage/app_database.dart';
import 'package:mupy/core/storage/secure_storage_keys.dart';
import 'package:mupy/core/theme/app_theme.dart';
import 'package:mupy/features/authentication/domain/auth_models.dart';
import 'package:mupy/features/dashboard/data/dashboard_repository.dart';
import 'package:mupy/features/dashboard/domain/dashboard_models.dart';
import 'package:mupy/features/food_diary/data/diary_repository.dart';
import 'package:mupy/features/food_diary/domain/diary_models.dart';
import 'package:mupy/features/recipes/data/recipe_repository.dart';
import 'package:mupy/features/recipes/domain/recipe_models.dart';
import 'package:mupy/features/recipes/presentation/screens/recipes_screen.dart';
import 'package:mupy/features/subscription/data/revenuecat_adapter.dart';
import 'package:mupy/features/subscription/domain/subscription_models.dart';
import 'package:mupy/features/virtual_garden/data/garden_repository.dart';
import 'package:mupy/features/virtual_garden/domain/garden_models.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);
  final ResponseBody Function(RequestOptions options) handler;
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResp(Object data, {int status = 200}) =>
    ResponseBody.fromString(
      jsonEncode(data),
      status,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );

class _FakeRecipeRepo implements RecipeRepository {
  _FakeRecipeRepo(this.recipes);
  final List<RecipeModel> recipes;
  int loggedCount = 0;
  bool? lastPinValue;

  @override
  Future<List<RecipeModel>> listRecipes({
    String? query,
    CancelToken? cancelToken,
  }) async => List<RecipeModel>.from(recipes);

  @override
  Future<RecipeModel> createRecipe(RecipeCreatePayload payload) async {
    final created = RecipeModel(
      id: 'rec-created',
      userId: 'u1',
      label: payload.label,
      name: payload.label,
      pinned: false,
      source: payload.source,
      servings: payload.servings,
      kcal: payload.kcal,
      recipeText: payload.recipeText,
      createdAt: DateTime.utc(2026, 12, 30),
      updatedAt: DateTime.utc(2026, 12, 30),
    );
    recipes.insert(0, created);
    return created;
  }

  @override
  Future<RecipeModel> updateRecipe(
    String recipeId,
    RecipeCreatePayload payload,
  ) async => recipes.first;

  @override
  Future<RecipeModel> togglePin(String recipeId, {required bool pinned}) async {
    lastPinValue = pinned;
    final idx = recipes.indexWhere((r) => r.id == recipeId);
    final updated = recipes[idx].copyWith(pinned: pinned);
    recipes[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteRecipe(String recipeId) async =>
      recipes.removeWhere((r) => r.id == recipeId);

  @override
  Future<String> localizeRecipe(String recipeId, String locale) async => 'EN';

  @override
  Future<GeneratedRecipeDraft> generateFromName({
    required String dishName,
    required String locale,
  }) async => GeneratedRecipeDraft(
    label: dishName,
    servings: 2,
    kcal: 450,
    recipeText: 'Steps for $dishName',
    sourceReliability: 'high',
  );

  @override
  Future<GeneratedRecipeDraft> generateFromUrl({
    required String url,
    required String locale,
  }) async => throw UnimplementedError();

  @override
  Future<RecipeOptimizeResult> optimizeRecipe({
    required String recipeText,
    required double kcal,
    required int servings,
    required List<RecipeIngredientModel> ingredients,
    required String locale,
  }) async => throw const PremiumRequiredFailure();

  @override
  Future<void> logRecipeToDiary({
    required String recipeId,
    required double servingsLogged,
    required MealType mealType,
    required String dateIso,
    String? note,
  }) async {
    loggedCount++;
  }

  @override
  Future<List<RecipeCollectionModel>> loadCollections(String userId) async =>
      const <RecipeCollectionModel>[];

  @override
  Future<void> saveCollections(
    String userId,
    List<RecipeCollectionModel> collections,
  ) async {}
}

class _StubDashRepo implements DashboardRepository {
  int loadCalls = 0;
  @override
  Future<DashboardSummaryResult> loadDailySummary({
    required String userId,
    required String dateIso,
    CancelToken? cancelToken,
    bool forceRefresh = false,
  }) async {
    loadCalls++;
    return DashboardSummaryResult(
      summary: DailySummaryModel.empty(dateIso, calorieGoal: 2000),
      isFromCache: false,
    );
  }
}

class _StubDiaryRepo implements DiaryRepository {
  @override
  Future<int> countPendingOfflineMutations(String userId) async => 0;
  @override
  Future<String> createFood(ManualFoodDraft draft) async => 'f';
  @override
  Future<DiaryMutationOutcome> deleteFoodLog({
    required String userId,
    required String logId,
  }) async => const DiaryMutationOutcome(queuedOffline: false);
  @override
  Future<List<DateLogStats>> fetchDatesWithLogs({
    required String monthIso,
    CancelToken? cancelToken,
  }) async => const <DateLogStats>[];
  @override
  Future<OfflineSyncResult> flushOfflineQueue(String userId) async =>
      const OfflineSyncResult(syncedCount: 0, remainingCount: 0);
  @override
  Future<DiaryMutationOutcome> logManualFood({
    required String userId,
    required ManualFoodDraft draft,
    required String dateIso,
  }) async => const DiaryMutationOutcome(queuedOffline: false);
  @override
  Future<DiaryMutationOutcome> logSearchResult({
    required String userId,
    required FoodSearchItem food,
    required double quantityG,
    required MealType mealType,
    required String dateIso,
    String? note,
  }) async => const DiaryMutationOutcome(queuedOffline: false);
  @override
  Future<FoodSearchOutcome> searchFoods({
    required String query,
    required String langCode,
    int limit = 20,
    CancelToken? cancelToken,
  }) async =>
      const FoodSearchOutcome(items: <FoodSearchItem>[], isFromCache: false);
  @override
  Future<void> updateFoodLog({
    required String userId,
    required FoodLogEditDraft draft,
  }) async {}
}

class _StubGardenRepo implements GardenRepository {
  @override
  Future<GardenStateModel> fetchGardenState({CancelToken? cancelToken}) async =>
      GardenStateModel.initial();
  @override
  Future<ClaimMilestoneResult> claimMilestone(String code) async =>
      throw UnimplementedError();
  @override
  Future<GardenStateModel> updateTheme(GardenBiome biome) async =>
      throw UnimplementedError();
}

class _TestAuth extends AuthController {
  @override
  AuthState build() => const AuthState(
    initialized: true,
    session: AuthSessionSnapshot(accessToken: 't', userId: 'u1', email: 'u@a'),
    backendUser: BackendUser(
      id: 'u1',
      email: 'u@a',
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

void main() {
  test('ApiRecipeRepository maps contracts, Drift collections, 403 optimize, and 429 quota', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final adapter = _StubAdapter((options) {
      if (options.path == '/recipes/optimize') {
        return _jsonResp(<String, dynamic>{
          'detail': <String, dynamic>{'error': 'premium_required'},
        }, status: 403);
      }
      if (options.path == '/recipes/generate-from-name') {
        return _jsonResp(<String, dynamic>{
          'detail': <String, dynamic>{
            'code': 'ai_quota_exhausted',
            'feature': 'recipe_ai',
            'plan': 'free',
            'limit': 60,
            'used': 60,
            'remaining': 0,
            'reset_at': '2027-01-01T00:00:00Z',
          },
        }, status: 429);
      }
      if (options.path == '/food-logs/from-recipe') {
        return _jsonResp(<String, dynamic>{'id': 'log-r1'}, status: 201);
      }
      return _jsonResp(<String, dynamic>{
        'id': 'r1',
        'user_id': 'u1',
        'label': 'Pho',
        'name': 'Pho',
        'pinned': true,
        'source': 'url',
        'servings': 2,
        'kcal': 420,
        'recipe_text': 'Boil',
        'created_at': '2026-12-30T00:00:00Z',
        'updated_at': '2026-12-30T00:00:00Z',
      });
    });

    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = adapter;
    final repo = ApiRecipeRepository(dio: dio, database: db);

    await repo.togglePin('r1', pinned: true);
    await repo.logRecipeToDiary(
      recipeId: 'r1',
      servingsLogged: 1.5,
      mealType: MealType.dinner,
      dateIso: '2026-12-30',
    );
    final logBody = adapter.requests[1].data! as Map<String, dynamic>;
    expect(logBody['servings_logged'], 1.5);
    expect(logBody['meal_type'], 'dinner');

    await expectLater(
      () => repo.optimizeRecipe(
        recipeText: 'x',
        kcal: 400,
        servings: 1,
        ingredients: const <RecipeIngredientModel>[],
        locale: 'vi',
      ),
      throwsA(isA<PremiumRequiredFailure>()),
    );

    await expectLater(
      () => repo.generateFromName(dishName: 'Pho', locale: 'vi'),
      throwsA(
        isA<AiQuotaExhaustedFailure>().having(
          (f) => f.detail.feature,
          'feature',
          QuotaPoolKey.recipeAi,
        ),
      ),
    );

    await repo.saveCollections('u1', const <RecipeCollectionModel>[
      RecipeCollectionModel(
        id: 'c1',
        name: 'Eat Clean',
        recipeIds: <String>['r1'],
      ),
    ]);
    final loadedCols = await repo.loadCollections('u1');
    expect(loadedCols.single.name, 'Eat Clean');
    expect(loadedCols.single.recipeIds, <String>['r1']);
  });

  testWidgets(
    'RecipesScreen renders list, pins recipe, logs to diary, and gates Optimize for Free -> /paywall',
    (tester) async {
      final recipeRepo = _FakeRecipeRepo(<RecipeModel>[
        RecipeModel(
          id: 'rec-1',
          userId: 'u1',
          label: 'Cơm gạo lứt cá hồi',
          name: 'Cơm gạo lứt cá hồi',
          pinned: false,
          source: 'url',
          servings: 2,
          kcal: 510,
          proteinG: 36,
          carbsG: 48,
          fatG: 18,
          recipeText: 'Áp chảo cá hồi.',
          createdAt: DateTime.utc(2026, 12, 30),
          updatedAt: DateTime.utc(2026, 12, 30),
        ),
      ]);
      final dashRepo = _StubDashRepo();

      final router = GoRouter(
        initialLocation: '/recipes',
        routes: <RouteBase>[
          GoRoute(path: '/recipes', builder: (_, _) => const RecipesScreen()),
          GoRoute(
            path: RoutePaths.paywall,
            builder: (_, _) => const Scaffold(body: Text('PAYWALL_ROUTE')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            authControllerProvider.overrideWith(_TestAuth.new),
            subscriptionControllerProvider.overrideWith(() => _TestSub(false)),
            recipeRepositoryProvider.overrideWithValue(recipeRepo),
            dashboardRepositoryProvider.overrideWithValue(dashRepo),
            diaryRepositoryProvider.overrideWithValue(_StubDiaryRepo()),
            gardenRepositoryProvider.overrideWithValue(_StubGardenRepo()),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            theme: GreenhouseTheme.light(),
            locale: const Locale('vi'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cơm gạo lứt cá hồi'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('recipe_pin_rec-1')));
      await tester.pumpAndSettle();
      expect(recipeRepo.lastPinValue, isTrue);

      await tester.tap(
        find.byKey(const ValueKey<String>('recipe_quick_log_rec-1')),
      );
      await tester.pumpAndSettle();
      expect(recipeRepo.loggedCount, 1);
      expect(dashRepo.loadCalls, greaterThan(0));

      await tester.tap(find.byKey(const ValueKey<String>('recipe_card_rec-1')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('recipe_optimize_rec-1')),
      );
      await tester.pumpAndSettle();
      expect(find.text('PAYWALL_ROUTE'), findsOneWidget);
    },
  );
}
