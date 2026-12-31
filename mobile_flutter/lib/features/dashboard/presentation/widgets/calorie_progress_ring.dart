import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/motion/reduced_motion.dart';
import '../../domain/home_metrics.dart';

class CalorieProgressRing extends StatelessWidget {
  const CalorieProgressRing({
    required this.calorieState,
    super.key,
    this.size = 168,
    this.strokeWidth = 14,
  });

  final CalorieState calorieState;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final typography = context.ghTypography;
    final motion = context.ghMotion;
    final reduceMotion = context.shouldReduceMotion;

    final activeColor = calorieState.isOverTarget
        ? colors.error
        : colors.brandPrimary;
    final target = calorieState.target?.round();
    final remaining = calorieState.remaining?.round();
    final centerValue = remaining == null
        ? calorieState.consumed.round()
        : remaining.abs();
    final centerLabel = calorieState.isOverTarget
        ? l10n.homeOverCalories
        : (remaining == null
              ? l10n.homeCaloriesLabel
              : l10n.homeRemainingCalories);

    final semanticSummary = target == null
        ? '$centerValue $centerLabel'
        : '$centerValue $centerLabel, ${l10n.homeTargetLabel(target)}';

    Widget buildRing(double animatedProgress) {
      return Semantics(
        label: semanticSummary,
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              RepaintBoundary(
                child: ExcludeSemantics(
                  child: CustomPaint(
                    size: Size(size, size),
                    painter: _RingPainter(
                      progress: animatedProgress,
                      trackColor: colors.surfaceElevated,
                      activeColor: activeColor,
                      strokeWidth: strokeWidth,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(strokeWidth + 8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        '$centerValue',
                        key: const ValueKey<String>('calorie_ring_value'),
                        style: typography.metricLarge.copyWith(
                          color: calorieState.isOverTarget
                              ? colors.error
                              : colors.textPrimary,
                        ),
                      ),
                      Text(centerLabel, style: typography.caption),
                      if (target != null)
                        Text(
                          l10n.homeTargetLabel(target),
                          style: typography.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (reduceMotion) {
      return buildRing(calorieState.progress);
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: calorieState.progress),
      duration: motion.normal,
      curve: motion.emphasizedCurve,
      builder: (context, value, _) => buildRing(value),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color activeColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
    canvas.drawArc(rect, startAngle, sweepAngle, false, activePaint);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
