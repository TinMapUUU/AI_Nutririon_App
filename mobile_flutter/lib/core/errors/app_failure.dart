import 'package:flutter/foundation.dart';

import '../config/quota_policy.dart';

/// Structured domain failures produced by network/storage/platform boundaries.
///
/// Network interceptors NEVER embed hardcoded Vietnamese or English copy here;
/// presentation layers localize each failure subtype via `AppLocalizations`.
@immutable
sealed class AppFailure implements Exception {
  const AppFailure({this.statusCode, this.errorCode, this.cause});

  final int? statusCode;
  final String? errorCode;
  final Object? cause;
}

final class NetworkFailure extends AppFailure {
  const NetworkFailure({super.cause});
}

final class TimeoutFailure extends AppFailure {
  const TimeoutFailure({super.cause});
}

final class CancelledFailure extends AppFailure {
  const CancelledFailure({super.cause});
}

final class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure({
    super.statusCode = 401,
    super.errorCode = 'authentication_failed',
    super.cause,
  });
}

final class PremiumRequiredFailure extends AppFailure {
  const PremiumRequiredFailure({
    super.statusCode = 403,
    super.errorCode = 'premium_required',
    super.cause,
  });
}

final class DeviceTransferRequiredFailure extends AppFailure {
  const DeviceTransferRequiredFailure({
    this.challengeId,
    this.email,
    super.statusCode = 409,
    super.errorCode = 'device_transfer_required',
    super.cause,
  });

  final String? challengeId;
  final String? email;
}

final class CoachRequestInProgressFailure extends AppFailure {
  const CoachRequestInProgressFailure({
    this.retryAfterSeconds,
    super.statusCode = 409,
    super.errorCode = 'coach_request_in_progress',
    super.cause,
  });

  final int? retryAfterSeconds;
}

final class UnderageWeightLossFailure extends AppFailure {
  const UnderageWeightLossFailure({
    super.statusCode = 422,
    super.errorCode = 'UNDER_18_WEIGHT_LOSS',
    super.cause,
  });
}

final class AiQuotaExhaustedFailure extends AppFailure {
  const AiQuotaExhaustedFailure({
    required this.detail,
    super.statusCode = 429,
    super.errorCode = 'ai_quota_exhausted',
    super.cause,
  });

  final AiQuotaExhaustedDetail detail;
}

final class RateLimitExceededFailure extends AppFailure {
  const RateLimitExceededFailure({
    this.retryAfterSeconds,
    super.statusCode = 429,
    super.errorCode = 'rate_limit_exceeded',
    super.cause,
  });

  final int? retryAfterSeconds;
}

final class ServiceUnavailableFailure extends AppFailure {
  const ServiceUnavailableFailure({
    super.statusCode = 503,
    super.errorCode,
    super.cause,
  });
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure({
    super.statusCode = 422,
    super.errorCode,
    this.detailMessage,
    super.cause,
  });

  final String? detailMessage;
}

final class ServerFailure extends AppFailure {
  const ServerFailure({super.statusCode, super.errorCode, super.cause});
}

final class UnknownFailure extends AppFailure {
  const UnknownFailure({super.statusCode, super.errorCode, super.cause});
}
