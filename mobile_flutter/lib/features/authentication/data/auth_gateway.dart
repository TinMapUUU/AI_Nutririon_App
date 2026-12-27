import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_env.dart';
import '../../../core/storage/secure_storage_keys.dart';
import '../domain/auth_callback_parser.dart';
import '../domain/auth_methods.dart';
import '../domain/auth_models.dart';

const String kSupabaseSessionStorageKey = 'mupy.supabase.auth.session.v1';

final RegExp _placeholderPattern = RegExp(
  r'your-|your_|placeholder|change_me|missing-|replace-with-',
  caseSensitive: false,
);

bool _isConfiguredValue(String raw) {
  final trimmed = raw.trim();
  return trimmed.isNotEmpty && !_placeholderPattern.hasMatch(trimmed);
}

bool isSupabaseConfigured(AppEnvConfig env) {
  return _isConfiguredValue(env.supabaseUrl) &&
      _isConfiguredValue(env.supabaseAnonKey);
}

/// Stores Supabase session JSON in `flutter_secure_storage` (Android Keystore
/// / iOS Keychain) instead of plaintext SharedPreferences.
class SupabaseSecureLocalStorage extends LocalStorage {
  const SupabaseSecureLocalStorage(
    this._store, {
    this.persistSessionKey = kSupabaseSessionStorageKey,
  });

  final KeyValueSecureStore _store;
  final String persistSessionKey;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async {
    final value = await _store.read(persistSessionKey);
    return value != null && value.isNotEmpty;
  }

  @override
  Future<String?> accessToken() => _store.read(persistSessionKey);

  @override
  Future<void> removePersistedSession() => _store.delete(persistSessionKey);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _store.write(persistSessionKey, persistSessionString);
}

/// Stores Supabase PKCE code verifiers inside `flutter_secure_storage`.
class SecureGotrueAsyncStorage extends GotrueAsyncStorage {
  const SecureGotrueAsyncStorage(this._store);

  final KeyValueSecureStore _store;

  @override
  Future<String?> getItem({required String key}) => _store.read(key);

  @override
  Future<void> removeItem({required String key}) => _store.delete(key);

  @override
  Future<void> setItem({required String key, required String value}) =>
      _store.write(key, value);
}

class AuthGatewayException implements Exception {
  const AuthGatewayException({
    required this.message,
    this.code,
    this.status,
    this.cause,
  });

  final String message;
  final String? code;
  final int? status;
  final Object? cause;

  @override
  String toString() =>
      'AuthGatewayException(code: $code, status: $status, message: $message)';
}

abstract interface class AuthGateway {
  bool get isConfigured;

  AuthSessionSnapshot? get currentSession;

  Stream<AuthStateChange> get onAuthStateChange;

  Future<AuthSessionSnapshot?> getFreshSession();

  Future<AuthSessionSnapshot?> refreshSession();

  Future<AuthSessionSnapshot> signInWithPassword({
    required String email,
    required String password,
  });

  Future<AuthSessionSnapshot?> signUp({
    required String email,
    required String password,
    required String name,
    String? phone,
    required String locale,
  });

  Future<void> resendSignUpConfirmation({required String email});

  Future<void> resetPasswordForEmail({required String email});

  Future<void> signInWithEmailOtp({required String email});

  Future<AuthSessionSnapshot?> exchangeCodeForSession(String code);

  Future<AuthSessionSnapshot?> setSession({
    required String accessToken,
    required String refreshToken,
  });

  Future<AuthSessionSnapshot> establishCallbackSession({
    required String url,
    required Set<String> acceptedTypes,
  });

  Future<AuthSessionSnapshot> signInWithGoogleIdToken(String idToken);

  Future<bool> signInWithGoogleOAuth();

  Future<AuthSessionSnapshot> signInWithAppleIdToken({
    required String idToken,
    required String rawNonce,
  });

  Future<void> updatePassword({
    required String newPassword,
    required AuthSessionSnapshot? currentSession,
  });

  Future<AuthSessionSnapshot?> repairPasswordMarker(
    AuthSessionSnapshot session,
  );

  Future<void> signOutLocal();
}

/// Returned when `SUPABASE_URL` / `SUPABASE_ANON_KEY` are not configured (e.g.
/// local widget preview or unit tests without overrides).
class UnconfiguredAuthGateway implements AuthGateway {
  const UnconfiguredAuthGateway();

  Never _throwUnconfigured() => throw const AuthGatewayException(
    message: 'Supabase environment is not configured.',
    code: 'supabase_unconfigured',
  );

  @override
  bool get isConfigured => false;

  @override
  AuthSessionSnapshot? get currentSession => null;

  @override
  Stream<AuthStateChange> get onAuthStateChange =>
      const Stream<AuthStateChange>.empty();

  @override
  Future<AuthSessionSnapshot?> getFreshSession() async => null;

  @override
  Future<AuthSessionSnapshot?> refreshSession() async => null;

  @override
  Future<AuthSessionSnapshot> signInWithPassword({
    required String email,
    required String password,
  }) async => _throwUnconfigured();

  @override
  Future<AuthSessionSnapshot?> signUp({
    required String email,
    required String password,
    required String name,
    String? phone,
    required String locale,
  }) async => _throwUnconfigured();

  @override
  Future<void> resendSignUpConfirmation({required String email}) async =>
      _throwUnconfigured();

  @override
  Future<void> resetPasswordForEmail({required String email}) async =>
      _throwUnconfigured();

  @override
  Future<void> signInWithEmailOtp({required String email}) async =>
      _throwUnconfigured();

  @override
  Future<AuthSessionSnapshot?> exchangeCodeForSession(String code) async =>
      _throwUnconfigured();

  @override
  Future<AuthSessionSnapshot?> setSession({
    required String accessToken,
    required String refreshToken,
  }) async => _throwUnconfigured();

  @override
  Future<AuthSessionSnapshot> establishCallbackSession({
    required String url,
    required Set<String> acceptedTypes,
  }) async => _throwUnconfigured();

  @override
  Future<AuthSessionSnapshot> signInWithGoogleIdToken(String idToken) async =>
      _throwUnconfigured();

  @override
  Future<bool> signInWithGoogleOAuth() async => _throwUnconfigured();

  @override
  Future<AuthSessionSnapshot> signInWithAppleIdToken({
    required String idToken,
    required String rawNonce,
  }) async => _throwUnconfigured();

  @override
  Future<void> updatePassword({
    required String newPassword,
    required AuthSessionSnapshot? currentSession,
  }) async => _throwUnconfigured();

  @override
  Future<AuthSessionSnapshot?> repairPasswordMarker(
    AuthSessionSnapshot session,
  ) async => null;

  @override
  Future<void> signOutLocal() async {}
}

class SupabaseAuthGateway implements AuthGateway {
  SupabaseAuthGateway(this._client, {required this.isDev});

  final SupabaseClient _client;
  final bool isDev;

  static const int _proactiveRefreshSeconds = 60;

  @override
  bool get isConfigured => true;

  @override
  AuthSessionSnapshot? get currentSession =>
      _toSnapshot(_client.auth.currentSession);

  @override
  Stream<AuthStateChange> get onAuthStateChange =>
      _client.auth.onAuthStateChange.map(
        (authState) => AuthStateChange(
          event: _mapEvent(authState.event),
          session: _toSnapshot(authState.session),
        ),
      );

  @override
  Future<AuthSessionSnapshot?> getFreshSession() async {
    final session = _client.auth.currentSession;
    if (session == null) return null;
    final expiresAt = session.expiresAt;
    if (expiresAt != null) {
      final nowSeconds = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
      if (expiresAt <= nowSeconds + _proactiveRefreshSeconds) {
        return refreshSession();
      }
    }
    return _toSnapshot(session);
  }

  @override
  Future<AuthSessionSnapshot?> refreshSession() async {
    return _guard(() async {
      final response = await _client.auth.refreshSession();
      return _toSnapshot(response.session);
    });
  }

  @override
  Future<AuthSessionSnapshot> signInWithPassword({
    required String email,
    required String password,
  }) async {
    return _guard(() async {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final snapshot = _toSnapshot(response.session);
      if (snapshot == null) {
        throw const AuthGatewayException(
          message: 'No session returned from Supabase.',
          code: 'missing_session',
        );
      }
      return snapshot;
    });
  }

  @override
  Future<AuthSessionSnapshot?> signUp({
    required String email,
    required String password,
    required String name,
    String? phone,
    required String locale,
  }) async {
    return _guard(() async {
      final redirectTo = _validatedRedirect(AuthRedirectFlow.emailVerification);
      final trimmedPhone = phone?.trim();
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo: redirectTo,
        data: <String, dynamic>{
          'name': name.trim(),
          'full_name': name.trim(),
          if (trimmedPhone != null && trimmedPhone.isNotEmpty)
            'phone': trimmedPhone,
          'locale': locale,
        },
      );
      return _toSnapshot(response.session);
    });
  }

  @override
  Future<void> resendSignUpConfirmation({required String email}) async {
    await _guard(() async {
      await _client.auth.resend(
        type: OtpType.signup,
        email: email.trim(),
        emailRedirectTo: _validatedRedirect(AuthRedirectFlow.emailVerification),
      );
    });
  }

  @override
  Future<void> resetPasswordForEmail({required String email}) async {
    await _guard(() async {
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: _validatedRedirect(AuthRedirectFlow.passwordRecovery),
      );
    });
  }

  @override
  Future<void> signInWithEmailOtp({required String email}) async {
    await _guard(() async {
      await _client.auth.signInWithOtp(
        email: email.trim(),
        emailRedirectTo: _validatedRedirect(AuthRedirectFlow.deviceTransfer),
        shouldCreateUser: false,
      );
    });
  }

  @override
  Future<AuthSessionSnapshot?> exchangeCodeForSession(String code) async {
    return _guard(() async {
      final response = await _client.auth.exchangeCodeForSession(code);
      return _toSnapshot(response.session);
    });
  }

  @override
  Future<AuthSessionSnapshot?> setSession({
    required String accessToken,
    required String refreshToken,
  }) async {
    return _guard(() async {
      final response = await _client.auth.setSession(
        refreshToken,
        accessToken: accessToken,
      );
      return _toSnapshot(response.session);
    });
  }

  @override
  Future<AuthSessionSnapshot> establishCallbackSession({
    required String url,
    required Set<String> acceptedTypes,
  }) async {
    final params = parseAuthCallbackParams(url);
    final error = params['error'] ?? params['error_code'];
    if (error != null && error.isNotEmpty) {
      throw const AuthGatewayException(
        message: 'The authentication link is invalid or has expired.',
        code: 'invalid_link',
      );
    }

    final callbackType = params['type'];
    if (callbackType != null &&
        callbackType.isNotEmpty &&
        !acceptedTypes.contains(callbackType)) {
      throw const AuthGatewayException(
        message: 'The authentication link has the wrong purpose.',
        code: 'wrong_link_type',
      );
    }

    final tokenHash = params['token_hash'];
    final effectiveType = _resolveOtpType(callbackType, acceptedTypes);
    if (tokenHash != null && tokenHash.isNotEmpty && effectiveType != null) {
      final snapshot = await _guard(() async {
        final response = await _client.auth.verifyOTP(
          tokenHash: tokenHash,
          type: effectiveType,
        );
        return _toSnapshot(response.session);
      });
      if (snapshot != null) return snapshot;
    }

    final code = params['code'];
    if (code != null && code.isNotEmpty) {
      final snapshot = await exchangeCodeForSession(code);
      if (snapshot != null) return snapshot;
    }

    final accessToken = params['access_token'];
    final refreshToken = params['refresh_token'];
    if (accessToken != null &&
        accessToken.isNotEmpty &&
        refreshToken != null &&
        refreshToken.isNotEmpty) {
      final snapshot = await setSession(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
      if (snapshot != null) return snapshot;
    }

    final existing = currentSession;
    if (existing != null) return existing;

    throw const AuthGatewayException(
      message: 'Authentication link did not establish a valid session.',
      code: 'missing_session',
    );
  }

  @override
  Future<AuthSessionSnapshot> signInWithGoogleIdToken(String idToken) async {
    return _guard(() async {
      final response = await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
      final snapshot = _toSnapshot(response.session);
      if (snapshot == null) {
        throw const AuthGatewayException(
          message: 'No session returned from Google sign-in.',
          code: 'missing_session',
        );
      }
      return snapshot;
    });
  }

  @override
  Future<bool> signInWithGoogleOAuth() async {
    return _guard(() async {
      return _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: _validatedRedirect(AuthRedirectFlow.googleOAuth),
        queryParams: const <String, String>{'prompt': 'select_account'},
      );
    });
  }

  @override
  Future<AuthSessionSnapshot> signInWithAppleIdToken({
    required String idToken,
    required String rawNonce,
  }) async {
    return _guard(() async {
      final response = await _client.auth.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: idToken,
        nonce: rawNonce,
      );
      final snapshot = _toSnapshot(response.session);
      if (snapshot == null) {
        throw const AuthGatewayException(
          message: 'No session returned from Apple sign-in.',
          code: 'missing_session',
        );
      }
      return snapshot;
    });
  }

  @override
  Future<void> updatePassword({
    required String newPassword,
    required AuthSessionSnapshot? currentSession,
  }) async {
    await _guard(() async {
      await _client.auth.updateUser(
        UserAttributes(
          password: newPassword,
          data: getUserMetadataWithPasswordMarker(currentSession),
        ),
      );
    });
  }

  @override
  Future<AuthSessionSnapshot?> repairPasswordMarker(
    AuthSessionSnapshot session,
  ) async {
    if (hasMupyPasswordMarker(session)) return session;
    try {
      await _client.auth.updateUser(
        UserAttributes(data: getUserMetadataWithPasswordMarker(session)),
      );
      return currentSession ?? session;
    } catch (_) {
      return session;
    }
  }

  @override
  Future<void> signOutLocal() async {
    await _guard(() async {
      await _client.auth.signOut(scope: SignOutScope.local);
    });
  }

  String _validatedRedirect(AuthRedirectFlow flow) {
    final url = flow.redirectUrl;
    if (!validateAuthRedirectUrl(url, isDev: isDev)) {
      throw const AuthGatewayException(
        message: 'Invalid auth redirect URL.',
        code: 'invalid_redirect',
      );
    }
    return url;
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthGatewayException {
      rethrow;
    } on AuthException catch (error) {
      throw AuthGatewayException(
        message: error.message,
        code: error.code,
        status: int.tryParse(error.statusCode ?? ''),
        cause: error,
      );
    } catch (error) {
      throw AuthGatewayException(message: error.toString(), cause: error);
    }
  }

  static AuthLifecycleEvent _mapEvent(AuthChangeEvent event) => switch (event) {
    AuthChangeEvent.initialSession => AuthLifecycleEvent.initialSession,
    AuthChangeEvent.signedIn => AuthLifecycleEvent.signedIn,
    AuthChangeEvent.signedOut => AuthLifecycleEvent.signedOut,
    AuthChangeEvent.tokenRefreshed => AuthLifecycleEvent.tokenRefreshed,
    AuthChangeEvent.passwordRecovery => AuthLifecycleEvent.passwordRecovery,
    AuthChangeEvent.userUpdated => AuthLifecycleEvent.userUpdated,
    _ => AuthLifecycleEvent.other,
  };

  static OtpType? _resolveOtpType(
    String? callbackType,
    Set<String> acceptedTypes,
  ) {
    final raw =
        callbackType ??
        (acceptedTypes.contains('signup')
            ? 'signup'
            : acceptedTypes.contains('recovery')
            ? 'recovery'
            : acceptedTypes.contains('magiclink')
            ? 'magiclink'
            : null);
    return switch (raw) {
      'signup' => OtpType.signup,
      'recovery' => OtpType.recovery,
      'magiclink' => OtpType.magiclink,
      'email' => OtpType.email,
      'email_change' => OtpType.emailChange,
      _ => null,
    };
  }

  static AuthSessionSnapshot? _toSnapshot(Session? session) {
    if (session == null) return null;
    final user = session.user;
    final identityProviders =
        user.identities
            ?.map((identity) => identity.provider)
            .where((provider) => provider.isNotEmpty)
            .toList(growable: false) ??
        const <String>[];

    return AuthSessionSnapshot(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
      expiresAtEpochSeconds: session.expiresAt,
      userId: user.id,
      email: user.email ?? '',
      userMetadata: Map<String, Object?>.from(
        user.userMetadata ?? const <String, Object?>{},
      ),
      appMetadata: Map<String, Object?>.from(user.appMetadata),
      providerList: identityProviders,
    );
  }
}
