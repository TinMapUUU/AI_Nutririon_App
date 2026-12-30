import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/motion/reduced_motion.dart';
import '../../domain/insights_models.dart';

/// Interactive macro line chart answering:
/// *"Tỷ lệ Protein – Carbs – Fat biến động ra sao?"*
class MacroTrendChart extends StatelessWidget {
  const MacroTrendChart({required this.trends, super.key});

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

    var maxMacro = 60.0;
    for (final day in days) {
      maxMacro = math.max(maxMacro, day.proteinG);
      maxMacro = math.max(maxMacro, day.carbsG);
      maxMacro = math.max(maxMacro, day.fatG);
    }
    final maxY = maxMacro * 1.18;
    final step = days.length <= 7 ? 1 : (days.length <= 30 ? 5 : 15);

    LineChartBarData series(List<double> values, Color color) {
      return LineChartBarData(
        spots: <FlSpot>[
          for (var i = 0; i < values.length; i++)
            FlSpot(i.toDouble(), values[i]),
        ],
        isCurved: days.length <= 30,
        preventCurveOverShooting: true,
        color: color,
        barWidth: days.length <= 30 ? 2.6 : 1.8,
        dotData: FlDotData(show: days.length <= 10),
      );
    }

    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxY,
          minX: 0,
          maxX: math.max(1, days.length - 1).toDouble(),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: colors.borderSubtle, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            enabled: true,
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => const Color(0xFF14231B),
              getTooltipItems: (spots) => spots.map((spot) {
                final prefix = switch (spot.barIndex) {
                  0 => 'P',
                  1 => 'C',
                  _ => 'F',
                };
                return LineTooltipItem(
                  '$prefix ${spot.y.round()}g',
                  typography.caption.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                );
              }).toList(),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 38,
                interval: maxY / 4,
                getTitlesWidget: (value, meta) {
                  if (value == 0) return const SizedBox.shrink();
                  return Text(
                    '${value.round()}g',
                    style: typography.caption.copyWith(fontSize: 10),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (value != idx.toDouble() ||
                      idx < 0 ||
                      idx >= days.length) {
                    return const SizedBox.shrink();
                  }
                  if (idx % step != 0 && idx != days.length - 1) {
                    return const SizedBox.shrink();
                  }
                  final parts = days[idx].dateIso.split('-');
                  final label = parts.length == 3
                      ? '${parts[2]}/${parts[1]}'
                      : days[idx].dateIso;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      label,
                      style: typography.caption.copyWith(fontSize: 10),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: <LineChartBarData>[
            series(
              days.map((d) => d.proteinG).toList(growable: false),
              colors.macroProtein,
            ),
            series(
              days.map((d) => d.carbsG).toList(growable: false),
              colors.macroCarbs,
            ),
            series(
              days.map((d) => d.fatG).toList(growable: false),
              colors.macroFat,
            ),
          ],
        ),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 280),
      ),
    );
  }
}
