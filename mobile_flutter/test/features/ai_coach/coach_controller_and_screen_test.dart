import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mupy/core/errors/app_failure.dart';
import 'package:mupy/core/l10n/generated/app_localizations.dart';
import 'package:mupy/core/providers/app_providers.dart';
import 'package:mupy/core/router/route_paths.dart';
import 'package:mupy/core/storage/secure_storage_keys.dart';
import 'package:mupy/core/theme/app_theme.dart';
import 'package:mupy/features/ai_coach/data/coach_repository.dart';
import 'package:mupy/features/ai_coach/domain/coach_models.dart';
import 'package:mupy/features/ai_coach/presentation/screens/ai_coach_screen.dart';
import 'package:mupy/features/subscription/data/revenuecat_adapter.dart';
import 'package:mupy/features/subscription/domain/subscription_models.dart';

class _FakeCoachRepo implements CoachRepository {
  String? lastRequestId;
  bool throwInProgress = false;
  bool requireDisclaimer = false;

  @override
  Future<List<CoachMessageModel>> fetchHistory({
    int limit = 50,
    CancelToken? cancelToken,
  }) async => const <CoachMessageModel>[];

  @override
  Future<CoachChatResponseModel> sendMessage({
    required String message,
    required String requestId,
    required CoachSessionContextModel session,
    String? dateIso,
  }) async {
    lastRequestId = requestId;
    if (throwInProgress) {
      throw const CoachRequestInProgressFailure(retryAfterSeconds: 1);
    }
    return CoachChatResponseModel(
      answer: 'Thử bữa tối giàu đạm với ức gà hoặc cá hồi.',
      session: const CoachSessionContextModel(mealContext: 'dinner'),
      appliedConstraints: const <CoachAppliedConstraintModel>[
        CoachAppliedConstraintModel(type: 'goal', label: 'Duy trì 2000 kcal'),
      ],
      recommendations: const <CoachRecommendationModel>[
        CoachRecommendationModel(
          id: 'r1',
          name: 'Salad ức gà bơ',
          reason: '34g Protein',
        ),
      ],
      quickReplies: const <String>['Đổi món khác'],
      confidence: 'high',
      disclaimerRequired: requireDisclaimer,
    );
  }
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

Widget _wrapCoach({required bool isPremium, required _FakeCoachRepo repo}) {
  final router = GoRouter(
    initialLocation: '/coach',
    routes: <RouteBase>[
      GoRoute(path: '/coach', builder: (_, _) => const AiCoachScreen()),
      GoRoute(
        path: RoutePaths.paywall,
        builder: (_, _) => const Scaffold(body: Text('PAYWALL_ROUTE')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      secureStoreProvider.overrideWithValue(InMemorySecureStore()),
      subscriptionControllerProvider.overrideWith(() => _TestSub(isPremium)),
      coachRepositoryProvider.overrideWithValue(repo),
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
  testWidgets('Free AiCoachScreen shows Premium gate and opens /paywall', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapCoach(isPremium: false, repo: _FakeCoachRepo()),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('coach_premium_gate')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey<String>('coach_unlock_btn')));
    await tester.pumpAndSettle();
    expect(find.text('PAYWALL_ROUTE'), findsOneWidget);
  });

  testWidgets(
    'Premium AiCoachScreen sends UUID request_id, hides disclaimer when false, shows when true, and handles 409',
    (tester) async {
      final repo = _FakeCoachRepo();
      await tester.pumpWidget(_wrapCoach(isPremium: true, repo: repo));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('coach_input_field')),
        'Gợi ý bữa tối',
      );
      await tester.tap(find.byKey(const ValueKey<String>('coach_send_btn')));
      await tester.pumpAndSettle();

      expect(repo.lastRequestId?.length, greaterThanOrEqualTo(8));
      expect(find.text('Duy trì 2000 kcal'), findsOneWidget);
      expect(find.text('Salad ức gà bơ'), findsOneWidget);
      expect(find.text('Đổi món khác'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('coach_medical_disclaimer')),
        findsNothing,
      );

      repo.requireDisclaimer = true;
      await tester.tap(find.text('Đổi món khác'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('coach_medical_disclaimer')),
        findsOneWidget,
      );

      repo.throwInProgress = true;
      await tester.enterText(
        find.byKey(const ValueKey<String>('coach_input_field')),
        'Câu hỏi tiếp',
      );
      await tester.tap(find.byKey(const ValueKey<String>('coach_send_btn')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('coach_error_banner')),
        findsOneWidget,
      );
    },
  );

  testWidgets('Reactive Free -> PRO flip unlocks AI Coach in-place', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapCoach(isPremium: false, repo: _FakeCoachRepo()),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('coach_premium_gate')),
      findsOneWidget,
    );

    final container = ProviderScope.containerOf(
      tester.element(find.byType(AiCoachScreen)),
    );
    (container.read(subscriptionControllerProvider.notifier) as _TestSub)
        .setPremium(true);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('coach_premium_gate')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('coach_input_field')),
      findsOneWidget,
    );
  });
}
