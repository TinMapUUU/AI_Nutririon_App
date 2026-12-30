import 'package:flutter/foundation.dart';

/// Canonical Mupy paid subscription plan identifiers matching
/// `mobile/lib/subscriptionProducts.ts`.
enum SubscriptionPlanId {
  premiumAnnual('premium_annual'),
  premiumMonthly('premium_monthly'),
  premiumLifetime('premium_lifetime');

  const SubscriptionPlanId(this.wireValue);
  final String wireValue;
}

/// Fail-closed repurchase guard state mirroring
/// `mobile/lib/subscriptionPurchasePolicy.ts`.
enum PurchaseGuardState { active, unknown, eligible }

@immutable
class EntitlementSnapshot {
  const EntitlementSnapshot({
    required this.entitled,
    this.planId,
    this.productId,
    this.willRenew = true,
    this.expiresAt,
    this.verified = true,
  });

  factory EntitlementSnapshot.fromJson(Map<String, dynamic> json) {
    final entitled = json['entitled'] == true;
    final rawPlan = json['plan'] as String?;
    final rawProduct = json['product_id'] as String?;
    final rawExpires = json['expires_at'] as String?;
    final expiresAt = rawExpires != null ? DateTime.tryParse(rawExpires) : null;
    return EntitlementSnapshot(
      entitled: entitled,
      planId: resolvePlanFromId(rawProduct) ?? resolvePlanFromId(rawPlan),
      productId: rawProduct,
      willRenew: json['will_renew'] != false,
      expiresAt: expiresAt,
      verified: true,
    );
  }

  final bool entitled;
  final SubscriptionPlanId? planId;
  final String? productId;
  final bool willRenew;
  final DateTime? expiresAt;
  final bool verified;
}

@immutable
class QuotaPoolSnapshot {
  const QuotaPoolSnapshot({
    required this.feature,
    required this.limit,
    required this.used,
    required this.remaining,
    required this.unit,
    this.resetAt,
  });

  factory QuotaPoolSnapshot.fromJson(
    String feature,
    Map<String, dynamic> json,
  ) {
    final limit = _asInt(json['limit']);
    final used = _asInt(json['used']);
    final remaining = json.containsKey('remaining')
        ? _asInt(json['remaining'])
        : (limit - used).clamp(0, limit);
    final rawReset = json['reset_at'] as String?;
    return QuotaPoolSnapshot(
      feature: feature,
      limit: limit,
      used: used,
      remaining: remaining < 0 ? 0 : remaining,
      unit: (json['unit'] as String?) ?? 'request_count',
      resetAt: rawReset != null ? DateTime.tryParse(rawReset) : null,
    );
  }

  final String feature;
  final int limit;
  final int used;
  final int remaining;
  final String unit;
  final DateTime? resetAt;

  double get progress => limit <= 0 ? 0 : (used / limit).clamp(0.0, 1.0);
}

@immutable
class UsageSummarySnapshot {
  const UsageSummarySnapshot({
    required this.plan,
    required this.nutritionScan,
    required this.recipeAi,
  });

  factory UsageSummarySnapshot.fromJson(Map<String, dynamic> json) {
    final quotas = _asMap(json['quotas']) ?? const <String, dynamic>{};
    final scanMap =
        _asMap(quotas['nutrition_scan']) ?? const <String, dynamic>{};
    final recipeMap = _asMap(quotas['recipe_ai']) ?? const <String, dynamic>{};
    return UsageSummarySnapshot(
      plan: (json['plan'] as String?) ?? 'free',
      nutritionScan: QuotaPoolSnapshot.fromJson('nutrition_scan', scanMap),
      recipeAi: QuotaPoolSnapshot.fromJson('recipe_ai', recipeMap),
    );
  }

  static const UsageSummarySnapshot defaultFree = UsageSummarySnapshot(
    plan: 'free',
    nutritionScan: QuotaPoolSnapshot(
      feature: 'nutrition_scan',
      limit: 5,
      used: 0,
      remaining: 5,
      unit: 'request_count',
    ),
    recipeAi: QuotaPoolSnapshot(
      feature: 'recipe_ai',
      limit: 60,
      used: 0,
      remaining: 60,
      unit: 'credit_cost',
    ),
  );

  static const UsageSummarySnapshot defaultPremium = UsageSummarySnapshot(
    plan: 'premium_annual',
    nutritionScan: QuotaPoolSnapshot(
      feature: 'nutrition_scan',
      limit: 300,
      used: 0,
      remaining: 300,
      unit: 'request_count',
    ),
    recipeAi: QuotaPoolSnapshot(
      feature: 'recipe_ai',
      limit: 30,
      used: 0,
      remaining: 30,
      unit: 'request_count',
    ),
  );

  final String plan;
  final QuotaPoolSnapshot nutritionScan;
  final QuotaPoolSnapshot recipeAi;
}

@immutable
class StoreOfferPackage {
  const StoreOfferPackage({
    required this.planId,
    required this.productId,
    required this.priceString,
    this.packageIdentifier,
  });

  final SubscriptionPlanId planId;
  final String productId;
  final String priceString;
  final String? packageIdentifier;
}

@immutable
class SubscriptionState {
  const SubscriptionState({
    this.isInitialized = false,
    this.isLoading = false,
    this.isPurchasing = false,
    this.isPremium = false,
    this.activePlanId,
    this.guardState = PurchaseGuardState.unknown,
    this.willRenew = true,
    this.expiresAt,
    this.packages = const <StoreOfferPackage>[],
    this.usage,
    this.lastErrorMessage,
  });

  final bool isInitialized;
  final bool isLoading;
  final bool isPurchasing;
  final bool isPremium;
  final SubscriptionPlanId? activePlanId;
  final PurchaseGuardState guardState;
  final bool willRenew;
  final DateTime? expiresAt;
  final List<StoreOfferPackage> packages;
  final UsageSummarySnapshot? usage;
  final String? lastErrorMessage;

  SubscriptionState copyWith({
    bool? isInitialized,
    bool? isLoading,
    bool? isPurchasing,
    bool? isPremium,
    Object? activePlanId = _unset,
    PurchaseGuardState? guardState,
    bool? willRenew,
    Object? expiresAt = _unset,
    List<StoreOfferPackage>? packages,
    Object? usage = _unset,
    Object? lastErrorMessage = _unset,
  }) {
    return SubscriptionState(
      isInitialized: isInitialized ?? this.isInitialized,
      isLoading: isLoading ?? this.isLoading,
      isPurchasing: isPurchasing ?? this.isPurchasing,
      isPremium: isPremium ?? this.isPremium,
      activePlanId: identical(activePlanId, _unset)
          ? this.activePlanId
          : activePlanId as SubscriptionPlanId?,
      guardState: guardState ?? this.guardState,
      willRenew: willRenew ?? this.willRenew,
      expiresAt: identical(expiresAt, _unset)
          ? this.expiresAt
          : expiresAt as DateTime?,
      packages: packages ?? this.packages,
      usage: identical(usage, _unset)
          ? this.usage
          : usage as UsageSummarySnapshot?,
      lastErrorMessage: identical(lastErrorMessage, _unset)
          ? this.lastErrorMessage
          : lastErrorMessage as String?,
    );
  }
}

const Object _unset = Object();

/// Resolves known RevenueCat / Play Store / App Store aliases matching
/// `DEC-2026-004` (`mupy_premium:monthly`, `mupy_premium:annual`,
/// `mupy_premium_lifetime`). Returns `null` on unknown or ambiguous identifiers.
SubscriptionPlanId? resolvePlanFromId(
  String? rawId, {
  Set<String> extraMonthlyAliases = const <String>{},
  Set<String> extraAnnualAliases = const <String>{},
  Set<String> extraLifetimeAliases = const <String>{},
}) {
  if (rawId == null) return null;
  final normalized = rawId.trim().toLowerCase();
  if (normalized.isEmpty) return null;

  final lifetime = <String>{
    'premium_lifetime',
    'mupy_premium_lifetime',
    ...extraLifetimeAliases.map((e) => e.trim().toLowerCase()),
  };
  final annual = <String>{
    'premium_annual',
    'mupy_premium:annual',
    'mupy_premium_annual',
    ...extraAnnualAliases.map((e) => e.trim().toLowerCase()),
  };
  final monthly = <String>{
    'premium_monthly',
    'mupy_premium:monthly',
    'mupy_premium_monthly',
    ...extraMonthlyAliases.map((e) => e.trim().toLowerCase()),
  };

  final matches = <SubscriptionPlanId>{
    if (lifetime.contains(normalized)) SubscriptionPlanId.premiumLifetime,
    if (annual.contains(normalized)) SubscriptionPlanId.premiumAnnual,
    if (monthly.contains(normalized)) SubscriptionPlanId.premiumMonthly,
  };
  if (matches.length != 1) return null;
  return matches.first;
}

Map<String, dynamic>? _asMap(Object? raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map<Object?, Object?>) {
    return Map<String, dynamic>.from(
      raw.map((k, v) => MapEntry<String, dynamic>('$k', v)),
    );
  }
  return null;
}

int _asInt(Object? raw) {
  if (raw is int) return raw;
  if (raw is double && raw.isFinite) return raw.round();
  if (raw is String) return num.tryParse(raw)?.round() ?? 0;
  return 0;
}
