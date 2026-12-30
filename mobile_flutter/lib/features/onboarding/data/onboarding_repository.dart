import 'package:dio/dio.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_mapper.dart';
import '../../authentication/domain/auth_models.dart';
import '../domain/onboarding_models.dart';
import '../domain/underage_goal.dart';

class OnboardingSubmissionResult {
  const OnboardingSubmissionResult({required this.user, this.weightGoal});

  final BackendUser user;
  final WeightGoalSnapshot? weightGoal;
}

class OnboardingRepository {
  OnboardingRepository(this._dio);

  final Dio _dio;

  /// Calls `POST /api/v1/auth/onboarding` then fetches the newly computed
  /// active weight goal (`GET /api/v1/profile/weight-goal/active`) so BMR/TDEE
  /// display accurately in Step 4 ResultPanel.
  Future<OnboardingSubmissionResult> submitOnboarding(
    OnboardingPayload payload,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/onboarding',
        data: payload.toJson(),
      );
      final body = response.data;
      if (body == null) {
        throw StateError('Empty response body from POST /auth/onboarding');
      }
      final user = BackendUser.fromJson(body);

      WeightGoalSnapshot? goalSnapshot;
      try {
        final goalResponse = await _dio.get<Map<String, dynamic>>(
          '/profile/weight-goal/active',
        );
        if (goalResponse.data != null) {
          goalSnapshot = WeightGoalSnapshot.fromJson(goalResponse.data!);
        }
      } catch (_) {
        // Fallback to client-computed preview snapshot in OnboardingScreen.
      }

      return OnboardingSubmissionResult(user: user, weightGoal: goalSnapshot);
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
