import 'package:flutter/foundation.dart';

enum UserGender {
  male('male'),
  female('female'),
  other('other');

  const UserGender(this.wireValue);
  final String wireValue;
}

enum UserGoal {
  loseWeight('lose_weight'),
  maintain('maintain'),
  gainMuscle('gain_muscle');

  const UserGoal(this.wireValue);
  final String wireValue;
}

enum ActivityLevel {
  sedentary('sedentary'),
  light('light'),
  moderate('moderate'),
  active('active'),
  veryActive('very_active');

  const ActivityLevel(this.wireValue);
  final String wireValue;
}

/// Request payload mirroring `backend/app/schemas/user.py::OnboardingRequest`.
@immutable
class OnboardingPayload {
  const OnboardingPayload({
    required this.name,
    required this.age,
    required this.gender,
    required this.heightCm,
    required this.weightKg,
    required this.goal,
    required this.activityLevel,
    this.phone,
    this.targetWeightKg,
    this.weeklyGoalKg,
  });

  final String name;
  final String? phone;
  final int age;
  final UserGender gender;
  final double heightCm;
  final double weightKg;
  final double? targetWeightKg;
  final double? weeklyGoalKg;
  final UserGoal goal;
  final ActivityLevel activityLevel;

  Map<String, dynamic> toJson() {
    final trimmedPhone = phone?.trim();
    return <String, dynamic>{
      'name': name.trim(),
      if (trimmedPhone != null && trimmedPhone.isNotEmpty)
        'phone': trimmedPhone,
      'age': age,
      'gender': gender.wireValue,
      'height_cm': heightCm,
      'weight_kg': weightKg,
      if (targetWeightKg != null) 'target_weight_kg': targetWeightKg,
      if (weeklyGoalKg != null) 'weekly_goal_kg': weeklyGoalKg,
      'goal': goal.wireValue,
      'activity_level': activityLevel.wireValue,
    };
  }
}
