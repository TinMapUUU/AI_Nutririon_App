import 'package:dio/dio.dart';

import '../l10n/locale_helper.dart';
import 'device_identity.dart';

/// Proactive token refresh window (`60s` before JWT expiry).
const int kTokenProactiveRefreshWindowSeconds = 60;

class AccessTokenSnapshot {
  const AccessTokenSnapshot({
    required this.accessToken,
    this.expiresAtEpochSeconds,
  });

  final String accessToken;
  final int? expiresAtEpochSeconds;

  bool needsProactiveRefresh(DateTime nowUtc) {
    final expiry = expiresAtEpochSeconds;
    if (expiry == null) return false;
    final nowSeconds = nowUtc.millisecondsSinceEpoch ~/ 1000;
    return expiry <= nowSeconds + kTokenProactiveRefreshWindowSeconds;
  }
}

typedef AccessTokenReader = Future<AccessTokenSnapshot?> Function();
typedef AccessTokenRefresher = Future<AccessTokenSnapshot?> Function();
typedef LocaleReader = String Function();
typedef TimezoneReader = String Function();

/// Injects standard Mupy headers on every API request:
/// - `Accept: application/json`
/// - `Accept-Language: vi | en` (respects per-request override if already set)
/// - `X-Device-ID` & `X-Device-Label`
/// - `X-Timezone` (IANA timezone, e.g. `Asia/Ho_Chi_Minh`)
/// - `Authorization: Bearer <token>` (proactively refreshing near-expiry JWTs)
class MupyRequestInterceptor extends Interceptor {
  MupyRequestInterceptor({
    required this.deviceIdentityProvider,
    required this.readLocale,
    required this.readTimezone,
    this.readAccessToken,
    this.refreshAccessToken,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final DeviceIdentityProvider deviceIdentityProvider;
  final LocaleReader readLocale;
  final TimezoneReader readTimezone;
  final AccessTokenReader? readAccessToken;
  final AccessTokenRefresher? refreshAccessToken;
  final DateTime Function() _clock;

  Future<AccessTokenSnapshot?>? _inFlightRefresh;

  Future<AccessTokenSnapshot?> _refreshSingleFlight() async {
    final refresher = refreshAccessToken;
    if (refresher == null) return null;

    final existing = _inFlightRefresh;
    if (existing != null) {
      return existing;
    }

    final future = refresher();
    _inFlightRefresh = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightRefresh, future)) {
        _inFlightRefresh = null;
      }
    }
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      options.headers['Accept'] = 'application/json';

      final hasCustomLanguage = options.headers.keys.any(
        (k) => k.toLowerCase() == 'accept-language',
      );
      if (!hasCustomLanguage) {
        options.headers['Accept-Language'] = normalizeAuthLocale(readLocale());
      }

      final identity = await deviceIdentityProvider.getIdentity();
      options.headers['X-Device-ID'] = identity.id;
      options.headers['X-Device-Label'] = identity.label;

      final tz = readTimezone().trim();
      if (tz.isNotEmpty) {
        options.headers['X-Timezone'] = tz;
      }

      if (readAccessToken != null) {
        var tokenSnapshot = await readAccessToken!();
        if (tokenSnapshot != null &&
            tokenSnapshot.needsProactiveRefresh(_clock().toUtc()) &&
            refreshAccessToken != null) {
          try {
            final refreshed = await _refreshSingleFlight();
            if (refreshed != null && refreshed.accessToken.isNotEmpty) {
              tokenSnapshot = refreshed;
            }
          } catch (_) {
            // Fall back to the existing token (if any) so the backend 401
            // handler can decide whether to log out instead of crashing here.
          }
        }
        if (tokenSnapshot != null && tokenSnapshot.accessToken.isNotEmpty) {
          options.headers['Authorization'] =
              'Bearer ${tokenSnapshot.accessToken}';
        }
      }

      handler.next(options);
    } catch (error, stackTrace) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}
