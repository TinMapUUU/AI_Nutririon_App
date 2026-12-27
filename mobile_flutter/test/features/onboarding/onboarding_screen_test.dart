import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mupy/core/l10n/generated/app_localizations.dart';
import 'package:mupy/core/providers/app_providers.dart';
import 'package:mupy/core/storage/secure_storage_keys.dart';
import 'package:mupy/core/theme/app_theme.dart';
import 'package:mupy/features/authentication/domain/auth_models.dart';
import 'package:mupy/features/onboarding/data/onboarding_repository.dart';
import 'package:mupy/features/onboarding/domain/onboarding_models.dart';
import 'package:mupy/features/onboarding/presentation/screens/onboarding_screen.dart';

class _FakeOnboardingRepo extends OnboardingRepository {
  _FakeOnboardingRepo() : super(Dio());

  OnboardingPayload? lastPayload;

  @override
  Future<BackendUser> submitOnboarding(OnboardingPayload payload) async {
    lastPayload = payload;
    return BackendUser(
      id: 'u1',
      email: 'u1@mupy.app',
      name: payload.name,
      age: payload.age,
      onboardingCompleted: true,
      profile: BackendUserProfile(
        heightCm: payload.heightCm,
        weightKg: payload.weightKg,
        goal: payload.goal.wireValue,
        activityLevel: payload.activityLevel.wireValue,
        dailyCalorieGoal: 2150,
        dailyProteinGoalG: 140,
        dailyCarbsGoalG: 230,
        dailyFatGoalG: 68,
        dailyWaterGoalMl: 2300,
      ),
    );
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
  );

  @override
  Future<void> initialize() async {}
}

void main() {
  testWidgets(
    'completes 3 steps, blocks underage lose_weight with one-tap switch to maintain, and holds summary until Enter App',
    (tester) async {
      final repo = _FakeOnboardingRepo();
      final container = ProviderContainer(
        overrides: [
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          onboardingRepositoryProvider.overrideWithValue(repo),
          authControllerProvider.overrideWith(_TestAuthController.new),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: GreenhouseTheme.light(),
            locale: const Locale('vi'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const OnboardingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Step 1: Name + underage (16)
      await tester.enterText(
        find.byKey(const ValueKey<String>('onboarding_name_field')),
        'Minh Tran',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('onboarding_age_field')),
        '16',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('onboarding_next_button')),
      );
      await tester.pumpAndSettle();

      // Step 2: Height + Weight
      await tester.enterText(
        find.byKey(const ValueKey<String>('onboarding_height_field')),
        '168',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('onboarding_weight_field')),
        '60',
      );
      final nextBtn = find.byKey(
        const ValueKey<String>('onboarding_next_button'),
      );
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      // Step 3: Selecting lose_weight under 18 shows warning & one-tap switch.
      await tester.tap(find.byKey(const ValueKey<String>('goal_lose_weight')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('onboarding_underage_banner')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('onboarding_switch_maintain_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('onboarding_underage_banner')),
        findsNothing,
      );

      // Submit onboarding -> summary shown, holdingOnboardingSummary == true.
      final submitBtn = find.byKey(
        const ValueKey<String>('onboarding_submit_button'),
      );
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(repo.lastPayload?.goal, UserGoal.maintain);
      expect(
        container.read(authControllerProvider).holdingOnboardingSummary,
        isTrue,
      );
      expect(
        find.byKey(const ValueKey<String>('onboarding_summary_kcal')),
        findsOneWidget,
      );
      expect(find.text('2150'), findsOneWidget);

      // Tap Enter App -> clears holdingOnboardingSummary flag.
      await tester.tap(
        find.byKey(const ValueKey<String>('onboarding_enter_app_button')),
      );
      await tester.pumpAndSettle();
      expect(
        container.read(authControllerProvider).holdingOnboardingSummary,
        isFalse,
      );
    },
  );
}
