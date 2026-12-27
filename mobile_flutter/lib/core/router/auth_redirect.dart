import 'package:flutter/foundation.dart';

import 'route_paths.dart';

@immutable
class OnboardingProfileSnapshot {
  const OnboardingProfileSnapshot({
    this.heightCm,
    this.weightKg,
    this.goal,
    this.activityLevel,
    this.dailyCalorieGoal,
    this.holdingOnboardingSummary = false,
  });

  final double? heightCm;
  final double? weightKg;
  final String? goal;
  final String? activityLevel;
  final double? dailyCalorieGoal;

  /// Stays `true` while displaying the post-`POST /auth/onboarding` summary
  /// screen until the user taps finish.
  final bool holdingOnboardingSummary;

  /// Matches `mobile/` 5-field onboarding completion contract.
  bool get isOnboarded {
    if (holdingOnboardingSummary) return false;
    return heightCm != null &&
        heightCm! > 0 &&
        weightKg != null &&
        weightKg! > 0 &&
        goal != null &&
        goal!.trim().isNotEmpty &&
        activityLevel != null &&
        activityLevel!.trim().isNotEmpty &&
        dailyCalorieGoal != null &&
        dailyCalorieGoal! > 0;
  }
}

@immutable
class AuthRedirectState {
  const AuthRedirectState({
    required this.initialized,
    required this.i18nReady,
    required this.themeReady,
    required this.authLoading,
    required this.hasSession,
    this.sessionEmail,
    this.hasBackendUser = false,
    this.syncErrorCode,
    this.onboardingProfile,
  });

  final bool initialized;
  final bool i18nReady;
  final bool themeReady;
  final bool authLoading;
  final bool hasSession;
  final String? sessionEmail;
  final bool hasBackendUser;
  final String? syncErrorCode;
  final OnboardingProfileSnapshot? onboardingProfile;

  bool get isOnboarded => onboardingProfile?.isOnboarded ?? false;
}

/// Evaluates the 8-step redirect priority state machine ported directly from
/// `mobile/app/_layout.tsx` (`PHASE2_FLUTTER_ARCHITECTURE.md` §5.2).
///
/// Returns `null` when navigation should stay on [currentPath].
String? evaluateAuthRedirect({
  required AuthRedirectState state,
  required String currentPath,
}) {
  // Step 0: Boot gates (initialized & i18nReady & themeReady) -> hold Splash.
  if (!state.initialized || !state.i18nReady || !state.themeReady) {
    return null;
  }

  // Step 1: Wait while auth is actively transitioning.
  if (state.authLoading) {
    return null;
  }

  // Step 2: Unauthenticated -> stay on public auth routes, otherwise /login.
  if (!state.hasSession) {
    if (RoutePaths.isPublicAuthRoute(currentPath)) {
      return null;
    }
    return RoutePaths.login;
  }

  // Step 3: Preserve /reset-password during PASSWORD_RECOVERY session.
  if (currentPath == RoutePaths.resetPassword) {
    return null;
  }

  // Step 4: Device transfer conflict before backend user is available.
  if (!state.hasBackendUser &&
      state.syncErrorCode == 'device_transfer_required') {
    if (currentPath == RoutePaths.transferDevice) {
      return null;
    }
    final email = state.sessionEmail?.trim() ?? '';
    if (email.isEmpty) {
      return RoutePaths.transferDevice;
    }
    final encodedEmail = Uri.encodeQueryComponent(email);
    return '${RoutePaths.transferDevice}?email=$encodedEmail';
  }

  // Step 5: Hold while backend user sync is still pending.
  if (!state.hasBackendUser) {
    return null;
  }

  // Step 6: Incomplete onboarding -> force /onboarding.
  if (!state.isOnboarded) {
    if (currentPath == RoutePaths.onboarding) {
      return null;
    }
    return RoutePaths.onboarding;
  }

  // Step 7: Authenticated & onboarded user on an auth route -> /home.
  if (RoutePaths.isAuthRoute(currentPath)) {
    return RoutePaths.home;
  }

  // Step 8: Allow destination.
  return null;
}
