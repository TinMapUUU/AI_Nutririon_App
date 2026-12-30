import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/features/onboarding/domain/onboarding_models.dart';
import 'package:mupy/features/onboarding/domain/tdee_calculator.dart';

void main() {
  group('BMR & MET TDEE calculator parity', () {
    test(
      'calculates Mifflin-St Jeor BMR accurately for male, female, other',
      () {
        expect(
          calculatePreviewBmr(
            gender: UserGender.male,
            weightKg: 70,
            heightCm: 175,
            age: 25,
          ),
          closeTo(1673.75, 0.01),
        );
        expect(
          calculatePreviewBmr(
            gender: UserGender.female,
            weightKg: 58,
            heightCm: 165,
            age: 24,
          ),
          closeTo(1330.25, 0.01),
        );
        expect(
          calculatePreviewBmr(
            gender: UserGender.other,
            weightKg: 60,
            heightCm: 168,
            age: 20,
          ),
          closeTo(1472.0, 0.01),
        );
      },
    );

    test('computes MET-based TDEE matching ActivityHabitPicker.tsx', () {
      const bmr = 1600.0;
      const sedentary = ActivityHabitInfo(activityTypes: <String>['sedentary']);
      final sedRes = estimateActivityTdee(
        bmr: bmr,
        weightKg: 70,
        info: sedentary,
      );
      expect(sedRes.level, ActivityLevel.sedentary);
      expect(sedRes.eeeDaily, 0);
      expect(sedRes.tdee, closeTo(1920.0, 0.01));

      // Walking (MET 3.5) * moderate (1.0), 70kg, 60min, 3x/week:
      // cal/session = 3.5 * 3.5 * 70 / 200 * 60 = 257.25
      // eeeDaily = 257.25 * 3 / 7 = 110.25
      const walking = ActivityHabitInfo(
        activityTypes: <String>['walking'],
        sessionsPerWeek: 3,
        minutesPerSession: 60,
        workoutStyle: WorkoutStyle.moderate,
      );
      final walkRes = estimateActivityTdee(
        bmr: bmr,
        weightKg: 70,
        info: walking,
      );
      expect(walkRes.level, ActivityLevel.moderate);
      expect(walkRes.eeeDaily, closeTo(110.25, 0.01));
      expect(walkRes.tdee, closeTo(2030.25, 0.01));

      // Sub-activity sports:football (MET 7.0) * intense (1.6) = 11.2
      const football = ActivityHabitInfo(
        activityTypes: <String>['sports'],
        subActivity: 'sports:football',
        sessionsPerWeek: 4,
        minutesPerSession: 90,
        workoutStyle: WorkoutStyle.intense,
      );
      final fbRes = estimateActivityTdee(
        bmr: bmr,
        weightKg: 70,
        info: football,
      );
      expect(fbRes.metFinal, closeTo(11.2, 0.01));
      expect(fbRes.level, ActivityLevel.active);
    });

    test('validates all 3 target deadline tiers (safe, warning, danger)', () {
      final today = DateTime(2026, 12, 28);

      final dangerShort = validateTargetDeadline(
        currentWeightKg: 70,
        targetWeightKg: 60,
        weeklyRate: 0.5,
        targetDate: today.add(const Duration(days: 28)),
        goal: UserGoal.loseWeight,
        todayOverride: today,
      );
      expect(dangerShort?.status, DeadlineValidationStatus.danger);
      expect(dangerShort?.minWeeks, 20);

      final warning = validateTargetDeadline(
        currentWeightKg: 70,
        targetWeightKg: 65,
        weeklyRate: 0.5,
        targetDate: today.add(const Duration(days: 70)),
        goal: UserGoal.loseWeight,
        todayOverride: today,
      );
      // 5kg over 10 weeks = 0.5kg/wk -> safe!
      expect(warning?.status, DeadlineValidationStatus.safe);

      // 5kg over 4 weeks with 1.5kg/wk requested -> minWeeks=4, actualRate=1.25 (>1.0, <=1.5) -> warning!
      final warningRate = validateTargetDeadline(
        currentWeightKg: 70,
        targetWeightKg: 65,
        weeklyRate: 1.5,
        targetDate: today.add(const Duration(days: 28)),
        goal: UserGoal.loseWeight,
        todayOverride: today,
      );
      expect(warningRate?.status, DeadlineValidationStatus.warning);
    });
  });
}
