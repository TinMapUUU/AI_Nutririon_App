import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/features/dashboard/domain/home_metrics.dart';

void main() {
  group('home_metrics parity', () {
    test('classifies daypart boundaries identically to mobile/lib/home.ts', () {
      expect(getDaypart(0), Daypart.evening);
      expect(getDaypart(4), Daypart.evening);
      expect(getDaypart(5), Daypart.morning);
      expect(getDaypart(11), Daypart.morning);
      expect(getDaypart(12), Daypart.afternoon);
      expect(getDaypart(17), Daypart.afternoon);
      expect(getDaypart(18), Daypart.evening);
      expect(getDaypart(23), Daypart.evening);
    });

    test(
      'clamps calorie state and handles NaN/negative/over-target values',
      () {
        final normal = getCalorieState(500, 2000);
        expect(normal.progress, closeTo(0.25, 1e-6));
        expect(normal.remaining, 1500);
        expect(normal.isOverTarget, isFalse);

        final over = getCalorieState(2400, 2000);
        expect(over.progress, 1.0);
        expect(over.remaining, -400);
        expect(over.isOverTarget, isTrue);

        final invalid = getCalorieState(double.nan, -100);
        expect(invalid.consumed, 0);
        expect(invalid.target, isNull);
        expect(invalid.remaining, isNull);
        expect(invalid.progress, 0);
      },
    );

    test('checks daily summary date reuse', () {
      expect(
        canReuseDailySummary(
          hasSummary: true,
          lastFetchDate: '2026-12-27',
          requestedDate: '2026-12-27',
        ),
        isTrue,
      );
      expect(
        canReuseDailySummary(
          hasSummary: true,
          lastFetchDate: '2026-12-26',
          requestedDate: '2026-12-27',
        ),
        isFalse,
      );
    });
  });
}
