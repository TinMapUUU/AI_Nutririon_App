import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/motion/reduced_motion.dart';
import '../../../../shared/widgets/greenhouse_button.dart';
import '../../../../shared/widgets/greenhouse_card.dart';

class WaterTrackerCard extends StatelessWidget {
  const WaterTrackerCard({
    required this.totalMl,
    required this.goalMl,
    required this.pendingSyncCount,
    required this.onQuickAdd,
    super.key,
  });

  final int totalMl;
  final int goalMl;
  final int pendingSyncCount;
  final ValueChanged<int> onQuickAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final motion = context.ghMotion;
    final reduceMotion = context.shouldReduceMotion;
    final progress = goalMl <= 0 ? 0.0 : (totalMl / goalMl).clamp(0.0, 1.0);

    Widget bar(double value) => ClipRRect(
      borderRadius: BorderRadius.circular(spacing.radiusPill),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 10,
        backgroundColor: colors.surfaceElevated,
        color: colors.macroWater,
      ),
    );

    return GreenhouseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: spacing.sm,
            runSpacing: spacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.water_drop_outlined,
                    color: colors.macroWater,
                    size: 20,
                  ),
                  SizedBox(width: spacing.xs),
                  Flexible(
                    child: Text(
                      l10n.homeWaterTitle,
                      style: typography.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (pendingSyncCount > 0)
                Container(
                  key: const ValueKey<String>('water_pending_badge'),
                  padding: EdgeInsets.symmetric(
                    horizontal: spacing.sm,
                    vertical: spacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(spacing.radiusPill),
                    border: Border.all(color: colors.warning),
                  ),
                  child: Text(
                    l10n.homeWaterPendingBadge(pendingSyncCount),
                    style: typography.caption.copyWith(color: colors.warning),
                  ),
                ),
            ],
          ),
          SizedBox(height: spacing.md),
          Text(
            '$totalMl / $goalMl ml',
            key: const ValueKey<String>('water_total_label'),
            style: typography.metricMedium.copyWith(color: colors.macroWater),
          ),
          SizedBox(height: spacing.sm),
          if (reduceMotion)
            bar(progress)
          else
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress),
              duration: motion.normal,
              curve: motion.emphasizedCurve,
              builder: (context, animated, _) => bar(animated),
            ),
          SizedBox(height: spacing.md),
          Wrap(
            spacing: spacing.sm,
            runSpacing: spacing.sm,
            children: <Widget>[
              GreenhouseButton(
                key: const ValueKey<String>('water_add_250'),
                label: l10n.homeWaterAdd250,
                icon: Icons.add_rounded,
                variant: GreenhouseButtonVariant.secondary,
                expanded: false,
                onPressed: () => onQuickAdd(250),
              ),
              GreenhouseButton(
                key: const ValueKey<String>('water_add_500'),
                label: l10n.homeWaterAdd500,
                icon: Icons.add_rounded,
                variant: GreenhouseButtonVariant.secondary,
                expanded: false,
                onPressed: () => onQuickAdd(500),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
