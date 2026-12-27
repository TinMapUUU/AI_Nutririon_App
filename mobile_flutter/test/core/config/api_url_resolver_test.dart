import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/core/config/api_url_resolver.dart';

void main() {
  group('resolveApiBaseUrl', () {
    test(
      'uses public HTTPS URL with highest priority and trims trailing slash',
      () {
        final url = resolveApiBaseUrl(
          platform: 'android',
          isDev: false,
          publicUrl: 'https://api.nutritionhealth.id.vn/api/v1///',
          nativeUrl: 'http://10.0.2.2:8000/api/v1',
        );
        expect(url, 'https://api.nutritionhealth.id.vn/api/v1');
      },
    );

    test('rejects HTTP public URL in release builds', () {
      expect(
        () => resolveApiBaseUrl(
          platform: 'android',
          isDev: false,
          publicUrl: 'http://api.nutritionhealth.id.vn/api/v1',
        ),
        throwsStateError,
      );
    });

    test('rejects loopback and private IPv4 URLs in release builds', () {
      for (final unsafeUrl in <String>[
        'https://localhost:8000/api/v1',
        'https://127.0.0.1:8000/api/v1',
        'https://0.0.0.0:8000/api/v1',
        'https://[::1]:8000/api/v1',
        'https://10.0.2.2:8000/api/v1',
        'https://172.16.0.5:8000/api/v1',
        'https://192.168.1.50:8000/api/v1',
      ]) {
        expect(
          () => resolveApiBaseUrl(
            platform: 'ios',
            isDev: false,
            publicUrl: unsafeUrl,
          ),
          throwsStateError,
          reason: 'Should reject $unsafeUrl in release mode',
        );
      }
    });

    test('throws when no public HTTPS URL is provided in release builds', () {
      expect(
        () => resolveApiBaseUrl(platform: 'android', isDev: false),
        throwsStateError,
      );
    });

    test('falls back to Android emulator loopback 10.0.2.2 in dev', () {
      final url = resolveApiBaseUrl(platform: 'android', isDev: true);
      expect(url, 'http://10.0.2.2:8000/api/v1');
    });

    test('prefers Android emulator nativeUrl over LAN devHost in dev', () {
      final url = resolveApiBaseUrl(
        platform: 'android',
        isDev: true,
        nativeUrl: 'http://10.0.2.2:8000/api/v1',
        devHost: '192.168.1.44:8081',
      );
      expect(url, 'http://10.0.2.2:8000/api/v1');
    });

    test(
      'uses LAN devHost on iOS dev when nativeUrl points to stale LAN IP',
      () {
        final url = resolveApiBaseUrl(
          platform: 'ios',
          isDev: true,
          nativeUrl: 'http://192.168.1.10:8000/api/v1',
          devHost: '192.168.1.44:8081',
        );
        expect(url, 'http://192.168.1.44:8000/api/v1');
      },
    );

    test('identifies loopback and RFC1918 IPv4 hosts accurately', () {
      expect(isLoopbackHost('localhost'), isTrue);
      expect(isLoopbackHost('::1'), isTrue);
      expect(isLoopbackHost('nutritionhealth.id.vn'), isFalse);

      expect(isPrivateIPv4('10.0.0.1'), isTrue);
      expect(isPrivateIPv4('172.16.0.1'), isTrue);
      expect(isPrivateIPv4('172.31.255.254'), isTrue);
      expect(isPrivateIPv4('172.32.0.1'), isFalse);
      expect(isPrivateIPv4('192.168.0.1'), isTrue);
      expect(isPrivateIPv4('8.8.8.8'), isFalse);
    });
  });
}
