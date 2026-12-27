import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_env.dart';
import 'core/l10n/locale_helper.dart';
import 'core/providers/app_providers.dart';
import 'core/storage/secure_storage_keys.dart';
import 'core/telemetry/sentry_config.dart';
import 'features/authentication/data/auth_gateway.dart';

Future<String> _resolveDeviceTimezone() async {
  try {
    final info = await FlutterTimezone.getLocalTimezone();
    final identifier = info.identifier.trim();
    if (identifier.isNotEmpty) {
      return identifier;
    }
  } catch (_) {
    // Fallback to Vietnam default when platform channel is unavailable.
  }
  return 'Asia/Ho_Chi_Minh';
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final env = AppEnvConfig.fromEnvironment();
  final secureStore = FlutterKeyValueSecureStore();

  final results = await Future.wait<Object?>(<Future<Object?>>[
    _resolveDeviceTimezone(),
    secureStore.read(SecureStorageKeys.theme),
    secureStore.read(SecureStorageKeys.language),
  ]);

  final timezone = results[0] as String;
  final savedTheme = results[1] as String?;
  final savedLanguage = results[2] as String?;

  final initialThemeMode = savedTheme == 'dark'
      ? ThemeMode.dark
      : ThemeMode.light;
  final initialLocale = Locale(normalizeAuthLocale(savedLanguage ?? 'vi'));

  AuthGateway authGateway = const UnconfiguredAuthGateway();
  if (isSupabaseConfigured(env)) {
    final supabase = await Supabase.initialize(
      url: env.supabaseUrl.trim(),
      publishableKey: env.supabaseAnonKey.trim(),
      authOptions: FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
        autoRefreshToken: true,
        detectSessionInUri: false,
        persistSession: true,
        localStorage: SupabaseSecureLocalStorage(secureStore),
        pkceAsyncStorage: SecureGotrueAsyncStorage(secureStore),
      ),
    );
    authGateway = SupabaseAuthGateway(supabase.client, isDev: env.isDev);
  }

  await bootstrapTelemetryAndRun(
    env: env,
    appRunner: () => runApp(
      ProviderScope(
        overrides: [
          appEnvProvider.overrideWithValue(env),
          secureStoreProvider.overrideWithValue(secureStore),
          deviceTimezoneProvider.overrideWithValue(timezone),
          initialThemeModeProvider.overrideWithValue(initialThemeMode),
          initialLocaleProvider.overrideWithValue(initialLocale),
          authGatewayProvider.overrideWithValue(authGateway),
        ],
        child: const MupyApp(),
      ),
    ),
  );
}
