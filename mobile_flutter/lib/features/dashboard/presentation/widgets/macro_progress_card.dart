import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/motion/reduced_motion.dart';
import '../../../../shared/widgets/greenhouse_card.dart';

/// Signature **Botanical Nutrient Vials** replacing generic flat progress bars.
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
          Row(
            children: <Widget>[
              Expanded(
                child: _NutrientVial(
                  label: l10n.homeMacroProtein,
                  consumed: proteinG,
                  goal: proteinGoalG,
                  color: colors.macroProtein,
                ),
              ),
              SizedBox(width: spacing.sm),
              Expanded(
                child: _NutrientVial(
                  label: l10n.homeMacroCarbs,
                  consumed: carbsG,
                  goal: carbsGoalG,
                  color: colors.macroCarbs,
                ),
              ),
              SizedBox(width: spacing.sm),
              Expanded(
                child: _NutrientVial(
                  label: l10n.homeMacroFat,
                  consumed: fatG,
                  goal: fatGoalG,
                  color: colors.macroFat,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NutrientVial extends StatelessWidget {
  const _NutrientVial({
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
    final pct = (progress * 100).round();
    final metricText = safeGoal == null
        ? '${consumed.round()} g'
        : '${consumed.round()}/$safeGoal g';

    Widget buildVial(double animatedProgress) {
      return Container(
        padding: EdgeInsets.all(spacing.sm),
        decoration: BoxDecoration(
          color: colors.surfaceElevated,
          borderRadius: BorderRadius.circular(spacing.radiusMd),
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Column(
          children: <Widget>[
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.caption.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: spacing.sm),
            SizedBox(
              width: 38,
              height: 68,
              child: CustomPaint(
                painter: _LiquidVialPainter(
                  progress: animatedProgress,
                  liquidColor: color,
                  glassBorder: colors.borderSubtle,
                  glassFill: colors.surfaceCard,
                ),
              ),
            ),
            SizedBox(height: spacing.xs),
            Text('$pct%', style: typography.metricSmall.copyWith(color: color)),
            Text(
              metricText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.caption.copyWith(fontSize: 10.5),
            ),
          ],
        ),
      );
    }

    if (reduceMotion) return buildVial(progress);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: progress),
      duration: motion.normal,
      curve: motion.emphasizedCurve,
      builder: (context, animated, _) => buildVial(animated),
    );
  }
}

class _LiquidVialPainter extends CustomPainter {
  const _LiquidVialPainter({
    required this.progress,
    required this.liquidColor,
    required this.glassBorder,
    required this.glassFill,
  });

  final double progress;
  final Color liquidColor;
  final Color glassBorder;
  final Color glassFill;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final capsule = RRect.fromRectAndRadius(
      rect,
      Radius.circular(size.width / 2),
    );
    canvas.drawRRect(capsule, Paint()..color = glassFill);

    if (progress > 0) {
      canvas.save();
      canvas.clipRRect(capsule);
      final fillTop = size.height * (1.0 - progress.clamp(0.0, 1.0));
      final path = Path()..moveTo(0, size.height);
      path.lineTo(0, fillTop);
      for (double x = 0; x <= size.width; x += 2) {
        final wave = math.sin((x / size.width) * math.pi * 2) * 2.2;
        path.lineTo(x, fillTop + wave);
      }
      path.lineTo(size.width, size.height);
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[liquidColor.withValues(alpha: 0.78), liquidColor],
          ).createShader(rect),
      );
      canvas.restore();
    }

    // Subtle glass reflection line.
    canvas.drawLine(
      Offset(size.width * 0.24, size.height * 0.16),
      Offset(size.width * 0.24, size.height * 0.62),
      Paint()
        ..color = const Color(0x55FFFFFF)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawRRect(
      capsule,
      Paint()
        ..color = glassBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(_LiquidVialPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.liquidColor != liquidColor;
  }
}
