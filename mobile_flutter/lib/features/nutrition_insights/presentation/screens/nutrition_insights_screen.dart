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
import '../../../../shared/widgets/skeleton.dart';
import '../../domain/insights_models.dart';
import '../widgets/calories_trend_chart.dart';
import '../widgets/macro_trend_chart.dart';

class NutritionInsightsScreen extends ConsumerStatefulWidget {
  const NutritionInsightsScreen({super.key});

  @override
  ConsumerState<NutritionInsightsScreen> createState() =>
      _NutritionInsightsScreenState();
}

class _NutritionInsightsScreenState
    extends ConsumerState<NutritionInsightsScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      unawaited(ref.read(insightsControllerProvider.notifier).load());
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(
      subscriptionControllerProvider.select((s) => s.isPremium),
      (previous, next) {
        if (previous != null && previous != next) {
          unawaited(ref.read(insightsControllerProvider.notifier).load());
        }
      },
    );
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final state = ref.watch(insightsControllerProvider);
    final isPremium = ref.watch(subscriptionControllerProvider).isPremium;
    final controller = ref.read(insightsControllerProvider.notifier);
    final trends = state.trends;
    final report = state.weeklyReport;

    return SafeScreen(
      applyBottomInset: false,
      appBar: AppBar(
        title: Text(l10n.insightsTitle, style: typography.headline),
      ),
      child: RefreshIndicator(
        color: colors.brandPrimary,
        onRefresh: () => controller.load(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            spacing.lg,
            spacing.sm,
            spacing.lg,
            spacing.xxl,
          ),
          children: <Widget>[
            Wrap(
              spacing: spacing.xs,
              runSpacing: spacing.xs,
              children: <Widget>[
                for (final range in InsightsRange.values)
                  ChoiceChip(
                    key: ValueKey<String>('insights_range_${range.days}'),
                    label: Text(
                      range.isPremium && !isPremium
                          ? '${l10n.insightsRangeDays(range.days)} (PRO)'
                          : l10n.insightsRangeDays(range.days),
                    ),
                    selected: state.selectedRange == range,
                    onSelected: (_) => controller.load(range: range),
                  ),
              ],
            ),
            SizedBox(height: spacing.md),
            if (state.isPremiumLocked) ...<Widget>[
              GreenhouseCard(
                key: const ValueKey<String>('insights_premium_lock_card'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 36,
                      color: colors.brandPrimary,
                    ),
                    SizedBox(height: spacing.sm),
                    Text(
                      l10n.insightsPremiumLockTitle(state.selectedRange.days),
                      textAlign: TextAlign.center,
                      style: typography.title,
                    ),
                    SizedBox(height: spacing.xs),
                    Text(
                      l10n.insightsPremiumLockBody,
                      textAlign: TextAlign.center,
                      style: typography.bodyMuted,
                    ),
                    SizedBox(height: spacing.md),
                    GreenhouseButton(
                      key: const ValueKey<String>('insights_unlock_btn'),
                      label: l10n.microUnlockCta,
                      variant: GreenhouseButtonVariant.accent,
                      onPressed: () => context.push(RoutePaths.paywall),
                    ),
                  ],
                ),
              ),
            ] else if (state.isLoading && trends == null) ...<Widget>[
              const GreenhouseSkeleton(height: 110),
              SizedBox(height: spacing.md),
              const GreenhouseSkeleton(height: 230),
              SizedBox(height: spacing.md),
              const GreenhouseSkeleton(height: 230),
            ] else if (trends != null) ...<Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: _KpiTile(
                      label: l10n.insightsAvgCalories,
                      value: '${trends.avgCalories.round()} kcal',
                      color: colors.brandPrimary,
                    ),
                  ),
                  SizedBox(width: spacing.sm),
                  Expanded(
                    child: _KpiTile(
                      label: l10n.insightsGoalHitRate,
                      value: '${trends.goalHitDays}/${trends.loggedDaysCount}',
                      color: colors.brandPrimary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: spacing.sm),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _KpiTile(
                      label: 'Protein',
                      value: '${trends.avgProteinG.round()} g',
                      color: colors.macroProtein,
                    ),
                  ),
                  SizedBox(width: spacing.xs),
                  Expanded(
                    child: _KpiTile(
                      label: 'Carbs',
                      value: '${trends.avgCarbsG.round()} g',
                      color: colors.macroCarbs,
                    ),
                  ),
                  SizedBox(width: spacing.xs),
                  Expanded(
                    child: _KpiTile(
                      label: 'Fat',
                      value: '${trends.avgFatG.round()} g',
                      color: colors.macroFat,
                    ),
                  ),
                ],
              ),
              SizedBox(height: spacing.md),
              GreenhouseCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      l10n.insightsCaloriesChartTitle,
                      style: typography.title,
                    ),
                    SizedBox(height: spacing.xs),
                    Text(
                      l10n.insightsCaloriesChartQuestion,
                      style: typography.caption,
                    ),
                    SizedBox(height: spacing.md),
                    CaloriesTrendChart(trends: trends),
                  ],
                ),
              ),
              SizedBox(height: spacing.md),
              GreenhouseCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(l10n.insightsMacroChartTitle, style: typography.title),
                    SizedBox(height: spacing.xs),
                    Wrap(
                      spacing: spacing.md,
                      children: <Widget>[
                        _LegendDot(
                          label: 'Protein',
                          color: colors.macroProtein,
                        ),
                        _LegendDot(label: 'Carbs', color: colors.macroCarbs),
                        _LegendDot(label: 'Fat', color: colors.macroFat),
                      ],
                    ),
                    SizedBox(height: spacing.md),
                    MacroTrendChart(trends: trends),
                  ],
                ),
              ),
              if (report != null) ...<Widget>[
                SizedBox(height: spacing.md),
                GreenhouseCard(
                  key: const ValueKey<String>('insights_weekly_report_card'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        l10n.insightsWeeklyReportTitle,
                        style: typography.title,
                      ),
                      SizedBox(height: spacing.xs),
                      Text(
                        '${l10n.microFiberShort}: ${report.averageFiberG.toStringAsFixed(1)} g / ngày · ${l10n.insightsMicroCoverage((report.micronutrientCoverageRatio * 100).round())}',
                        style: typography.body.copyWith(
                          color: colors.macroFiber,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(report.note, style: typography.caption),
                    ],
                  ),
                ),
              ],
            ] else if (state.errorFailure != null)
              GreenhouseCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(l10n.errorNetwork, style: typography.body),
                    SizedBox(height: spacing.md),
                    GreenhouseButton(
                      label: l10n.actionRetry,
                      onPressed: () => controller.load(),
                    ),
                  ],
                ),
              ),
            SizedBox(height: spacing.lg),
            GreenhouseButton(
              key: const ValueKey<String>('insights_open_coach_btn'),
              label: l10n.coachOpenCta,
              icon: Icons.psychology_outlined,
              variant: GreenhouseButtonVariant.accent,
              onPressed: () => context.push(RoutePaths.aiCoach),
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final typography = context.ghTypography;
    return GreenhouseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: typography.caption.copyWith(color: color)),
          const SizedBox(height: 4),
          Text(value, style: typography.metricSmall),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final typography = context.ghTypography;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: typography.caption),
      ],
    );
  }
}
