import 'package:dio/dio.dart';

import '../config/quota_policy.dart';
import 'app_failure.dart';

/// Maps a [DioException] (or raw HTTP response) into a structured [AppFailure]
/// covering every Mupy backend contract error code.
AppFailure mapDioExceptionToFailure(
  DioException error, {
  bool isUnderageWeightLossContext = false,
}) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return TimeoutFailure(cause: error);
    case DioExceptionType.connectionError:
      return NetworkFailure(cause: error);
    case DioExceptionType.cancel:
      return CancelledFailure(cause: error);
    case DioExceptionType.badCertificate:
      return NetworkFailure(cause: error);
    case DioExceptionType.unknown:
      if (error.response == null) {
        return NetworkFailure(cause: error);
      }
      return mapHttpResponseToFailure(
        statusCode: error.response?.statusCode,
        data: error.response?.data,
        headers: error.response?.headers.map,
        isUnderageWeightLossContext: isUnderageWeightLossContext,
        cause: error,
      );
    case DioExceptionType.badResponse:
      return mapHttpResponseToFailure(
        statusCode: error.response?.statusCode,
        data: error.response?.data,
        headers: error.response?.headers.map,
        isUnderageWeightLossContext: isUnderageWeightLossContext,
        cause: error,
      );
  }
}

/// Pure HTTP status + body mapper (directly unit-testable without Dio sockets).
AppFailure mapHttpResponseToFailure({
  required int? statusCode,
  Object? data,
  Map<String, List<String>>? headers,
  bool isUnderageWeightLossContext = false,
  Object? cause,
}) {
  final detailMap = _extractDetailMap(data);
  final code = _extractCode(detailMap, data);
  final retryAfter = _extractRetryAfterSeconds(detailMap, headers);

  if (statusCode == 401 || code == 'authentication_failed') {
    return UnauthorizedFailure(
      statusCode: statusCode ?? 401,
      errorCode: code ?? 'authentication_failed',
      cause: cause,
    );
  }

  if (statusCode == 403 && code == 'premium_required') {
    return PremiumRequiredFailure(cause: cause);
  }

  if (statusCode == 409) {
    if (code == 'device_transfer_required') {
      return DeviceTransferRequiredFailure(
        challengeId: detailMap?['challenge_id'] as String?,
        email: detailMap?['email'] as String?,
        cause: cause,
      );
    }
    if (code == 'coach_request_in_progress') {
      return CoachRequestInProgressFailure(
        retryAfterSeconds: retryAfter,
        cause: cause,
      );
    }
  }

  if (statusCode == 422) {
    if (code == 'UNDER_18_WEIGHT_LOSS' ||
        isUnderageWeightLossContext ||
        _looksLikeUnderageWeightLossMessage(data)) {
      return UnderageWeightLossFailure(cause: cause);
    }
    return ValidationFailure(
      statusCode: 422,
      errorCode: code,
      detailMessage: _extractDetailString(data),
      cause: cause,
    );
  }

  if (statusCode == 429) {
    final quotaDetail = parseAiQuotaExhaustedDetail(data);
    if (quotaDetail != null) {
      return AiQuotaExhaustedFailure(detail: quotaDetail, cause: cause);
    }
    if (code == 'rate_limit_exceeded' || retryAfter != null) {
      return RateLimitExceededFailure(
        retryAfterSeconds: retryAfter,
        errorCode: code ?? 'rate_limit_exceeded',
        cause: cause,
      );
    }
    return RateLimitExceededFailure(errorCode: code, cause: cause);
  }

  if (statusCode == 503) {
    return ServiceUnavailableFailure(errorCode: code, cause: cause);
  }

  if (statusCode != null && statusCode >= 500) {
    return ServerFailure(statusCode: statusCode, errorCode: code, cause: cause);
  }

  if (statusCode != null && statusCode >= 400) {
    return ValidationFailure(
      statusCode: statusCode,
      errorCode: code,
      detailMessage: _extractDetailString(data),
      cause: cause,
    );
  }

  return UnknownFailure(statusCode: statusCode, errorCode: code, cause: cause);
}

Map<Object?, Object?>? _extractDetailMap(Object? data) {
  if (data is! Map<Object?, Object?>) return null;
  final Object? nested = data['detail'];
  if (nested is Map<Object?, Object?>) return nested;
  return data;
}

String? _extractCode(Map<Object?, Object?>? detailMap, Object? data) {
  final Object? fromDetailCode = detailMap?['code'];
  if (fromDetailCode is String && fromDetailCode.isNotEmpty) {
    return fromDetailCode;
  }
  final Object? fromDetailError = detailMap?['error'];
  if (fromDetailError is String && fromDetailError.isNotEmpty) {
    return fromDetailError;
  }
  if (data is Map<Object?, Object?>) {
    final Object? topCode = data['code'];
    if (topCode is String && topCode.isNotEmpty) return topCode;
    final Object? topError = data['error'];
    if (topError is String && topError.isNotEmpty) return topError;
  }
  return null;
}

String? _extractDetailString(Object? data) {
  if (data is String && data.isNotEmpty) return data;
  if (data is Map<Object?, Object?>) {
    final Object? detail = data['detail'];
    if (detail is String && detail.isNotEmpty) return detail;
    if (detail is Map<Object?, Object?> && detail['message'] is String) {
      return detail['message'] as String;
    }
  }
  return null;
}

bool _looksLikeUnderageWeightLossMessage(Object? data) {
  final message = _extractDetailString(data)?.toLowerCase() ?? '';
  return message.contains('under 18') || message.contains('under_18');
}

int? _extractRetryAfterSeconds(
  Map<Object?, Object?>? detailMap,
  Map<String, List<String>>? headers,
) {
  final Object? fromBody = detailMap?['retry_after_seconds'];
  if (fromBody is int && fromBody >= 0) return fromBody;
  if (fromBody is num && fromBody.isFinite && fromBody >= 0) {
    return fromBody.ceil();
  }

  if (headers != null) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == 'retry-after' && entry.value.isNotEmpty) {
        final parsed = int.tryParse(entry.value.first.trim());
        if (parsed != null && parsed >= 0) return parsed;
      }
    }
  }
  return null;
}
