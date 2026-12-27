import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/features/authentication/domain/auth_methods.dart';
import 'package:mupy/features/authentication/domain/auth_models.dart';
import 'package:mupy/features/authentication/domain/password_validation.dart';

void main() {
  group('password & phone validation', () {
    test('enforces min password length 8 and confirmation match', () {
      expect(validateNewPassword('1234567'), NewPasswordIssue.tooShort);
      expect(
        validateNewPassword('12345678', '87654321'),
        NewPasswordIssue.mismatch,
      );
      expect(validateNewPassword('12345678', '12345678'), isNull);
      expect(validateNewPassword('12345678'), isNull);
    });

    test('validates Vietnam phone formats matching backend regex', () {
      expect(isValidVietnamPhone('0912345678'), isTrue);
      expect(isValidVietnamPhone('0912 345-678'), isTrue);
      expect(isValidVietnamPhone('+84912345678'), isTrue);
      expect(isValidVietnamPhone('01234567890'), isTrue);
      expect(isValidVietnamPhone('12345'), isFalse);
      expect(isValidVietnamPhone('+14155551234'), isFalse);
    });

    test('validates basic email shape', () {
      expect(isValidEmail('user@mupy.app'), isTrue);
      expect(isValidEmail('bad-email'), isFalse);
      expect(isValidEmail('a@b'), isFalse);
    });
  });

  group('auth_methods parity', () {
    test('detects google-only user vs mupy_password_set marker', () {
      const googleOnly = AuthSessionSnapshot(
        accessToken: 'jwt',
        userId: 'u1',
        email: 'g@mupy.app',
        providerList: <String>['google'],
      );
      expect(hasPasswordAuthMethod(googleOnly), isFalse);
      expect(isGoogleOnlyUser(googleOnly), isTrue);

      final withMarker = AuthSessionSnapshot(
        accessToken: 'jwt',
        userId: 'u1',
        email: 'g@mupy.app',
        providerList: const <String>['google'],
        userMetadata: getUserMetadataWithPasswordMarker(googleOnly),
      );
      expect(hasMupyPasswordMarker(withMarker), isTrue);
      expect(hasPasswordAuthMethod(withMarker), isTrue);
      expect(isGoogleOnlyUser(withMarker), isFalse);
    });

    test('accepts only structured current_password_required code', () {
      expect(
        isCurrentPasswordRequiredError('current_password_required'),
        isTrue,
      );
      expect(
        isCurrentPasswordRequiredError('Current password required'),
        isFalse,
      );
      expect(isCurrentPasswordRequiredError(null), isFalse);
    });

    test('classifies reauthentication_needed errors', () {
      expect(
        isReauthenticationNeededError(code: 'reauthentication_needed'),
        isTrue,
      );
      expect(
        isReauthenticationNeededError(message: 'Please reauthenticate first'),
        isTrue,
      );
      expect(isReauthenticationNeededError(code: 'invalid_login'), isFalse);
    });
  });
}
