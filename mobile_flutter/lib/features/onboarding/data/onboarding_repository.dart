import 'package:dio/dio.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_mapper.dart';
import '../../authentication/domain/auth_models.dart';
import '../domain/onboarding_models.dart';
import '../domain/underage_goal.dart';

class OnboardingRepository {
  OnboardingRepository(this._dio);

  final Dio _dio;

  /// Calls `POST /api/v1/auth/onboarding` and normalizes underage 422 errors
  /// via dual structured + age/goal fallback detection.
  Future<BackendUser> submitOnboarding(OnboardingPayload payload) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/onboarding',
        data: payload.toJson(),
      );
      final body = response.data;
      if (body == null) {
        throw StateError('Empty response body from POST /auth/onboarding');
      }
      return BackendUser.fromJson(body);
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      final data = error.response?.data;
      final detail = data is Map<Object?, Object?> ? data['detail'] : null;

      if (isUnderageWeightLoss422(
        statusCode: status,
        responseDetail: detail,
        userAge: payload.age,
        goal: payload.goal.wireValue,
      )) {
        throw UnderageWeightLossFailure(cause: error);
      }

      throw mapDioExceptionToFailure(error);
    }
  }
}
