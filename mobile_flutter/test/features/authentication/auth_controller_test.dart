import 'dart:async';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/core/errors/app_failure.dart';
import 'package:mupy/core/network/backend_sync_retry.dart';
import 'package:mupy/core/providers/app_providers.dart';
import 'package:mupy/core/router/auth_redirect.dart';
import 'package:mupy/core/router/route_paths.dart';
import 'package:mupy/core/storage/app_database.dart';
import 'package:mupy/core/storage/secure_storage_keys.dart';
import 'package:mupy/features/authentication/data/auth_api_repository.dart';
import 'package:mupy/features/authentication/data/auth_gateway.dart';
import 'package:mupy/features/authentication/data/native_social_auth.dart';
import 'package:mupy/features/authentication/domain/auth_models.dart';

AuthSessionSnapshot _session({
  String id = 'u1',
  String email = 'user@mupy.app',
  String token = 'jwt-1',
}) => AuthSessionSnapshot(
  accessToken: token,
  refreshToken: 'ref-$id',
  userId: id,
  email: email,
);

BackendUser _backendUser({String id = 'u1'}) => BackendUser(
  id: id,
  email: 'user@mupy.app',
  name: 'Mupy User',
  onboardingCompleted: true,
  profile: const BackendUserProfile(
    heightCm: 170,
    weightKg: 65,
    goal: 'maintain',
    activityLevel: 'moderate',
    dailyCalorieGoal: 2000,
  ),
);

class _FakeAuthGateway implements AuthGateway {
  _FakeAuthGateway({this.initialSession});

  AuthSessionSnapshot? initialSession;
  AuthSessionSnapshot? refreshedSession;
  int refreshCalls = 0;
  int signOutCalls = 0;
  final StreamController<AuthStateChange> changes =
      StreamController<AuthStateChange>.broadcast();

  @override
  bool get isConfigured => true;

  @override
  AuthSessionSnapshot? get currentSession => initialSession;

  @override
  Stream<AuthStateChange> get onAuthStateChange => changes.stream;

  @override
  Future<AuthSessionSnapshot?> getFreshSession() async => initialSession;

  @override
  Future<AuthSessionSnapshot?> refreshSession() async {
    refreshCalls += 1;
    initialSession = refreshedSession;
    return refreshedSession;
  }

  @override
  Future<void> signOutLocal() async {
    signOutCalls += 1;
    initialSession = null;
  }

  @override
  Future<AuthSessionSnapshot> signInWithPassword({
    required String email,
    required String password,
  }) async => _session(email: email);

  @override
  Future<AuthSessionSnapshot?> signUp({
    required String email,
    required String password,
    required String name,
    String? phone,
    required String locale,
  }) async => null;

  @override
  Future<void> resendSignUpConfirmation({required String email}) async {}

  @override
  Future<void> resetPasswordForEmail({required String email}) async {}

  @override
  Future<void> signInWithEmailOtp({required String email}) async {}

  @override
  Future<AuthSessionSnapshot?> exchangeCodeForSession(String code) async =>
      _session();

  @override
  Future<AuthSessionSnapshot?> setSession({
    required String accessToken,
    required String refreshToken,
  }) async => _session(token: accessToken);

  @override
  Future<AuthSessionSnapshot> establishCallbackSession({
    required String url,
    required Set<String> acceptedTypes,
  }) async => _session();

  @override
  Future<AuthSessionSnapshot> signInWithGoogleIdToken(String idToken) async =>
      _session();

  @override
  Future<bool> signInWithGoogleOAuth() async => true;

  @override
  Future<AuthSessionSnapshot> signInWithAppleIdToken({
    required String idToken,
    required String rawNonce,
  }) async => _session();

  @override
  Future<void> updatePassword({
    required String newPassword,
    required AuthSessionSnapshot? currentSession,
  }) async {}

  @override
  Future<AuthSessionSnapshot?> repairPasswordMarker(
    AuthSessionSnapshot session,
  ) async => session;
}

class _FakeAuthApiRepository extends AuthApiRepository {
  _FakeAuthApiRepository(this._handler) : super(Dio());

  final Future<BackendUser> Function(AuthSessionSnapshot session, String locale)
  _handler;
  int syncCalls = 0;

  @override
  Future<BackendUser> syncUser({
    required AuthSessionSnapshot session,
    required String locale,
    void Function(BackendSyncDiagnostic diagnostic)? onDiagnostic,
  }) {
    syncCalls += 1;
    return _handler(session, locale);
  }
}

class _StubGoogleAdapter extends NativeGoogleAuthAdapter {
  _StubGoogleAdapter() : super(webClientId: '', isMobilePlatform: false);

  @override
  Future<void> signOutQuietly() async {}
}

void main() {
  group('AuthController', () {
    test('restores session and syncs backend on initialize', () async {
      final gateway = _FakeAuthGateway(initialSession: _session());
      final api = _FakeAuthApiRepository((_, _) async => _backendUser());
      final container = ProviderContainer(
        overrides: [
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          appDatabaseProvider.overrideWithValue(
            AppDatabase(NativeDatabase.memory()),
          ),
          authGatewayProvider.overrideWithValue(gateway),
          authApiRepositoryProvider.overrideWithValue(api),
          nativeGoogleAuthAdapterProvider.overrideWithValue(
            _StubGoogleAdapter(),
          ),
        ],
      );
      addTearDown(() async {
        await gateway.changes.close();
        container.dispose();
      });

      await container.read(authControllerProvider.notifier).initialize();
      final state = container.read(authControllerProvider);

      expect(state.initialized, isTrue);
      expect(state.hasSession, isTrue);
      expect(state.hasBackendUser, isTrue);
      expect(api.syncCalls, 1);
    });

    test(
      'retries once after 401 refresh and clears local state if still 401',
      () async {
        final store = InMemorySecureStore();
        await store.write(SecureStorageKeys.deviceId, 'dev-1');
        await store.write(SecureStorageKeys.language, 'en');
        await store.write(SecureStorageKeys.theme, 'dark');
        await store.write(SecureStorageKeys.adInterstitialStats('u1'), '{}');
        final db = AppDatabase(NativeDatabase.memory());
        await db.upsertDailySummary(
          userId: 'u1',
          dateIso: '2026-12-27',
          payloadJson: '{}',
        );

        final gateway = _FakeAuthGateway(initialSession: _session())
          ..refreshedSession = _session(token: 'jwt-2');
        final api = _FakeAuthApiRepository((_, _) async {
          throw DioException(
            requestOptions: RequestOptions(path: '/auth/sync'),
            response: Response<dynamic>(
              requestOptions: RequestOptions(path: '/auth/sync'),
              statusCode: 401,
            ),
          );
        });

        final container = ProviderContainer(
          overrides: [
            secureStoreProvider.overrideWithValue(store),
            appDatabaseProvider.overrideWithValue(db),
            authGatewayProvider.overrideWithValue(gateway),
            authApiRepositoryProvider.overrideWithValue(api),
            nativeGoogleAuthAdapterProvider.overrideWithValue(
              _StubGoogleAdapter(),
            ),
          ],
        );
        addTearDown(() async {
          await gateway.changes.close();
          container.dispose();
        });

        await container.read(authControllerProvider.notifier).initialize();

        expect(gateway.refreshCalls, 1);
        expect(api.syncCalls, 2);
        expect(gateway.signOutCalls, 1);
        expect(container.read(authControllerProvider).hasSession, isFalse);
        // Device & preference keys MUST survive logout/cleanup.
        expect(await store.read(SecureStorageKeys.deviceId), 'dev-1');
        expect(await store.read(SecureStorageKeys.language), 'en');
        expect(await store.read(SecureStorageKeys.theme), 'dark');
        // User-scoped keys & Drift rows MUST be cleared.
        expect(
          await store.read(SecureStorageKeys.adInterstitialStats('u1')),
          isNull,
        );
        expect(await db.getDailySummary('u1', '2026-12-27'), isNull);
      },
    );

    test('PASSWORD_RECOVERY event skips backend sync', () async {
      final gateway = _FakeAuthGateway();
      final api = _FakeAuthApiRepository((_, _) async => _backendUser());
      final container = ProviderContainer(
        overrides: [
          secureStoreProvider.overrideWithValue(InMemorySecureStore()),
          appDatabaseProvider.overrideWithValue(
            AppDatabase(NativeDatabase.memory()),
          ),
          authGatewayProvider.overrideWithValue(gateway),
          authApiRepositoryProvider.overrideWithValue(api),
          nativeGoogleAuthAdapterProvider.overrideWithValue(
            _StubGoogleAdapter(),
          ),
        ],
      );
      addTearDown(() async {
        await gateway.changes.close();
        container.dispose();
      });

      await container.read(authControllerProvider.notifier).initialize();
      gateway.changes.add(
        AuthStateChange(
          event: AuthLifecycleEvent.passwordRecovery,
          session: _session(),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      final state = container.read(authControllerProvider);
      expect(state.passwordRecoveryInProgress, isTrue);
      expect(api.syncCalls, 0);
      expect(
        evaluateAuthRedirect(
          state: container.read(authRedirectStateProvider),
          currentPath: RoutePaths.resetPassword,
        ),
        isNull,
      );
    });

    test(
      '409 device_transfer_required redirects to /transfer-device?email=...',
      () async {
        final gateway = _FakeAuthGateway(
          initialSession: _session(email: 'owner@mupy.app'),
        );
        final api = _FakeAuthApiRepository((_, _) async {
          throw const BackendSyncError(
            cause: DeviceTransferRequiredFailure(challengeId: 'ch-1'),
            failureKind: BackendSyncFailureKind.backend4xx,
            status: 409,
          );
        });

        final container = ProviderContainer(
          overrides: [
            secureStoreProvider.overrideWithValue(InMemorySecureStore()),
            appDatabaseProvider.overrideWithValue(
              AppDatabase(NativeDatabase.memory()),
            ),
            authGatewayProvider.overrideWithValue(gateway),
            authApiRepositoryProvider.overrideWithValue(api),
            nativeGoogleAuthAdapterProvider.overrideWithValue(
              _StubGoogleAdapter(),
            ),
          ],
        );
        addTearDown(() async {
          await gateway.changes.close();
          container.dispose();
        });

        await container.read(authControllerProvider.notifier).initialize();

        expect(
          container.read(authControllerProvider).syncErrorCode,
          'device_transfer_required',
        );
        expect(
          evaluateAuthRedirect(
            state: container.read(authRedirectStateProvider),
            currentPath: RoutePaths.home,
          ),
          '/transfer-device?email=owner%40mupy.app',
        );
      },
    );

    test('signOut clears user-scoped keys and Drift rows while preserving device keys', () async {
      final store = InMemorySecureStore();
      await store.write(SecureStorageKeys.deviceId, 'dev-keep');
      await store.write(SecureStorageKeys.language, 'vi');
      await store.write(SecureStorageKeys.theme, 'light');
      await store.write(SecureStorageKeys.appUpdateSnoozedUntil, '999999999');
      await store.write(SecureStorageKeys.recipeLibrary('u1'), '[]');
      final db = AppDatabase(NativeDatabase.memory());
      await db.enqueueFoodLogMutation(
        clientRequestId: 'f-1',
        userId: 'u1',
        payloadJson: '{}',
        opType: 'create',
      );

      final gateway = _FakeAuthGateway(initialSession: _session());
      final api = _FakeAuthApiRepository((_, _) async => _backendUser());

      final container = ProviderContainer(
        overrides: [
          secureStoreProvider.overrideWithValue(store),
          appDatabaseProvider.overrideWithValue(db),
          authGatewayProvider.overrideWithValue(gateway),
          authApiRepositoryProvider.overrideWithValue(api),
          nativeGoogleAuthAdapterProvider.overrideWithValue(
            _StubGoogleAdapter(),
          ),
        ],
      );
      addTearDown(() async {
        await gateway.changes.close();
        container.dispose();
      });

      await container.read(authControllerProvider.notifier).initialize();
      await container.read(authControllerProvider.notifier).signOut();

      expect(container.read(authControllerProvider).hasSession, isFalse);
      expect(await store.read(SecureStorageKeys.deviceId), 'dev-keep');
      expect(await store.read(SecureStorageKeys.language), 'vi');
      expect(await store.read(SecureStorageKeys.theme), 'light');
      expect(
        await store.read(SecureStorageKeys.appUpdateSnoozedUntil),
        '999999999',
      );
      expect(await store.read(SecureStorageKeys.recipeLibrary('u1')), isNull);
      expect(await db.getPendingFoodLogMutations('u1'), isEmpty);
    });
  });
}
