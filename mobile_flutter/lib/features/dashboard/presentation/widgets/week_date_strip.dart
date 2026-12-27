import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/home_metrics.dart';

class WeekDateStrip extends StatelessWidget {
  const WeekDateStrip({
    required this.selectedDateIso,
    required this.onSelectDate,
    super.key,
    this.anchorDate,
  });

  final String selectedDateIso;
  final ValueChanged<DateTime> onSelectDate;
  final DateTime? anchorDate;

  @override
  Widget build(BuildContext context) {
    final spacing = context.ghSpacing;
    final locale = Localizations.localeOf(context).languageCode;
    final today = dateOnly(anchorDate ?? DateTime.now());
    final days = List<DateTime>.generate(
      7,
      (index) => today.subtract(Duration(days: 6 - index)),
    );

    return Row(
      children: <Widget>[
        for (var i = 0; i < days.length; i++) ...<Widget>[
          Expanded(
            child: _DayPill(
              key: ValueKey<String>('week_day_${formatDateIso(days[i])}'),
              dayLabel: DateFormat.E(locale).format(days[i]),
              dayNumber: '${days[i].day}',
              selected: formatDateIso(days[i]) == selectedDateIso,
              isToday: i == days.length - 1,
              onTap: () => onSelectDate(days[i]),
            ),
          ),
          if (i < days.length - 1) SizedBox(width: spacing.xs),
        ],
      ],
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.dayLabel,
    required this.dayNumber,
    required this.selected,
    required this.isToday,
    required this.onTap,
    super.key,
  });

  final String dayLabel;
  final String dayNumber;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ghColors = context.ghColors;
    final ghSpacing = context.ghSpacing;
    final ghTypography = context.ghTypography;

    return InkWell(
      borderRadius: BorderRadius.circular(ghSpacing.radiusMd),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: ghSpacing.sm,
          horizontal: ghSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: selected ? ghColors.brandPrimary : ghColors.surfaceCard,
          borderRadius: BorderRadius.circular(ghSpacing.radiusMd),
          border: Border.all(
            color: selected
                ? ghColors.brandPrimary
                : (isToday ? ghColors.brandPrimary : ghColors.borderSubtle),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              dayLabel,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: ghTypography.caption.copyWith(
                fontSize: 11,
                color: selected
                    ? ghColors.onBrandPrimary
                    : ghColors.textSecondary,
              ),
            ),
            SizedBox(height: ghSpacing.xs),
            Text(
              dayNumber,
              style: ghTypography.metricSmall.copyWith(
                color: selected
                    ? ghColors.onBrandPrimary
                    : ghColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
