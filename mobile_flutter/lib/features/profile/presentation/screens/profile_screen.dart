import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';
import '../../../../shared/widgets/safe_screen.dart';
import '../../../subscription/domain/subscription_models.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final auth = ref.watch(authControllerProvider);
    final sub = ref.watch(subscriptionControllerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locale = ref.watch(localeProvider);

    final user = auth.backendUser;
    final profile = user?.profile;
    final usage =
        sub.usage ??
        (sub.isPremium
            ? UsageSummarySnapshot.defaultPremium
            : UsageSummarySnapshot.defaultFree);

    return SafeScreen(
      applyBottomInset: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          spacing.lg,
          spacing.md,
          spacing.lg,
          spacing.xxl,
        ),
        children: <Widget>[
          Text(l10n.profileTitle, style: typography.display),
          SizedBox(height: spacing.md),
          GreenhouseCard(
            child: Row(
              children: <Widget>[
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: colors.brandPrimary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.person_rounded,
                    color: colors.onBrandPrimary,
                    size: 28,
                  ),
                ),
                SizedBox(width: spacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        user?.name.isNotEmpty == true ? user!.name : 'Mupy',
                        style: typography.title,
                      ),
                      if (user?.email != null)
                        Text(user!.email, style: typography.bodyMuted),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: spacing.lg),
          GreenhouseCard(
            key: const ValueKey<String>('profile_plan_card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.profilePlanTitle,
                        style: typography.title,
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: spacing.md,
                        vertical: spacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: sub.isPremium
                            ? colors.brandAccent
                            : colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(spacing.radiusPill),
                        border: Border.all(
                          color: sub.isPremium
                              ? colors.brandAccent
                              : colors.borderSubtle,
                        ),
                      ),
                      child: Text(
                        sub.isPremium
                            ? l10n.profilePlanPremium
                            : l10n.profilePlanFree,
                        style: typography.caption.copyWith(
                          color: sub.isPremium
                              ? colors.onBrandAccent
                              : colors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: spacing.md),
                _QuotaBarRow(
                  label: l10n.profileQuotaScan,
                  quota: usage.nutritionScan,
                ),
                SizedBox(height: spacing.md),
                _QuotaBarRow(
                  label: l10n.profileQuotaRecipe,
                  quota: usage.recipeAi,
                ),
                SizedBox(height: spacing.lg),
                GreenhouseButton(
                  key: const ValueKey<String>('profile_open_paywall_button'),
                  label: sub.isPremium
                      ? l10n.profileManagePlanCta
                      : l10n.profileComparePlansCta,
                  variant: sub.isPremium
                      ? GreenhouseButtonVariant.secondary
                      : GreenhouseButtonVariant.accent,
                  onPressed: () => context.push(RoutePaths.paywall),
                ),
              ],
            ),
          ),
          SizedBox(height: spacing.lg),
          GreenhouseCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(l10n.profileGoalsTitle, style: typography.title),
                SizedBox(height: spacing.md),
                Wrap(
                  spacing: spacing.sm,
                  runSpacing: spacing.sm,
                  children: <Widget>[
                    _GoalChip(
                      label: 'Calories',
                      value:
                          '${profile?.dailyCalorieGoal?.round() ?? 2000} kcal',
                      color: colors.brandPrimary,
                    ),
                    _GoalChip(
                      label: l10n.homeMacroProtein,
                      value: '${profile?.dailyProteinGoalG ?? 135} g',
                      color: colors.macroProtein,
                    ),
                    _GoalChip(
                      label: l10n.homeMacroCarbs,
                      value: '${profile?.dailyCarbsGoalG ?? 220} g',
                      color: colors.macroCarbs,
                    ),
                    _GoalChip(
                      label: l10n.homeMacroFat,
                      value: '${profile?.dailyFatGoalG ?? 65} g',
                      color: colors.macroFat,
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: spacing.lg),
          GreenhouseCard(
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(l10n.insightsTitle, style: typography.title),
                  SizedBox(height: spacing.xs),
                  ListTile(
                    key: const ValueKey<String>('profile_open_insights'),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.show_chart_rounded,
                      color: colors.brandPrimary,
                    ),
                    title: Text(l10n.insightsTitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(RoutePaths.nutritionInsights),
                  ),
                  ListTile(
                    key: const ValueKey<String>('profile_open_coach'),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.psychology_outlined,
                      color: colors.brandPrimary,
                    ),
                    title: Text(l10n.coachTitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(RoutePaths.aiCoach),
                  ),
                  ListTile(
                    key: const ValueKey<String>('profile_open_3d'),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.view_in_ar_rounded,
                      color: colors.brandPrimary,
                    ),
                    title: Text(l10n.profileExplore3dTile),
                    subtitle: Text(
                      l10n.profileExplore3dSubtitle,
                      style: typography.caption,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(RoutePaths.food3dViewer),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: spacing.lg),
          GreenhouseCard(
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    l10n.profilePreferencesSectionTitle,
                    style: typography.title,
                  ),
                  SizedBox(height: spacing.xs),
                  ListTile(
                    key: const ValueKey<String>('profile_open_preferences'),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.tune_rounded,
                      color: colors.brandPrimary,
                    ),
                    title: Text(l10n.profilePersonalizationTile),
                    subtitle: Text(
                      l10n.profilePersonalizationSubtitle,
                      style: typography.caption,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(RoutePaths.preferences),
                  ),
                  ListTile(
                    key: const ValueKey<String>('profile_open_settings'),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.shield_outlined,
                      color: colors.brandPrimary,
                    ),
                    title: Text(l10n.profileSettingsTile),
                    subtitle: Text(
                      l10n.profileSettingsSubtitle,
                      style: typography.caption,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(RoutePaths.settings),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: spacing.lg),
          GreenhouseCard(
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(l10n.profilePreferencesTitle, style: typography.title),
                  SizedBox(height: spacing.sm),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      isDark
                          ? Icons.dark_mode_outlined
                          : Icons.light_mode_outlined,
                      color: colors.brandPrimary,
                    ),
                    title: Text(l10n.actionSwitchTheme),
                    trailing: Switch(
                      value: isDark,
                      onChanged: (_) =>
                          ref.read(themeModeProvider.notifier).toggle(),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.translate_rounded,
                      color: colors.brandPrimary,
                    ),
                    title: Text(l10n.actionSwitchLanguage),
                    trailing: Text(
                      locale.languageCode.toUpperCase(),
                      style: typography.label.copyWith(
                        color: colors.brandPrimary,
                      ),
                    ),
                    onTap: () => ref.read(localeProvider.notifier).toggle(),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: spacing.lg),
          GreenhouseButton(
            label: l10n.actionSignOut,
            variant: GreenhouseButtonVariant.secondary,
            onPressed: () =>
                unawaited(ref.read(authControllerProvider.notifier).signOut()),
          ),
        ],
      ),
    );
  }
}

class _QuotaBarRow extends StatelessWidget {
  const _QuotaBarRow({required this.label, required this.quota});

  final String label;
  final QuotaPoolSnapshot quota;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(label, style: typography.label)),
            Text(
              l10n.profileQuotaRemaining(quota.remaining, quota.limit),
              style: typography.caption.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(spacing.radiusPill),
          child: LinearProgressIndicator(
            value: quota.progress,
            minHeight: 7,
            backgroundColor: colors.surfaceElevated,
            valueColor: AlwaysStoppedAnimation<Color>(colors.brandPrimary),
          ),
        ),
      ],
    );
  }
}

class _GoalChip extends StatelessWidget {
  const _GoalChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: spacing.md,
        vertical: spacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(spacing.radiusMd),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(label, style: typography.caption.copyWith(color: color)),
          const SizedBox(height: 2),
          Text(value, style: typography.metricSmall),
        ],
      ),
    );
  }
}
