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
import 'package:mupy/features/dashboard/presentation/screens/home_screen.dart';
import 'package:mupy/features/dashboard/presentation/widgets/calorie_progress_ring.dart';
import 'package:mupy/features/dashboard/presentation/widgets/greenhouse_terrarium_hero.dart';
import 'package:mupy/features/dashboard/presentation/widgets/macro_progress_card.dart';
import 'package:mupy/features/dashboard/presentation/widgets/micronutrient_card.dart';
import 'package:mupy/features/subscription/data/revenuecat_adapter.dart';
import 'package:mupy/features/subscription/domain/subscription_models.dart';
import 'package:mupy/features/virtual_garden/data/garden_repository.dart';
import 'package:mupy/features/virtual_garden/domain/garden_models.dart';
import 'package:mupy/features/virtual_garden/presentation/screens/garden_screen.dart';

class _FakeDashboardRepo implements DashboardRepository {
  @override
  Future<DashboardSummaryResult> loadDailySummary({
    required String userId,
    required String dateIso,
    CancelToken? cancelToken,
    bool forceRefresh = false,
  }) async => DashboardSummaryResult(
    summary: DailySummaryModel(
      dateIso: dateIso,
      totalCalories: 1200,
      totalProteinG: 80,
      totalCarbsG: 140,
      totalFatG: 35,
      totalFiberG: 18.5,
      calorieGoal: 2000,
      proteinGoalG: 130,
      carbsGoalG: 220,
      fatGoalG: 65,
      totalVitamins: const <String, double>{
        'vitamin_a_mcg': 500,
        'vitamin_c_mg': 60,
        'vitamin_d_mcg': 7.5,
        'vitamin_e_mg': 9.2,
        'vitamin_b12_mcg': 2.1,
      },
      totalMinerals: const <String, double>{
        'calcium_mg': 520,
        'iron_mg': 11,
        'magnesium_mg': 230,
        'potassium_mg': 1950,
        'zinc_mg': 7.4,
        'phosphorus_mg': 610,
      },
      micronutrientCoveredLogs: 1,
      micronutrientSources: const <String>['usda', 'ai_estimated'],
      logs: const <FoodLogEntryModel>[
        FoodLogEntryModel(
          id: 'l1',
          mealType: MealType.lunch,
          caloriesTotal: 700,
          proteinTotalG: 45,
          carbsTotalG: 80,
          fatTotalG: 20,
          fiberTotalG: 9.0,
          quantityG: 350,
          loggedAt: '2026-12-27T05:00:00Z',
          displayName: 'Pho Bo',
        ),
      ],
    ),
    isFromCache: false,
  );
}

class _FakeGardenRepo implements GardenRepository {
  GardenStateModel _state = GardenStateModel(
    currentStreak: 7,
    longestStreak: 7,
    growthStage: 3,
    xpPoints: 200,
    balancedNutritionDays: 3,
    activeTheme: GardenBiome.classic,
    achievements: <GardenAchievementModel>[
      GardenAchievementModel(
        achievementCode: 'nutrition_balance_3',
        xpReward: 150,
        unlockedAt: DateTime.utc(2026, 12, 28),
      ),
    ],
  );

  @override
  Future<GardenStateModel> fetchGardenState({CancelToken? cancelToken}) async =>
      _state;

  @override
  Future<ClaimMilestoneResult> claimMilestone(String achievementCode) async {
    _state = _state.copyWith(xpPoints: 350, growthStage: 4);
    return const ClaimMilestoneResult(
      achievementCode: 'nutrition_balance_3',
      xpAwarded: 150,
      xpPoints: 350,
      growthStage: 4,
      alreadyClaimed: false,
    );
  }

  @override
  Future<GardenStateModel> updateTheme(GardenBiome biome) async {
    _state = _state.copyWith(activeTheme: biome);
    return _state;
  }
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

class _TestSubController extends SubscriptionController {
  _TestSubController(this._premium);
  final bool _premium;

  @override
  SubscriptionState build() => SubscriptionState(
    isInitialized: true,
    isPremium: _premium,
    activePlanId: _premium ? SubscriptionPlanId.premiumAnnual : null,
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

Widget _wrapWithRouter({
  required Widget child,
  required bool isPremium,
  bool disableAnimations = true,
}) {
  final router = GoRouter(
    initialLocation: '/root',
    routes: <RouteBase>[
      GoRoute(path: '/root', builder: (_, _) => child),
      GoRoute(
        path: RoutePaths.paywall,
        builder: (_, _) => const Scaffold(body: Text('PAYWALL_ROUTE')),
      ),
      GoRoute(
        path: RoutePaths.garden,
        builder: (_, _) => const Scaffold(body: Text('GARDEN_ROUTE')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      secureStoreProvider.overrideWithValue(InMemorySecureStore()),
      authControllerProvider.overrideWith(_TestAuthController.new),
      dashboardRepositoryProvider.overrideWithValue(_FakeDashboardRepo()),
      gardenRepositoryProvider.overrideWithValue(_FakeGardenRepo()),
      subscriptionControllerProvider.overrideWith(
        () => _TestSubController(isPremium),
      ),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: GreenhouseTheme.light(),
      locale: const Locale('vi'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, widget) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          size: const Size(390, 844),
          disableAnimations: disableAnimations,
        ),
        child: widget!,
      ),
    ),
  );
}

void main() {
  testWidgets(
    'Free HomeScreen hides water, shows Fiber + locked micronutrients, and routes to /paywall',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _wrapWithRouter(child: const HomeScreen(), isPremium: false),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GreenhouseTerrariumHero), findsOneWidget);
      expect(find.byType(CalorieProgressRing), findsOneWidget);
      expect(find.byType(MacroProgressCard), findsOneWidget);
      expect(find.textContaining('Lv.3'), findsOneWidget);
      expect(find.text('1000 / 2000 ml'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('home_upgrade_pill')),
        findsOneWidget,
      );

      final microCard = find.byType(MicronutrientCard);
      await tester.scrollUntilVisible(
        microCard,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('18.5 / 30 g'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('micro_locked_teaser')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('micro_unlock_button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('PAYWALL_ROUTE'), findsOneWidget);
    },
  );

  testWidgets('Premium HomeScreen unlocks all 11 micronutrients tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      _wrapWithRouter(child: const HomeScreen(), isPremium: true),
    );
    await tester.pumpAndSettle();

    final vitTab = find.byKey(const ValueKey<String>('micro_tab_vitamins'));
    await tester.scrollUntilVisible(
      vitTab,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Vitamin C'), findsOneWidget);
    expect(find.text('Vitamin B12'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('micro_tab_minerals')));
    await tester.pumpAndSettle();
    expect(find.text('Canxi'), findsOneWidget);
    expect(find.text('Phốt pho'), findsOneWidget);
  });

  testWidgets(
    'GardenScreen claims milestone XP to evolve Lv.3 -> Lv.4 and locks Premium biomes for Free',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _wrapWithRouter(child: const GardenScreen(), isPremium: false),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nhà kính Mupy'), findsOneWidget);
      expect(find.text('Cấp 3/5 · 200 XP'), findsOneWidget);

      final claimBtn = find.byKey(
        const ValueKey<String>('garden_claim_nutrition_balance_3'),
      );
      await tester.scrollUntilVisible(
        claimBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(claimBtn);
      await tester.pumpAndSettle();

      final evolvedBadge = find.text('Cấp 4/5 · 350 XP');
      await tester.scrollUntilVisible(
        evolvedBadge,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(evolvedBadge, findsOneWidget);

      final bonsai = find.byKey(
        const ValueKey<String>('garden_biome_zen_bonsai'),
      );
      await tester.scrollUntilVisible(
        bonsai,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(bonsai);
      await tester.pumpAndSettle();
      expect(find.text('PAYWALL_ROUTE'), findsOneWidget);
    },
  );
}
