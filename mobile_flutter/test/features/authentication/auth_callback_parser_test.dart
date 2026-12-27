import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/features/authentication/domain/auth_callback_parser.dart';
import 'package:mupy/features/authentication/domain/auth_models.dart';

void main() {
  group('parseAuthCallbackParams', () {
    test('parses query and fragment with fragment overriding query', () {
      final params = parseAuthCallbackParams(
        'ainutrition://auth/callback?code=query_code&type=signup#code=frag_code&error_description=hello+world',
      );
      expect(params['code'], 'frag_code');
      expect(params['type'], 'signup');
      expect(params['error_description'], 'hello world');
    });

    test('handles malformed percent encoding safely without throwing', () {
      final params = parseAuthCallbackParams(
        'ainutrition://auth/callback?code=%E0%A4%A',
      );
      expect(params['code'], '%E0%A4%A');
    });
  });

  group('route matchers', () {
    test('accepts all 4 valid ainutrition:// callback URLs', () {
      expect(
        isGoogleOAuthCallbackUrl('ainutrition://auth/callback?code=abc'),
        isTrue,
      );
      expect(
        isPasswordRecoveryCallbackUrl(
          'ainutrition://reset-password?token_hash=t1&type=recovery',
        ),
        isTrue,
      );
      expect(
        isDeviceTransferCallbackUrl(
          'ainutrition://transfer-device#access_token=a&refresh_token=r',
        ),
        isTrue,
      );
      expect(
        isEmailVerificationCallbackUrl(
          'ainutrition://verify-email?token_hash=t2&type=signup',
        ),
        isTrue,
      );
    });

    test('rejects non-ainutrition schemes and missing credentials', () {
      expect(
        isGoogleOAuthCallbackUrl('https://evil.example/auth/callback?code=abc'),
        isFalse,
      );
      expect(
        isGoogleOAuthCallbackUrl(
          'ainutrition://auth/callback?access_token=only',
        ),
        isFalse,
      );
      expect(
        isPasswordRecoveryCallbackUrl('ainutrition://reset-password'),
        isFalse,
      );
      expect(
        isDeviceTransferCallbackUrl('ainutrition://other?code=123'),
        isFalse,
      );
      expect(
        classifyAuthCallbackFlow('ainutrition://verify-email?error=expired'),
        AuthRedirectFlow.emailVerification,
      );
    });

    test('AuthCallbackMetadata omits all secret values', () {
      final meta = AuthCallbackMetadata.fromUrl(
        'ainutrition://reset-password?token_hash=SECRET&type=recovery',
      );
      expect(meta.scheme, 'ainutrition');
      expect(meta.path, 'reset-password');
      expect(meta.hasTokenHash, isTrue);
      expect(meta.hasType, isTrue);
      expect(meta.hasCode, isFalse);
      expect(meta.hasAccessToken, isFalse);
      expect(meta.hasRefreshToken, isFalse);
    });
  });

  group('PendingAuthCallbackBuffer', () {
    test('stores and consumes each of the 4 buffers exactly once', () {
      final buffer = PendingAuthCallbackBuffer();

      expect(
        buffer.remember('ainutrition://auth/callback?code=c1'),
        AuthRedirectFlow.googleOAuth,
      );
      // Second URL must not overwrite first pending callback before consumption.
      buffer.rememberGoogleOAuth('ainutrition://auth/callback?code=c2');
      expect(
        buffer.consumeGoogleOAuth(),
        'ainutrition://auth/callback?code=c1',
      );
      expect(buffer.consumeGoogleOAuth(), isNull);

      expect(
        buffer.remember(
          'ainutrition://reset-password?token_hash=r1&type=recovery',
        ),
        AuthRedirectFlow.passwordRecovery,
      );
      expect(
        buffer.consumePasswordRecovery(),
        'ainutrition://reset-password?token_hash=r1&type=recovery',
      );
      expect(buffer.consumePasswordRecovery(), isNull);

      expect(
        buffer.remember(
          'ainutrition://transfer-device?token_hash=d1&type=magiclink',
        ),
        AuthRedirectFlow.deviceTransfer,
      );
      expect(
        buffer.consumeDeviceTransfer(),
        'ainutrition://transfer-device?token_hash=d1&type=magiclink',
      );
      expect(buffer.consumeDeviceTransfer(), isNull);

      expect(
        buffer.remember('ainutrition://verify-email?token_hash=e1&type=signup'),
        AuthRedirectFlow.emailVerification,
      );
      expect(
        buffer.consumeEmailVerification(),
        'ainutrition://verify-email?token_hash=e1&type=signup',
      );
      expect(buffer.consumeEmailVerification(), isNull);
    });
  });
}
