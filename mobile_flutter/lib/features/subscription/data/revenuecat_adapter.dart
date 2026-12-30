import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../domain/subscription_models.dart';

class StoreCustomerSnapshot {
  const StoreCustomerSnapshot({
    required this.isEntitled,
    this.planId,
    this.productId,
    this.willRenew = true,
    this.expiresAt,
  });

  final bool isEntitled;
  final SubscriptionPlanId? planId;
  final String? productId;
  final bool willRenew;
  final DateTime? expiresAt;
}

abstract interface class BillingAdapter {
  Future<void> configure({required String apiKey, String? appUserId});

  Future<List<StoreOfferPackage>> fetchOfferings();

  Future<StoreCustomerSnapshot> purchasePackage(StoreOfferPackage offer);

  Future<StoreCustomerSnapshot> restorePurchases();
}

/// Default fallback price table displayed only when store offerings cannot load
/// (e.g. local debug/web demo preview before Play/App Store connection).
const List<StoreOfferPackage> kFallbackPreviewOffers = <StoreOfferPackage>[
  StoreOfferPackage(
    planId: SubscriptionPlanId.premiumAnnual,
    productId: 'mupy_premium:annual',
    priceString: '599.000 ₫',
  ),
  StoreOfferPackage(
    planId: SubscriptionPlanId.premiumMonthly,
    productId: 'mupy_premium:monthly',
    priceString: '79.000 ₫',
  ),
  StoreOfferPackage(
    planId: SubscriptionPlanId.premiumLifetime,
    productId: 'mupy_premium_lifetime',
    priceString: '1.299.000 ₫',
  ),
];

/// RevenueCat Flutter SDK adapter (`purchases_flutter ^12.6.2`).
///
/// Guards against Flutter Web (`kIsWeb`) so web builds never invoke missing
/// native platform channels.
class RevenueCatBillingAdapter implements BillingAdapter {
  RevenueCatBillingAdapter({
    this.entitlementId = 'mupy_premium',
    this.extraMonthlyAliases = const <String>{},
    this.extraAnnualAliases = const <String>{},
    this.extraLifetimeAliases = const <String>{},
  });

  final String entitlementId;
  final Set<String> extraMonthlyAliases;
  final Set<String> extraAnnualAliases;
  final Set<String> extraLifetimeAliases;

  bool _configured = false;
  final Map<String, Package> _packageCache = <String, Package>{};

  @override
  Future<void> configure({required String apiKey, String? appUserId}) async {
    if (kIsWeb || apiKey.trim().isEmpty || _configured) return;
    final config = PurchasesConfiguration(apiKey.trim())..appUserID = appUserId;
    await Purchases.configure(config);
    _configured = true;
  }

  @override
  Future<List<StoreOfferPackage>> fetchOfferings() async {
    if (kIsWeb || !_configured) return const <StoreOfferPackage>[];
    final offerings = await Purchases.getOfferings();
    final current = offerings.current;
    if (current == null) return const <StoreOfferPackage>[];

    _packageCache.clear();
    final result = <StoreOfferPackage>[];
    for (final pkg in current.availablePackages) {
      final productId = pkg.storeProduct.identifier;
      final planId = resolvePlanFromId(
        productId,
        extraMonthlyAliases: extraMonthlyAliases,
        extraAnnualAliases: extraAnnualAliases,
        extraLifetimeAliases: extraLifetimeAliases,
      );
      if (planId == null) continue;
      _packageCache[productId] = pkg;
      result.add(
        StoreOfferPackage(
          planId: planId,
          productId: productId,
          priceString: pkg.storeProduct.priceString,
          packageIdentifier: pkg.identifier,
        ),
      );
    }
    return result;
  }

  @override
  Future<StoreCustomerSnapshot> purchasePackage(StoreOfferPackage offer) async {
    if (kIsWeb || !_configured) {
      throw UnsupportedError('Purchases are not available on this platform.');
    }
    final pkg = _packageCache[offer.productId];
    if (pkg == null) {
      throw StateError('Store package not loaded for ${offer.productId}');
    }
    final purchaseResult = await Purchases.purchase(
      PurchaseParams.package(pkg),
    );
    return _snapshotFromCustomerInfo(purchaseResult.customerInfo);
  }

  @override
  Future<StoreCustomerSnapshot> restorePurchases() async {
    if (kIsWeb || !_configured) {
      return const StoreCustomerSnapshot(isEntitled: false);
    }
    final info = await Purchases.restorePurchases();
    return _snapshotFromCustomerInfo(info);
  }

  StoreCustomerSnapshot _snapshotFromCustomerInfo(CustomerInfo info) {
    EntitlementInfo? active = info.entitlements.active[entitlementId];
    if (active == null) {
      for (final candidate in info.entitlements.active.values) {
        final mapped = resolvePlanFromId(
          candidate.productIdentifier,
          extraMonthlyAliases: extraMonthlyAliases,
          extraAnnualAliases: extraAnnualAliases,
          extraLifetimeAliases: extraLifetimeAliases,
        );
        if (mapped != null) {
          active = candidate;
          break;
        }
      }
    }
    if (active == null) {
      return const StoreCustomerSnapshot(isEntitled: false);
    }
    final resolvedPlan = resolvePlanFromId(
      active.productIdentifier,
      extraMonthlyAliases: extraMonthlyAliases,
      extraAnnualAliases: extraAnnualAliases,
      extraLifetimeAliases: extraLifetimeAliases,
    );
    return StoreCustomerSnapshot(
      isEntitled: true,
      planId: resolvedPlan,
      productId: active.productIdentifier,
      willRenew: active.willRenew,
      expiresAt: active.expirationDate != null
          ? DateTime.tryParse(active.expirationDate!)
          : null,
    );
  }
}

class UnconfiguredBillingAdapter implements BillingAdapter {
  const UnconfiguredBillingAdapter();

  @override
  Future<void> configure({required String apiKey, String? appUserId}) async {}

  @override
  Future<List<StoreOfferPackage>> fetchOfferings() async =>
      const <StoreOfferPackage>[];

  @override
  Future<StoreCustomerSnapshot> purchasePackage(
    StoreOfferPackage offer,
  ) async => throw UnsupportedError('Store billing is not configured.');

  @override
  Future<StoreCustomerSnapshot> restorePurchases() async =>
      const StoreCustomerSnapshot(isEntitled: false);
}
