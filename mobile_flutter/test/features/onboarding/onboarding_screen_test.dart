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
  Future<OnboardingSubmissionResult> submitOnboarding(
    OnboardingPayload payload,
  ) async {
    lastPayload = payload;
    return OnboardingSubmissionResult(
      user: BackendUser(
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
        ),
      ),
      weightGoal: const WeightGoalSnapshot(
        bmr: 1580,
        tdee: 2150,
        dailyCalorieGoal: 2150,
        proteinG: 140,
        carbG: 230,
        fatG: 68,
        weeklyRateKg: 0,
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
    'completes 4-step TDEE flow: Body+BMR -> Goal+underage guard -> ActivityHabitPicker live TDEE -> BMR/TDEE ResultPanel',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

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

      // Step 1: Name, underage (16), height, weight -> live BMR pill appears!
      await tester.enterText(
        find.byKey(const ValueKey<String>('onboarding_name_field')),
        'Minh Tran',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('onboarding_age_field')),
        '16',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('onboarding_height_field')),
        '168',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('onboarding_weight_field')),
        '60',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('onboarding_live_bmr_pill')),
        findsOneWidget,
      );

      final next1 = find.byKey(
        const ValueKey<String>('onboarding_next_button'),
      );
      await tester.ensureVisible(next1);
      await tester.tap(next1);
      await tester.pumpAndSettle();

      // Step 2: Selecting lose_weight under 18 shows warning & one-tap switch.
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

      final next2 = find.byKey(
        const ValueKey<String>('onboarding_next_button'),
      );
      await tester.ensureVisible(next2);
      await tester.tap(next2);
      await tester.pumpAndSettle();

      // Step 3: ActivityHabitPicker shows live MET TDEE card & updates on sport tap.
      expect(
        find.byKey(const ValueKey<String>('onboarding_live_tdee_card')),
        findsOneWidget,
      );
      final initialTdeeText = tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('onboarding_live_tdee_value')),
          )
          .data;
      await tester.tap(
        find.byKey(const ValueKey<String>('activity_type_sedentary')),
      );
      await tester.pumpAndSettle();
      final sedentaryTdeeText = tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('onboarding_live_tdee_value')),
          )
          .data;
      expect(sedentaryTdeeText, isNot(initialTdeeText));

      // Switch back to running and submit!
      await tester.tap(
        find.byKey(const ValueKey<String>('activity_type_running')),
      );
      await tester.pumpAndSettle();
      final submitBtn = find.byKey(
        const ValueKey<String>('onboarding_submit_button'),
      );
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(repo.lastPayload?.goal, UserGoal.maintain);
      expect(repo.lastPayload?.activityType, contains('running'));
      expect(repo.lastPayload?.sessionsPerWeek, 3);
      expect(
        container.read(authControllerProvider).holdingOnboardingSummary,
        isTrue,
      );
      expect(find.text('BMR'), findsOneWidget);
      expect(find.text('TDEE'), findsOneWidget);
      expect(find.text('1580 kcal'), findsOneWidget);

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
