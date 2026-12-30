import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/network/backend_sync_retry.dart';
import '../../../core/providers/app_providers.dart';
import '../data/auth_api_repository.dart';
import '../data/auth_gateway.dart';
import '../data/native_social_auth.dart';
import '../domain/auth_methods.dart';
import '../domain/auth_models.dart';
import '../domain/google_oauth_completion.dart';
import '../domain/password_validation.dart';
import '../../onboarding/domain/onboarding_models.dart';

/// Holds the active Supabase/Backend authentication lifecycle for Mupy v2.
class AuthController extends Notifier<AuthState> {
  StreamSubscription<AuthStateChange>? _authSubscription;
  Future<BackendUser>? _inFlightSync;
  String? _inFlightSyncUserId;
  GoogleOAuthCompletionHandler? _googleOAuthHandler;

  AuthGateway get _gateway => ref.read(authGatewayProvider);
  AuthApiRepository get _api => ref.read(authApiRepositoryProvider);
  NativeGoogleAuthAdapter get _googleAdapter =>
      ref.read(nativeGoogleAuthAdapterProvider);
  NativeAppleAuthAdapter get _appleAdapter =>
      ref.read(nativeAppleAuthAdapterProvider);

  GoogleOAuthCompletionHandler get googleOAuthHandler {
    return _googleOAuthHandler ??= GoogleOAuthCompletionHandler(
      exchangeCodeForSession: _gateway.exchangeCodeForSession,
      setSession: _gateway.setSession,
      getCurrentSession: _gateway.getFreshSession,
      onSessionReady: (session) {
        state = state.copyWith(
          session: session,
          passwordAuthEnabled:
              hasPasswordAuthMethod(session) || state.passwordAuthEnabled,
        );
      },
      syncBackend: syncBackend,
    );
  }

  @override
  AuthState build() {
    ref.onDispose(() {
      unawaited(_authSubscription?.cancel());
      _authSubscription = null;
      _googleOAuthHandler?.clear();
      _googleOAuthHandler = null;
    });
    return const AuthState();
  }

  Future<void> initialize() async {
    if (state.initialized || state.isLoading) return;

    if (!_gateway.isConfigured) {
      state = state.copyWith(
        initialized: true,
        isLoading: false,
        errorMessage: null,
        syncErrorCode: null,
      );
      return;
    }

    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      syncErrorCode: null,
    );

    AuthSessionSnapshot? recoveredSession;
    try {
      recoveredSession = await _gateway.getFreshSession();
      state = state.copyWith(
        session: recoveredSession,
        passwordAuthEnabled: hasPasswordAuthMethod(recoveredSession),
      );

      if (recoveredSession != null) {
        await syncBackend(recoveredSession);
      }

      _registerAuthStateListener();
    } catch (error) {
      final status = _extractStatusCode(error);
      if (status == 401) {
        await _clearSessionAndLocalState(recoveredSession?.userId);
      } else {
        state = state.copyWith(
          session: recoveredSession,
          backendUser: null,
          errorMessage: _extractErrorMessage(error),
          syncErrorCode: _extractSyncErrorCode(error),
        );
      }
      _registerAuthStateListener();
    } finally {
      state = state.copyWith(initialized: true, isLoading: false);
    }
  }

  void _registerAuthStateListener() {
    if (_authSubscription != null) return;
    _authSubscription = _gateway.onAuthStateChange.listen((change) {
      if (change.event == AuthLifecycleEvent.initialSession) {
        return;
      }

      final nextSession = change.session;
      final previousUserId = state.session?.userId;
      final identityChanged = previousUserId != nextSession?.userId;

      if (change.event == AuthLifecycleEvent.passwordRecovery) {
        state = state.copyWith(
          session: nextSession,
          passwordAuthEnabled:
              hasPasswordAuthMethod(nextSession) || state.passwordAuthEnabled,
          passwordRecoveryInProgress: true,
          backendUser: null,
          syncErrorCode: null,
        );
        return;
      }

      state = state.copyWith(
        session: nextSession,
        passwordAuthEnabled: nextSession != null
            ? hasPasswordAuthMethod(nextSession) ||
                  (!identityChanged && state.passwordAuthEnabled)
            : false,
        backendUser: identityChanged ? null : state.backendUser,
        syncErrorCode: identityChanged ? null : state.syncErrorCode,
        holdingOnboardingSummary: identityChanged
            ? false
            : state.holdingOnboardingSummary,
      );

      if (nextSession == null) {
        state = state.copyWith(
          backendUser: null,
          syncErrorCode: null,
          passwordRecoveryInProgress: false,
          holdingOnboardingSummary: false,
        );
        return;
      }

      if (state.passwordRecoveryInProgress) {
        return;
      }

      // Defer backend sync past Supabase's internal auth lock callback.
      Future<void>.microtask(() async {
        try {
          await syncBackend(nextSession);
        } catch (error) {
          if (_extractStatusCode(error) == 401) {
            await _clearSessionAndLocalState(nextSession.userId);
            state = state.copyWith(errorMessage: _extractErrorMessage(error));
          } else {
            state = state.copyWith(
              errorMessage: _extractErrorMessage(error),
              syncErrorCode: _extractSyncErrorCode(error),
            );
          }
        }
      });
    });
  }

  /// Single-flight `POST /api/v1/auth/sync` with 401 refresh-once recovery.
  Future<BackendUser> syncBackend(AuthSessionSnapshot session) async {
    final existing = _inFlightSync;
    if (existing != null && _inFlightSyncUserId == session.userId) {
      return existing;
    }

    _inFlightSyncUserId = session.userId;
    final currentFuture = _performBackendSync(session);
    _inFlightSync = currentFuture;
    try {
      final user = await currentFuture;
      state = state.copyWith(
        backendUser: user,
        errorMessage: null,
        syncErrorCode: null,
      );
      return user;
    } catch (error) {
      state = state.copyWith(
        syncErrorCode: _extractSyncErrorCode(error),
        errorMessage: _extractErrorMessage(error),
      );
      rethrow;
    } finally {
      if (identical(_inFlightSync, currentFuture)) {
        _inFlightSync = null;
        _inFlightSyncUserId = null;
      }
    }
  }

  Future<BackendUser> _performBackendSync(AuthSessionSnapshot session) async {
    final locale = ref.read(localeProvider).languageCode;
    final fresh = await _gateway.getFreshSession() ?? session;

    try {
      return await _api.syncUser(session: fresh, locale: locale);
    } catch (error) {
      if (_extractStatusCode(error) != 401) {
        rethrow;
      }
      final refreshed = await _gateway.refreshSession();
      if (refreshed == null) {
        rethrow;
      }
      state = state.copyWith(session: refreshed);
      return _api.syncUser(session: refreshed, locale: locale);
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      syncErrorCode: null,
      passwordRecoveryInProgress: false,
    );
    try {
      final session = await _gateway.signInWithPassword(
        email: email,
        password: password,
      );
      final repaired = await _gateway.repairPasswordMarker(session) ?? session;
      state = state.copyWith(session: repaired, passwordAuthEnabled: true);
      await syncBackend(repaired);
    } catch (error) {
      state = state.copyWith(errorMessage: _extractErrorMessage(error));
      rethrow;
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  /// Returns `true` when Supabase immediately returned a session (no email
  /// verification step required), or `false` when the user must confirm email.
  Future<bool> signUp({
    required String email,
    required String password,
    required String name,
    String? phone,
  }) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      syncErrorCode: null,
    );
    try {
      final locale = ref.read(localeProvider).languageCode;
      final session = await _gateway.signUp(
        email: email,
        password: password,
        name: name,
        phone: phone,
        locale: locale,
      );
      if (session != null) {
        state = state.copyWith(session: session, passwordAuthEnabled: true);
        await syncBackend(session);
        return true;
      }
      return false;
    } catch (error) {
      state = state.copyWith(errorMessage: _extractErrorMessage(error));
      rethrow;
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> resendSignUpConfirmation(String email) {
    return _gateway.resendSignUpConfirmation(email: email);
  }

  Future<void> completeEmailVerification(String url) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      syncErrorCode: null,
    );
    try {
      final session = await _gateway.establishCallbackSession(
        url: url,
        acceptedTypes: const <String>{'signup', 'email', 'email_change'},
      );
      state = state.copyWith(session: session);
      await syncBackend(session);
    } catch (error) {
      state = state.copyWith(errorMessage: _extractErrorMessage(error));
      rethrow;
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> requestPasswordReset(String email) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _gateway.resetPasswordForEmail(email: email);
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> preparePasswordRecovery(String url) async {
    state = state.copyWith(passwordRecoveryInProgress: true);
    try {
      final session = await _gateway.establishCallbackSession(
        url: url,
        acceptedTypes: const <String>{'recovery'},
      );
      state = state.copyWith(
        session: session,
        passwordAuthEnabled:
            hasPasswordAuthMethod(session) || state.passwordAuthEnabled,
      );
    } catch (_) {
      state = state.copyWith(passwordRecoveryInProgress: false);
      rethrow;
    }
  }

  Future<void> updatePassword(String newPassword) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      passwordRecoveryInProgress: true,
    );
    try {
      await _gateway.updatePassword(
        newPassword: newPassword,
        currentSession: state.session,
      );
      await _clearSessionAndLocalState(state.session?.userId);
    } finally {
      state = state.copyWith(
        isLoading: false,
        passwordRecoveryInProgress: false,
      );
    }
  }

  /// Changes an existing password (verifying [currentPassword] first) or creates
  /// an initial password for a Google-only user without signing them out.
  Future<void> changeOrCreatePassword({
    String? currentPassword,
    required String newPassword,
  }) async {
    final issue = validateNewPassword(newPassword);
    if (issue != null) {
      throw const AuthGatewayException(
        message: 'Password must be at least 8 characters.',
        code: 'weak_password',
      );
    }

    final needsCurrent =
        state.passwordAuthEnabled || hasPasswordAuthMethod(state.session);
    if (needsCurrent && (currentPassword == null || currentPassword.isEmpty)) {
      throw const AuthGatewayException(
        message: 'Current password is required.',
        code: 'current_password_required',
      );
    }

    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      var activeSession = state.session;
      if (needsCurrent) {
        final email = activeSession?.email ?? state.backendUser?.email ?? '';
        if (email.isEmpty) {
          throw const AuthGatewayException(
            message: 'Missing account email for re-authentication.',
            code: 'missing_email',
          );
        }
        activeSession = await _gateway.signInWithPassword(
          email: email,
          password: currentPassword!,
        );
      }

      await _gateway.updatePassword(
        newPassword: newPassword,
        currentSession: activeSession,
      );

      final updatedSession = activeSession == null
          ? null
          : AuthSessionSnapshot(
              accessToken: activeSession.accessToken,
              refreshToken: activeSession.refreshToken,
              expiresAtEpochSeconds: activeSession.expiresAtEpochSeconds,
              userId: activeSession.userId,
              email: activeSession.email,
              userMetadata: getUserMetadataWithPasswordMarker(activeSession),
              appMetadata: activeSession.appMetadata,
              providerList: activeSession.providerList,
            );
      state = state.copyWith(
        session: updatedSession,
        passwordAuthEnabled: true,
        errorMessage: null,
      );
    } catch (error) {
      state = state.copyWith(errorMessage: _extractErrorMessage(error));
      rethrow;
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  /// Calls `DELETE /api/v1/account` and clears local session/data ONLY after
  /// backend confirmation succeeds. Keeps the user signed in on any error.
  Future<void> deleteAccount() async {
    final userId = state.session?.userId ?? state.backendUser?.id;
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await ref.read(profileRepositoryProvider).deleteAccount();
      await _googleAdapter.signOutQuietly();
      await _clearSessionAndLocalState(userId);
    } catch (error) {
      state = state.copyWith(errorMessage: _extractErrorMessage(error));
      rethrow;
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> requestDeviceTransferOtp(String email) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _gateway.signInWithEmailOtp(email: email);
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> completeDeviceTransfer(String url) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      syncErrorCode: null,
    );
    try {
      final session = await _gateway.establishCallbackSession(
        url: url,
        acceptedTypes: const <String>{'magiclink', 'email'},
      );
      state = state.copyWith(session: session);
      await syncBackend(session);
    } catch (error) {
      state = state.copyWith(errorMessage: _extractErrorMessage(error));
      rethrow;
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<AuthSessionSnapshot> completeGoogleOAuth(String url) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      syncErrorCode: null,
    );
    try {
      return await googleOAuthHandler.complete(url);
    } catch (error) {
      state = state.copyWith(errorMessage: _extractErrorMessage(error));
      rethrow;
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<String> signInWithGoogle() async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      syncErrorCode: null,
      passwordRecoveryInProgress: false,
    );
    try {
      final nativeResult = await _googleAdapter.signIn();
      switch (nativeResult) {
        case NativeGoogleSignInSuccess(:final idToken):
          final session = await _gateway.signInWithGoogleIdToken(idToken);
          state = state.copyWith(
            session: session,
            passwordAuthEnabled: hasPasswordAuthMethod(session),
          );
          await syncBackend(session);
          return 'success';
        case NativeGoogleSignInCancelled():
          return 'cancelled';
        case NativeGoogleSignInFallbackToWeb():
          await _gateway.signInWithGoogleOAuth();
          return 'oauth_started';
      }
    } catch (error) {
      state = state.copyWith(errorMessage: _extractErrorMessage(error));
      rethrow;
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<String> signInWithApple() async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      syncErrorCode: null,
      passwordRecoveryInProgress: false,
    );
    try {
      final result = await _appleAdapter.signIn();
      switch (result) {
        case NativeAppleSignInSuccess(:final idToken, :final rawNonce):
          final session = await _gateway.signInWithAppleIdToken(
            idToken: idToken,
            rawNonce: rawNonce,
          );
          state = state.copyWith(
            session: session,
            passwordAuthEnabled: hasPasswordAuthMethod(session),
          );
          await syncBackend(session);
          return 'success';
        case NativeAppleSignInCancelled():
          return 'cancelled';
        case NativeAppleSignInUnavailable():
          return 'unavailable';
      }
    } catch (error) {
      state = state.copyWith(errorMessage: _extractErrorMessage(error));
      rethrow;
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> signOut() async {
    final userId = state.session?.userId ?? state.backendUser?.id;
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _googleAdapter.signOutQuietly();
      await _clearSessionAndLocalState(userId);
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<BackendUser> completeOnboarding(OnboardingPayload payload) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final result = await ref
          .read(onboardingRepositoryProvider)
          .submitOnboarding(payload);
      state = state.copyWith(
        backendUser: result.user,
        lastWeightGoal: result.weightGoal,
        holdingOnboardingSummary: true,
        errorMessage: null,
        syncErrorCode: null,
      );
      return result.user;
    } catch (error) {
      state = state.copyWith(errorMessage: _extractErrorMessage(error));
      rethrow;
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  void finishOnboarding() {
    state = state.copyWith(holdingOnboardingSummary: false);
  }

  void clearError() {
    state = state.copyWith(errorMessage: null);
  }

  Future<void> _clearSessionAndLocalState(String? userId) async {
    _inFlightSync = null;
    _inFlightSyncUserId = null;
    _googleOAuthHandler?.clear();
    try {
      await _gateway.signOutLocal();
    } catch (_) {}

    if (userId != null && userId.isNotEmpty) {
      await Future.wait<void>(<Future<void>>[
        ref.read(secureStoreProvider).clearUserScopedData(userId),
        ref.read(appDatabaseProvider).clearUserData(userId),
      ]);
    }

    state = state.copyWith(
      session: null,
      backendUser: null,
      errorMessage: null,
      syncErrorCode: null,
      passwordAuthEnabled: false,
      passwordRecoveryInProgress: false,
      holdingOnboardingSummary: false,
      lastWeightGoal: null,
    );
  }

  static int? _extractStatusCode(Object error) {
    if (error is BackendSyncError) return error.status;
    if (error is DioException) return error.response?.statusCode;
    if (error is AppFailure) return error.statusCode;
    if (error is AuthGatewayException) return error.status;
    return null;
  }

  static String? _extractSyncErrorCode(Object error) {
    if (error is BackendSyncError) {
      final cause = error.cause;
      if (cause is DioException) {
        final mapped = mapDioExceptionToFailure(cause);
        if (mapped is DeviceTransferRequiredFailure) {
          return 'device_transfer_required';
        }
        return mapped.errorCode;
      }
      if (cause is DeviceTransferRequiredFailure) {
        return 'device_transfer_required';
      }
      return error.failureKind.name;
    }
    if (error is DioException) {
      final mapped = mapDioExceptionToFailure(error);
      if (mapped is DeviceTransferRequiredFailure) {
        return 'device_transfer_required';
      }
      return mapped.errorCode;
    }
    if (error is DeviceTransferRequiredFailure) {
      return 'device_transfer_required';
    }
    if (error is AppFailure) return error.errorCode;
    if (error is AuthGatewayException) return error.code;
    return null;
  }

  static String _extractErrorMessage(Object error) {
    if (error is BackendSyncError) {
      final cause = error.cause;
      if (cause is DioException) {
        final mapped = mapDioExceptionToFailure(cause);
        return mapped.errorCode ?? error.failureKind.name;
      }
      if (cause is AppFailure) {
        return cause.errorCode ?? error.failureKind.name;
      }
      return error.failureKind.name;
    }
    if (error is AuthGatewayException) return error.message;
    if (error is AppFailure) {
      return error.errorCode ?? error.runtimeType.toString();
    }
    return error.toString();
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
