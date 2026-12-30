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
import '../../../dashboard/domain/dashboard_models.dart';
import '../../../dashboard/presentation/widgets/week_date_strip.dart';
import '../../domain/diary_models.dart';
import '../widgets/add_food_sheet.dart';
import '../widgets/diary_calendar_sheet.dart';
import '../widgets/edit_food_log_sheet.dart';

class DiaryScreen extends ConsumerStatefulWidget {
  const DiaryScreen({super.key});

  @override
  ConsumerState<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends ConsumerState<DiaryScreen> {
  String? _expandedLogId;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      unawaited(ref.read(diaryControllerProvider.notifier).initialize());
    });
  }

  Future<void> _openCalendar() async {
    final diary = ref.read(diaryControllerProvider);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.ghColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Consumer(
        builder: (context, ref, _) {
          final current = ref.watch(diaryControllerProvider);
          return DiaryCalendarSheet(
            selectedDateIso: current.selectedDateIso,
            initialMonthIso: diary.monthIso,
            datesWithLogs: current.datesWithLogs,
            onSelectDate: (date) {
              unawaited(
                ref.read(diaryControllerProvider.notifier).selectDate(date),
              );
            },
            onChangeMonth: (monthIso) =>
                ref.read(diaryControllerProvider.notifier).loadMonth(monthIso),
          );
        },
      ),
    );
  }

  Future<void> _openAddSheet(MealType mealType, String mealLabel) async {
    final diary = ref.read(diaryControllerProvider);
    final controller = ref.read(diaryControllerProvider.notifier);
    final outcome = await showModalBottomSheet<DiaryMutationOutcome>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.ghColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AddFoodSheet(
        mealType: mealType,
        mealLabel: mealLabel,
        dateIso: diary.selectedDateIso,
        onSearch: controller.searchFoods,
        onSubmitSearchFood: controller.addFromSearch,
        onSubmitManualFood: controller.addManual,
      ),
    );
    if (!mounted || outcome == null) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          outcome.queuedOffline
              ? l10n.diaryQueuedOfflineNotice
              : l10n.diaryAddedSuccess,
        ),
      ),
    );
  }

  Future<void> _openEditSheet(FoodLogEntryModel entry) async {
    final controller = ref.read(diaryControllerProvider.notifier);
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.ghColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) =>
          EditFoodLogSheet(entry: entry, onSave: controller.editLog),
    );
    if (!mounted || updated != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).diaryUpdatedSuccess)),
    );
  }

  Future<void> _confirmDelete(FoodLogEntryModel entry) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.diaryDeleteTitle),
        content: Text(
          l10n.diaryDeleteBody(entry.displayName?.trim() ?? l10n.diaryFoodUnit),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            key: const ValueKey<String>('diary_delete_confirm_btn'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              l10n.diaryDeleteConfirm,
              style: TextStyle(color: context.ghColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final outcome = await ref
        .read(diaryControllerProvider.notifier)
        .deleteLog(entry.id);
    if (!mounted || outcome == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          outcome.queuedOffline
              ? l10n.diaryQueuedOfflineNotice
              : l10n.diaryDeletedSuccess,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final diary = ref.watch(diaryControllerProvider);
    final dashboard = ref.watch(dashboardControllerProvider);
    final auth = ref.watch(authControllerProvider);
    final isPremium = ref.watch(subscriptionControllerProvider).isPremium;

    final summary =
        dashboard.summary ??
        DailySummaryModel.empty(
          diary.selectedDateIso,
          calorieGoal: auth.backendUser?.profile?.dailyCalorieGoal?.round(),
          proteinGoalG: auth.backendUser?.profile?.dailyProteinGoalG,
          carbsGoalG: auth.backendUser?.profile?.dailyCarbsGoalG,
          fatGoalG: auth.backendUser?.profile?.dailyFatGoalG,
        );
    final calorieGoal = summary.calorieGoal ?? 2000;
    final ratio = calorieGoal > 0
        ? (summary.totalCalories / calorieGoal).clamp(0.0, 1.0)
        : 0.0;

    final meals = <(MealType, String, IconData)>[
      (MealType.breakfast, l10n.mealBreakfast, Icons.free_breakfast_outlined),
      (MealType.lunch, l10n.mealLunch, Icons.lunch_dining_outlined),
      (MealType.dinner, l10n.mealDinner, Icons.dinner_dining_outlined),
      (MealType.snack, l10n.mealSnack, Icons.cookie_outlined),
    ];

    return SafeScreen(
      applyBottomInset: false,
      appBar: AppBar(
        title: Text(l10n.diaryTitle, style: typography.headline),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('diary_open_recipes_btn'),
            tooltip: l10n.recipesTitle,
            onPressed: () => context.push(RoutePaths.recipes),
            icon: Icon(Icons.menu_book_outlined, color: colors.brandPrimary),
          ),
          IconButton(
            key: const ValueKey<String>('diary_calendar_btn'),
            tooltip: l10n.diaryCalendarTooltip,
            onPressed: _openCalendar,
            icon: Icon(
              Icons.calendar_month_rounded,
              color: colors.brandPrimary,
            ),
          ),
          IconButton(
            key: const ValueKey<String>('diary_quick_scan_btn'),
            tooltip: l10n.homeQuickScan,
            onPressed: () => context.go(RoutePaths.scan),
            icon: Icon(Icons.camera_alt_outlined, color: colors.brandPrimary),
          ),
        ],
      ),
      child: RefreshIndicator(
        color: colors.brandPrimary,
        onRefresh: () async {
          final target =
              DateTime.tryParse(diary.selectedDateIso) ?? DateTime.now();
          await Future.wait<void>(<Future<void>>[
            ref
                .read(dashboardControllerProvider.notifier)
                .loadDate(target, forceRefresh: true, isRefresh: true),
            ref
                .read(diaryControllerProvider.notifier)
                .loadMonth(diary.monthIso),
          ]);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            spacing.lg,
            spacing.sm,
            spacing.lg,
            spacing.xxl,
          ),
          children: <Widget>[
            if (diary.pendingOfflineCount > 0) ...<Widget>[
              GreenhouseCard(
                key: const ValueKey<String>('diary_offline_banner'),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.cloud_upload_outlined,
                      size: 20,
                      color: colors.warning,
                    ),
                    SizedBox(width: spacing.sm),
                    Expanded(
                      child: Text(
                        l10n.diaryOfflinePendingBanner(
                          diary.pendingOfflineCount,
                        ),
                        style: typography.caption.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey<String>('diary_sync_offline_btn'),
                      onPressed: diary.isSyncingOffline
                          ? null
                          : () => ref
                                .read(diaryControllerProvider.notifier)
                                .syncOfflineQueue(),
                      child: Text(l10n.diarySyncNow),
                    ),
                  ],
                ),
              ),
              SizedBox(height: spacing.md),
            ],
            WeekDateStrip(
              selectedDateIso: diary.selectedDateIso,
              onSelectDate: (date) {
                unawaited(
                  ref.read(diaryControllerProvider.notifier).selectDate(date),
                );
              },
            ),
            SizedBox(height: spacing.md),
            GreenhouseCard(
              key: const ValueKey<String>('diary_daily_summary_card'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '${summary.totalCalories.round()} / $calorieGoal kcal',
                          style: typography.title,
                        ),
                      ),
                      Text(
                        '${(ratio * 100).round()}%',
                        style: typography.metricSmall.copyWith(
                          color: summary.totalCalories > calorieGoal
                              ? colors.warning
                              : colors.brandPrimary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: spacing.xs),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(spacing.radiusPill),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 8,
                      backgroundColor: colors.surfaceElevated,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        summary.totalCalories > calorieGoal
                            ? colors.warning
                            : colors.brandPrimary,
                      ),
                    ),
                  ),
                  SizedBox(height: spacing.sm),
                  Wrap(
                    spacing: spacing.md,
                    runSpacing: spacing.xs,
                    children: <Widget>[
                      _MacroChip(
                        label: 'P ${summary.totalProteinG.round()}g',
                        color: colors.macroProtein,
                      ),
                      _MacroChip(
                        label: 'C ${summary.totalCarbsG.round()}g',
                        color: colors.macroCarbs,
                      ),
                      _MacroChip(
                        label: 'F ${summary.totalFatG.round()}g',
                        color: colors.macroFat,
                      ),
                      _MacroChip(
                        label:
                            '${l10n.microFiberShort} ${summary.totalFiberG.toStringAsFixed(1)}g',
                        color: colors.macroFiber,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: spacing.lg),
            for (final (type, label, icon) in meals) ...<Widget>[
              _MealSectionCard(
                mealType: type,
                label: label,
                icon: icon,
                entries: summary.logs
                    .where((entry) => entry.mealType == type)
                    .toList(growable: false),
                expandedLogId: _expandedLogId,
                isPremium: isPremium,
                onAdd: () => _openAddSheet(type, label),
                onToggleExpand: (id) {
                  setState(
                    () => _expandedLogId = _expandedLogId == id ? null : id,
                  );
                },
                onEdit: _openEditSheet,
                onDelete: _confirmDelete,
                onUnlockPremium: () => context.push(RoutePaths.paywall),
              ),
              SizedBox(height: spacing.md),
            ],
            GreenhouseButton(
              key: const ValueKey<String>('diary_scan_banner_btn'),
              label: l10n.diaryScanCta,
              icon: Icons.camera_alt_outlined,
              variant: GreenhouseButtonVariant.accent,
              onPressed: () => context.go(RoutePaths.scan),
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroChip extends StatelessWidget {
  const _MacroChip({required this.label, required this.color});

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
        Text(
          label,
          style: typography.caption.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _MealSectionCard extends StatelessWidget {
  const _MealSectionCard({
    required this.mealType,
    required this.label,
    required this.icon,
    required this.entries,
    required this.expandedLogId,
    required this.isPremium,
    required this.onAdd,
    required this.onToggleExpand,
    required this.onEdit,
    required this.onDelete,
    required this.onUnlockPremium,
  });

  final MealType mealType;
  final String label;
  final IconData icon;
  final List<FoodLogEntryModel> entries;
  final String? expandedLogId;
  final bool isPremium;
  final VoidCallback onAdd;
  final ValueChanged<String> onToggleExpand;
  final ValueChanged<FoodLogEntryModel> onEdit;
  final ValueChanged<FoodLogEntryModel> onDelete;
  final VoidCallback onUnlockPremium;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    final mealCalories = entries.fold<double>(
      0,
      (sum, entry) => sum + entry.caloriesTotal,
    );
    final totalP = entries.fold<double>(0, (s, e) => s + e.proteinTotalG);
    final totalC = entries.fold<double>(0, (s, e) => s + e.carbsTotalG);
    final totalF = entries.fold<double>(0, (s, e) => s + e.fatTotalG);
    final macroSum = (totalP + totalC + totalF).clamp(1.0, double.infinity);

    return GreenhouseCard(
      key: ValueKey<String>('diary_meal_section_${mealType.wireValue}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 20, color: colors.brandPrimary),
              SizedBox(width: spacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(label, style: typography.title),
                    Text(
                      entries.isEmpty
                          ? l10n.homeMealEmpty
                          : '${mealCalories.round()} kcal · ${l10n.homeMealCount(entries.length)}',
                      style: typography.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey<String>('diary_add_${mealType.wireValue}'),
                tooltip: l10n.diaryAddSheetTitle(label),
                onPressed: onAdd,
                icon: Icon(
                  Icons.add_circle_rounded,
                  color: colors.brandPrimary,
                ),
              ),
            ],
          ),
          if (entries.isNotEmpty) ...<Widget>[
            SizedBox(height: spacing.xs),
            ClipRRect(
              borderRadius: BorderRadius.circular(spacing.radiusPill),
              child: SizedBox(
                height: 5,
                child: Row(
                  children: <Widget>[
                    Expanded(
                      flex: (totalP / macroSum * 100).round().clamp(1, 100),
                      child: ColoredBox(color: colors.macroProtein),
                    ),
                    Expanded(
                      flex: (totalC / macroSum * 100).round().clamp(1, 100),
                      child: ColoredBox(color: colors.macroCarbs),
                    ),
                    Expanded(
                      flex: (totalF / macroSum * 100).round().clamp(1, 100),
                      child: ColoredBox(color: colors.macroFat),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: spacing.sm),
            for (var i = 0; i < entries.length; i++) ...<Widget>[
              _FoodLogRow(
                entry: entries[i],
                expanded: expandedLogId == entries[i].id,
                isPremium: isPremium,
                onTap: () => onToggleExpand(entries[i].id),
                onEdit: () => onEdit(entries[i]),
                onDelete: () => onDelete(entries[i]),
                onUnlockPremium: onUnlockPremium,
              ),
              if (i < entries.length - 1) Divider(color: colors.borderSubtle),
            ],
          ],
        ],
      ),
    );
  }
}

class _FoodLogRow extends StatelessWidget {
  const _FoodLogRow({
    required this.entry,
    required this.expanded,
    required this.isPremium,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onUnlockPremium,
  });

  final FoodLogEntryModel entry;
  final bool expanded;
  final bool isPremium;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onUnlockPremium;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    final portionLabel = entry.isRecipeBacked
        ? '${(entry.servingsLogged ?? 1).toStringAsFixed(1)} phần'
        : '${entry.quantityG.round()} g';
    final vitMap = entry.vitamins ?? const <String, double>{};
    final minMap = entry.minerals ?? const <String, double>{};
    final hasMicro = vitMap.isNotEmpty || minMap.isNotEmpty;

    return InkWell(
      borderRadius: BorderRadius.circular(spacing.radiusSm),
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: spacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        entry.displayName?.trim().isNotEmpty == true
                            ? entry.displayName!.trim()
                            : l10n.diaryFoodUnit,
                        style: typography.label,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$portionLabel · P${entry.proteinTotalG.round()} · C${entry.carbsTotalG.round()} · F${entry.fatTotalG.round()}',
                        style: typography.caption,
                      ),
                    ],
                  ),
                ),
                Text(
                  '${entry.caloriesTotal.round()} kcal',
                  style: typography.metricSmall,
                ),
                IconButton(
                  key: ValueKey<String>('diary_edit_${entry.id}'),
                  tooltip: l10n.diaryEditTitle,
                  onPressed: onEdit,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: colors.textSecondary,
                  ),
                ),
                IconButton(
                  key: ValueKey<String>('diary_delete_${entry.id}'),
                  tooltip: l10n.diaryDeleteConfirm,
                  onPressed: onDelete,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: colors.error,
                  ),
                ),
              ],
            ),
            if (expanded) ...<Widget>[
              SizedBox(height: spacing.xs),
              Container(
                padding: EdgeInsets.all(spacing.sm),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(spacing.radiusSm),
                  border: Border.all(color: colors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      '${l10n.microFiberShort}: ${(entry.fiberTotalG ?? 0).toStringAsFixed(1)} g',
                      style: typography.caption.copyWith(
                        color: colors.macroFiber,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (entry.note?.trim().isNotEmpty == true) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(entry.note!.trim(), style: typography.caption),
                    ],
                    const SizedBox(height: 6),
                    if (!isPremium)
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 14,
                            color: colors.brandPrimary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              l10n.diaryMicroLockedHint,
                              style: typography.caption,
                            ),
                          ),
                          TextButton(
                            key: ValueKey<String>(
                              'diary_unlock_micro_${entry.id}',
                            ),
                            onPressed: onUnlockPremium,
                            child: Text(l10n.microUnlockCta),
                          ),
                        ],
                      )
                    else if (!hasMicro)
                      Text(l10n.microEmpty, style: typography.caption)
                    else
                      Wrap(
                        spacing: spacing.sm,
                        runSpacing: 4,
                        children: <Widget>[
                          for (final kv in <MapEntry<String, double>>[
                            ...vitMap.entries,
                            ...minMap.entries,
                          ])
                            Text(
                              '${_labelForMicro(kv.key)}: ${kv.value.toStringAsFixed(1)}',
                              style: typography.caption,
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _labelForMicro(String key) => switch (key) {
    'vitamin_a_mcg' => 'Vit A (mcg)',
    'vitamin_c_mg' => 'Vit C (mg)',
    'vitamin_d_mcg' => 'Vit D (mcg)',
    'vitamin_e_mg' => 'Vit E (mg)',
    'vitamin_b12_mcg' => 'Vit B12 (mcg)',
    'calcium_mg' => 'Ca (mg)',
    'iron_mg' => 'Fe (mg)',
    'magnesium_mg' => 'Mg (mg)',
    'potassium_mg' => 'K (mg)',
    'zinc_mg' => 'Zn (mg)',
    'phosphorus_mg' => 'P (mg)',
    _ => key,
  };
}
