/// Exact port of `mobile/lib/email-verification.ts`.
const int kEmailResendCountdownSeconds = 60;

enum EmailResendErrorKind {
  rateLimitUser,
  rateLimitProject,
  alreadyConfirmed,
  emailNotConfirmed,
  networkError,
  smtpError,
  unknown,
}

EmailResendErrorKind classifyEmailResendError({
  int? status,
  String? code,
  String? message,
}) {
  final normalizedCode = (code ?? '').toLowerCase();
  final normalizedMessage = (message ?? '').toLowerCase();
  final effectiveStatus = status ?? 0;

  if (normalizedMessage.contains('60 seconds') ||
      normalizedMessage.contains('once every')) {
    return EmailResendErrorKind.rateLimitUser;
  }

  if (effectiveStatus == 429 ||
      normalizedCode.contains('rate_limit') ||
      normalizedCode.contains('over_email_send_rate_limit') ||
      normalizedMessage.contains('rate limit') ||
      normalizedMessage.contains('too many requests')) {
    return EmailResendErrorKind.rateLimitProject;
  }

  if (normalizedCode.contains('already_confirmed') ||
      normalizedCode.contains('email_already_confirmed') ||
      normalizedMessage.contains('already confirmed') ||
      normalizedMessage.contains('đã được xác nhận')) {
    return EmailResendErrorKind.alreadyConfirmed;
  }

  if (normalizedCode.contains('email_not_confirmed') ||
      normalizedMessage.contains('email not confirmed') ||
      normalizedMessage.contains('chưa được xác nhận')) {
    return EmailResendErrorKind.emailNotConfirmed;
  }

  if (normalizedCode.contains('network') ||
      normalizedCode.contains('offline') ||
      normalizedMessage.contains('network request failed') ||
      normalizedMessage.contains('fetch failed') ||
      normalizedMessage.contains('không có kết nối') ||
      normalizedMessage.contains('network error') ||
      normalizedMessage.contains('econnrefused')) {
    return EmailResendErrorKind.networkError;
  }

  if (effectiveStatus >= 500 ||
      normalizedCode.contains('smtp') ||
      normalizedCode.contains('internal') ||
      normalizedMessage.contains('smtp') ||
      normalizedMessage.contains('error sending confirmation mail')) {
    return EmailResendErrorKind.smtpError;
  }

  return EmailResendErrorKind.unknown;
}
