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
    this.targetDate,
    this.weeklyGoalKg,
    this.activityType,
    this.sessionsPerWeek,
    this.minutesPerSession,
    this.workoutStyle,
  });

  final String name;
  final String? phone;
  final int age;
  final UserGender gender;
  final double heightCm;
  final double weightKg;
  final double? targetWeightKg;
  final String? targetDate;
  final double? weeklyGoalKg;
  final UserGoal goal;
  final ActivityLevel activityLevel;
  final List<String>? activityType;
  final int? sessionsPerWeek;
  final int? minutesPerSession;
  final String? workoutStyle;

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
      if (targetDate != null && targetDate!.isNotEmpty)
        'target_date': targetDate,
      if (weeklyGoalKg != null) 'weekly_goal_kg': weeklyGoalKg,
      'goal': goal.wireValue,
      'activity_level': activityLevel.wireValue,
      if (activityType != null && activityType!.isNotEmpty)
        'activity_type': activityType,
      if (sessionsPerWeek != null) 'sessions_per_week': sessionsPerWeek,
      if (minutesPerSession != null) 'minutes_per_session': minutesPerSession,
      if (workoutStyle != null && workoutStyle!.isNotEmpty)
        'workout_style': workoutStyle,
    };
  }
}

/// Mirrors `backend/app/schemas/user.py::WeightGoalResponse` for BMR / TDEE
/// display in Onboarding Step 4 ResultPanel.
@immutable
class WeightGoalSnapshot {
  const WeightGoalSnapshot({
    required this.bmr,
    required this.tdee,
    required this.dailyCalorieGoal,
    required this.proteinG,
    required this.carbG,
    required this.fatG,
    required this.weeklyRateKg,
    this.isFeasible = true,
    this.suggestedTargetDate,
  });

  factory WeightGoalSnapshot.fromJson(Map<String, dynamic> json) {
    return WeightGoalSnapshot(
      bmr: _asDouble(json['bmr']),
      tdee: _asDouble(json['tdee']),
      dailyCalorieGoal: _asInt(json['daily_calorie_goal']),
      proteinG: _asInt(json['protein_g']),
      carbG: _asInt(json['carb_g']),
      fatG: _asInt(json['fat_g']),
      weeklyRateKg: _asDouble(json['weekly_rate_kg']),
      isFeasible: json['is_feasible'] != false,
      suggestedTargetDate: json['suggested_target_date'] as String?,
    );
  }

  final double bmr;
  final double tdee;
  final int dailyCalorieGoal;
  final int proteinG;
  final int carbG;
  final int fatG;
  final double weeklyRateKg;
  final bool isFeasible;
  final String? suggestedTargetDate;
}

double _asDouble(Object? raw) {
  if (raw is double) return raw.isFinite ? raw : 0;
  if (raw is int) return raw.toDouble();
  if (raw is String) return double.tryParse(raw) ?? 0;
  return 0;
}

int _asInt(Object? raw) {
  if (raw is int) return raw;
  if (raw is double && raw.isFinite) return raw.round();
  if (raw is String) return num.tryParse(raw)?.round() ?? 0;
  return 0;
}
