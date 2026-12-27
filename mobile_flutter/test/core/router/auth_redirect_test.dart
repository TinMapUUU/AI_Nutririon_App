import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/core/router/auth_redirect.dart';
import 'package:mupy/core/router/route_paths.dart';

const OnboardingProfileSnapshot _completeProfile = OnboardingProfileSnapshot(
  heightCm: 170,
  weightKg: 65,
  goal: 'maintain',
  activityLevel: 'moderate',
  dailyCalorieGoal: 2000,
);

void main() {
  group('evaluateAuthRedirect (8-step state machine)', () {
    test('S0 & S1: holds navigation while bootstrapping or authLoading', () {
      expect(
        evaluateAuthRedirect(
          state: const AuthRedirectState(
            initialized: false,
            i18nReady: true,
            themeReady: true,
            authLoading: false,
            hasSession: false,
          ),
          currentPath: RoutePaths.home,
        ),
        isNull,
      );

      expect(
        evaluateAuthRedirect(
          state: const AuthRedirectState(
            initialized: true,
            i18nReady: true,
            themeReady: true,
            authLoading: true,
            hasSession: false,
          ),
          currentPath: RoutePaths.home,
        ),
        isNull,
      );
    });

    test('S2: redirects unauthenticated users to /login unless already on public auth route', () {
      const signedOut = AuthRedirectState(
        initialized: true,
        i18nReady: true,
        themeReady: true,
        authLoading: false,
        hasSession: false,
      );

      expect(
        evaluateAuthRedirect(state: signedOut, currentPath: RoutePaths.home),
        RoutePaths.login,
      );
      expect(
        evaluateAuthRedirect(
          state: signedOut,
          currentPath: RoutePaths.register,
        ),
        isNull,
      );
      expect(
        evaluateAuthRedirect(
          state: signedOut,
          currentPath: RoutePaths.verifyEmail,
        ),
        isNull,
      );
    });

    test('S3: preserves /reset-password during PASSWORD_RECOVERY session', () {
      const recovery = AuthRedirectState(
        initialized: true,
        i18nReady: true,
        themeReady: true,
        authLoading: false,
        hasSession: true,
        hasBackendUser: true,
        onboardingProfile: _completeProfile,
      );

      expect(
        evaluateAuthRedirect(
          state: recovery,
          currentPath: RoutePaths.resetPassword,
        ),
        isNull,
      );
    });

    test('S4: redirects to /transfer-device?email=... when device_transfer_required', () {
      const transfer = AuthRedirectState(
        initialized: true,
        i18nReady: true,
        themeReady: true,
        authLoading: false,
        hasSession: true,
        sessionEmail: 'alice+mupy@example.com',
        hasBackendUser: false,
        syncErrorCode: 'device_transfer_required',
      );

      expect(
        evaluateAuthRedirect(state: transfer, currentPath: RoutePaths.home),
        '/transfer-device?email=alice%2Bmupy%40example.com',
      );
      expect(
        evaluateAuthRedirect(
          state: transfer,
          currentPath: RoutePaths.transferDevice,
        ),
        isNull,
      );
    });

    test(
      'S5: holds when session exists but backend user sync is still pending',
      () {
        const syncing = AuthRedirectState(
          initialized: true,
          i18nReady: true,
          themeReady: true,
          authLoading: false,
          hasSession: true,
          hasBackendUser: false,
        );

        expect(
          evaluateAuthRedirect(state: syncing, currentPath: RoutePaths.login),
          isNull,
        );
      },
    );

    test(
      'S6: enforces 5-field onboarding completion and summary hold flag',
      () {
        const missingField = AuthRedirectState(
          initialized: true,
          i18nReady: true,
          themeReady: true,
          authLoading: false,
          hasSession: true,
          hasBackendUser: true,
          onboardingProfile: OnboardingProfileSnapshot(
            heightCm: 170,
            weightKg: 65,
            goal: 'maintain',
            activityLevel: 'moderate',
            dailyCalorieGoal: null,
          ),
        );
        expect(
          evaluateAuthRedirect(
            state: missingField,
            currentPath: RoutePaths.home,
          ),
          RoutePaths.onboarding,
        );

        const holdingSummary = AuthRedirectState(
          initialized: true,
          i18nReady: true,
          themeReady: true,
          authLoading: false,
          hasSession: true,
          hasBackendUser: true,
          onboardingProfile: OnboardingProfileSnapshot(
            heightCm: 170,
            weightKg: 65,
            goal: 'maintain',
            activityLevel: 'moderate',
            dailyCalorieGoal: 2000,
            holdingOnboardingSummary: true,
          ),
        );
        expect(
          evaluateAuthRedirect(
            state: holdingSummary,
            currentPath: RoutePaths.onboarding,
          ),
          isNull,
        );
      },
    );

    test('S7 & S8: sends onboarded user away from auth routes to /home and allows app routes', () {
      const ready = AuthRedirectState(
        initialized: true,
        i18nReady: true,
        themeReady: true,
        authLoading: false,
        hasSession: true,
        hasBackendUser: true,
        onboardingProfile: _completeProfile,
      );

      expect(
        evaluateAuthRedirect(state: ready, currentPath: RoutePaths.login),
        RoutePaths.home,
      );
      expect(
        evaluateAuthRedirect(state: ready, currentPath: RoutePaths.onboarding),
        RoutePaths.home,
      );
      expect(
        evaluateAuthRedirect(state: ready, currentPath: RoutePaths.garden),
        isNull,
      );
    });
  });
}
