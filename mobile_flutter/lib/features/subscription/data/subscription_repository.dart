import 'package:dio/dio.dart';

import '../../../core/errors/error_mapper.dart';
import '../domain/subscription_models.dart';

abstract interface class SubscriptionRepository {
  Future<EntitlementSnapshot> fetchEntitlement({CancelToken? cancelToken});

  Future<EntitlementSnapshot> syncSubscription({
    String? productId,
    CancelToken? cancelToken,
  });

  Future<UsageSummarySnapshot> fetchUsageSummary({CancelToken? cancelToken});
}

class ApiSubscriptionRepository implements SubscriptionRepository {
  ApiSubscriptionRepository(this._dio);

  final Dio _dio;

  static const List<Duration> _syncBackoff = <Duration>[
    Duration.zero,
    Duration(seconds: 2),
    Duration(seconds: 8),
    Duration(seconds: 30),
  ];

  @override
  Future<EntitlementSnapshot> fetchEntitlement({
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/payments/entitlement',
        cancelToken: cancelToken,
      );
      final body = response.data;
      if (body == null) {
        return const EntitlementSnapshot(entitled: false, verified: false);
      }
      return EntitlementSnapshot.fromJson(body);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<EntitlementSnapshot> syncSubscription({
    String? productId,
    CancelToken? cancelToken,
  }) async {
    Object? lastError;
    for (final delay in _syncBackoff) {
      if (delay > Duration.zero) {
        await Future<void>.delayed(delay);
      }
      try {
        final response = await _dio.post<Map<String, dynamic>>(
          '/payments/sync',
          data: <String, dynamic>{
            if (productId != null && productId.isNotEmpty)
              'product_id': productId,
          },
          cancelToken: cancelToken,
        );
        final body = response.data;
        if (body != null) {
          return EntitlementSnapshot.fromJson(body);
        }
        return await fetchEntitlement(cancelToken: cancelToken);
      } on DioException catch (error) {
        lastError = error;
        final status = error.response?.statusCode;
        if (status != null && status >= 400 && status < 500 && status != 429) {
          throw mapDioExceptionToFailure(error);
        }
      }
    }
    if (lastError is DioException) {
      throw mapDioExceptionToFailure(lastError);
    }
    return const EntitlementSnapshot(entitled: false, verified: false);
  }

  @override
  Future<UsageSummarySnapshot> fetchUsageSummary({
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/usage/summary',
        cancelToken: cancelToken,
      );
      final body = response.data;
      if (body == null) return UsageSummarySnapshot.defaultFree;
      return UsageSummarySnapshot.fromJson(body);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }
}
