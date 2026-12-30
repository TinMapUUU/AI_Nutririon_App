import 'package:flutter/foundation.dart';

import '../../../core/router/auth_redirect.dart';
import '../../onboarding/domain/onboarding_models.dart';

/// Canonical deep-link paths owned by Mupy (`mobile/lib/auth-flow.ts`).
enum AuthRedirectFlow {
  deviceTransfer('transfer-device'),
  emailVerification('verify-email'),
  googleOAuth('auth/callback'),
  passwordRecovery('reset-password');

  const AuthRedirectFlow(this.path);

  final String path;

  String get redirectUrl => 'ainutrition://$path';
}

@immutable
class BackendUserProfile {
  const BackendUserProfile({
    this.id,
    this.userId,
    this.heightCm,
    this.weightKg,
    this.targetWeightKg,
    this.targetDate,
    this.weeklyGoalKg,
    this.goal,
    this.activityLevel,
    this.dailyCalorieGoal,
    this.dailyProteinGoalG,
    this.dailyCarbsGoalG,
    this.dailyFatGoalG,
    this.hasPassword = false,
    this.adFreeScansUsed = 0,
  });

  factory BackendUserProfile.fromJson(Map<String, dynamic> json) {
    return BackendUserProfile(
      id: json['id'] as String?,
      userId: json['user_id'] as String?,
      heightCm: _asDouble(json['height_cm']),
      weightKg: _asDouble(json['weight_kg']),
      targetWeightKg: _asDouble(json['target_weight_kg']),
      targetDate: json['target_date'] as String?,
      weeklyGoalKg: _asDouble(json['weekly_goal_kg']),
      goal: json['goal'] as String?,
      activityLevel: json['activity_level'] as String?,
      dailyCalorieGoal: _asDouble(json['daily_calorie_goal']),
      dailyProteinGoalG: _asInt(json['daily_protein_goal_g']),
      dailyCarbsGoalG: _asInt(json['daily_carbs_goal_g']),
      dailyFatGoalG: _asInt(json['daily_fat_goal_g']),
      hasPassword: json['has_password'] == true,
      adFreeScansUsed: _asInt(json['ad_free_scans_used']) ?? 0,
    );
  }

  final String? id;
  final String? userId;
  final double? heightCm;
  final double? weightKg;
  final double? targetWeightKg;
  final String? targetDate;
  final double? weeklyGoalKg;
  final String? goal;
  final String? activityLevel;
  final double? dailyCalorieGoal;
  final int? dailyProteinGoalG;
  final int? dailyCarbsGoalG;
  final int? dailyFatGoalG;
  final bool hasPassword;
  final int adFreeScansUsed;

  OnboardingProfileSnapshot toOnboardingSnapshot({
    bool holdingOnboardingSummary = false,
  }) {
    return OnboardingProfileSnapshot(
      heightCm: heightCm,
      weightKg: weightKg,
      goal: goal,
      activityLevel: activityLevel,
      dailyCalorieGoal: dailyCalorieGoal,
      holdingOnboardingSummary: holdingOnboardingSummary,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'user_id': userId,
    'height_cm': heightCm,
    'weight_kg': weightKg,
    'target_weight_kg': targetWeightKg,
    'target_date': targetDate,
    'weekly_goal_kg': weeklyGoalKg,
    'goal': goal,
    'activity_level': activityLevel,
    'daily_calorie_goal': dailyCalorieGoal,
    'daily_protein_goal_g': dailyProteinGoalG,
    'daily_carbs_goal_g': dailyCarbsGoalG,
    'daily_fat_goal_g': dailyFatGoalG,
    'has_password': hasPassword,
    'ad_free_scans_used': adFreeScansUsed,
  };
}

/// Mirrors `backend/app/schemas/user.py::UserResponse`.
@immutable
class BackendUser {
  const BackendUser({
    required this.id,
    required this.email,
    required this.name,
    this.avatarUrl,
    this.phone,
    this.phoneVerified = false,
    this.emailVerified = false,
    this.locale = 'vi',
    this.age,
    this.gender,
    this.onboardingCompleted = false,
    this.profile,
  });

  factory BackendUser.fromJson(Map<String, dynamic> json) {
    final rawProfile = json['profile'];
    return BackendUser(
      id: (json['id'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      avatarUrl: json['avatar_url'] as String?,
      phone: json['phone'] as String?,
      phoneVerified: json['phone_verified'] == true,
      emailVerified: json['email_verified'] == true,
      locale: (json['locale'] as String?) ?? 'vi',
      age: _asInt(json['age']),
      gender: json['gender'] as String?,
      onboardingCompleted: json['onboarding_completed'] == true,
      profile: rawProfile is Map<String, dynamic>
          ? BackendUserProfile.fromJson(rawProfile)
          : rawProfile is Map<Object?, Object?>
          ? BackendUserProfile.fromJson(
              Map<String, dynamic>.from(
                rawProfile.map((k, v) => MapEntry<String, dynamic>('$k', v)),
              ),
            )
          : null,
    );
  }

  final String id;
  final String email;
  final String name;
  final String? avatarUrl;
  final String? phone;
  final bool phoneVerified;
  final bool emailVerified;
  final String locale;
  final int? age;
  final String? gender;
  final bool onboardingCompleted;
  final BackendUserProfile? profile;

  OnboardingProfileSnapshot? toOnboardingSnapshot({
    bool holdingOnboardingSummary = false,
  }) {
    final currentProfile = profile;
    if (currentProfile == null) return null;
    return currentProfile.toOnboardingSnapshot(
      holdingOnboardingSummary: holdingOnboardingSummary,
    );
  }
}

/// SDK-agnostic snapshot of the active authentication session so domain logic
/// and unit tests never depend directly on concrete Supabase types.
@immutable
class AuthSessionSnapshot {
  const AuthSessionSnapshot({
    required this.accessToken,
    required this.userId,
    required this.email,
    this.refreshToken,
    this.expiresAtEpochSeconds,
    this.userMetadata = const <String, Object?>{},
    this.appMetadata = const <String, Object?>{},
    this.providerList = const <String>[],
  });

  final String accessToken;
  final String? refreshToken;
  final int? expiresAtEpochSeconds;
  final String userId;
  final String email;
  final Map<String, Object?> userMetadata;
  final Map<String, Object?> appMetadata;
  final List<String> providerList;

  String get displayName {
    final fullName = userMetadata['full_name'];
    if (fullName is String && fullName.trim().isNotEmpty) {
      return fullName.trim();
    }
    final name = userMetadata['name'];
    if (name is String && name.trim().isNotEmpty) {
      return name.trim();
    }
    final emailPrefix = email.split('@').first.trim();
    return emailPrefix.isEmpty ? 'Nutrition User' : emailPrefix;
  }

  String? get phone {
    final raw = userMetadata['phone'];
    if (raw is String && raw.trim().isNotEmpty) {
      return raw.trim();
    }
    return null;
  }
}

/// Domain-level auth lifecycle event mirroring Supabase `AuthChangeEvent`.
enum AuthLifecycleEvent {
  initialSession,
  signedIn,
  signedOut,
  tokenRefreshed,
  passwordRecovery,
  userUpdated,
  other,
}

@immutable
class AuthStateChange {
  const AuthStateChange({required this.event, this.session});

  final AuthLifecycleEvent event;
  final AuthSessionSnapshot? session;
}

@immutable
class AuthState {
  const AuthState({
    this.initialized = false,
    this.isLoading = false,
    this.session,
    this.backendUser,
    this.errorMessage,
    this.syncErrorCode,
    this.passwordAuthEnabled = false,
    this.passwordRecoveryInProgress = false,
    this.holdingOnboardingSummary = false,
    this.lastWeightGoal,
  });

  final bool initialized;
  final bool isLoading;
  final AuthSessionSnapshot? session;
  final BackendUser? backendUser;
  final String? errorMessage;
  final String? syncErrorCode;
  final bool passwordAuthEnabled;
  final bool passwordRecoveryInProgress;
  final bool holdingOnboardingSummary;
  final WeightGoalSnapshot? lastWeightGoal;

  bool get hasSession => session != null;
  bool get hasBackendUser => backendUser != null;

  AuthState copyWith({
    bool? initialized,
    bool? isLoading,
    Object? session = _unset,
    Object? backendUser = _unset,
    Object? errorMessage = _unset,
    Object? syncErrorCode = _unset,
    bool? passwordAuthEnabled,
    bool? passwordRecoveryInProgress,
    bool? holdingOnboardingSummary,
    Object? lastWeightGoal = _unset,
  }) {
    return AuthState(
      initialized: initialized ?? this.initialized,
      isLoading: isLoading ?? this.isLoading,
      session: identical(session, _unset)
          ? this.session
          : session as AuthSessionSnapshot?,
      backendUser: identical(backendUser, _unset)
          ? this.backendUser
          : backendUser as BackendUser?,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
      syncErrorCode: identical(syncErrorCode, _unset)
          ? this.syncErrorCode
          : syncErrorCode as String?,
      passwordAuthEnabled: passwordAuthEnabled ?? this.passwordAuthEnabled,
      passwordRecoveryInProgress:
          passwordRecoveryInProgress ?? this.passwordRecoveryInProgress,
      holdingOnboardingSummary:
          holdingOnboardingSummary ?? this.holdingOnboardingSummary,
      lastWeightGoal: identical(lastWeightGoal, _unset)
          ? this.lastWeightGoal
          : lastWeightGoal as WeightGoalSnapshot?,
    );
  }
}

const Object _unset = Object();

double? _asDouble(Object? raw) {
  if (raw is double) return raw.isFinite ? raw : null;
  if (raw is int) return raw.toDouble();
  if (raw is String) {
    final parsed = double.tryParse(raw);
    return parsed != null && parsed.isFinite ? parsed : null;
  }
  return null;
}

int? _asInt(Object? raw) {
  if (raw is int) return raw;
  if (raw is double && raw.isFinite) return raw.round();
  if (raw is String) {
    final parsed = num.tryParse(raw);
    return parsed != null && parsed.isFinite ? parsed.round() : null;
  }
  return null;
}
