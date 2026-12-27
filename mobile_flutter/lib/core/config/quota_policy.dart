/// Mirrors `backend/app/policies/quota_manifest.py` (`POLICY_VERSION`).
const String kQuotaPolicyVersion = '2026-07-29';

enum QuotaPlanKey {
  free('free', null),
  premiumMonthly('premium_monthly', 'premium_monthly'),
  premiumAnnual('premium_annual', 'premium_annual'),
  premiumLifetime('premium_lifetime', 'premium_lifetime');

  const QuotaPlanKey(this.wireValue, this.productId);

  final String wireValue;
  final String? productId;

  bool get isPremium => this != QuotaPlanKey.free;

  static QuotaPlanKey? tryParse(String? raw) {
    for (final value in QuotaPlanKey.values) {
      if (value.wireValue == raw) return value;
    }
    return null;
  }
}

enum QuotaPoolKey {
  nutritionScan('nutrition_scan'),
  recipeAi('recipe_ai');

  const QuotaPoolKey(this.wireValue);

  final String wireValue;

  static QuotaPoolKey? tryParse(String? raw) {
    for (final value in QuotaPoolKey.values) {
      if (value.wireValue == raw) return value;
    }
    return null;
  }
}

class QuotaPoolPolicy {
  const QuotaPoolPolicy({
    required this.limit,
    required this.unit,
    required this.resetWindow,
    this.sharedActions = const <String>[],
  });

  final int limit;
  final String unit;
  final String resetWindow;
  final List<String> sharedActions;
}

class PlanQuotaPolicy {
  const PlanQuotaPolicy({
    required this.planKey,
    required this.productId,
    required this.nutritionScan,
    required this.recipeAi,
  });

  final QuotaPlanKey planKey;
  final String? productId;
  final QuotaPoolPolicy nutritionScan;
  final QuotaPoolPolicy recipeAi;
}

/// Canonical quota policy table synchronized with backend `quota_manifest.py`.
const Map<QuotaPlanKey, PlanQuotaPolicy> kQuotaPolicies =
    <QuotaPlanKey, PlanQuotaPolicy>{
      QuotaPlanKey.free: PlanQuotaPolicy(
        planKey: QuotaPlanKey.free,
        productId: null,
        nutritionScan: QuotaPoolPolicy(
          limit: 5,
          unit: 'request_count',
          resetWindow: 'utc_day',
        ),
        recipeAi: QuotaPoolPolicy(
          limit: 60,
          unit: 'credit_cost',
          resetWindow: 'utc_calendar_month',
          sharedActions: <String>['recipe_create', 'recipe_optimize'],
        ),
      ),
      QuotaPlanKey.premiumMonthly: PlanQuotaPolicy(
        planKey: QuotaPlanKey.premiumMonthly,
        productId: 'premium_monthly',
        nutritionScan: QuotaPoolPolicy(
          limit: 300,
          unit: 'request_count',
          resetWindow: 'billing_cycle_month',
        ),
        recipeAi: QuotaPoolPolicy(
          limit: 30,
          unit: 'request_count',
          resetWindow: 'billing_cycle_month',
          sharedActions: <String>['recipe_create', 'recipe_optimize'],
        ),
      ),
      QuotaPlanKey.premiumAnnual: PlanQuotaPolicy(
        planKey: QuotaPlanKey.premiumAnnual,
        productId: 'premium_annual',
        nutritionScan: QuotaPoolPolicy(
          limit: 300,
          unit: 'request_count',
          resetWindow: 'utc_calendar_month',
        ),
        recipeAi: QuotaPoolPolicy(
          limit: 30,
          unit: 'request_count',
          resetWindow: 'utc_calendar_month',
          sharedActions: <String>['recipe_create', 'recipe_optimize'],
        ),
      ),
      QuotaPlanKey.premiumLifetime: PlanQuotaPolicy(
        planKey: QuotaPlanKey.premiumLifetime,
        productId: 'premium_lifetime',
        nutritionScan: QuotaPoolPolicy(
          limit: 300,
          unit: 'request_count',
          resetWindow: 'utc_calendar_month',
        ),
        recipeAi: QuotaPoolPolicy(
          limit: 30,
          unit: 'request_count',
          resetWindow: 'utc_calendar_month',
          sharedActions: <String>['recipe_create', 'recipe_optimize'],
        ),
      ),
    };

class AiQuotaExhaustedDetail {
  const AiQuotaExhaustedDetail({
    required this.feature,
    required this.plan,
    required this.limit,
    required this.used,
    required this.remaining,
    required this.resetAt,
  });

  final QuotaPoolKey feature;
  final String plan;
  final int limit;
  final int used;
  final int remaining;
  final String resetAt;

  bool get isPremiumPlan => isPremiumQuotaPlan(plan);
}

bool isPremiumQuotaPlan(String plan) {
  return plan == 'premium_monthly' ||
      plan == 'premium_annual' ||
      plan == 'premium_lifetime';
}

/// Parses a FastAPI 429 `ai_quota_exhausted` error response body.
///
/// Note: backend contract code is strictly `ai_quota_exhausted` (not
/// `QUOTA_EXHAUSTED`).
AiQuotaExhaustedDetail? parseAiQuotaExhaustedDetail(Object? responseData) {
  if (responseData is! Map<Object?, Object?>) return null;

  final Object? rawDetail = responseData['detail'];
  final Map<Object?, Object?> detail = rawDetail is Map<Object?, Object?>
      ? rawDetail
      : responseData;

  if (detail['code'] != 'ai_quota_exhausted') return null;

  final feature = QuotaPoolKey.tryParse(detail['feature'] as String?);
  final plan = detail['plan'];
  final resetAt = detail['reset_at'];
  final limit = _asNonNegativeInt(detail['limit']);
  final used = _asNonNegativeInt(detail['used']);
  final remaining = _asNonNegativeInt(detail['remaining']);

  if (feature == null ||
      plan is! String ||
      plan.isEmpty ||
      resetAt is! String ||
      resetAt.isEmpty ||
      limit == null ||
      used == null ||
      remaining == null) {
    return null;
  }

  return AiQuotaExhaustedDetail(
    feature: feature,
    plan: plan,
    limit: limit,
    used: used,
    remaining: remaining,
    resetAt: resetAt,
  );
}

int? _asNonNegativeInt(Object? raw) {
  if (raw is int) return raw < 0 ? 0 : raw;
  if (raw is double && raw.isFinite) return raw < 0 ? 0 : raw.round();
  if (raw is String) {
    final parsed = num.tryParse(raw);
    if (parsed != null && parsed.isFinite) {
      return parsed < 0 ? 0 : parsed.round();
    }
  }
  return null;
}
