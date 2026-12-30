import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/core/errors/app_failure.dart';
import 'package:mupy/core/errors/error_mapper.dart';

void main() {
  group('mapHttpResponseToFailure (8 backend contract codes)', () {
    test('maps 401 authentication_failed to UnauthorizedFailure', () {
      final failure = mapHttpResponseToFailure(
        statusCode: 401,
        data: <String, Object?>{
          'detail': <String, Object?>{'code': 'authentication_failed'},
        },
      );
      expect(failure, isA<UnauthorizedFailure>());
    });

    test('maps 403 premium_required to PremiumRequiredFailure', () {
      final byCode = mapHttpResponseToFailure(
        statusCode: 403,
        data: <String, Object?>{
          'detail': <String, Object?>{'code': 'premium_required'},
        },
      );
      expect(byCode, isA<PremiumRequiredFailure>());

      final byError = mapHttpResponseToFailure(
        statusCode: 403,
        data: <String, Object?>{
          'detail': <String, Object?>{
            'error': 'premium_required',
            'message': 'Premium required',
          },
        },
      );
      expect(byError, isA<PremiumRequiredFailure>());
    });

    test('maps 409 device_transfer_required with challenge_id', () {
      final failure = mapHttpResponseToFailure(
        statusCode: 409,
        data: <String, Object?>{
          'detail': <String, Object?>{
            'code': 'device_transfer_required',
            'challenge_id': 'chg-123',
            'email': 'user@mupy.app',
          },
        },
      );
      expect(failure, isA<DeviceTransferRequiredFailure>());
      final transfer = failure as DeviceTransferRequiredFailure;
      expect(transfer.challengeId, 'chg-123');
      expect(transfer.email, 'user@mupy.app');
    });

    test('maps 409 coach_request_in_progress with Retry-After header', () {
      final failure = mapHttpResponseToFailure(
        statusCode: 409,
        data: <String, Object?>{
          'detail': <String, Object?>{'code': 'coach_request_in_progress'},
        },
        headers: <String, List<String>>{
          'Retry-After': <String>['4'],
        },
      );
      expect(failure, isA<CoachRequestInProgressFailure>());
      expect((failure as CoachRequestInProgressFailure).retryAfterSeconds, 4);
    });

    test('maps 422 UNDER_18_WEIGHT_LOSS and onboarding fallback', () {
      final structured = mapHttpResponseToFailure(
        statusCode: 422,
        data: <String, Object?>{
          'detail': <String, Object?>{'code': 'UNDER_18_WEIGHT_LOSS'},
        },
      );
      expect(structured, isA<UnderageWeightLossFailure>());

      final fallback = mapHttpResponseToFailure(
        statusCode: 422,
        data: <String, Object?>{'detail': 'Validation error'},
        isUnderageWeightLossContext: true,
      );
      expect(fallback, isA<UnderageWeightLossFailure>());
    });

    test('maps 429 ai_quota_exhausted to AiQuotaExhaustedFailure', () {
      final failure = mapHttpResponseToFailure(
        statusCode: 429,
        data: <String, Object?>{
          'detail': <String, Object?>{
            'code': 'ai_quota_exhausted',
            'feature': 'recipe_ai',
            'plan': 'free',
            'limit': 60,
            'used': 60,
            'remaining': 0,
            'reset_at': '2027-01-01T00:00:00Z',
          },
        },
      );
      expect(failure, isA<AiQuotaExhaustedFailure>());
      expect((failure as AiQuotaExhaustedFailure).detail.limit, 60);
    });

    test('maps 429 rate_limit_exceeded with retry_after_seconds', () {
      final failure = mapHttpResponseToFailure(
        statusCode: 429,
        data: <String, Object?>{
          'detail': <String, Object?>{
            'code': 'rate_limit_exceeded',
            'retry_after_seconds': 42,
          },
        },
      );
      expect(failure, isA<RateLimitExceededFailure>());
      expect((failure as RateLimitExceededFailure).retryAfterSeconds, 42);
    });

    test('maps 503 to ServiceUnavailableFailure (fail-closed)', () {
      final failure = mapHttpResponseToFailure(statusCode: 503);
      expect(failure, isA<ServiceUnavailableFailure>());
    });

    test('maps DioExceptionType.cancel to CancelledFailure', () {
      final failure = mapDioExceptionToFailure(
        DioException(
          requestOptions: RequestOptions(path: '/foods/daily-summary'),
          type: DioExceptionType.cancel,
        ),
      );
      expect(failure, isA<CancelledFailure>());
    });
  });
}
