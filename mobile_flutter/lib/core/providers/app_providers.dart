import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/ai_coach/data/coach_repository.dart';
import '../../features/authentication/data/auth_api_repository.dart';
import '../../features/authentication/data/auth_gateway.dart';
import '../../features/authentication/data/native_social_auth.dart';
import '../../features/authentication/domain/auth_callback_parser.dart';
import '../../features/authentication/presentation/auth_controller.dart';
import '../../features/dashboard/data/dashboard_repository.dart';
import '../../features/food_diary/data/diary_repository.dart';
import '../../features/food_scanner/data/scan_image_picker.dart';
import '../../features/food_scanner/data/scan_repository.dart';
import '../../features/nutrition_insights/data/insights_repository.dart';
import '../../features/onboarding/data/onboarding_repository.dart';
import '../../features/profile/data/profile_repository.dart';
import '../../features/recipes/data/recipe_repository.dart';
import '../../features/subscription/data/revenuecat_adapter.dart';
import '../../features/subscription/data/subscription_repository.dart';
import '../../features/virtual_garden/data/garden_repository.dart';
import '../config/api_url_resolver.dart';
import '../config/app_env.dart';
import '../l10n/locale_helper.dart';
import '../network/api_interceptors.dart';
import '../network/device_identity.dart';
import '../network/dio_client.dart';
import '../router/auth_redirect.dart';
import '../storage/app_database.dart';
import '../storage/secure_storage_keys.dart';

export '../../features/ai_coach/presentation/coach_controller.dart'
    show CoachController, coachControllerProvider;
export '../../features/authentication/presentation/auth_controller.dart'
    show AuthController, authControllerProvider;
export '../../features/dashboard/presentation/dashboard_controller.dart'
    show DashboardController, dashboardControllerProvider;
export '../../features/food_diary/presentation/diary_controller.dart'
    show DiaryController, diaryControllerProvider;
export '../../features/food_scanner/presentation/scan_controller.dart'
    show ScanController, scanControllerProvider;
export '../../features/nutrition_insights/presentation/insights_controller.dart'
    show InsightsController, insightsControllerProvider;
export '../../features/profile/presentation/preferences_controller.dart'
    show PreferencesController, preferencesControllerProvider;
export '../../features/recipes/presentation/recipes_controller.dart'
    show RecipesController, recipesControllerProvider;
export '../../features/subscription/presentation/subscription_controller.dart'
    show SubscriptionController, subscriptionControllerProvider;
export '../../features/virtual_garden/presentation/garden_controller.dart'
    show GardenController, gardenControllerProvider;

final appEnvProvider = Provider<AppEnvConfig>(
  (ref) => AppEnvConfig.fromEnvironment(),
);

final secureStoreProvider = Provider<KeyValueSecureStore>(
  (ref) => FlutterKeyValueSecureStore(),
);

final deviceIdentityProvider = Provider<DeviceIdentityProvider>(
  (ref) => DeviceIdentityProvider(ref.watch(secureStoreProvider)),
);

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Boot-resolved IANA timezone (via `flutter_timezone`); falls back cleanly to
/// `Asia/Ho_Chi_Minh`.
final deviceTimezoneProvider = Provider<String>((ref) => 'Asia/Ho_Chi_Minh');

final initialThemeModeProvider = Provider<ThemeMode>((ref) => ThemeMode.light);

final initialLocaleProvider = Provider<Locale>((ref) => const Locale('vi'));

final themeReadyProvider = Provider<bool>((ref) => true);

final i18nReadyProvider = Provider<bool>((ref) => true);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(initialThemeModeProvider);

  void toggle() {
    setThemeMode(state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
  }

  void setThemeMode(ThemeMode mode) {
    state = mode;
    final serialized = mode == ThemeMode.dark ? 'dark' : 'light';
    unawaited(
      ref.read(secureStoreProvider).write(SecureStorageKeys.theme, serialized),
    );
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() => ref.watch(initialLocaleProvider);

  void toggle() {
    setLocaleCode(state.languageCode == 'vi' ? 'en' : 'vi');
  }

  void setLocaleCode(String code) {
    final normalized = normalizeAuthLocale(code);
    state = Locale(normalized);
    unawaited(
      ref
          .read(secureStoreProvider)
          .write(SecureStorageKeys.language, normalized),
    );
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);

final pendingAuthCallbackBufferProvider = Provider<PendingAuthCallbackBuffer>(
  (ref) => PendingAuthCallbackBuffer(),
);

final authGatewayProvider = Provider<AuthGateway>(
  (ref) => const UnconfiguredAuthGateway(),
);

final nativeGoogleAuthAdapterProvider = Provider<NativeGoogleAuthAdapter>((
  ref,
) {
  final env = ref.watch(appEnvProvider);
  return NativeGoogleAuthAdapter(webClientId: env.googleWebClientId);
});

final nativeAppleAuthAdapterProvider = Provider<NativeAppleAuthAdapter>(
  (ref) => NativeAppleAuthAdapter(),
);

final apiBaseUrlProvider = Provider<String>((ref) {
  final env = ref.watch(appEnvProvider);
  final platform = switch (defaultTargetPlatform) {
    TargetPlatform.android => 'android',
    TargetPlatform.iOS => 'ios',
    _ => 'android',
  };
  return resolveApiBaseUrl(
    platform: platform,
    isDev: env.isDev,
    publicUrl: env.apiUrlPublic,
    nativeUrl: env.apiUrlNative,
  );
});

final dioClientProvider = Provider<Dio>((ref) {
  final baseUrl = ref.watch(apiBaseUrlProvider);
  final identityProvider = ref.watch(deviceIdentityProvider);
  final gateway = ref.watch(authGatewayProvider);

  return createMupyDio(
    baseUrl: baseUrl,
    deviceIdentityProvider: identityProvider,
    readLocale: () => ref.read(localeProvider).languageCode,
    readTimezone: () => ref.read(deviceTimezoneProvider),
    readAccessToken: () async {
      final session = gateway.currentSession;
      if (session == null || session.accessToken.isEmpty) return null;
      return AccessTokenSnapshot(
        accessToken: session.accessToken,
        expiresAtEpochSeconds: session.expiresAtEpochSeconds,
      );
    },
    refreshAccessToken: () async {
      final refreshed = await gateway.refreshSession();
      if (refreshed == null || refreshed.accessToken.isEmpty) return null;
      return AccessTokenSnapshot(
        accessToken: refreshed.accessToken,
        expiresAtEpochSeconds: refreshed.expiresAtEpochSeconds,
      );
    },
  );
});

final authApiRepositoryProvider = Provider<AuthApiRepository>(
  (ref) => AuthApiRepository(ref.watch(dioClientProvider)),
);

final onboardingRepositoryProvider = Provider<OnboardingRepository>(
  (ref) => OnboardingRepository(ref.watch(dioClientProvider)),
);

final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => ApiDashboardRepository(
    dio: ref.watch(dioClientProvider),
    database: ref.watch(appDatabaseProvider),
  ),
);

final diaryRepositoryProvider = Provider<DiaryRepository>(
  (ref) => ApiDiaryRepository(
    dio: ref.watch(dioClientProvider),
    database: ref.watch(appDatabaseProvider),
  ),
);

final scanImagePickerProvider = Provider<ScanImagePickerAdapter>(
  (ref) => FlutterImagePickerAdapter(),
);

final scanRepositoryProvider = Provider<ScanRepository>(
  (ref) => ApiScanRepository(ref.watch(dioClientProvider)),
);

final recipeRepositoryProvider = Provider<RecipeRepository>(
  (ref) => ApiRecipeRepository(
    dio: ref.watch(dioClientProvider),
    database: ref.watch(appDatabaseProvider),
  ),
);

final insightsRepositoryProvider = Provider<InsightsRepository>(
  (ref) => ApiInsightsRepository(ref.watch(dioClientProvider)),
);

final coachRepositoryProvider = Provider<CoachRepository>(
  (ref) => ApiCoachRepository(ref.watch(dioClientProvider)),
);

final billingAdapterProvider = Provider<BillingAdapter>((ref) {
  final env = ref.watch(appEnvProvider);
  return RevenueCatBillingAdapter(
    entitlementId: env.revenueCatEntitlementId,
    extraMonthlyAliases: env.revenueCatMonthlyAliases.toSet(),
    extraAnnualAliases: env.revenueCatAnnualAliases.toSet(),
    extraLifetimeAliases: env.revenueCatLifetimeAliases.toSet(),
  );
});

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>(
  (ref) => ApiSubscriptionRepository(ref.watch(dioClientProvider)),
);

final gardenRepositoryProvider = Provider<GardenRepository>(
  (ref) => ApiGardenRepository(ref.watch(dioClientProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ApiProfileRepository(ref.watch(dioClientProvider)),
);

/// Derives the 8-step `GoRouter` redirect state directly from live
/// [authControllerProvider], [themeReadyProvider], and [i18nReadyProvider].
///
/// Defaults unauthenticated until Supabase restores or establishes a session.
final authRedirectStateProvider = Provider<AuthRedirectState>((ref) {
  final auth = ref.watch(authControllerProvider);
  final i18nReady = ref.watch(i18nReadyProvider);
  final themeReady = ref.watch(themeReadyProvider);

  return AuthRedirectState(
    initialized: auth.initialized,
    i18nReady: i18nReady,
    themeReady: themeReady,
    authLoading: auth.isLoading,
    hasSession: auth.hasSession,
    sessionEmail: auth.session?.email,
    hasBackendUser: auth.hasBackendUser,
    syncErrorCode: auth.syncErrorCode,
    onboardingProfile: auth.backendUser?.toOnboardingSnapshot(
      holdingOnboardingSummary: auth.holdingOnboardingSummary,
    ),
  );
});
