import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../domain/apple_nonce.dart';

sealed class NativeGoogleSignInResult {
  const NativeGoogleSignInResult();
}

final class NativeGoogleSignInSuccess extends NativeGoogleSignInResult {
  const NativeGoogleSignInSuccess({required this.idToken});
  final String idToken;
}

final class NativeGoogleSignInCancelled extends NativeGoogleSignInResult {
  const NativeGoogleSignInCancelled();
}

final class NativeGoogleSignInFallbackToWeb extends NativeGoogleSignInResult {
  const NativeGoogleSignInFallbackToWeb({required this.reason});
  final String reason;
}

enum GoogleSignInFailureKind {
  playServicesUnavailable,
  developerError,
  networkError,
  missingIdToken,
  unknown,
}

class NativeGoogleSignInException implements Exception {
  const NativeGoogleSignInException({
    required this.kind,
    required this.message,
    this.cause,
  });

  final GoogleSignInFailureKind kind;
  final String message;
  final Object? cause;

  @override
  String toString() => 'NativeGoogleSignInException($kind): $message';
}

abstract interface class GoogleSignInClient {
  Future<void> initialize({String? serverClientId});
  Future<String?> authenticateAndGetIdToken();
  Future<void> signOut();
}

/// Real `google_sign_in 7.2.0` singleton adapter.
class PluginGoogleSignInClient implements GoogleSignInClient {
  PluginGoogleSignInClient();

  bool _initialized = false;

  @override
  Future<void> initialize({String? serverClientId}) async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(serverClientId: serverClientId);
    _initialized = true;
  }

  @override
  Future<String?> authenticateAndGetIdToken() async {
    final account = await GoogleSignIn.instance.authenticate();
    return account.authentication.idToken;
  }

  @override
  Future<void> signOut() => GoogleSignIn.instance.signOut();
}

class NativeGoogleAuthAdapter {
  NativeGoogleAuthAdapter({
    required this.webClientId,
    GoogleSignInClient? client,
    bool? isMobilePlatform,
  }) : _client = client ?? PluginGoogleSignInClient(),
       _isMobilePlatform =
           isMobilePlatform ??
           (!kIsWeb &&
               (defaultTargetPlatform == TargetPlatform.android ||
                   defaultTargetPlatform == TargetPlatform.iOS));

  final String webClientId;
  final GoogleSignInClient _client;
  final bool _isMobilePlatform;

  Future<NativeGoogleSignInResult> signIn({
    bool allowFallbackToWeb = true,
  }) async {
    if (!_isMobilePlatform) {
      if (allowFallbackToWeb) {
        return const NativeGoogleSignInFallbackToWeb(
          reason: 'unsupported_platform',
        );
      }
      throw const NativeGoogleSignInException(
        kind: GoogleSignInFailureKind.unknown,
        message: 'Native Google Sign-In is only supported on Android and iOS.',
      );
    }

    final trimmedClientId = webClientId.trim();
    if (trimmedClientId.isEmpty) {
      if (allowFallbackToWeb) {
        return const NativeGoogleSignInFallbackToWeb(
          reason: 'web_client_id_missing',
        );
      }
      throw const NativeGoogleSignInException(
        kind: GoogleSignInFailureKind.developerError,
        message: 'GOOGLE_WEB_CLIENT_ID is not configured.',
      );
    }

    try {
      await _client.initialize(serverClientId: trimmedClientId);
      final idToken = await _client.authenticateAndGetIdToken();
      if (idToken == null || idToken.trim().isEmpty) {
        throw const NativeGoogleSignInException(
          kind: GoogleSignInFailureKind.missingIdToken,
          message: 'Google Sign-In succeeded but no ID token was returned.',
        );
      }
      return NativeGoogleSignInSuccess(idToken: idToken);
    } on NativeGoogleSignInException {
      rethrow;
    } on GoogleSignInException catch (error) {
      if (_isCancelled(error)) {
        return const NativeGoogleSignInCancelled();
      }
      throw NativeGoogleSignInException(
        kind: _classifyGoogleSignInException(error),
        message: error.description ?? error.code.name,
        cause: error,
      );
    } catch (error) {
      final raw = error.toString().toLowerCase();
      if (raw.contains('cancel')) {
        return const NativeGoogleSignInCancelled();
      }
      throw NativeGoogleSignInException(
        kind: classifyGoogleErrorMessage(raw),
        message: error.toString(),
        cause: error,
      );
    }
  }

  Future<void> signOutQuietly() async {
    try {
      await _client.signOut();
    } catch (_) {}
  }

  static bool _isCancelled(GoogleSignInException error) {
    return error.code == GoogleSignInExceptionCode.canceled ||
        error.code == GoogleSignInExceptionCode.interrupted;
  }

  static GoogleSignInFailureKind _classifyGoogleSignInException(
    GoogleSignInException error,
  ) {
    final description = (error.description ?? '').toLowerCase();
    if (error.code == GoogleSignInExceptionCode.clientConfigurationError ||
        description.contains('developer_error') ||
        description.contains('10')) {
      return GoogleSignInFailureKind.developerError;
    }
    if (error.code == GoogleSignInExceptionCode.uiUnavailable ||
        description.contains('play services')) {
      return GoogleSignInFailureKind.playServicesUnavailable;
    }
    return classifyGoogleErrorMessage(description);
  }

  static GoogleSignInFailureKind classifyGoogleErrorMessage(String lower) {
    if (lower.contains('play services') || lower.contains('12500')) {
      return GoogleSignInFailureKind.playServicesUnavailable;
    }
    if (lower.contains('developer_error')) {
      return GoogleSignInFailureKind.developerError;
    }
    if (lower.contains('network') || lower.contains('internet')) {
      return GoogleSignInFailureKind.networkError;
    }
    return GoogleSignInFailureKind.unknown;
  }
}

sealed class NativeAppleSignInResult {
  const NativeAppleSignInResult();
}

final class NativeAppleSignInSuccess extends NativeAppleSignInResult {
  const NativeAppleSignInSuccess({
    required this.idToken,
    required this.rawNonce,
  });

  final String idToken;
  final String rawNonce;
}

final class NativeAppleSignInCancelled extends NativeAppleSignInResult {
  const NativeAppleSignInCancelled();
}

final class NativeAppleSignInUnavailable extends NativeAppleSignInResult {
  const NativeAppleSignInUnavailable();
}

abstract interface class AppleSignInClient {
  Future<bool> isAvailable();
  Future<String?> requestIdentityToken({required String hashedNonce});
}

class PluginAppleSignInClient implements AppleSignInClient {
  const PluginAppleSignInClient();

  @override
  Future<bool> isAvailable() => SignInWithApple.isAvailable();

  @override
  Future<String?> requestIdentityToken({required String hashedNonce}) async {
    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: const <AppleIDAuthorizationScopes>[
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: hashedNonce,
    );
    return credential.identityToken;
  }
}

class NativeAppleAuthAdapter {
  NativeAppleAuthAdapter({
    AppleSignInClient? client,
    AppleNoncePair Function()? nonceGenerator,
  }) : _client = client ?? const PluginAppleSignInClient(),
       _nonceGenerator = nonceGenerator ?? generateAppleNoncePair;

  final AppleSignInClient _client;
  final AppleNoncePair Function() _nonceGenerator;

  Future<bool> isAvailable() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      return false;
    }
    try {
      return await _client.isAvailable();
    } catch (_) {
      return false;
    }
  }

  Future<NativeAppleSignInResult> signIn() async {
    if (!await isAvailable()) {
      return const NativeAppleSignInUnavailable();
    }

    final noncePair = _nonceGenerator();
    try {
      final idToken = await _client.requestIdentityToken(
        hashedNonce: noncePair.hashedNonce,
      );
      if (idToken == null || idToken.trim().isEmpty) {
        throw const AuthAppleException(
          'Apple Sign-In did not return an identity token.',
        );
      }
      return NativeAppleSignInSuccess(
        idToken: idToken,
        rawNonce: noncePair.rawNonce,
      );
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) {
        return const NativeAppleSignInCancelled();
      }
      rethrow;
    }
  }
}

class AuthAppleException implements Exception {
  const AuthAppleException(this.message);
  final String message;

  @override
  String toString() => 'AuthAppleException: $message';
}
