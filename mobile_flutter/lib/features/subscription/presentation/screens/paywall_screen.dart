import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/greenhouse_colors.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../../../shared/widgets/safe_screen.dart';
import '../../domain/purchase_policy.dart';
import '../../domain/subscription_models.dart';

class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key});

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  SubscriptionPlanId _selectedPlan = SubscriptionPlanId.premiumAnnual;
  String? _statusMessage;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      final sub = ref.read(subscriptionControllerProvider);
      if (!sub.isInitialized) {
        unawaited(ref.read(subscriptionControllerProvider.notifier).refresh());
      }
    });
  }

  Future<void> _handlePurchase(StoreOfferPackage selectedOffer) async {
    final l10n = AppLocalizations.of(context);
    final ok = await ref
        .read(subscriptionControllerProvider.notifier)
        .purchase(selectedOffer);
    if (!mounted) return;
    setState(() {
      _statusMessage = ok
          ? l10n.paywallPurchaseSuccess
          : l10n.paywallPurchaseFailed;
      _statusIsError = !ok;
    });
  }

  Future<void> _handleRestore() async {
    final l10n = AppLocalizations.of(context);
    final ok = await ref
        .read(subscriptionControllerProvider.notifier)
        .restore();
    if (!mounted) return;
    setState(() {
      _statusMessage = ok
          ? l10n.paywallRestoreSuccess
          : l10n.paywallRestoreNone;
      _statusIsError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final sub = ref.watch(subscriptionControllerProvider);
    final dark = GreenhouseColors.dark;

    final offers = sub.packages;
    final selectedOffer = offers.firstWhere(
      (pkg) => pkg.planId == _selectedPlan,
      orElse: () => offers.first,
    );
    final isEligible = canStartPurchase(sub.guardState);

    final activePlanLabel = switch (sub.activePlanId) {
      SubscriptionPlanId.premiumLifetime => l10n.paywallPlanLifetime,
      SubscriptionPlanId.premiumAnnual => l10n.paywallPlanAnnual,
      _ => l10n.paywallPlanMonthly,
    };

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeScreen(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            spacing.lg,
            spacing.sm,
            spacing.lg,
            spacing.xxl,
          ),
          children: <Widget>[
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                key: const ValueKey<String>('paywall_close_button'),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/home');
                  }
                },
                icon: Icon(Icons.close_rounded, color: colors.textPrimary),
              ),
            ),
            Container(
              padding: EdgeInsets.all(spacing.xl),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[Color(0xFF0E1B14), Color(0xFF1C6B42)],
                ),
                borderRadius: BorderRadius.circular(spacing.radiusXl),
                border: Border.all(color: const Color(0xFF397057)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: spacing.md,
                      vertical: spacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: dark.brandAccent,
                      borderRadius: BorderRadius.circular(spacing.radiusPill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.workspace_premium_rounded,
                          size: 14,
                          color: dark.onBrandAccent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'MUPY PRO',
                          style: typography.caption.copyWith(
                            color: dark.onBrandAccent,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: spacing.md),
                  Text(
                    l10n.paywallTitle,
                    style: typography.display.copyWith(color: dark.textPrimary),
                  ),
                  SizedBox(height: spacing.xs),
                  Text(
                    l10n.paywallSubtitle,
                    style: typography.body.copyWith(color: dark.textSecondary),
                  ),
                ],
              ),
            ),
            SizedBox(height: spacing.lg),
            if (sub.guardState == PurchaseGuardState.active) ...<Widget>[
              _PaywallBanner(
                key: const ValueKey<String>('paywall_active_banner'),
                icon: Icons.verified_rounded,
                message: l10n.paywallActiveBanner(activePlanLabel),
                borderColor: colors.brandPrimary,
              ),
              SizedBox(height: spacing.md),
            ] else if (sub.guardState ==
                PurchaseGuardState.unknown) ...<Widget>[
              _PaywallBanner(
                key: const ValueKey<String>('paywall_unknown_banner'),
                icon: Icons.shield_outlined,
                message: l10n.paywallUnknownGuardBanner,
                borderColor: colors.warning,
              ),
              SizedBox(height: spacing.md),
            ],
            if (_statusMessage != null) ...<Widget>[
              _PaywallBanner(
                icon: _statusIsError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                message: _statusMessage!,
                borderColor: _statusIsError
                    ? colors.error
                    : colors.brandPrimary,
              ),
              SizedBox(height: spacing.md),
            ],
            GreenhouseCard(
              child: Column(
                children: <Widget>[
                  _BenefitRow(
                    icon: Icons.document_scanner_rounded,
                    title: l10n.paywallBenefitScansTitle,
                    subtitle: l10n.paywallBenefitScansSub,
                  ),
                  Divider(color: colors.borderSubtle),
                  _BenefitRow(
                    icon: Icons.biotech_rounded,
                    title: l10n.paywallBenefitMicroTitle,
                    subtitle: l10n.paywallBenefitMicroSub,
                  ),
                  Divider(color: colors.borderSubtle),
                  _BenefitRow(
                    icon: Icons.park_rounded,
                    title: l10n.paywallBenefitGardenTitle,
                    subtitle: l10n.paywallBenefitGardenSub,
                  ),
                  Divider(color: colors.borderSubtle),
                  _BenefitRow(
                    icon: Icons.menu_book_rounded,
                    title: l10n.paywallBenefitRecipesTitle,
                    subtitle: l10n.paywallBenefitRecipesSub,
                  ),
                  Divider(color: colors.borderSubtle),
                  _BenefitRow(
                    icon: Icons.auto_awesome_rounded,
                    title: l10n.paywallBenefitCoachTitle,
                    subtitle: l10n.paywallBenefitCoachSub,
                  ),
                ],
              ),
            ),
            SizedBox(height: spacing.lg),
            for (final offer in offers) ...<Widget>[
              _PlanCard(
                key: ValueKey<String>('paywall_plan_${offer.planId.wireValue}'),
                offer: offer,
                selected: offer.planId == _selectedPlan,
                locked: !isEligible,
                recommended: offer.planId == SubscriptionPlanId.premiumAnnual,
                onTap: isEligible
                    ? () => setState(() => _selectedPlan = offer.planId)
                    : null,
              ),
              SizedBox(height: spacing.sm),
            ],
            SizedBox(height: spacing.md),
            GreenhouseButton(
              key: const ValueKey<String>('paywall_primary_cta'),
              label: sub.guardState == PurchaseGuardState.active
                  ? l10n.paywallCtaManage
                  : l10n.paywallCtaSubscribe,
              isLoading: sub.isPurchasing,
              onPressed: !isEligible || sub.isPurchasing
                  ? null
                  : () => unawaited(_handlePurchase(selectedOffer)),
            ),
            SizedBox(height: spacing.sm),
            Center(
              child: TextButton(
                key: const ValueKey<String>('paywall_restore_button'),
                onPressed: sub.isPurchasing
                    ? null
                    : () => unawaited(_handleRestore()),
                child: Text(
                  l10n.paywallCtaRestore,
                  style: typography.label.copyWith(color: colors.brandPrimary),
                ),
              ),
            ),
            SizedBox(height: spacing.xs),
            Text(
              l10n.paywallLegalNote,
              textAlign: TextAlign.center,
              style: typography.caption,
            ),
          ],
        ),
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: spacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: colors.brandPrimary),
          SizedBox(width: spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: typography.label),
                const SizedBox(height: 2),
                Text(subtitle, style: typography.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.offer,
    required this.selected,
    required this.locked,
    required this.recommended,
    super.key,
    this.onTap,
  });

  final StoreOfferPackage offer;
  final bool selected;
  final bool locked;
  final bool recommended;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    final (title, period) = switch (offer.planId) {
      SubscriptionPlanId.premiumAnnual => (
        l10n.paywallPlanAnnual,
        l10n.paywallPeriodAnnual,
      ),
      SubscriptionPlanId.premiumMonthly => (
        l10n.paywallPlanMonthly,
        l10n.paywallPeriodMonthly,
      ),
      SubscriptionPlanId.premiumLifetime => (
        l10n.paywallPlanLifetime,
        l10n.paywallPeriodLifetime,
      ),
    };

    return Opacity(
      opacity: locked ? 0.65 : 1.0,
      child: InkWell(
        borderRadius: BorderRadius.circular(spacing.radiusLg),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(spacing.lg),
          decoration: BoxDecoration(
            color: selected ? colors.surfaceElevated : colors.surfaceCard,
            borderRadius: BorderRadius.circular(spacing.radiusLg),
            border: Border.all(
              color: selected ? colors.brandPrimary : colors.borderSubtle,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? colors.brandPrimary : colors.textSecondary,
              ),
              SizedBox(width: spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: spacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(title, style: typography.title),
                        if (recommended)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.brandAccent,
                              borderRadius: BorderRadius.circular(
                                spacing.radiusPill,
                              ),
                            ),
                            child: Text(
                              l10n.paywallBadgeRecommended,
                              style: typography.caption.copyWith(
                                color: colors.onBrandAccent,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(period, style: typography.caption),
                  ],
                ),
              ),
              Text(
                offer.priceString,
                style: typography.metricSmall.copyWith(
                  color: colors.brandPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaywallBanner extends StatelessWidget {
  const _PaywallBanner({
    required this.icon,
    required this.message,
    required this.borderColor,
    super.key,
  });

  final IconData icon;
  final String message;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    return Container(
      padding: EdgeInsets.all(spacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(spacing.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: borderColor),
          SizedBox(width: spacing.sm),
          Expanded(
            child: Text(
              message,
              style: typography.bodyMuted.copyWith(color: colors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
