import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/features/authentication/domain/email_verification.dart';

void main() {
  group('classifyEmailResendError', () {
    test('keeps 60 second resend cooldown', () {
      expect(kEmailResendCountdownSeconds, 60);
    });

    test('classifies all 7 resend error kinds accurately', () {
      expect(
        classifyEmailResendError(
          message: 'For security purposes, you can only request this after 60 seconds.',
        ),
        EmailResendErrorKind.rateLimitUser,
      );
      expect(
        classifyEmailResendError(
          status: 429,
          code: 'over_email_send_rate_limit',
        ),
        EmailResendErrorKind.rateLimitProject,
      );
      expect(
        classifyEmailResendError(code: 'email_already_confirmed'),
        EmailResendErrorKind.alreadyConfirmed,
      );
      expect(
        classifyEmailResendError(code: 'email_not_confirmed'),
        EmailResendErrorKind.emailNotConfirmed,
      );
      expect(
        classifyEmailResendError(message: 'Network request failed'),
        EmailResendErrorKind.networkError,
      );
      expect(
        classifyEmailResendError(
          status: 500,
          message: 'Error sending confirmation mail',
        ),
        EmailResendErrorKind.smtpError,
      );
      expect(
        classifyEmailResendError(message: 'Something unexpected'),
        EmailResendErrorKind.unknown,
      );
    });
  });
}
