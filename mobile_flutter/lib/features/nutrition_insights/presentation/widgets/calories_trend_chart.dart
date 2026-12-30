import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/motion/reduced_motion.dart';
import '../../domain/insights_models.dart';

/// Interactive daily calorie bar chart answering:
/// *"Mức nạp calo có ổn định theo mục tiêu không?"*
class CaloriesTrendChart extends StatelessWidget {
  const CaloriesTrendChart({required this.trends, super.key});

  final NutritionTrendsModel trends;

  @override
  Widget build(BuildContext context) {
    final colors = context.ghColors;
    final typography = context.ghTypography;
    final reduceMotion = context.shouldReduceMotion;
    final days = trends.days;

    if (days.isEmpty) {
      return const SizedBox(height: 180);
    }

    final goal = trends.referenceCalorieGoal?.toDouble();
    final maxDataCal = days.fold<double>(
      0,
      (prev, item) => math.max(prev, item.calories),
    );
    final maxY = math.max(math.max(maxDataCal, goal ?? 0) * 1.18, 500.0);
    final step = days.length <= 7 ? 1 : (days.length <= 30 ? 5 : 15);
    final barWidth = days.length <= 7 ? 22.0 : (days.length <= 30 ? 7.0 : 3.0);

    return SizedBox(
      height: 210,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY,
          minY: 0,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: colors.borderSubtle, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          extraLinesData: ExtraLinesData(
            horizontalLines: <HorizontalLine>[
              if (goal != null && goal > 0)
                HorizontalLine(
                  y: goal,
                  color: colors.brandPrimary,
                  strokeWidth: 1.5,
                  dashArray: const <int>[6, 4],
                ),
            ],
          ),
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => const Color(0xFF14231B),
              getTooltipItem: (group, _, rod, _) {
                final idx = group.x;
                final label = (idx >= 0 && idx < days.length)
                    ? _shortDate(days[idx].dateIso)
                    : '';
                return BarTooltipItem(
                  '$label\n${rod.toY.round()} kcal',
                  typography.caption.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                interval: maxY / 4,
                getTitlesWidget: (value, meta) {
                  if (value == 0) return const SizedBox.shrink();
                  return Text(
                    '${value.round()}',
                    style: typography.caption.copyWith(fontSize: 10),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= days.length) {
                    return const SizedBox.shrink();
                  }
                  if (idx % step != 0 && idx != days.length - 1) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _shortDate(days[idx].dateIso),
                      style: typography.caption.copyWith(fontSize: 10),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: <BarChartGroupData>[
            for (var i = 0; i < days.length; i++)
              BarChartGroupData(
                x: i,
                barRods: <BarChartRodData>[
                  BarChartRodData(
                    toY: days[i].calories,
                    width: barWidth,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                    color: _barColor(days[i], goal, colors),
                  ),
                ],
              ),
          ],
        ),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 280),
      ),
    );
  }

  Color _barColor(TrendDayPointModel day, double? goal, dynamic colors) {
    if (day.goalHit) return colors.brandPrimary as Color;
    if (goal != null && goal > 0 && day.calories > goal * 1.1) {
      return colors.warning as Color;
    }
    return colors.brandAccent as Color;
  }

  String _shortDate(String iso) {
    final parts = iso.split('-');
    if (parts.length == 3) return '${parts[2]}/${parts[1]}';
    return iso;
  }
}
