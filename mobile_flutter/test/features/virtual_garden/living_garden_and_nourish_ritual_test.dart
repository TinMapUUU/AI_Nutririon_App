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
import 'package:mupy/features/subscription/data/revenuecat_adapter.dart';
import 'package:mupy/features/subscription/domain/subscription_models.dart';
import 'package:mupy/features/virtual_garden/data/garden_repository.dart';
import 'package:mupy/features/virtual_garden/domain/garden_models.dart';
import 'package:mupy/features/virtual_garden/domain/living_garden_physics.dart';
import 'package:mupy/features/virtual_garden/presentation/screens/garden_screen.dart';
import 'package:mupy/features/virtual_garden/presentation/widgets/living_botanical_painter.dart';

class _RichDashboardRepo implements DashboardRepository {
  @override
  Future<DashboardSummaryResult> loadDailySummary({
    required String userId,
    required String dateIso,
    CancelToken? cancelToken,
    bool forceRefresh = false,
  }) async => DashboardSummaryResult(
    summary: DailySummaryModel(
      dateIso: dateIso,
      totalCalories: 1350,
      totalProteinG: 92,
      totalCarbsG: 145,
      totalFatG: 41,
      totalFiberG: 16.5,
      calorieGoal: 2000,
      proteinGoalG: 130,
      logs: const <FoodLogEntryModel>[
        FoodLogEntryModel(
          id: 'l1',
          mealType: MealType.lunch,
          caloriesTotal: 680,
          proteinTotalG: 48,
          carbsTotalG: 68,
          fatTotalG: 21,
          fiberTotalG: 11.2,
          quantityG: 380,
          loggedAt: '2026-12-31T05:00:00Z',
          displayName: 'Cơm gà áp chảo',
        ),
      ],
    ),
    isFromCache: false,
  );
}

class _StubGardenRepo implements GardenRepository {
  final GardenStateModel _state = const GardenStateModel(
    currentStreak: 5,
    longestStreak: 7,
    growthStage: 3,
    xpPoints: 200,
    balancedNutritionDays: 3,
    activeTheme: GardenBiome.classic,
  );

  @override
  Future<GardenStateModel> fetchGardenState({CancelToken? cancelToken}) async =>
      _state;
  @override
  Future<ClaimMilestoneResult> claimMilestone(String achievementCode) async =>
      throw UnimplementedError();
  @override
  Future<GardenStateModel> updateTheme(GardenBiome biome) async =>
      _state.copyWith(activeTheme: biome);
}

class _TestAuth extends AuthController {
  @override
  AuthState build() => const AuthState(
    initialized: true,
    session: AuthSessionSnapshot(
      accessToken: 't',
      userId: 'u-garden',
      email: 'g@mupy.app',
    ),
    backendUser: BackendUser(
      id: 'u-garden',
      email: 'g@mupy.app',
      name: 'Lan',
      onboardingCompleted: true,
    ),
  );

  @override
  Future<void> initialize() async {}
}

class _TestSub extends SubscriptionController {
  @override
  SubscriptionState build() => const SubscriptionState(
    isInitialized: true,
    isPremium: true,
    guardState: PurchaseGuardState.active,
    packages: kFallbackPreviewOffers,
  );

  @override
  Future<void> refresh() async {}
}

void main() {
  test('resolveGardenTimeOfDay covers all 4 solar windows', () {
    expect(resolveGardenTimeOfDay(6), GardenTimeOfDay.dawn);
    expect(resolveGardenTimeOfDay(11), GardenTimeOfDay.day);
    expect(resolveGardenTimeOfDay(17), GardenTimeOfDay.sunset);
    expect(resolveGardenTimeOfDay(22), GardenTimeOfDay.night);
    expect(resolveGardenTimeOfDay(2), GardenTimeOfDay.night);
  });

  test('resolveGardenVitality reflects real logged nutrition and orbs', () {
    const idleGarden = GardenStateModel(
      currentStreak: 0,
      longestStreak: 0,
      growthStage: 1,
      xpPoints: 0,
      balancedNutritionDays: 0,
      activeTheme: GardenBiome.classic,
    );
    expect(
      resolveGardenVitality(garden: idleGarden, claimedOrbsToday: 0),
      GardenVitalityMood.thirsty,
    );
    expect(
      resolveGardenVitality(
        garden: idleGarden.copyWith(currentStreak: 2),
        claimedOrbsToday: 0,
      ),
      GardenVitalityMood.healthy,
    );
    expect(
      resolveGardenVitality(garden: idleGarden, claimedOrbsToday: 2),
      GardenVitalityMood.radiant,
    );
  });

  test('SpringSwayState deflects on impulse and damps cleanly to rest', () {
    final spring = SpringSwayState();
    spring.impulse(3.5);
    var maxAbs = 0.0;
    for (var i = 0; i < 400; i++) {
      spring.step(0.016);
      expect(spring.angle.isFinite, isTrue);
      if (spring.angle.abs() > maxAbs) maxAbs = spring.angle.abs();
    }
    expect(maxAbs, greaterThan(0.05));
    expect(spring.angle.abs(), lessThan(0.01));
    expect(spring.velocity.abs(), lessThan(0.05));
  });

  test('deriveTodayNutrientOrbs unlocks orbs strictly from real totals', () {
    const summary = DailySummaryModel(
      dateIso: '2026-12-31',
      totalCalories: 1350,
      totalProteinG: 92,
      totalCarbsG: 145,
      totalFatG: 41,
      totalFiberG: 16.5,
      calorieGoal: 2000,
      proteinGoalG: 130,
      logs: <FoodLogEntryModel>[
        FoodLogEntryModel(
          id: 'l1',
          mealType: MealType.lunch,
          caloriesTotal: 680,
          proteinTotalG: 48,
          carbsTotalG: 68,
          fatTotalG: 21,
          quantityG: 380,
          loggedAt: '2026-12-31T05:00:00Z',
        ),
      ],
    );

    final orbs = deriveTodayNutrientOrbs(
      summary: summary,
      claimedIds: const <String>{'meal_spark'},
    );
    expect(orbs.length, 4);
    expect(orbs.firstWhere((o) => o.id == 'meal_spark').claimed, isTrue);
    expect(orbs.firstWhere((o) => o.id == 'protein_drop').claimed, isFalse);
  });

  testWidgets(
    'GardenScreen renders LivingBotanicalPainter without Image.asset and persists absorbed Nutrient Orbs',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final store = InMemorySecureStore();
      final router = GoRouter(
        initialLocation: RoutePaths.garden,
        routes: <RouteBase>[
          GoRoute(
            path: RoutePaths.garden,
            builder: (_, _) => const GardenScreen(),
          ),
          GoRoute(
            path: RoutePaths.paywall,
            builder: (_, _) => const Scaffold(body: Text('PAYWALL_ROUTE')),
          ),
          GoRoute(
            path: RoutePaths.food3dViewer,
            builder: (_, _) => const Scaffold(body: Text('VIEW_3D_ROUTE')),
          ),
        ],
      );

      final container = ProviderContainer(
        overrides: [
          secureStoreProvider.overrideWithValue(store),
          authControllerProvider.overrideWith(_TestAuth.new),
          subscriptionControllerProvider.overrideWith(_TestSub.new),
          dashboardRepositoryProvider.overrideWithValue(_RichDashboardRepo()),
          gardenRepositoryProvider.overrideWithValue(_StubGardenRepo()),
        ],
      );
      addTearDown(container.dispose);

      // Load today's dashboard so real Nourish Ritual orbs spawn.
      await container
          .read(dashboardControllerProvider.notifier)
          .loadDate(DateTime.now());

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
            theme: GreenhouseTheme.light(),
            locale: const Locale('vi'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, widget) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(size: const Size(390, 844), disableAnimations: true),
              child: widget!,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Zero static Image.asset JPGs remain.
      expect(find.byType(Image), findsNothing);
      final initialPaintCount = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .where((cp) => cp.painter is LivingBotanicalPainter)
          .length;
      expect(initialPaintCount, greaterThanOrEqualTo(1)); // main stage

      expect(
        find.byKey(const ValueKey<String>('garden_vitality_chip')),
        findsOneWidget,
      );
      final nourishBtn = find.byKey(
        const ValueKey<String>('garden_nourish_btn'),
      );
      expect(nourishBtn, findsOneWidget);

      await tester.tap(nourishBtn);
      await tester.pumpAndSettle();

      // Scroll down to biome shelf and verify procedural thumbnails render cleanly.
      final biomeCard = find.byKey(
        const ValueKey<String>('garden_biome_classic'),
      );
      await tester.scrollUntilVisible(
        biomeCard,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      final biomePaintCount = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .where((cp) => cp.painter is LivingBotanicalPainter)
          .length;
      expect(biomePaintCount, greaterThanOrEqualTo(2));

      final savedRaw = await store.read(
        SecureStorageKeys.gardenRitualState('u-garden'),
      );
      expect(savedRaw, isNotNull);
      expect(savedRaw, contains('meal_spark'));
      expect(
        container.read(gardenControllerProvider).claimedRitualOrbIds,
        contains('meal_spark'),
      );
    },
  );
}
