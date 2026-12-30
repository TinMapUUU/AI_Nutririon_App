import 'package:flutter/foundation.dart';

/// Unlockable greenhouse biomes matching `backend/app/api/v1/garden.py`.
enum GardenBiome {
  classic('classic', isPremium: false),
  zenBonsai('zen_bonsai', isPremium: true),
  tropicalOrchid('tropical_orchid', isPremium: true);

  const GardenBiome(this.wireValue, {required this.isPremium});

  final String wireValue;
  final bool isPremium;

  static GardenBiome parse(String? raw) {
    for (final value in GardenBiome.values) {
      if (value.wireValue == raw) return value;
    }
    return GardenBiome.classic;
  }

  String assetPathForStage(int stage) {
    final clamped = stage.clamp(1, 5);
    return switch (this) {
      GardenBiome.classic => 'assets/garden/classic_stage_$clamped.jpg',
      GardenBiome.zenBonsai => 'assets/garden/biome_zen_bonsai.jpg',
      GardenBiome.tropicalOrchid => 'assets/garden/biome_tropical_orchid.jpg',
    };
  }
}

const List<int> kGardenStageThresholds = <int>[0, 50, 150, 300, 500];

int computeGardenStage(int xpPoints) {
  if (xpPoints >= 500) return 5;
  if (xpPoints >= 300) return 4;
  if (xpPoints >= 150) return 3;
  if (xpPoints >= 50) return 2;
  return 1;
}

int? nextXpThresholdForStage(int stage) => switch (stage) {
  1 => 50,
  2 => 150,
  3 => 300,
  4 => 500,
  _ => null,
};

@immutable
class GardenAchievementModel {
  const GardenAchievementModel({
    required this.achievementCode,
    required this.xpReward,
    this.unlockedAt,
    this.claimedAt,
  });

  factory GardenAchievementModel.fromJson(Map<String, dynamic> json) {
    final rawUnlocked = json['unlocked_at'] as String?;
    final rawClaimed = json['claimed_at'] as String?;
    return GardenAchievementModel(
      achievementCode: (json['achievement_code'] as String?) ?? '',
      xpReward: _asInt(json['xp_reward']),
      unlockedAt: rawUnlocked != null ? DateTime.tryParse(rawUnlocked) : null,
      claimedAt: rawClaimed != null ? DateTime.tryParse(rawClaimed) : null,
    );
  }

  final String achievementCode;
  final int xpReward;
  final DateTime? unlockedAt;
  final DateTime? claimedAt;

  bool get isUnlocked => unlockedAt != null;
  bool get isClaimed => claimedAt != null;
  bool get canClaim => isUnlocked && !isClaimed;

  GardenAchievementModel copyWith({DateTime? claimedAt}) {
    return GardenAchievementModel(
      achievementCode: achievementCode,
      xpReward: xpReward,
      unlockedAt: unlockedAt,
      claimedAt: claimedAt ?? this.claimedAt,
    );
  }
}

@immutable
class ClaimMilestoneResult {
  const ClaimMilestoneResult({
    required this.achievementCode,
    required this.xpAwarded,
    required this.xpPoints,
    required this.growthStage,
    required this.alreadyClaimed,
  });

  factory ClaimMilestoneResult.fromJson(Map<String, dynamic> json) {
    return ClaimMilestoneResult(
      achievementCode: (json['achievement_code'] as String?) ?? '',
      xpAwarded: _asInt(json['xp_awarded']),
      xpPoints: _asInt(json['xp_points']),
      growthStage: _asInt(json['growth_stage']).clamp(1, 5),
      alreadyClaimed: json['already_claimed'] == true,
    );
  }

  final String achievementCode;
  final int xpAwarded;
  final int xpPoints;
  final int growthStage;
  final bool alreadyClaimed;
}

@immutable
class GardenStateModel {
  const GardenStateModel({
    required this.currentStreak,
    required this.longestStreak,
    required this.growthStage,
    required this.xpPoints,
    required this.balancedNutritionDays,
    required this.activeTheme,
    this.achievements = const <GardenAchievementModel>[],
  });

  factory GardenStateModel.initial() => const GardenStateModel(
    currentStreak: 0,
    longestStreak: 0,
    growthStage: 1,
    xpPoints: 0,
    balancedNutritionDays: 0,
    activeTheme: GardenBiome.classic,
  );

  factory GardenStateModel.fromJson(Map<String, dynamic> json) {
    final rawAch = json['achievements'];
    final achievements = rawAch is List<Object?>
        ? rawAch
              .whereType<Map<Object?, Object?>>()
              .map(
                (item) => GardenAchievementModel.fromJson(
                  Map<String, dynamic>.from(
                    item.map((k, v) => MapEntry<String, dynamic>('$k', v)),
                  ),
                ),
              )
              .toList(growable: false)
        : const <GardenAchievementModel>[];
    final xp = _asInt(json['xp_points']);
    final stageRaw = _asInt(json['growth_stage']);
    return GardenStateModel(
      currentStreak: _asInt(json['current_streak']),
      longestStreak: _asInt(json['longest_streak']),
      growthStage: (stageRaw >= 1 ? stageRaw : computeGardenStage(xp)).clamp(
        1,
        5,
      ),
      xpPoints: xp,
      balancedNutritionDays: _asInt(
        json['balanced_nutrition_days'] ?? json['hydration_bonus_days'],
      ),
      activeTheme: GardenBiome.parse(json['active_theme'] as String?),
      achievements: achievements,
    );
  }

  final int currentStreak;
  final int longestStreak;
  final int growthStage;
  final int xpPoints;
  final int balancedNutritionDays;
  final GardenBiome activeTheme;
  final List<GardenAchievementModel> achievements;

  double get progressToNextStage {
    final next = nextXpThresholdForStage(growthStage);
    if (next == null) return 1.0;
    final floor = kGardenStageThresholds[growthStage - 1];
    return ((xpPoints - floor) / (next - floor)).clamp(0.0, 1.0);
  }

  GardenStateModel copyWith({
    int? currentStreak,
    int? longestStreak,
    int? growthStage,
    int? xpPoints,
    int? balancedNutritionDays,
    GardenBiome? activeTheme,
    List<GardenAchievementModel>? achievements,
  }) {
    return GardenStateModel(
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      growthStage: growthStage ?? this.growthStage,
      xpPoints: xpPoints ?? this.xpPoints,
      balancedNutritionDays:
          balancedNutritionDays ?? this.balancedNutritionDays,
      activeTheme: activeTheme ?? this.activeTheme,
      achievements: achievements ?? this.achievements,
    );
  }
}

int _asInt(Object? raw) {
  if (raw is int) return raw;
  if (raw is double && raw.isFinite) return raw.round();
  if (raw is String) return num.tryParse(raw)?.round() ?? 0;
  return 0;
}
