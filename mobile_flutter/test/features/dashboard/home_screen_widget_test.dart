import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mupy/core/l10n/generated/app_localizations.dart';
import 'package:mupy/core/providers/app_providers.dart';
import 'package:mupy/core/storage/secure_storage_keys.dart';
import 'package:mupy/core/theme/app_theme.dart';
import 'package:mupy/features/authentication/domain/auth_models.dart';
import 'package:mupy/features/dashboard/data/dashboard_repository.dart';
import 'package:mupy/features/dashboard/domain/dashboard_models.dart';
import 'package:mupy/features/dashboard/presentation/screens/home_screen.dart';
import 'package:mupy/features/dashboard/presentation/widgets/calorie_progress_ring.dart';
import 'package:mupy/features/dashboard/presentation/widgets/macro_progress_card.dart';
import 'package:mupy/features/dashboard/presentation/widgets/water_tracker_card.dart';

class _FakeDashboardRepo implements DashboardRepository {
  _FakeDashboardRepo({this.syncWater = true});

  final bool syncWater;
  int _pending = 0;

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
      calorieGoal: 2000,
      proteinGoalG: 130,
      carbsGoalG: 220,
      fatGoalG: 65,
      logs: const <FoodLogEntryModel>[
        FoodLogEntryModel(
          id: 'l1',
          mealType: MealType.lunch,
          caloriesTotal: 700,
          proteinTotalG: 45,
          carbsTotalG: 80,
          fatTotalG: 20,
          quantityG: 350,
          loggedAt: '2026-12-27T05:00:00Z',
          displayName: 'Pho Bo',
        ),
      ],
    ),
    isFromCache: false,
  );

  @override
  Future<DailyWaterSummaryModel> loadDailyWater({
    required String userId,
    required String dateIso,
    int fallbackGoalMl = 2000,
    CancelToken? cancelToken,
  }) async =>
      DailyWaterSummaryModel(dateIso: dateIso, totalMl: 1000, goalMl: 2000);

  @override
  Future<WaterLogWriteResult> logWater({
    required String userId,
    required int amountMl,
    required DateTime loggedAt,
    String? clientRequestId,
  }) async {
    if (!syncWater) _pending += 1;
    return WaterLogWriteResult(
      clientRequestId: clientRequestId ?? 'w-1',
      synced: syncWater,
    );
  }

  @override
  Future<int> getPendingWaterCount(String userId) async => _pending;

  @override
  Future<int> flushPendingWaterLogs(String userId) async => 0;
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
        dailyWaterGoalMl: 2000,
      ),
    ),
  );

  @override
  Future<void> initialize() async {}
}

Widget _wrapHome({
  required DashboardRepository repo,
  ThemeData? theme,
  Locale locale = const Locale('vi'),
  bool disableAnimations = false,
}) {
  return ProviderScope(
    overrides: [
      secureStoreProvider.overrideWithValue(InMemorySecureStore()),
      authControllerProvider.overrideWith(_TestAuthController.new),
      dashboardRepositoryProvider.overrideWithValue(repo),
    ],
    child: MaterialApp(
      theme: theme ?? GreenhouseTheme.light(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          disableAnimations: disableAnimations,
        ),
        child: const HomeScreen(),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'renders ring, macros, water card, and updates total on +250 ml offline tap',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _wrapHome(repo: _FakeDashboardRepo(syncWater: false)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CalorieProgressRing), findsOneWidget);
      expect(find.byType(MacroProgressCard), findsOneWidget);
      expect(find.text('800'), findsOneWidget); // remaining 2000 - 1200

      final add250 = find.byKey(const ValueKey<String>('water_add_250'));
      await tester.scrollUntilVisible(
        add250,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.byType(WaterTrackerCard), findsOneWidget);
      expect(find.text('1000 / 2000 ml'), findsOneWidget);

      await tester.tap(add250);
      await tester.pumpAndSettle();

      expect(find.text('1250 / 2000 ml'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('water_pending_badge')),
        findsOneWidget,
      );
    },
  );

  testWidgets('renders cleanly in Dark English mode with Reduced Motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapHome(
        repo: _FakeDashboardRepo(),
        theme: GreenhouseTheme.dark(),
        locale: const Locale('en'),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Mupy'), findsOneWidget);
    expect(find.text('Macronutrients'), findsOneWidget);
    expect(find.text('Water intake'), findsOneWidget);
  });
}
