import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/greenhouse_colors.dart';
import '../../domain/onboarding_models.dart';
import '../../domain/tdee_calculator.dart';

class ActivityHabitPicker extends StatelessWidget {
  const ActivityHabitPicker({
    required this.value,
    required this.onChanged,
    super.key,
    this.bmr,
    this.weightKg,
  });

  final ActivityHabitInfo value;
  final ValueChanged<ActivityHabitInfo> onChanged;
  final double? bmr;
  final double? weightKg;

  void _toggleType(String key) {
    if (key == 'sedentary') {
      onChanged(
        value.copyWith(
          activityTypes: const <String>['sedentary'],
          subActivity: null,
        ),
      );
      return;
    }

    final current = value.activityTypes
        .where((item) => item != 'sedentary' && !item.startsWith('sub:'))
        .toList();
    final exists = current.contains(key);
    if (exists) {
      current.remove(key);
    } else {
      current.add(key);
    }
    final nextTypes = current.isEmpty ? <String>['other'] : current;
    String? nextSub = value.subActivity;
    if (nextSub != null) {
      if (nextSub.startsWith('sports:') && !nextTypes.contains('sports')) {
        nextSub = null;
      } else if (nextSub.startsWith('martial_arts:') &&
          !nextTypes.contains('martial_arts')) {
        nextSub = null;
      }
    }
    onChanged(value.copyWith(activityTypes: nextTypes, subActivity: nextSub));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    final activities = <(String, String, IconData)>[
      ('walking', l10n.actWalking, Icons.directions_walk_rounded),
      ('gym', l10n.actGym, Icons.fitness_center_rounded),
      ('running', l10n.actRunning, Icons.directions_run_rounded),
      ('cycling', l10n.actCycling, Icons.directions_bike_rounded),
      ('swimming', l10n.actSwimming, Icons.pool_rounded),
      ('yoga', l10n.actYoga, Icons.self_improvement_rounded),
      ('sports', l10n.actSports, Icons.sports_soccer_rounded),
      ('martial_arts', l10n.actMartialArts, Icons.sports_mma_rounded),
      ('home_workout', l10n.actHomeWorkout, Icons.home_outlined),
      ('other', l10n.actOther, Icons.auto_awesome_outlined),
      ('sedentary', l10n.actSedentary, Icons.chair_outlined),
    ];

    final subSports = <(String, String)>[
      ('sports:football', l10n.subFootball),
      ('sports:basketball', l10n.subBasketball),
      ('sports:badminton', l10n.subBadminton),
      ('sports:pickleball', l10n.subPickleball),
      ('sports:volleyball', l10n.subVolleyball),
      ('sports:table_tennis', l10n.subTableTennis),
    ];

    final subMartial = <(String, String)>[
      ('martial_arts:boxing', l10n.subBoxing),
      ('martial_arts:muay_thai', l10n.subMuayThai),
      ('martial_arts:judo', l10n.subJudo),
      ('martial_arts:taekwondo', l10n.subTaekwondo),
      ('martial_arts:jiu_jitsu', l10n.subJiuJitsu),
    ];

    final showSportsSubs =
        !value.isSedentary && value.activityTypes.contains('sports');
    final showMartialSubs =
        !value.isSedentary && value.activityTypes.contains('martial_arts');

    final tdeeBreakdown = (bmr != null && weightKg != null)
        ? estimateActivityTdee(bmr: bmr!, weightKg: weightKg!, info: value)
        : null;

    final levelLabel = _levelLabel(
      tdeeBreakdown?.level ?? getActivityLevelFromInfo(value),
      l10n,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l10n.onboardingActivityPickTitle, style: typography.label),
        SizedBox(height: spacing.sm),
        Wrap(
          spacing: spacing.sm,
          runSpacing: spacing.sm,
          children: <Widget>[
            for (final (key, label, icon) in activities)
              _ActivityTile(
                key: ValueKey<String>('activity_type_$key'),
                label: label,
                icon: icon,
                selected: value.activityTypes.contains(key),
                onTap: () => _toggleType(key),
              ),
          ],
        ),
        if (showSportsSubs || showMartialSubs) ...<Widget>[
          SizedBox(height: spacing.lg),
          Text(l10n.onboardingSubActivityLabel, style: typography.label),
          SizedBox(height: spacing.sm),
          Wrap(
            spacing: spacing.sm,
            runSpacing: spacing.sm,
            children: <Widget>[
              if (showSportsSubs)
                for (final (subKey, subLabel) in subSports)
                  _PillChip(
                    key: ValueKey<String>('sub_$subKey'),
                    label: subLabel,
                    selected: value.subActivity == subKey,
                    onTap: () => onChanged(value.copyWith(subActivity: subKey)),
                  ),
              if (showMartialSubs)
                for (final (subKey, subLabel) in subMartial)
                  _PillChip(
                    key: ValueKey<String>('sub_$subKey'),
                    label: subLabel,
                    selected: value.subActivity == subKey,
                    onTap: () => onChanged(value.copyWith(subActivity: subKey)),
                  ),
            ],
          ),
        ],
        SizedBox(height: spacing.lg),
        if (value.isSedentary)
          Container(
            padding: EdgeInsets.all(spacing.md),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(spacing.radiusMd),
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Text(
              l10n.onboardingActivitySedentaryNote,
              style: typography.bodyMuted,
            ),
          )
        else ...<Widget>[
          Text(l10n.onboardingSessionsLabel, style: typography.label),
          SizedBox(height: spacing.sm),
          Wrap(
            spacing: spacing.xs,
            runSpacing: spacing.xs,
            children: <Widget>[
              for (var s = 1; s <= 7; s++)
                _PillChip(
                  key: ValueKey<String>('sessions_$s'),
                  label: '$s',
                  selected: value.sessionsPerWeek == s,
                  onTap: () => onChanged(value.copyWith(sessionsPerWeek: s)),
                ),
            ],
          ),
          SizedBox(height: spacing.lg),
          Text(l10n.onboardingMinutesLabel, style: typography.label),
          SizedBox(height: spacing.sm),
          Wrap(
            spacing: spacing.xs,
            runSpacing: spacing.xs,
            children: <Widget>[
              for (final mins in kWorkoutMinuteOptions)
                _PillChip(
                  key: ValueKey<String>('minutes_$mins'),
                  label: _formatMinuteLabel(mins),
                  selected: value.minutesPerSession == mins,
                  onTap: () =>
                      onChanged(value.copyWith(minutesPerSession: mins)),
                ),
            ],
          ),
          SizedBox(height: spacing.lg),
          Text(l10n.onboardingIntensityLabel, style: typography.label),
          SizedBox(height: spacing.sm),
          for (final style in WorkoutStyle.values) ...<Widget>[
            _IntensityCard(
              key: ValueKey<String>('intensity_${style.wireValue}'),
              label: _intensityLabel(style, l10n),
              selected: value.workoutStyle == style,
              onTap: () => onChanged(value.copyWith(workoutStyle: style)),
            ),
            SizedBox(height: spacing.xs),
          ],
        ],
        if (tdeeBreakdown != null) ...<Widget>[
          SizedBox(height: spacing.lg),
          _LiveTdeeCard(
            breakdown: tdeeBreakdown,
            weeklyHours: (value.weeklyMinutes / 60.0).toStringAsFixed(1),
            levelLabel: levelLabel,
          ),
        ],
      ],
    );
  }

  static String _formatMinuteLabel(int mins) => switch (mins) {
    30 => '30p',
    60 => '1h',
    90 => '1.5h',
    120 => '2h',
    _ => '2h+',
  };

  static String _intensityLabel(WorkoutStyle style, AppLocalizations l10n) =>
      switch (style) {
        WorkoutStyle.light => l10n.onboardingIntensityLight,
        WorkoutStyle.moderate => l10n.onboardingIntensityModerate,
        WorkoutStyle.hard => l10n.onboardingIntensityHard,
        WorkoutStyle.intense => l10n.onboardingIntensityIntense,
      };

  static String _levelLabel(ActivityLevel level, AppLocalizations l10n) =>
      switch (level) {
        ActivityLevel.sedentary => l10n.onboardingActivitySedentary,
        ActivityLevel.light => l10n.onboardingActivityLight,
        ActivityLevel.moderate => l10n.onboardingActivityModerate,
        ActivityLevel.active => l10n.onboardingActivityActive,
        ActivityLevel.veryActive => l10n.onboardingActivityVeryActive,
      };
}

class _LiveTdeeCard extends StatelessWidget {
  const _LiveTdeeCard({
    required this.breakdown,
    required this.weeklyHours,
    required this.levelLabel,
  });

  final TdeeBreakdown breakdown;
  final String weeklyHours;
  final String levelLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final dark = GreenhouseColors.dark;

    return Container(
      key: const ValueKey<String>('onboarding_live_tdee_card'),
      padding: EdgeInsets.all(spacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF14231B), Color(0xFF1C6B42)],
        ),
        borderRadius: BorderRadius.circular(spacing.radiusLg),
        border: Border.all(color: dark.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.bolt_rounded, color: dark.brandAccent, size: 18),
              SizedBox(width: spacing.xs),
              Expanded(
                child: Text(
                  l10n.onboardingTdeePreviewTitle,
                  style: typography.label.copyWith(color: dark.brandAccent),
                ),
              ),
            ],
          ),
          SizedBox(height: spacing.sm),
          Text(
            '${breakdown.tdee.round()} kcal',
            key: const ValueKey<String>('onboarding_live_tdee_value'),
            style: typography.metricLarge.copyWith(color: dark.textPrimary),
          ),
          SizedBox(height: spacing.xs),
          Text(
            l10n.onboardingTdeeWeeklyHours(weeklyHours, levelLabel),
            style: typography.caption.copyWith(color: dark.textSecondary),
          ),
          SizedBox(height: spacing.md),
          Container(height: 1, color: dark.borderSubtle),
          SizedBox(height: spacing.sm),
          _BreakdownRow(
            label: l10n.onboardingTdeeBaselineLabel,
            value: '${breakdown.baselineSedentary.round()} kcal',
          ),
          SizedBox(height: spacing.xs),
          _BreakdownRow(
            label: l10n.onboardingTdeeEeeLabel,
            value: '+${breakdown.eeeDaily.round()} kcal',
            highlight: true,
          ),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final typography = context.ghTypography;
    final dark = GreenhouseColors.dark;
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: typography.caption.copyWith(color: dark.textSecondary),
          ),
        ),
        Text(
          value,
          style: typography.metricSmall.copyWith(
            color: highlight ? dark.brandAccent : dark.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    return InkWell(
      borderRadius: BorderRadius.circular(spacing.radiusMd),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.md,
          vertical: spacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.brandPrimary : colors.surfaceElevated,
          borderRadius: BorderRadius.circular(spacing.radiusMd),
          border: Border.all(
            color: selected ? colors.brandPrimary : colors.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 16,
              color: selected ? colors.onBrandPrimary : colors.textSecondary,
            ),
            SizedBox(width: spacing.xs),
            Flexible(
              child: Text(
                label,
                style: typography.label.copyWith(
                  color: selected ? colors.onBrandPrimary : colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PillChip extends StatelessWidget {
  const _PillChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    return InkWell(
      borderRadius: BorderRadius.circular(spacing.radiusPill),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.md,
          vertical: spacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.brandPrimary : colors.surfaceElevated,
          borderRadius: BorderRadius.circular(spacing.radiusPill),
          border: Border.all(
            color: selected ? colors.brandPrimary : colors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: typography.label.copyWith(
            color: selected ? colors.onBrandPrimary : colors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _IntensityCard extends StatelessWidget {
  const _IntensityCard({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    return InkWell(
      borderRadius: BorderRadius.circular(spacing.radiusMd),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.md,
          vertical: spacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.surfaceElevated : colors.surfaceCard,
          borderRadius: BorderRadius.circular(spacing.radiusMd),
          border: Border.all(
            color: selected ? colors.brandPrimary : colors.borderSubtle,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: typography.body.copyWith(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 18,
              color: selected ? colors.brandPrimary : colors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
