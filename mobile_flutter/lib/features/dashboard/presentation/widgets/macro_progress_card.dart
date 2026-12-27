import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/motion/reduced_motion.dart';
import '../../../../shared/widgets/greenhouse_card.dart';

class MacroProgressCard extends StatelessWidget {
  const MacroProgressCard({
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    super.key,
    this.proteinGoalG,
    this.carbsGoalG,
    this.fatGoalG,
  });

  final double proteinG;
  final double carbsG;
  final double fatG;
  final int? proteinGoalG;
  final int? carbsGoalG;
  final int? fatGoalG;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;

    return GreenhouseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l10n.homeMacrosTitle, style: typography.title),
          SizedBox(height: spacing.md),
          _MacroBarRow(
            label: l10n.homeMacroProtein,
            consumed: proteinG,
            goal: proteinGoalG,
            color: colors.macroProtein,
          ),
          SizedBox(height: spacing.md),
          _MacroBarRow(
            label: l10n.homeMacroCarbs,
            consumed: carbsG,
            goal: carbsGoalG,
            color: colors.macroCarbs,
          ),
          SizedBox(height: spacing.md),
          _MacroBarRow(
            label: l10n.homeMacroFat,
            consumed: fatG,
            goal: fatGoalG,
            color: colors.macroFat,
          ),
        ],
      ),
    );
  }
}

class _MacroBarRow extends StatelessWidget {
  const _MacroBarRow({
    required this.label,
    required this.consumed,
    required this.goal,
    required this.color,
  });

  final String label;
  final double consumed;
  final int? goal;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final motion = context.ghMotion;
    final reduceMotion = context.shouldReduceMotion;

    final safeGoal = goal != null && goal! > 0 ? goal! : null;
    final progress = safeGoal == null
        ? 0.0
        : (consumed / safeGoal).clamp(0.0, 1.0);
    final metricText = safeGoal == null
        ? '${consumed.round()} g'
        : '${consumed.round()} / $safeGoal g';

    Widget bar(double value) => ClipRRect(
      borderRadius: BorderRadius.circular(spacing.radiusPill),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 8,
        backgroundColor: colors.surfaceElevated,
        color: color,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(label, style: typography.label)),
            Text(metricText, style: typography.metricSmall),
          ],
        ),
        SizedBox(height: spacing.xs),
        if (reduceMotion)
          bar(progress)
        else
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: progress),
            duration: motion.normal,
            curve: motion.emphasizedCurve,
            builder: (context, animated, _) => bar(animated),
          ),
      ],
    );
  }
}
