import 'subscription_models.dart';

/// Priority ordering matching `mobile/lib/subscriptionProducts.ts`:
/// `lifetime > annual > monthly`.
int planPriority(SubscriptionPlanId plan) => switch (plan) {
  SubscriptionPlanId.premiumLifetime => 3,
  SubscriptionPlanId.premiumAnnual => 2,
  SubscriptionPlanId.premiumMonthly => 1,
};

SubscriptionPlanId? pickHighestPriorityPlan(
  Iterable<SubscriptionPlanId> plans,
) {
  SubscriptionPlanId? best;
  for (final plan in plans) {
    if (best == null || planPriority(plan) > planPriority(best)) {
      best = plan;
    }
  }
  return best;
}

/// Fail-closed repurchase guard matching
/// `mobile/lib/subscriptionPurchasePolicy.ts`.
PurchaseGuardState evaluatePurchaseGuard({
  required bool entitlementVerified,
  required bool isPremium,
  required bool hasStoreError,
}) {
  if (!entitlementVerified || hasStoreError) {
    return PurchaseGuardState.unknown;
  }
  if (isPremium) {
    return PurchaseGuardState.active;
  }
  return PurchaseGuardState.eligible;
}

bool canStartPurchase(PurchaseGuardState guard) =>
    guard == PurchaseGuardState.eligible;
