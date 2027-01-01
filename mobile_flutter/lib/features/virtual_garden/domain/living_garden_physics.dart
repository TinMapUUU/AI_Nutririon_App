import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../dashboard/domain/dashboard_models.dart';
import 'garden_models.dart';

/// Real local time-of-day atmospheric phase for the Living Botanical Garden.
enum GardenTimeOfDay { dawn, day, sunset, night }

GardenTimeOfDay resolveGardenTimeOfDay(int hour) {
  final h = hour % 24;
  if (h >= 5 && h < 8) return GardenTimeOfDay.dawn;
  if (h >= 8 && h < 16) return GardenTimeOfDay.day;
  if (h >= 16 && h < 19) return GardenTimeOfDay.sunset;
  return GardenTimeOfDay.night;
}

/// Honest plant vitality mood derived from real logged meals & daily ritual.
enum GardenVitalityMood { radiant, healthy, thirsty }

GardenVitalityMood resolveGardenVitality({
  required GardenStateModel garden,
  required int claimedOrbsToday,
  DailySummaryModel? summary,
}) {
  if (claimedOrbsToday >= 2 ||
      (summary != null &&
          summary.totalCalories > 0 &&
          summary.totalFiberG >= 15)) {
    return GardenVitalityMood.radiant;
  }
  if ((summary?.logs.isNotEmpty ?? false) || garden.currentStreak > 0) {
    return GardenVitalityMood.healthy;
  }
  return GardenVitalityMood.thirsty;
}

enum NutrientOrbKind { mealSpark, proteinDrop, fiberLeaf, balanceSun }

@immutable
class NutrientOrb {
  const NutrientOrb({
    required this.id,
    required this.kind,
    required this.vitalityPoints,
    required this.orbitAngle,
    required this.orbitRadius,
    required this.claimed,
  });

  final String id;
  final NutrientOrbKind kind;
  final int vitalityPoints;
  final double orbitAngle;
  final double orbitRadius;
  final bool claimed;
}

/// Derives today's interactive Nourish Ritual orbs strictly from real nutrition
/// summary data (zero fabricated meals or fake XP grants).
List<NutrientOrb> deriveTodayNutrientOrbs({
  required Set<String> claimedIds,
  DailySummaryModel? summary,
}) {
  if (summary == null) return const <NutrientOrb>[];
  final orbs = <NutrientOrb>[];

  if (summary.logs.isNotEmpty) {
    orbs.add(
      NutrientOrb(
        id: 'meal_spark',
        kind: NutrientOrbKind.mealSpark,
        vitalityPoints: 10,
        orbitAngle: -math.pi * 0.78,
        orbitRadius: 0.34,
        claimed: claimedIds.contains('meal_spark'),
      ),
    );
  }

  final proteinThreshold = ((summary.proteinGoalG ?? 100) * 0.5).clamp(
    35.0,
    120.0,
  );
  if (summary.totalProteinG >= proteinThreshold) {
    orbs.add(
      NutrientOrb(
        id: 'protein_drop',
        kind: NutrientOrbKind.proteinDrop,
        vitalityPoints: 15,
        orbitAngle: -math.pi * 0.22,
        orbitRadius: 0.36,
        claimed: claimedIds.contains('protein_drop'),
      ),
    );
  }

  if (summary.totalFiberG >= 10.0) {
    orbs.add(
      NutrientOrb(
        id: 'fiber_leaf',
        kind: NutrientOrbKind.fiberLeaf,
        vitalityPoints: 15,
        orbitAngle: math.pi * 0.92,
        orbitRadius: 0.38,
        claimed: claimedIds.contains('fiber_leaf'),
      ),
    );
  }

  final goal = summary.calorieGoal;
  if (goal != null &&
      goal > 0 &&
      summary.totalCalories >= goal * 0.55 &&
      summary.totalCalories <= goal * 1.15 &&
      summary.totalProteinG >= 45.0) {
    orbs.add(
      NutrientOrb(
        id: 'balance_sun',
        kind: NutrientOrbKind.balanceSun,
        vitalityPoints: 20,
        orbitAngle: math.pi * 0.12,
        orbitRadius: 0.36,
        claimed: claimedIds.contains('balance_sun'),
      ),
    );
  }

  return orbs;
}

/// Lightweight damped harmonic oscillator giving the botanical canopy natural
/// elastic spring sway when poked, swiped, or nourished.
class SpringSwayState {
  SpringSwayState({this.stiffness = 28.0, this.damping = 4.2});

  final double stiffness;
  final double damping;
  double angle = 0.0;
  double velocity = 0.0;

  void impulse(double force) {
    if (!force.isFinite) return;
    velocity = (velocity + force).clamp(-6.5, 6.5);
  }

  void step(double dt) {
    if (!dt.isFinite || dt <= 0) return;
    final clampedDt = dt.clamp(0.0, 0.05);
    final acc = -stiffness * angle - damping * velocity;
    velocity += acc * clampedDt;
    angle = (angle + velocity * clampedDt).clamp(-0.48, 0.48);
    if (angle.abs() < 0.0005 && velocity.abs() < 0.0005) {
      angle = 0.0;
      velocity = 0.0;
    }
  }

  bool get isSettled => angle == 0.0 && velocity == 0.0;
}
