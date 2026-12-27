import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/features/authentication/domain/auth_models.dart';
import 'package:mupy/features/authentication/domain/google_oauth_completion.dart';

AuthSessionSnapshot _fakeSession({String id = 'u1'}) => AuthSessionSnapshot(
  accessToken: 'jwt-$id',
  refreshToken: 'ref-$id',
  userId: id,
  email: '$id@mupy.app',
);

void main() {
  group('GoogleOAuthCompletionHandler', () {
    test('exchanges PKCE code and deduplicates duplicate deliveries', () async {
      var exchangeCalls = 0;
      var syncCalls = 0;

      final handler = GoogleOAuthCompletionHandler(
        exchangeCodeForSession: (code) async {
          exchangeCalls += 1;
          expect(code, 'pkce-123');
          return _fakeSession();
        },
        setSession: ({required accessToken, required refreshToken}) async =>
            null,
        syncBackend: (_) async {
          syncCalls += 1;
        },
      );

      final url = 'ainutrition://auth/callback?code=pkce-123';
      final results = await Future.wait<AuthSessionSnapshot>(
        <Future<AuthSessionSnapshot>>[
          handler.complete(url),
          handler.complete(url),
        ],
      );

      expect(results.first.userId, 'u1');
      expect(results.last.userId, 'u1');
      expect(exchangeCalls, 1);
      expect(syncCalls, 1);
    });

    test(
      'retries backend sync without re-exchanging single-use PKCE code',
      () async {
        var exchangeCalls = 0;
        var syncCalls = 0;

        final handler = GoogleOAuthCompletionHandler(
          exchangeCodeForSession: (_) async {
            exchangeCalls += 1;
            return _fakeSession();
          },
          setSession: ({required accessToken, required refreshToken}) async =>
              null,
          syncBackend: (_) async {
            syncCalls += 1;
            if (syncCalls == 1) {
              throw StateError('transient backend outage');
            }
          },
        );

        const url = 'ainutrition://auth/callback?code=single-use';
        await expectLater(handler.complete(url), throwsStateError);
        final recovered = await handler.complete(url);

        expect(recovered.userId, 'u1');
        expect(exchangeCalls, 1);
        expect(syncCalls, 2);
      },
    );

    test('supports fragment token pair callbacks', () async {
      var setSessionCalls = 0;
      final handler = GoogleOAuthCompletionHandler(
        exchangeCodeForSession: (_) async => null,
        setSession: ({required accessToken, required refreshToken}) async {
          setSessionCalls += 1;
          expect(accessToken, 'a1');
          expect(refreshToken, 'r1');
          return _fakeSession(id: 'u2');
        },
        syncBackend: (_) async {},
      );

      final session = await handler.complete(
        'ainutrition://auth/callback#access_token=a1&refresh_token=r1',
      );
      expect(session.userId, 'u2');
      expect(setSessionCalls, 1);
    });

    test('falls back to existing session when exchange races', () async {
      final handler = GoogleOAuthCompletionHandler(
        exchangeCodeForSession: (_) async => throw Exception('already used'),
        setSession: ({required accessToken, required refreshToken}) async =>
            null,
        getCurrentSession: () async => _fakeSession(id: 'existing'),
        syncBackend: (_) async {},
      );

      final session = await handler.complete(
        'ainutrition://auth/callback?code=raced',
      );
      expect(session.userId, 'existing');
    });

    test('maps provider error and invalid callback URL cleanly', () async {
      final handler = GoogleOAuthCompletionHandler(
        exchangeCodeForSession: (_) async => null,
        setSession: ({required accessToken, required refreshToken}) async =>
            null,
        syncBackend: (_) async {},
      );

      await expectLater(
        handler.complete('ainutrition://auth/callback?error=access_denied'),
        throwsA(
          isA<GoogleOAuthCallbackException>().having(
            (e) => e.code,
            'code',
            GoogleOAuthCallbackErrorCode.providerError,
          ),
        ),
      );
      await expectLater(
        handler.complete('https://evil.example/auth/callback?code=1'),
        throwsA(
          isA<GoogleOAuthCallbackException>().having(
            (e) => e.code,
            'code',
            GoogleOAuthCallbackErrorCode.invalidCallback,
          ),
        ),
      );
    });
  });
}
