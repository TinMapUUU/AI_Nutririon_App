import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/api_url_resolver.dart';
import '../config/app_env.dart';
import '../l10n/locale_helper.dart';
import '../network/device_identity.dart';
import '../network/dio_client.dart';
import '../router/auth_redirect.dart';
import '../storage/app_database.dart';
import '../storage/secure_storage_keys.dart';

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

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.light;

  void toggle() {
    state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }

  void setThemeMode(ThemeMode mode) {
    state = mode;
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() => const Locale('vi');

  void toggle() {
    state = state.languageCode == 'vi'
        ? const Locale('en')
        : const Locale('vi');
  }

  void setLocaleCode(String code) {
    state = Locale(normalizeAuthLocale(code));
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);

/// Phase 3A foundation auth redirect state — defaults to a preview-ready
/// authenticated shell in dev so the 5-tab Greenhouse shell is immediately
/// inspectable; Phase 3B wires live Supabase Auth + `/auth/sync` here.
class AuthRedirectStateNotifier extends Notifier<AuthRedirectState> {
  @override
  AuthRedirectState build() {
    return const AuthRedirectState(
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
      ),
    );
  }

  void update(AuthRedirectState next) {
    state = next;
  }
}

final authRedirectStateProvider =
    NotifierProvider<AuthRedirectStateNotifier, AuthRedirectState>(
      AuthRedirectStateNotifier.new,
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
  return createMupyDio(
    baseUrl: baseUrl,
    deviceIdentityProvider: identityProvider,
    readLocale: () => ref.read(localeProvider).languageCode,
    readTimezone: () => 'Asia/Ho_Chi_Minh',
  );
});
