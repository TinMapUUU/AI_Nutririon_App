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
import '../../../virtual_garden/domain/garden_models.dart';
import '../../../virtual_garden/domain/living_garden_physics.dart';
import '../../domain/dashboard_models.dart';
import '../../domain/home_metrics.dart';
import '../widgets/greenhouse_terrarium_hero.dart';
import '../widgets/macro_progress_card.dart';
import '../widgets/micronutrient_card.dart';
import '../widgets/week_date_strip.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      unawaited(
        ref.read(dashboardControllerProvider.notifier).loadDate(DateTime.now()),
      );
      final auth = ref.read(authControllerProvider);
      final garden = ref.read(gardenControllerProvider);
      if (auth.hasBackendUser &&
          !garden.isLoading &&
          garden.garden.achievements.isEmpty &&
          garden.errorFailure == null) {
        unawaited(ref.read(gardenControllerProvider.notifier).loadGarden());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final auth = ref.watch(authControllerProvider);
    final dashboard = ref.watch(dashboardControllerProvider);
    final sub = ref.watch(subscriptionControllerProvider);
    final gardenView = ref.watch(gardenControllerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final userName = auth.backendUser?.name.trim().isNotEmpty == true
        ? auth.backendUser!.name.trim()
        : '';
    final daypartGreeting = switch (getDaypart(DateTime.now().hour)) {
      Daypart.morning => l10n.homeGreetingMorning,
      Daypart.afternoon => l10n.homeGreetingAfternoon,
      Daypart.evening => l10n.homeGreetingEvening,
    };

    final summary =
        dashboard.summary ??
        DailySummaryModel.empty(
          dashboard.selectedDateIso,
          calorieGoal: auth.backendUser?.profile?.dailyCalorieGoal?.round(),
          proteinGoalG: auth.backendUser?.profile?.dailyProteinGoalG,
          carbsGoalG: auth.backendUser?.profile?.dailyCarbsGoalG,
          fatGoalG: auth.backendUser?.profile?.dailyFatGoalG,
        );
    final calorieGoal =
        summary.calorieGoal?.toDouble() ??
        auth.backendUser?.profile?.dailyCalorieGoal ??
        2000;
    final calorieState = getCalorieState(summary.totalCalories, calorieGoal);
    final proteinGoal =
        summary.proteinGoalG ?? auth.backendUser?.profile?.dailyProteinGoalG;
    final proteinProgress = (proteinGoal != null && proteinGoal > 0)
        ? (summary.totalProteinG / proteinGoal).clamp(0.0, 1.0)
        : 0.0;
    final fiberProgress = (summary.totalFiberG / kDefaultFiberGoalG).clamp(
      0.0,
      1.0,
    );
    final nutritionBalance =
        ((calorieState.progress * 0.45) +
                (proteinProgress * 0.35) +
                (fiberProgress * 0.20))
            .clamp(0.0, 1.0);
    final activeBiome =
        (!sub.isPremium && gardenView.garden.activeTheme.isPremium)
        ? GardenBiome.classic
        : gardenView.garden.activeTheme;
    final vitality = resolveGardenVitality(
      summary: dashboard.summary,
      garden: gardenView.garden,
      claimedOrbsToday: gardenView.claimedRitualOrbIds.length,
    );
    final insightText = _buildHonestInsight(
      calorieState: calorieState,
      proteinG: summary.totalProteinG,
      proteinGoalG: proteinGoal,
      fiberG: summary.totalFiberG,
      l10n: l10n,
    );

    return SafeScreen(
      applyBottomInset: false,
      child: RefreshIndicator(
        color: colors.brandPrimary,
        onRefresh: () =>
            ref.read(dashboardControllerProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            spacing.lg,
            spacing.md,
            spacing.lg,
            spacing.xxl,
          ),
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        userName.isEmpty
                            ? l10n.homeGreeting
                            : '$daypartGreeting, $userName',
                        style: typography.headline,
                      ),
                      SizedBox(height: spacing.xs),
                      Text(l10n.homeGreeting, style: typography.bodyMuted),
                    ],
                  ),
                ),
                if (!sub.isPremium)
                  Padding(
                    padding: EdgeInsets.only(top: spacing.xs, right: 2),
                    child: InkWell(
                      key: const ValueKey<String>('home_upgrade_pill'),
                      borderRadius: BorderRadius.circular(spacing.radiusPill),
                      onTap: () => context.push(RoutePaths.paywall),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: spacing.sm,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.brandAccent,
                          borderRadius: BorderRadius.circular(
                            spacing.radiusPill,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.workspace_premium_rounded,
                              size: 13,
                              color: colors.onBrandAccent,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              l10n.homeUpgradePill,
                              style: typography.caption.copyWith(
                                color: colors.onBrandAccent,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                IconButton(
                  key: const ValueKey<String>('toggle_locale_button'),
                  tooltip: l10n.actionSwitchLanguage,
                  onPressed: () => ref.read(localeProvider.notifier).toggle(),
                  icon: Icon(
                    Icons.translate_rounded,
                    color: colors.textSecondary,
                  ),
                ),
                IconButton(
                  key: const ValueKey<String>('toggle_theme_button'),
                  tooltip: l10n.actionSwitchTheme,
                  onPressed: () =>
                      ref.read(themeModeProvider.notifier).toggle(),
                  icon: Icon(
                    isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
            SizedBox(height: spacing.md),
            WeekDateStrip(
              selectedDateIso: dashboard.selectedDateIso,
              onSelectDate: (date) {
                unawaited(
                  ref.read(dashboardControllerProvider.notifier).loadDate(date),
                );
              },
            ),
            SizedBox(height: spacing.lg),
            if (dashboard.isFromCache) ...<Widget>[
              _StatusStrip(
                icon: Icons.cloud_off_outlined,
                message: l10n.homeCacheNotice,
                color: colors.warning,
              ),
              SizedBox(height: spacing.md),
            ],
            if (dashboard.errorFailure != null &&
                dashboard.summary == null) ...<Widget>[
              GreenhouseCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(l10n.errorNetwork, style: typography.body),
                    SizedBox(height: spacing.md),
                    GreenhouseButton(
                      label: l10n.actionRetry,
                      expanded: false,
                      onPressed: () => ref
                          .read(dashboardControllerProvider.notifier)
                          .refresh(),
                    ),
                  ],
                ),
              ),
              SizedBox(height: spacing.lg),
            ],
            if (dashboard.isLoading && dashboard.summary == null) ...<Widget>[
              const GreenhouseSkeleton(height: 220),
              SizedBox(height: spacing.lg),
              const GreenhouseSkeleton(height: 150),
              SizedBox(height: spacing.lg),
              const GreenhouseSkeleton(height: 132),
            ] else ...<Widget>[
              GreenhouseTerrariumHero(
                calorieState: calorieState,
                nutritionBalanceProgress: nutritionBalance,
                gardenStage: gardenView.garden.growthStage,
                gardenBiome: activeBiome,
                vitality: vitality,
                onTapGarden: () => context.go(RoutePaths.garden),
              ),
              SizedBox(height: spacing.md),
              Container(
                key: const ValueKey<String>('greenhouse_insight_card'),
                padding: EdgeInsets.all(spacing.md),
                decoration: BoxDecoration(
                  color: colors.surfaceCard,
                  borderRadius: BorderRadius.circular(spacing.radiusMd),
                  border: Border.all(
                    color: calorieState.isOverTarget
                        ? colors.warning
                        : colors.brandPrimary,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.spa_outlined,
                      size: 18,
                      color: calorieState.isOverTarget
                          ? colors.warning
                          : colors.brandPrimary,
                    ),
                    SizedBox(width: spacing.sm),
                    Expanded(
                      child: Text(
                        insightText,
                        style: typography.bodyMuted.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: spacing.lg),
              MacroProgressCard(
                proteinG: summary.totalProteinG,
                carbsG: summary.totalCarbsG,
                fatG: summary.totalFatG,
                proteinGoalG: proteinGoal,
                carbsGoalG:
                    summary.carbsGoalG ??
                    auth.backendUser?.profile?.dailyCarbsGoalG,
                fatGoalG:
                    summary.fatGoalG ??
                    auth.backendUser?.profile?.dailyFatGoalG,
              ),
              SizedBox(height: spacing.lg),
              MicronutrientCard(
                summary: summary,
                isPremium: sub.isPremium,
                onUnlockPremium: () => context.push(RoutePaths.paywall),
              ),
              SizedBox(height: spacing.lg),
              _MealSummaryCard(summary: summary),
              SizedBox(height: spacing.lg),
              _QuickActionsCard(
                onScan: () => context.go(RoutePaths.scan),
                onDiary: () => context.go(RoutePaths.diary),
                onRecipes: () => context.push(RoutePaths.recipes),
                onInsights: () => context.push(RoutePaths.nutritionInsights),
                onCoach: () => context.push(RoutePaths.aiCoach),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _buildHonestInsight({
    required CalorieState calorieState,
    required double proteinG,
    required int? proteinGoalG,
    required double fiberG,
    required AppLocalizations l10n,
  }) {
    if (calorieState.isOverTarget && calorieState.remaining != null) {
      return l10n.ghInsightOver(calorieState.remaining!.abs().round());
    }
    if (proteinGoalG != null && proteinGoalG > 0) {
      final gap = (proteinGoalG - proteinG).round();
      if (gap >= 15) {
        return l10n.ghInsightProteinGap(gap);
      }
    }
    final fiberGap = (kDefaultFiberGoalG - fiberG).round();
    if (fiberGap >= 8) {
      return l10n.ghInsightFiberGap(fiberGap);
    }
    return l10n.ghInsightBalanced;
  }
}

class _StatusStrip extends StatelessWidget {
  const _StatusStrip({
    required this.icon,
    required this.message,
    required this.color,
  });

  final IconData icon;
  final String message;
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
        border: Border.all(color: color),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 16, color: color),
          SizedBox(width: spacing.sm),
          Expanded(
            child: Text(
              message,
              style: typography.caption.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _MealSummaryCard extends StatelessWidget {
  const _MealSummaryCard({required this.summary});

  final DailySummaryModel summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    final meals = <(MealType, String, IconData)>[
      (MealType.breakfast, l10n.mealBreakfast, Icons.free_breakfast_outlined),
      (MealType.lunch, l10n.mealLunch, Icons.lunch_dining_outlined),
      (MealType.dinner, l10n.mealDinner, Icons.dinner_dining_outlined),
      (MealType.snack, l10n.mealSnack, Icons.cookie_outlined),
    ];

    return GreenhouseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l10n.homeMealsTitle, style: typography.title),
          SizedBox(height: spacing.md),
          for (var i = 0; i < meals.length; i++) ...<Widget>[
            Builder(
              builder: (context) {
                final (type, label, icon) = meals[i];
                final entries = summary.logs
                    .where((entry) => entry.mealType == type)
                    .toList(growable: false);
                final kcal = summary.caloriesForMeal(type).round();
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: spacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(icon, size: 20, color: colors.brandPrimary),
                          SizedBox(width: spacing.md),
                          Expanded(child: Text(label, style: typography.label)),
                          Text(
                            entries.isEmpty ? '—' : '$kcal kcal',
                            style: typography.metricSmall,
                          ),
                        ],
                      ),
                      if (entries.isEmpty)
                        Padding(
                          padding: EdgeInsets.only(
                            left: 20 + spacing.md,
                            top: 2,
                          ),
                          child: Text(
                            l10n.homeMealEmpty,
                            style: typography.caption,
                          ),
                        )
                      else
                        for (final entry in entries)
                          Padding(
                            padding: EdgeInsets.only(
                              left: 20 + spacing.md,
                              top: spacing.xs,
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    entry.displayName?.trim().isNotEmpty == true
                                        ? entry.displayName!.trim()
                                        : label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: typography.body.copyWith(
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'P${entry.proteinTotalG.round()} · C${entry.carbsTotalG.round()} · F${entry.fatTotalG.round()}',
                                  style: typography.caption.copyWith(
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                    ],
                  ),
                );
              },
            ),
            if (i < meals.length - 1) Divider(color: colors.borderSubtle),
          ],
        ],
      ),
    );
  }
}

class _QuickActionsCard extends StatelessWidget {
  const _QuickActionsCard({
    required this.onScan,
    required this.onDiary,
    required this.onRecipes,
    required this.onInsights,
    required this.onCoach,
  });

  final VoidCallback onScan;
  final VoidCallback onDiary;
  final VoidCallback onRecipes;
  final VoidCallback onInsights;
  final VoidCallback onCoach;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    return GreenhouseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l10n.homeQuickActionsTitle, style: typography.title),
          SizedBox(height: spacing.md),
          Wrap(
            spacing: spacing.sm,
            runSpacing: spacing.sm,
            children: <Widget>[
              GreenhouseButton(
                key: const ValueKey<String>('home_quick_scan'),
                label: l10n.homeQuickScan,
                icon: Icons.camera_alt_outlined,
                expanded: false,
                onPressed: onScan,
              ),
              GreenhouseButton(
                key: const ValueKey<String>('home_quick_diary'),
                label: l10n.homeQuickDiary,
                icon: Icons.book_outlined,
                variant: GreenhouseButtonVariant.secondary,
                expanded: false,
                onPressed: onDiary,
              ),
              GreenhouseButton(
                key: const ValueKey<String>('home_quick_recipes'),
                label: l10n.recipesTitle,
                icon: Icons.menu_book_outlined,
                variant: GreenhouseButtonVariant.secondary,
                expanded: false,
                onPressed: onRecipes,
              ),
              GreenhouseButton(
                key: const ValueKey<String>('home_quick_insights'),
                label: l10n.insightsShortTitle,
                icon: Icons.show_chart_rounded,
                variant: GreenhouseButtonVariant.secondary,
                expanded: false,
                onPressed: onInsights,
              ),
              GreenhouseButton(
                key: const ValueKey<String>('home_quick_coach'),
                label: l10n.coachTitle,
                icon: Icons.psychology_outlined,
                variant: GreenhouseButtonVariant.accent,
                expanded: false,
                onPressed: onCoach,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
