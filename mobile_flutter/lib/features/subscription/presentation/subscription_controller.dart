import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../data/revenuecat_adapter.dart';
import '../data/subscription_repository.dart';
import '../domain/purchase_policy.dart';
import '../domain/subscription_models.dart';

class SubscriptionController extends Notifier<SubscriptionState> {
  SubscriptionRepository get _repo => ref.read(subscriptionRepositoryProvider);
  BillingAdapter get _billing => ref.read(billingAdapterProvider);

  @override
  SubscriptionState build() {
    return const SubscriptionState(packages: kFallbackPreviewOffers);
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, lastErrorMessage: null);
    var entitlementVerified = false;
    var isPremium = state.isPremium;
    SubscriptionPlanId? planId = state.activePlanId;
    var willRenew = state.willRenew;
    DateTime? expiresAt = state.expiresAt;
    var hasStoreError = false;
    var offers = state.packages;
    UsageSummarySnapshot? usage = state.usage;

    try {
      final env = ref.read(appEnvProvider);
      final userId = ref.read(authControllerProvider).backendUser?.id;
      final apiKey = defaultTargetPlatform == TargetPlatform.iOS
          ? env.revenueCatIosApiKey
          : env.revenueCatAndroidApiKey;
      await _billing.configure(apiKey: apiKey, appUserId: userId);
      final loaded = await _billing.fetchOfferings();
      if (loaded.isNotEmpty) {
        offers = loaded;
      }
    } catch (_) {
      hasStoreError = false; // Backend entitlement remains authoritative.
    }

    try {
      final entitlement = await _repo.fetchEntitlement();
      entitlementVerified = entitlement.verified;
      isPremium = entitlement.entitled;
      planId = entitlement.planId;
      willRenew = entitlement.willRenew;
      expiresAt = entitlement.expiresAt;
    } catch (_) {
      entitlementVerified = false;
      hasStoreError = true;
    }

    try {
      usage = await _repo.fetchUsageSummary();
    } catch (_) {
      usage ??= isPremium
          ? UsageSummarySnapshot.defaultPremium
          : UsageSummarySnapshot.defaultFree;
    }

    state = state.copyWith(
      isInitialized: true,
      isLoading: false,
      isPremium: isPremium,
      activePlanId: planId,
      willRenew: willRenew,
      expiresAt: expiresAt,
      guardState: evaluatePurchaseGuard(
        entitlementVerified: entitlementVerified,
        isPremium: isPremium,
        hasStoreError: hasStoreError,
      ),
      packages: offers,
      usage: usage,
    );
  }

  Future<bool> purchase(StoreOfferPackage offer) async {
    if (!canStartPurchase(state.guardState) || state.isPurchasing) {
      return false;
    }
    state = state.copyWith(isPurchasing: true, lastErrorMessage: null);
    try {
      final storeSnapshot = await _billing.purchasePackage(offer);
      final synced = await _repo.syncSubscription(
        productId: storeSnapshot.productId ?? offer.productId,
      );
      final usage = await _repo.fetchUsageSummary();
      state = state.copyWith(
        isInitialized: true,
        isPurchasing: false,
        isPremium: synced.entitled || storeSnapshot.isEntitled,
        activePlanId: synced.planId ?? storeSnapshot.planId ?? offer.planId,
        willRenew: synced.willRenew,
        expiresAt: synced.expiresAt ?? storeSnapshot.expiresAt,
        guardState: (synced.entitled || storeSnapshot.isEntitled)
            ? PurchaseGuardState.active
            : PurchaseGuardState.eligible,
        usage: usage,
      );
      return synced.entitled || storeSnapshot.isEntitled;
    } catch (_) {
      state = state.copyWith(
        isPurchasing: false,
        lastErrorMessage: 'purchase_failed',
      );
      return false;
    }
  }

  Future<bool> restore() async {
    if (state.isPurchasing) return false;
    state = state.copyWith(isPurchasing: true, lastErrorMessage: null);
    try {
      final restored = await _billing.restorePurchases();
      final synced = await _repo.syncSubscription(
        productId: restored.productId,
      );
      final usage = await _repo.fetchUsageSummary();
      final isNowPremium = synced.entitled || restored.isEntitled;
      state = state.copyWith(
        isInitialized: true,
        isPurchasing: false,
        isPremium: isNowPremium,
        activePlanId: synced.planId ?? restored.planId,
        willRenew: synced.willRenew,
        expiresAt: synced.expiresAt ?? restored.expiresAt,
        guardState: isNowPremium
            ? PurchaseGuardState.active
            : PurchaseGuardState.eligible,
        usage: usage,
      );
      return isNowPremium;
    } catch (_) {
      state = state.copyWith(
        isPurchasing: false,
        lastErrorMessage: 'restore_failed',
      );
      return false;
    }
  }
}

final subscriptionControllerProvider =
    NotifierProvider<SubscriptionController, SubscriptionState>(
      SubscriptionController.new,
    );
