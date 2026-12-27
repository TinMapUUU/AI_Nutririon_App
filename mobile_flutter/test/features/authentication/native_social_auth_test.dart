import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mupy/features/authentication/data/native_social_auth.dart';
import 'package:mupy/features/authentication/domain/apple_nonce.dart';

class _FakeGoogleClient implements GoogleSignInClient {
  _FakeGoogleClient({this.idToken, this.error});

  final String? idToken;
  final Object? error;
  String? initializedServerClientId;
  bool signedOut = false;

  @override
  Future<void> initialize({String? serverClientId}) async {
    initializedServerClientId = serverClientId;
  }

  @override
  Future<String?> authenticateAndGetIdToken() async {
    final err = error;
    if (err != null) throw err;
    return idToken;
  }

  @override
  Future<void> signOut() async {
    signedOut = true;
  }
}

class _FakeAppleClient implements AppleSignInClient {
  _FakeAppleClient({this.available = true, this.idToken});

  final bool available;
  final String? idToken;
  String? receivedHashedNonce;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<String?> requestIdentityToken({required String hashedNonce}) async {
    receivedHashedNonce = hashedNonce;
    return idToken;
  }
}

void main() {
  group('NativeGoogleAuthAdapter', () {
    test('returns idToken on success and passes webClientId', () async {
      final client = _FakeGoogleClient(idToken: 'google-id-token');
      final adapter = NativeGoogleAuthAdapter(
        webClientId: 'web-client.apps.googleusercontent.com',
        client: client,
        isMobilePlatform: true,
      );

      final result = await adapter.signIn();
      expect(result, isA<NativeGoogleSignInSuccess>());
      expect((result as NativeGoogleSignInSuccess).idToken, 'google-id-token');
      expect(
        client.initializedServerClientId,
        'web-client.apps.googleusercontent.com',
      );
    });

    test('falls back to web OAuth when webClientId is missing', () async {
      final adapter = NativeGoogleAuthAdapter(
        webClientId: '',
        client: _FakeGoogleClient(),
        isMobilePlatform: true,
      );

      final result = await adapter.signIn();
      expect(result, isA<NativeGoogleSignInFallbackToWeb>());
      expect(
        (result as NativeGoogleSignInFallbackToWeb).reason,
        'web_client_id_missing',
      );
    });

    test('maps cancellation without throwing', () async {
      final adapter = NativeGoogleAuthAdapter(
        webClientId: 'web-id',
        client: _FakeGoogleClient(
          error: const GoogleSignInException(
            code: GoogleSignInExceptionCode.canceled,
          ),
        ),
        isMobilePlatform: true,
      );

      expect(await adapter.signIn(), isA<NativeGoogleSignInCancelled>());
    });

    test('classifies Play Services and DeveloperError failures', () async {
      final playServicesAdapter = NativeGoogleAuthAdapter(
        webClientId: 'web-id',
        client: _FakeGoogleClient(
          error: const GoogleSignInException(
            code: GoogleSignInExceptionCode.uiUnavailable,
            description: 'Play Services not available',
          ),
        ),
        isMobilePlatform: true,
      );
      await expectLater(
        playServicesAdapter.signIn(),
        throwsA(
          isA<NativeGoogleSignInException>().having(
            (e) => e.kind,
            'kind',
            GoogleSignInFailureKind.playServicesUnavailable,
          ),
        ),
      );

      final devErrAdapter = NativeGoogleAuthAdapter(
        webClientId: 'web-id',
        client: _FakeGoogleClient(
          error: const GoogleSignInException(
            code: GoogleSignInExceptionCode.clientConfigurationError,
            description: 'DEVELOPER_ERROR',
          ),
        ),
        isMobilePlatform: true,
      );
      await expectLater(
        devErrAdapter.signIn(),
        throwsA(
          isA<NativeGoogleSignInException>().having(
            (e) => e.kind,
            'kind',
            GoogleSignInFailureKind.developerError,
          ),
        ),
      );
    });
  });

  group('AppleNonce & NativeAppleAuthAdapter', () {
    test('generates unique 32-char raw nonces with matching SHA-256 hex', () {
      final pairA = generateAppleNoncePair(random: Random(1));
      final pairB = generateAppleNoncePair(random: Random(2));

      expect(pairA.rawNonce.length, 32);
      expect(pairA.rawNonce, isNot(pairB.rawNonce));
      expect(
        pairA.hashedNonce,
        sha256.convert(utf8.encode(pairA.rawNonce)).toString(),
      );
    });

    test(
      'sends hashed nonce to Apple and returns rawNonce with idToken',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);

        const pair = AppleNoncePair(rawNonce: 'raw-1', hashedNonce: 'hash-1');
        final client = _FakeAppleClient(available: true, idToken: 'apple-jwt');
        final adapter = NativeAppleAuthAdapter(
          client: client,
          nonceGenerator: () => pair,
        );

        final result = await adapter.signIn();
        expect(client.receivedHashedNonce, 'hash-1');
        expect(result, isA<NativeAppleSignInSuccess>());
        final success = result as NativeAppleSignInSuccess;
        expect(success.idToken, 'apple-jwt');
        expect(success.rawNonce, 'raw-1');
      },
    );
  });
}
