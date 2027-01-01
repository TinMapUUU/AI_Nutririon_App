import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Canonical SecureStorage keys preserved from Mupy v1 (`PHASE2_FLUTTER_ARCHITECTURE.md` §7.2).
abstract final class SecureStorageKeys {
  /// Persistent per-device ID (`X-Device-ID`). NEVER cleared on signOut.
  static const String deviceId = 'nutrition.device.id.v1';

  /// Preferred language (`"vi" | "en"`). Preserved across signOut.
  static const String language = 'ai_nutrition.language';

  /// Preferred theme (`"light" | "dark"`). Preserved across signOut.
  static const String theme = 'ai_nutrition.theme';

  /// Soft-update 24h snooze timestamp (ms). Preserved across signOut.
  static const String appUpdateSnoozedUntil = 'mupy_app_update_snoozed_until';

  /// Per-user interstitial ad counters. Cleared on signOut / deleteAccount.
  static String adInterstitialStats(String userId) =>
      'mupy_ad_interstitial_stats_$userId';

  /// Per-user password reminder stats. Cleared on signOut / deleteAccount.
  static String passwordReminderStats(String userId) =>
      'mupy_password_reminder_stats_$userId';

  /// Per-user recipe library preferences. Cleared on signOut / deleteAccount.
  static String recipeLibrary(String userId) =>
      'ai_nutrition.recipe_library.$userId';

  /// Per-user daily garden nourish ritual state. Cleared on signOut / deleteAccount.
  static String gardenRitualState(String userId) =>
      'mupy.garden.ritual.$userId';

  static List<String> userScopedKeys(String userId) => <String>[
    adInterstitialStats(userId),
    passwordReminderStats(userId),
    recipeLibrary(userId),
    gardenRitualState(userId),
  ];
}

abstract interface class KeyValueSecureStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Future<void> clearUserScopedData(String userId);
}

class FlutterKeyValueSecureStore implements KeyValueSecureStore {
  FlutterKeyValueSecureStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<void> clearUserScopedData(String userId) async {
    for (final key in SecureStorageKeys.userScopedKeys(userId)) {
      await _storage.delete(key: key);
    }
  }
}

/// In-memory implementation for unit/widget tests.
class InMemorySecureStore implements KeyValueSecureStore {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }

  @override
  Future<void> clearUserScopedData(String userId) async {
    for (final key in SecureStorageKeys.userScopedKeys(userId)) {
      _values.remove(key);
    }
  }
}
