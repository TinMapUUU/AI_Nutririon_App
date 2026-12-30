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
import 'package:mupy/features/nutrition_insights/data/insights_repository.dart';
import 'package:mupy/features/nutrition_insights/domain/insights_models.dart';
import 'package:mupy/features/nutrition_insights/presentation/screens/nutrition_insights_screen.dart';
import 'package:mupy/features/nutrition_insights/presentation/widgets/calories_trend_chart.dart';
import 'package:mupy/features/nutrition_insights/presentation/widgets/macro_trend_chart.dart';
import 'package:mupy/features/subscription/data/revenuecat_adapter.dart';
import 'package:mupy/features/subscription/domain/subscription_models.dart';

class _FakeInsightsRepo implements InsightsRepository {
  @override
  Future<NutritionTrendsModel> fetchTrends({
    required String fromIso,
    required String toIso,
    CancelToken? cancelToken,
  }) async {
    return const NutritionTrendsModel(
      fromDateIso: '2026-12-24',
      toDateIso: '2026-12-30',
      timezone: 'Asia/Ho_Chi_Minh',
      days: <TrendDayPointModel>[
        TrendDayPointModel(
          dateIso: '2026-12-28',
          calories: 1920,
          calorieGoal: 2000,
          proteinG: 125,
          carbsG: 200,
          fatG: 60,
          goalHit: true,
        ),
        TrendDayPointModel(
          dateIso: '2026-12-29',
          calories: 2150,
          calorieGoal: 2000,
          proteinG: 132,
          carbsG: 230,
          fatG: 68,
          goalHit: true,
        ),
        TrendDayPointModel(
          dateIso: '2026-12-30',
          calories: 1750,
          calorieGoal: 2000,
          proteinG: 108,
          carbsG: 185,
          fatG: 54,
          goalHit: false,
        ),
      ],
    );
  }

  @override
  Future<WeeklyReportModel> fetchWeeklyReport({
    String? weekStartIso,
    CancelToken? cancelToken,
  }) async => const WeeklyReportModel(
    weekStartIso: '2026-12-24',
    weekEndIso: '2026-12-30',
    daysLogged: 7,
    averageCalories: 1940,
    averageProteinG: 122,
    averageCarbsG: 205,
    averageFatG: 61,
    averageFiberG: 25.0,
    daysWithinCalorieTarget: 5,
    micronutrientCoverageRatio: 0.85,
    note: 'Trung bình chỉ tính ngày có log.',
  );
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

  void setPremium(bool value) {
    state = state.copyWith(isPremium: value);
  }
}

Widget _wrapInsights({required bool isPremium}) {
  final router = GoRouter(
    initialLocation: '/insights',
    routes: <RouteBase>[
      GoRoute(
        path: '/insights',
        builder: (_, _) => const NutritionInsightsScreen(),
      ),
      GoRoute(
        path: RoutePaths.paywall,
        builder: (_, _) => const Scaffold(body: Text('PAYWALL_ROUTE')),
      ),
      GoRoute(
        path: RoutePaths.aiCoach,
        builder: (_, _) => const Scaffold(body: Text('COACH_ROUTE')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      secureStoreProvider.overrideWithValue(InMemorySecureStore()),
      subscriptionControllerProvider.overrideWith(() => _TestSub(isPremium)),
      insightsRepositoryProvider.overrideWithValue(_FakeInsightsRepo()),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: GreenhouseTheme.light(),
      locale: const Locale('vi'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
    ),
  );
}

void main() {
  testWidgets(
    'Free Insights renders 7-day fl_chart charts and locks 30-day range -> /paywall',
    (tester) async {
      await tester.pumpWidget(_wrapInsights(isPremium: false));
      await tester.pumpAndSettle();

      expect(find.byType(CaloriesTrendChart), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byType(MacroTrendChart),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.byType(MacroTrendChart), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('insights_range_30')),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('insights_range_30')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('insights_premium_lock_card')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('insights_unlock_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.text('PAYWALL_ROUTE'), findsOneWidget);
    },
  );

  testWidgets(
    'Premium Insights unlocks 30-day trends and displays weekly report card',
    (tester) async {
      await tester.pumpWidget(_wrapInsights(isPremium: true));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('insights_range_30')));
      await tester.pumpAndSettle();

      expect(find.byType(CaloriesTrendChart), findsOneWidget);
      final reportCard = find.byKey(
        const ValueKey<String>('insights_weekly_report_card'),
      );
      await tester.scrollUntilVisible(
        reportCard,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(reportCard, findsOneWidget);
    },
  );

  testWidgets(
    'Reactive Free -> PRO flip reloads locked 30-day Insights in-place',
    (tester) async {
      await tester.pumpWidget(_wrapInsights(isPremium: false));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('insights_range_30')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('insights_premium_lock_card')),
        findsOneWidget,
      );

      final container = ProviderScope.containerOf(
        tester.element(find.byType(NutritionInsightsScreen)),
      );
      (container.read(subscriptionControllerProvider.notifier) as _TestSub)
          .setPremium(true);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('insights_premium_lock_card')),
        findsNothing,
      );
      expect(find.byType(CaloriesTrendChart), findsOneWidget);
    },
  );
}
