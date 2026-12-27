import 'onboarding_models.dart';

const String kUnderageWeightLossCode = 'UNDER_18_WEIGHT_LOSS';

/// Returns `true` proactively when an underage user selects weight loss.
bool isProactiveUnderageWeightLoss({int? age, UserGoal? goal}) {
  return goal == UserGoal.loseWeight && age != null && age > 0 && age < 18;
}

/// Dual-layer parity port of `mobile/lib/underage-goal.ts`.
///
/// Handles both:
/// - Structured `UNDER_18_WEIGHT_LOSS` from `/profile/weight-goal`
/// - Plain-string HTTP `422` from `POST /auth/onboarding` when `age < 18` and
///   `goal == "lose_weight"`.
bool isUnderageWeightLoss422({
  int? statusCode,
  Object? responseDetail,
  int? userAge,
  String? goal,
}) {
  if (goal != UserGoal.loseWeight.wireValue) {
    return false;
  }
  if (statusCode != null && statusCode != 422) {
    return false;
  }

  if (_containsUnderageCode(responseDetail)) {
    return true;
  }

  return userAge != null && userAge > 0 && userAge < 18;
}

bool _containsUnderageCode(Object? rawDetail) {
  if (rawDetail is String) {
    return rawDetail == kUnderageWeightLossCode;
  }
  if (rawDetail is List<Object?>) {
    return rawDetail.any((item) {
      if (item is String) return item == kUnderageWeightLossCode;
      if (item is Map<Object?, Object?>) {
        return item['code'] == kUnderageWeightLossCode;
      }
      return false;
    });
  }
  if (rawDetail is Map<Object?, Object?>) {
    return rawDetail['code'] == kUnderageWeightLossCode;
  }
  return false;
}
