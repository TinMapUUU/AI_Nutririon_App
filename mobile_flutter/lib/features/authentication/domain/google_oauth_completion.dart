import 'auth_callback_parser.dart';
import 'auth_models.dart';

enum GoogleOAuthCallbackErrorCode {
  invalidCallback,
  providerError,
  missingSession,
  exchangeFailed,
  sessionFailed,
}

class GoogleOAuthCallbackException implements Exception {
  const GoogleOAuthCallbackException(this.code, this.message, {this.cause});

  final GoogleOAuthCallbackErrorCode code;
  final String message;
  final Object? cause;

  @override
  String toString() => 'GoogleOAuthCallbackException($code): $message';
}

typedef CodeExchangeFn = Future<AuthSessionSnapshot?> Function(String code);
typedef SetSessionFn = Future<AuthSessionSnapshot?> Function({
  required String accessToken,
  required String refreshToken,
});
typedef CurrentSessionFn = Future<AuthSessionSnapshot?> Function();
typedef SyncBackendFn = Future<void> Function(AuthSessionSnapshot session);

/// Deduplicates Google OAuth deep-link callback completion by credential tuple.
///
/// Session establishment is cached separately from backend sync so retrying
/// after a transient backend outage never re-exchanges a single-use PKCE code
/// (exact port of `mobile/lib/google-oauth.ts`).
class GoogleOAuthCompletionHandler {
  GoogleOAuthCompletionHandler({
    required this.exchangeCodeForSession,
    required this.setSession,
    required this.syncBackend,
    this.getCurrentSession,
    this.onSessionReady,
  });

  final CodeExchangeFn exchangeCodeForSession;
  final SetSessionFn setSession;
  final SyncBackendFn syncBackend;
  final CurrentSessionFn? getCurrentSession;
  final void Function(AuthSessionSnapshot session)? onSessionReady;

  final Map<String, Future<AuthSessionSnapshot>> _sessionFutures =
      <String, Future<AuthSessionSnapshot>>{};
  final Map<String, Future<AuthSessionSnapshot>> _completionFutures =
      <String, Future<AuthSessionSnapshot>>{};

  String _callbackKey(String url) {
    final params = parseAuthCallbackParams(url);
    return <String>[
      params['code'] ?? '',
      params['access_token'] ?? '',
      params['refresh_token'] ?? '',
      params['error'] ?? '',
      params['error_code'] ?? '',
    ].join('\u001f');
  }

  Future<AuthSessionSnapshot?> _readExistingSession() async {
    final reader = getCurrentSession;
    if (reader == null) return null;
    try {
      return await reader();
    } catch (_) {
      return null;
    }
  }

  Future<AuthSessionSnapshot> _establishSession(String url, String key) {
    final existing = _sessionFutures[key];
    if (existing != null) return existing;

    final params = parseAuthCallbackParams(url);
    final providerError = params['error'] ?? params['error_code'];
    if (providerError != null && providerError.isNotEmpty) {
      return Future<AuthSessionSnapshot>.error(
        const GoogleOAuthCallbackException(
          GoogleOAuthCallbackErrorCode.providerError,
          'Google sign-in was not completed.',
        ),
      );
    }

    final code = params['code'];
    final accessToken = params['access_token'];
    final refreshToken = params['refresh_token'];

    final future = () async {
      AuthSessionSnapshot? session;
      if (code != null && code.isNotEmpty) {
        try {
          session = await exchangeCodeForSession(code);
        } catch (error) {
          final existingSession = await _readExistingSession();
          if (existingSession != null) {
            onSessionReady?.call(existingSession);
            return existingSession;
          }
          throw GoogleOAuthCallbackException(
            GoogleOAuthCallbackErrorCode.exchangeFailed,
            'Google sign-in could not be completed.',
            cause: error,
          );
        }
      } else if (accessToken != null &&
          accessToken.isNotEmpty &&
          refreshToken != null &&
          refreshToken.isNotEmpty) {
        try {
          session = await setSession(
            accessToken: accessToken,
            refreshToken: refreshToken,
          );
        } catch (error) {
          final existingSession = await _readExistingSession();
          if (existingSession != null) {
            onSessionReady?.call(existingSession);
            return existingSession;
          }
          throw GoogleOAuthCallbackException(
            GoogleOAuthCallbackErrorCode.sessionFailed,
            'Google sign-in could not be completed.',
            cause: error,
          );
        }
      } else {
        throw const GoogleOAuthCallbackException(
          GoogleOAuthCallbackErrorCode.invalidCallback,
          'Google sign-in callback did not include valid credentials.',
        );
      }

      if (session == null) {
        final existingSession = await _readExistingSession();
        if (existingSession != null) {
          onSessionReady?.call(existingSession);
          return existingSession;
        }
        throw const GoogleOAuthCallbackException(
          GoogleOAuthCallbackErrorCode.missingSession,
          'Google sign-in did not return a Supabase session.',
        );
      }

      onSessionReady?.call(session);
      return session;
    }();

    _sessionFutures[key] = future;
    future.then(
      (_) {},
      onError: (Object _) {
        if (identical(_sessionFutures[key], future)) {
          _sessionFutures.remove(key);
        }
      },
    );
    return future;
  }

  Future<AuthSessionSnapshot> complete(String url) {
    if (!isGoogleOAuthCallbackUrl(url)) {
      return Future<AuthSessionSnapshot>.error(
        const GoogleOAuthCallbackException(
          GoogleOAuthCallbackErrorCode.invalidCallback,
          'Google sign-in callback URL is invalid.',
        ),
      );
    }

    final key = _callbackKey(url);
    final existingCompletion = _completionFutures[key];
    if (existingCompletion != null) {
      return existingCompletion;
    }

    final sessionFuture = _establishSession(url, key);
    final completionFuture = sessionFuture.then((session) async {
      await syncBackend(session);
      return session;
    });

    _completionFutures[key] = completionFuture;
    completionFuture.then(
      (_) {},
      onError: (Object _) {
        // Keep _sessionFutures[key] cached if session succeeded, so retrying
        // backend sync never re-exchanges a single-use PKCE code.
        if (identical(_completionFutures[key], completionFuture)) {
          _completionFutures.remove(key);
        }
      },
    );
    return completionFuture;
  }

  void clear() {
    _sessionFutures.clear();
    _completionFutures.clear();
  }
}
