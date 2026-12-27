import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/core/config/quota_policy.dart';

import '../../../tool/check_quota_sync.dart';

void main() {
  group('Quota policy & ai_quota_exhausted parser', () {
    test('mirrors backend policy version and limits', () {
      expect(kQuotaPolicyVersion, '2026-07-29');
      expect(kQuotaPolicies[QuotaPlanKey.free]!.nutritionScan.limit, 5);
      expect(kQuotaPolicies[QuotaPlanKey.free]!.recipeAi.limit, 60);
      expect(kQuotaPolicies[QuotaPlanKey.free]!.recipeAi.unit, 'credit_cost');
      expect(
        kQuotaPolicies[QuotaPlanKey.premiumLifetime]!.nutritionScan.limit,
        300,
      );
      expect(kQuotaPolicies[QuotaPlanKey.premiumLifetime]!.recipeAi.limit, 30);
    });

    test('parses structured FastAPI 429 ai_quota_exhausted payload', () {
      final parsed = parseAiQuotaExhaustedDetail(<String, Object?>{
        'detail': <String, Object?>{
          'code': 'ai_quota_exhausted',
          'feature': 'nutrition_scan',
          'plan': 'free',
          'limit': 5,
          'used': 5,
          'remaining': 0,
          'reset_at': '2026-12-28T00:00:00Z',
        },
      });

      expect(parsed, isNotNull);
      expect(parsed!.feature, QuotaPoolKey.nutritionScan);
      expect(parsed.limit, 5);
      expect(parsed.used, 5);
      expect(parsed.remaining, 0);
      expect(parsed.isPremiumPlan, isFalse);
    });

    test(
      'returns null for wrong code QUOTA_EXHAUSTED or malformed payload',
      () {
        expect(
          parseAiQuotaExhaustedDetail(<String, Object?>{
            'detail': <String, Object?>{
              'code': 'QUOTA_EXHAUSTED',
              'feature': 'nutrition_scan',
              'plan': 'free',
              'limit': 5,
              'used': 5,
              'remaining': 0,
              'reset_at': '2026-12-28T00:00:00Z',
            },
          }),
          isNull,
        );
        expect(parseAiQuotaExhaustedDetail('plain error'), isNull);
      },
    );

    test('isPremiumQuotaPlan recognizes all three paid tiers', () {
      expect(isPremiumQuotaPlan('free'), isFalse);
      expect(isPremiumQuotaPlan('premium_monthly'), isTrue);
      expect(isPremiumQuotaPlan('premium_annual'), isTrue);
      expect(isPremiumQuotaPlan('premium_lifetime'), isTrue);
    });

    test('compareQuotaManifestWithFlutter passes live backend manifest and catches limit/window/unit drift', () async {
      final backendManifest = await loadBackendQuotaManifest('../backend');
      expect(compareQuotaManifestWithFlutter(backendManifest), isEmpty);

      // Mutate free scan limit & premium annual reset window to verify deep diff.
      final drifted = Map<String, dynamic>.from(backendManifest);
      final driftedPlans = Map<String, dynamic>.from(
        backendManifest['plans'] as Map<String, dynamic>,
      );
      final driftedFree = Map<String, dynamic>.from(
        driftedPlans['free'] as Map<String, dynamic>,
      );
      final driftedFreePools = Map<String, dynamic>.from(
        driftedFree['pools'] as Map<String, dynamic>,
      );
      final driftedScan = Map<String, dynamic>.from(
        driftedFreePools['nutrition_scan'] as Map<String, dynamic>,
      );
      driftedScan['limit'] = 99;
      driftedScan['reset_window'] = 'utc_calendar_month';
      driftedFreePools['nutrition_scan'] = driftedScan;
      driftedFree['pools'] = driftedFreePools;
      driftedPlans['free'] = driftedFree;
      drifted['plans'] = driftedPlans;

      final errors = compareQuotaManifestWithFlutter(drifted);
      expect(
        errors.any((e) => e.contains("Plan 'free'.nutrition_scan.limit")),
        isTrue,
      );
      expect(
        errors.any(
          (e) => e.contains("Plan 'free'.nutrition_scan.reset_window"),
        ),
        isTrue,
      );
    });
  });
}
