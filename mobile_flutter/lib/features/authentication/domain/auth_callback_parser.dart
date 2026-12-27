import 'package:flutter/foundation.dart';

import '../../../core/config/app_env.dart';
import 'auth_models.dart';

/// Parses `?query` and `#fragment` auth callback parameters.
///
/// Fragment values intentionally override query values (matching
/// `mobile/lib/auth-flow.ts:220-240`). `+` is decoded as a space.
Map<String, String> parseAuthCallbackParams(String url) {
  final params = <String, String>{};
  final queryStart = url.indexOf('?');
  final fragmentStart = url.indexOf('#');
  final queryEnd = fragmentStart >= 0 ? fragmentStart : url.length;

  final sections = <String>[
    if (queryStart >= 0 && queryEnd > queryStart + 1)
      url.substring(queryStart + 1, queryEnd),
    if (fragmentStart >= 0 && fragmentStart + 1 < url.length)
      url.substring(fragmentStart + 1),
  ];

  for (final section in sections) {
    for (final pair in section.split('&')) {
      if (pair.isEmpty) continue;
      final eqIndex = pair.indexOf('=');
      final encodedKey = eqIndex >= 0 ? pair.substring(0, eqIndex) : pair;
      if (encodedKey.isEmpty) continue;
      final encodedValue = eqIndex >= 0 ? pair.substring(eqIndex + 1) : '';
      params[_safeDecode(encodedKey)] = _safeDecode(encodedValue);
    }
  }

  return params;
}

String _safeDecode(String value) {
  try {
    return Uri.decodeComponent(value.replaceAll('+', ' '));
  } catch (_) {
    return value;
  }
}

/// Returns the lowercase URL scheme (e.g. `ainutrition`) or `null`.
String? getUrlScheme(String url) {
  final separator = url.indexOf(':');
  if (separator <= 0) return null;
  return url.substring(0, separator).toLowerCase();
}

/// Returns the normalized lowercase route path without leading/trailing slashes.
String? getUrlPath(String url) {
  final separator = url.indexOf(':');
  if (separator <= 0) return null;
  final afterScheme = url.substring(separator + 1);
  final pathOnly = afterScheme.split(RegExp(r'[?#]')).first;
  return pathOnly
      .replaceAll(RegExp(r'^/+'), '')
      .replaceAll(RegExp(r'/+$'), '')
      .toLowerCase();
}

bool hasAuthCallbackCredentials(String? url) {
  if (url == null || url.isEmpty) return false;
  final params = parseAuthCallbackParams(url);
  return _isNonEmpty(params['error']) ||
      _isNonEmpty(params['error_code']) ||
      _isNonEmpty(params['code']) ||
      _isNonEmpty(params['token_hash']) ||
      (_isNonEmpty(params['access_token']) &&
          _isNonEmpty(params['refresh_token']));
}

bool _matchesAppRoute(String? url, AuthRedirectFlow flow) {
  if (url == null || url.isEmpty) return false;
  return getUrlScheme(url) == kAppDeepLinkScheme &&
      getUrlPath(url) == flow.path;
}

bool isGoogleOAuthCallbackRouteUrl(String? url) =>
    _matchesAppRoute(url, AuthRedirectFlow.googleOAuth);

bool isGoogleOAuthCallbackUrl(String? url) {
  if (!isGoogleOAuthCallbackRouteUrl(url)) return false;
  final params = parseAuthCallbackParams(url!);
  return _isNonEmpty(params['error']) ||
      _isNonEmpty(params['error_code']) ||
      _isNonEmpty(params['code']) ||
      (_isNonEmpty(params['access_token']) &&
          _isNonEmpty(params['refresh_token']));
}

bool isPasswordRecoveryCallbackRouteUrl(String? url) =>
    _matchesAppRoute(url, AuthRedirectFlow.passwordRecovery);

bool isPasswordRecoveryCallbackUrl(String? url) =>
    isPasswordRecoveryCallbackRouteUrl(url) && hasAuthCallbackCredentials(url);

bool isDeviceTransferCallbackRouteUrl(String? url) =>
    _matchesAppRoute(url, AuthRedirectFlow.deviceTransfer);

bool isDeviceTransferCallbackUrl(String? url) =>
    isDeviceTransferCallbackRouteUrl(url) && hasAuthCallbackCredentials(url);

bool isEmailVerificationCallbackRouteUrl(String? url) =>
    _matchesAppRoute(url, AuthRedirectFlow.emailVerification);

bool isEmailVerificationCallbackUrl(String? url) =>
    isEmailVerificationCallbackRouteUrl(url) && hasAuthCallbackCredentials(url);

/// Classifies a deep link URL to its matching auth flow, or `null` if invalid.
AuthRedirectFlow? classifyAuthCallbackFlow(String? url) {
  if (isGoogleOAuthCallbackUrl(url)) return AuthRedirectFlow.googleOAuth;
  if (isPasswordRecoveryCallbackUrl(url)) {
    return AuthRedirectFlow.passwordRecovery;
  }
  if (isDeviceTransferCallbackUrl(url)) return AuthRedirectFlow.deviceTransfer;
  if (isEmailVerificationCallbackUrl(url)) {
    return AuthRedirectFlow.emailVerification;
  }
  return null;
}

/// Non-sensitive diagnostic metadata extracted from an auth callback URL.
/// Token/code values are NEVER included.
@immutable
class AuthCallbackMetadata {
  const AuthCallbackMetadata({
    required this.scheme,
    required this.path,
    required this.hasCode,
    required this.hasTokenHash,
    required this.hasType,
    required this.hasAccessToken,
    required this.hasRefreshToken,
  });

  factory AuthCallbackMetadata.fromUrl(String? url) {
    final scheme = url == null ? null : getUrlScheme(url);
    final path = url == null ? null : getUrlPath(url);
    final params = url == null
        ? const <String, String>{}
        : parseAuthCallbackParams(url);

    return AuthCallbackMetadata(
      scheme: scheme == kAppDeepLinkScheme ? kAppDeepLinkScheme : 'other',
      path: switch (path) {
        'auth/callback' => 'auth/callback',
        'reset-password' => 'reset-password',
        'transfer-device' => 'transfer-device',
        'verify-email' => 'verify-email',
        _ => 'other',
      },
      hasCode: _isNonEmpty(params['code']),
      hasTokenHash: _isNonEmpty(params['token_hash']),
      hasType: _isNonEmpty(params['type']),
      hasAccessToken: _isNonEmpty(params['access_token']),
      hasRefreshToken: _isNonEmpty(params['refresh_token']),
    );
  }

  final String scheme;
  final String path;
  final bool hasCode;
  final bool hasTokenHash;
  final bool hasType;
  final bool hasAccessToken;
  final bool hasRefreshToken;
}

/// Four transient, single-consume, in-memory buffers for incoming auth deep
/// links. Values are never written to disk or logged.
class PendingAuthCallbackBuffer {
  String? _googleOAuth;
  String? _passwordRecovery;
  String? _deviceTransfer;
  String? _emailVerification;

  void rememberGoogleOAuth(String? url) {
    if (_googleOAuth != null || !isGoogleOAuthCallbackUrl(url)) return;
    _googleOAuth = url;
  }

  String? consumeGoogleOAuth() {
    final value = _googleOAuth;
    _googleOAuth = null;
    return value;
  }

  void rememberPasswordRecovery(String? url) {
    if (_passwordRecovery != null || !isPasswordRecoveryCallbackUrl(url)) {
      return;
    }
    _passwordRecovery = url;
  }

  String? consumePasswordRecovery() {
    final value = _passwordRecovery;
    _passwordRecovery = null;
    return value;
  }

  void rememberDeviceTransfer(String? url) {
    if (_deviceTransfer != null || !isDeviceTransferCallbackUrl(url)) return;
    _deviceTransfer = url;
  }

  String? consumeDeviceTransfer() {
    final value = _deviceTransfer;
    _deviceTransfer = null;
    return value;
  }

  void rememberEmailVerification(String? url) {
    if (_emailVerification != null || !isEmailVerificationCallbackUrl(url)) {
      return;
    }
    _emailVerification = url;
  }

  String? consumeEmailVerification() {
    final value = _emailVerification;
    _emailVerification = null;
    return value;
  }

  AuthRedirectFlow? remember(String? url) {
    final flow = classifyAuthCallbackFlow(url);
    switch (flow) {
      case AuthRedirectFlow.googleOAuth:
        rememberGoogleOAuth(url);
      case AuthRedirectFlow.passwordRecovery:
        rememberPasswordRecovery(url);
      case AuthRedirectFlow.deviceTransfer:
        rememberDeviceTransfer(url);
      case AuthRedirectFlow.emailVerification:
        rememberEmailVerification(url);
      case null:
        break;
    }
    return flow;
  }

  void clearAll() {
    _googleOAuth = null;
    _passwordRecovery = null;
    _deviceTransfer = null;
    _emailVerification = null;
  }
}

bool _isNonEmpty(String? value) => value != null && value.isNotEmpty;
