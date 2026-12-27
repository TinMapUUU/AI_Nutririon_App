import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/core/network/api_interceptors.dart';
import 'package:mupy/core/network/device_identity.dart';
import 'package:mupy/core/network/dio_client.dart';
import 'package:mupy/core/storage/secure_storage_keys.dart';

void main() {
  group('MupyRequestInterceptor & DeviceIdentityProvider', () {
    test('persists stable device ID and injects required headers including proactive token refresh', () async {
      final store = InMemorySecureStore();
      final identityProvider = DeviceIdentityProvider(
        store,
        platformOverride: TargetPlatform.android,
      );

      var refreshCalled = 0;
      final nowUtc = DateTime.utc(2026, 12, 27, 12, 0, 0);
      final expiringSoonEpoch = (nowUtc.millisecondsSinceEpoch ~/ 1000) + 30;

      final interceptor = MupyRequestInterceptor(
        deviceIdentityProvider: identityProvider,
        readLocale: () => 'vi-VN',
        readTimezone: () => 'Asia/Ho_Chi_Minh',
        readAccessToken: () async => AccessTokenSnapshot(
          accessToken: 'old-token',
          expiresAtEpochSeconds: expiringSoonEpoch,
        ),
        refreshAccessToken: () async {
          refreshCalled++;
          return const AccessTokenSnapshot(accessToken: 'fresh-token');
        },
        clock: () => nowUtc,
      );

      final options = RequestOptions(path: '/nutrition/trends');
      final handler = _CapturingRequestHandler();
      await interceptor.onRequest(options, handler);

      expect(refreshCalled, 1);
      expect(options.headers['Accept'], 'application/json');
      expect(options.headers['Accept-Language'], 'vi');
      expect(options.headers['X-Device-Label'], 'Android device');
      expect(options.headers['X-Device-ID'], isA<String>());
      expect((options.headers['X-Device-ID'] as String).isNotEmpty, isTrue);
      expect(options.headers['X-Timezone'], 'Asia/Ho_Chi_Minh');
      expect(options.headers['Authorization'], 'Bearer fresh-token');

      // Device ID must remain identical across subsequent calls & persist in store.
      final firstId = options.headers['X-Device-ID'];
      final secondIdentity = await identityProvider.getIdentity();
      expect(secondIdentity.id, firstId);
      expect(await store.read(SecureStorageKeys.deviceId), firstId);
    });

    test('preserves explicit Accept-Language override for localized recipe requests', () async {
      final store = InMemorySecureStore();
      final interceptor = MupyRequestInterceptor(
        deviceIdentityProvider: DeviceIdentityProvider(
          store,
          platformOverride: TargetPlatform.iOS,
        ),
        readLocale: () => 'vi',
        readTimezone: () => 'UTC',
      );

      final options = RequestOptions(
        path: '/recipes',
        headers: <String, Object?>{'Accept-Language': 'en'},
      );
      await interceptor.onRequest(options, _CapturingRequestHandler());

      expect(options.headers['Accept-Language'], 'en');
      expect(options.headers['X-Device-Label'], 'iOS device');
    });

    test(
      'clearUserScopedData removes user keys while keeping device ID',
      () async {
        final store = InMemorySecureStore();
        await store.write(SecureStorageKeys.deviceId, 'dev-123');
        await store.write(SecureStorageKeys.adInterstitialStats('u1'), '{}');
        await store.write(SecureStorageKeys.passwordReminderStats('u1'), '{}');
        await store.write(SecureStorageKeys.recipeLibrary('u1'), '[]');

        await store.clearUserScopedData('u1');

        expect(await store.read(SecureStorageKeys.deviceId), 'dev-123');
        expect(
          await store.read(SecureStorageKeys.adInterstitialStats('u1')),
          isNull,
        );
        expect(
          await store.read(SecureStorageKeys.passwordReminderStats('u1')),
          isNull,
        );
        expect(await store.read(SecureStorageKeys.recipeLibrary('u1')), isNull);
      },
    );

    test('resolveImageMimeType handles png, webp, heic, and jpeg fallback', () {
      expect(resolveImageMimeType('meal.PNG'), 'image/png');
      expect(resolveImageMimeType('meal.webp'), 'image/webp');
      expect(resolveImageMimeType('meal.heic'), 'image/heic');
      expect(resolveImageMimeType('meal.jpg'), 'image/jpeg');
      expect(resolveImageMimeType('meal'), 'image/jpeg');
    });

    test('DeviceIdentityProvider deduplicates concurrent cold-boot identity creation', () async {
      final store = _DelayedSecureStore();
      final provider = DeviceIdentityProvider(
        store,
        platformOverride: TargetPlatform.android,
      );

      final results = await Future.wait<DeviceIdentity>(
        <Future<DeviceIdentity>>[
          provider.getIdentity(),
          provider.getIdentity(),
          provider.getIdentity(),
        ],
      );

      expect(results[0].id, results[1].id);
      expect(results[1].id, results[2].id);
      expect(store.writeCount, 1);
    });

    test('MupyRequestInterceptor single-flights concurrent proactive JWT refreshes and recovers after failure', () async {
      final store = InMemorySecureStore();
      final identityProvider = DeviceIdentityProvider(
        store,
        platformOverride: TargetPlatform.android,
      );

      var refreshCalls = 0;
      var shouldFail = false;
      final nowUtc = DateTime.utc(2026, 12, 27, 12, 0, 0);
      final expiringSoonEpoch = (nowUtc.millisecondsSinceEpoch ~/ 1000) + 20;

      final interceptor = MupyRequestInterceptor(
        deviceIdentityProvider: identityProvider,
        readLocale: () => 'vi',
        readTimezone: () => 'Asia/Ho_Chi_Minh',
        readAccessToken: () async => AccessTokenSnapshot(
          accessToken: 'stale-token',
          expiresAtEpochSeconds: expiringSoonEpoch,
        ),
        refreshAccessToken: () async {
          refreshCalls++;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          if (shouldFail) {
            throw StateError('transient refresh failure');
          }
          return AccessTokenSnapshot(accessToken: 'fresh-token-$refreshCalls');
        },
        clock: () => nowUtc,
      );

      final reqA = RequestOptions(path: '/a');
      final reqB = RequestOptions(path: '/b');
      final reqC = RequestOptions(path: '/c');
      await Future.wait<void>(<Future<void>>[
        interceptor.onRequest(reqA, _CapturingRequestHandler()),
        interceptor.onRequest(reqB, _CapturingRequestHandler()),
        interceptor.onRequest(reqC, _CapturingRequestHandler()),
      ]);

      expect(refreshCalls, 1);
      expect(reqA.headers['Authorization'], 'Bearer fresh-token-1');
      expect(reqB.headers['Authorization'], 'Bearer fresh-token-1');
      expect(reqC.headers['Authorization'], 'Bearer fresh-token-1');

      // Failure must fall back gracefully without poisoning subsequent refreshes.
      shouldFail = true;
      final failedReq = RequestOptions(path: '/fail');
      await interceptor.onRequest(failedReq, _CapturingRequestHandler());
      expect(refreshCalls, 2);
      expect(failedReq.headers['Authorization'], 'Bearer stale-token');

      shouldFail = false;
      final recoveredReq = RequestOptions(path: '/recover');
      await interceptor.onRequest(recoveredReq, _CapturingRequestHandler());
      expect(refreshCalls, 3);
      expect(recoveredReq.headers['Authorization'], 'Bearer fresh-token-3');
    });
  });
}

class _DelayedSecureStore extends InMemorySecureStore {
  int writeCount = 0;

  @override
  Future<String?> read(String key) async {
    await Future<void>.delayed(const Duration(milliseconds: 15));
    return super.read(key);
  }

  @override
  Future<void> write(String key, String value) async {
    writeCount++;
    await Future<void>.delayed(const Duration(milliseconds: 15));
    return super.write(key, value);
  }
}

class _CapturingRequestHandler extends RequestInterceptorHandler {
  @override
  void next(RequestOptions requestOptions) {}
}
