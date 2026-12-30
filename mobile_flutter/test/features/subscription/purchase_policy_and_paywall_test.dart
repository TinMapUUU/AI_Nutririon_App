import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mupy/core/l10n/generated/app_localizations.dart';
import 'package:mupy/core/providers/app_providers.dart';
import 'package:mupy/core/theme/app_theme.dart';
import 'package:mupy/features/subscription/data/revenuecat_adapter.dart';
import 'package:mupy/features/subscription/domain/purchase_policy.dart';
import 'package:mupy/features/subscription/domain/subscription_models.dart';
import 'package:mupy/features/subscription/presentation/screens/paywall_screen.dart';

class _SubOverride extends SubscriptionController {
  _SubOverride(this._initial);
  final SubscriptionState _initial;

  @override
  SubscriptionState build() => _initial;

  @override
  Future<void> refresh() async {}

  @override
  Future<bool> purchase(StoreOfferPackage offer) async {
    state = state.copyWith(
      isPremium: true,
      activePlanId: offer.planId,
      guardState: PurchaseGuardState.active,
    );
    return true;
  }
}

void main() {
  group('resolvePlanFromId & fail-closed purchase guard', () {
    test('resolves all 3 RevenueCat aliases and rejects unknown/ambiguous', () {
      expect(
        resolvePlanFromId('mupy_premium:monthly'),
        SubscriptionPlanId.premiumMonthly,
      );
      expect(
        resolvePlanFromId('mupy_premium:annual'),
        SubscriptionPlanId.premiumAnnual,
      );
      expect(
        resolvePlanFromId('mupy_premium_lifetime'),
        SubscriptionPlanId.premiumLifetime,
      );
      expect(resolvePlanFromId('unknown_sku'), isNull);
      expect(
        resolvePlanFromId(
          'shared_sku',
          extraMonthlyAliases: const <String>{'shared_sku'},
          extraAnnualAliases: const <String>{'shared_sku'},
        ),
        isNull,
      );
    });

    test('priority lifetime > annual > monthly and fail-closed guard', () {
      expect(
        pickHighestPriorityPlan(const <SubscriptionPlanId>[
          SubscriptionPlanId.premiumMonthly,
          SubscriptionPlanId.premiumAnnual,
        ]),
        SubscriptionPlanId.premiumAnnual,
      );
      expect(
        pickHighestPriorityPlan(const <SubscriptionPlanId>[
          SubscriptionPlanId.premiumAnnual,
          SubscriptionPlanId.premiumLifetime,
        ]),
        SubscriptionPlanId.premiumLifetime,
      );

      expect(
        evaluatePurchaseGuard(
          entitlementVerified: false,
          isPremium: false,
          hasStoreError: false,
        ),
        PurchaseGuardState.unknown,
      );
      expect(
        evaluatePurchaseGuard(
          entitlementVerified: true,
          isPremium: true,
          hasStoreError: false,
        ),
        PurchaseGuardState.active,
      );
      expect(
        evaluatePurchaseGuard(
          entitlementVerified: true,
          isPremium: false,
          hasStoreError: false,
        ),
        PurchaseGuardState.eligible,
      );
      expect(canStartPurchase(PurchaseGuardState.unknown), isFalse);
      expect(canStartPurchase(PurchaseGuardState.active), isFalse);
      expect(canStartPurchase(PurchaseGuardState.eligible), isTrue);
    });
  });

  group('PaywallScreen widget tests', () {
    testWidgets('shows 3 plans and locks purchase when guardState is unknown', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            subscriptionControllerProvider.overrideWith(
              () => _SubOverride(
                const SubscriptionState(
                  isInitialized: true,
                  guardState: PurchaseGuardState.unknown,
                  packages: kFallbackPreviewOffers,
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: GreenhouseTheme.light(),
            locale: const Locale('vi'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const PaywallScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('paywall_unknown_banner')),
        findsOneWidget,
      );
      final ctaFinder = find.byKey(
        const ValueKey<String>('paywall_primary_cta'),
      );
      await tester.scrollUntilVisible(
        ctaFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      final btn = tester.widget<FilledButton>(
        find.descendant(of: ctaFinder, matching: find.byType(FilledButton)),
      );
      expect(btn.onPressed, isNull);
    });

    testWidgets('shows active banner when user is already Premium', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            subscriptionControllerProvider.overrideWith(
              () => _SubOverride(
                const SubscriptionState(
                  isInitialized: true,
                  isPremium: true,
                  activePlanId: SubscriptionPlanId.premiumAnnual,
                  guardState: PurchaseGuardState.active,
                  packages: kFallbackPreviewOffers,
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: GreenhouseTheme.light(),
            locale: const Locale('vi'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const PaywallScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('paywall_active_banner')),
        findsOneWidget,
      );
    });
  });
}
