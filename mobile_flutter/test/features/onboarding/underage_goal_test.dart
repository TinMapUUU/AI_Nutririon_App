import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/features/onboarding/domain/onboarding_models.dart';
import 'package:mupy/features/onboarding/domain/underage_goal.dart';

void main() {
  group('underage_goal parity', () {
    test(
      'detects structured UNDER_18_WEIGHT_LOSS across string, map, and list',
      () {
        expect(
          isUnderageWeightLoss422(
            statusCode: 422,
            responseDetail: 'UNDER_18_WEIGHT_LOSS',
            userAge: 25,
            goal: 'lose_weight',
          ),
          isTrue,
        );
        expect(
          isUnderageWeightLoss422(
            statusCode: 422,
            responseDetail: const <String, Object?>{
              'code': 'UNDER_18_WEIGHT_LOSS',
            },
            userAge: 25,
            goal: 'lose_weight',
          ),
          isTrue,
        );
        expect(
          isUnderageWeightLoss422(
            statusCode: 422,
            responseDetail: const <Object?>[
              <String, Object?>{'code': 'UNDER_18_WEIGHT_LOSS'},
            ],
            userAge: 25,
            goal: 'lose_weight',
          ),
          isTrue,
        );
      },
    );

    test('falls back to age < 18 && goal == lose_weight on plain 422', () {
      expect(
        isUnderageWeightLoss422(
          statusCode: 422,
          responseDetail: 'Under 18 users cannot select weight loss',
          userAge: 16,
          goal: 'lose_weight',
        ),
        isTrue,
      );
      expect(
        isUnderageWeightLoss422(
          statusCode: 422,
          responseDetail: 'Invalid request',
          userAge: 18,
          goal: 'lose_weight',
        ),
        isFalse,
      );
    });

    test('returns false for non-422 or non-weight-loss goals', () {
      expect(
        isUnderageWeightLoss422(
          statusCode: 500,
          responseDetail: 'UNDER_18_WEIGHT_LOSS',
          userAge: 15,
          goal: 'lose_weight',
        ),
        isFalse,
      );
      expect(
        isUnderageWeightLoss422(
          statusCode: 422,
          responseDetail: 'UNDER_18_WEIGHT_LOSS',
          userAge: 15,
          goal: 'maintain',
        ),
        isFalse,
      );
      expect(
        isProactiveUnderageWeightLoss(age: 17, goal: UserGoal.loseWeight),
        isTrue,
      );
      expect(
        isProactiveUnderageWeightLoss(age: 17, goal: UserGoal.maintain),
        isFalse,
      );
    });
  });
}
