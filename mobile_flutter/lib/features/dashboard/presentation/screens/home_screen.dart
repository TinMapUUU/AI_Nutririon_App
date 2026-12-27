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
import '../../domain/dashboard_models.dart';
import '../../domain/home_metrics.dart';
import '../widgets/calorie_progress_ring.dart';
import '../widgets/macro_progress_card.dart';
import '../widgets/water_tracker_card.dart';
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
    final water =
        dashboard.waterSummary ??
        DailyWaterSummaryModel.empty(
          dashboard.selectedDateIso,
          goalMl: auth.backendUser?.profile?.dailyWaterGoalMl ?? 2000,
        );
    final calorieGoal =
        summary.calorieGoal?.toDouble() ??
        auth.backendUser?.profile?.dailyCalorieGoal ??
        2000;
    final calorieState = getCalorieState(summary.totalCalories, calorieGoal);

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
            SizedBox(height: spacing.lg),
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
              const GreenhouseSkeleton(height: 200),
              SizedBox(height: spacing.lg),
              const GreenhouseSkeleton(height: 150),
              SizedBox(height: spacing.lg),
              const GreenhouseSkeleton(height: 132),
            ] else ...<Widget>[
              GreenhouseCard(
                child: Column(
                  children: <Widget>[
                    Text(l10n.homeCaloriesLabel, style: typography.title),
                    SizedBox(height: spacing.md),
                    CalorieProgressRing(calorieState: calorieState),
                  ],
                ),
              ),
              SizedBox(height: spacing.lg),
              MacroProgressCard(
                proteinG: summary.totalProteinG,
                carbsG: summary.totalCarbsG,
                fatG: summary.totalFatG,
                proteinGoalG:
                    summary.proteinGoalG ??
                    auth.backendUser?.profile?.dailyProteinGoalG,
                carbsGoalG:
                    summary.carbsGoalG ??
                    auth.backendUser?.profile?.dailyCarbsGoalG,
                fatGoalG:
                    summary.fatGoalG ??
                    auth.backendUser?.profile?.dailyFatGoalG,
              ),
              SizedBox(height: spacing.lg),
              WaterTrackerCard(
                totalMl: water.totalMl,
                goalMl: water.goalMl,
                pendingSyncCount: dashboard.pendingWaterCount,
                onQuickAdd: (ml) {
                  unawaited(
                    ref
                        .read(dashboardControllerProvider.notifier)
                        .quickAddWater(ml),
                  );
                },
              ),
              SizedBox(height: spacing.lg),
              _MealSummaryCard(summary: summary),
              SizedBox(height: spacing.lg),
              _QuickActionsCard(
                onScan: () => context.go(RoutePaths.scan),
                onDiary: () => context.go(RoutePaths.diary),
              ),
            ],
          ],
        ),
      ),
    );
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
                final count = summary.countForMeal(type);
                final kcal = summary.caloriesForMeal(type).round();
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: spacing.sm),
                  child: Row(
                    children: <Widget>[
                      Icon(icon, size: 20, color: colors.brandPrimary),
                      SizedBox(width: spacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(label, style: typography.label),
                            Text(
                              count == 0
                                  ? l10n.homeMealEmpty
                                  : l10n.homeMealCount(count),
                              style: typography.caption,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        count == 0 ? '—' : '$kcal kcal',
                        style: typography.metricSmall,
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
  const _QuickActionsCard({required this.onScan, required this.onDiary});

  final VoidCallback onScan;
  final VoidCallback onDiary;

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
            ],
          ),
        ],
      ),
    );
  }
}
