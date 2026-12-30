import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../dashboard/domain/home_metrics.dart';
import '../../domain/diary_models.dart';

/// Monthly calendar modal displaying adherence dots from
/// `GET /api/v1/food-logs/dates-with-logs?month=YYYY-MM`.
class DiaryCalendarSheet extends StatefulWidget {
  const DiaryCalendarSheet({
    required this.selectedDateIso,
    required this.initialMonthIso,
    required this.datesWithLogs,
    required this.onSelectDate,
    required this.onChangeMonth,
    super.key,
  });

  final String selectedDateIso;
  final String initialMonthIso;
  final Map<String, DateLogStats> datesWithLogs;
  final ValueChanged<DateTime> onSelectDate;
  final Future<void> Function(String monthIso) onChangeMonth;

  @override
  State<DiaryCalendarSheet> createState() => _DiaryCalendarSheetState();
}

class _DiaryCalendarSheetState extends State<DiaryCalendarSheet> {
  late DateTime _displayedMonth;

  @override
  void initState() {
    super.initState();
    final parts = widget.initialMonthIso.split('-');
    final year = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
    final month = parts.length > 1 ? int.tryParse(parts[1]) : null;
    final now = DateTime.now();
    _displayedMonth = DateTime(year ?? now.year, month ?? now.month, 1);
  }

  String _formatMonth(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';

  void _shiftMonth(int delta) {
    final next = DateTime(
      _displayedMonth.year,
      _displayedMonth.month + delta,
      1,
    );
    setState(() => _displayedMonth = next);
    widget.onChangeMonth(_formatMonth(next));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ghColors;
    final spacing = context.ghSpacing;
    final typography = context.ghTypography;
    final locale = Localizations.localeOf(context).languageCode;

    final firstWeekdayOffset = _displayedMonth.weekday - 1; // Mon = 0
    final daysInMonth = DateUtils.getDaysInMonth(
      _displayedMonth.year,
      _displayedMonth.month,
    );
    final totalCells = ((firstWeekdayOffset + daysInMonth + 6) ~/ 7) * 7;
    final todayIso = formatDateIso(DateTime.now());
    final weekdayLabels = locale.startsWith('en')
        ? const <String>['M', 'T', 'W', 'T', 'F', 'S', 'S']
        : const <String>['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          spacing.lg,
          spacing.md,
          spacing.lg,
          spacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.borderSubtle,
                  borderRadius: BorderRadius.circular(spacing.radiusPill),
                ),
              ),
            ),
            SizedBox(height: spacing.md),
            Row(
              children: <Widget>[
                IconButton(
                  key: const ValueKey<String>('diary_calendar_prev_month'),
                  onPressed: () => _shiftMonth(-1),
                  icon: Icon(
                    Icons.chevron_left_rounded,
                    color: colors.textPrimary,
                  ),
                ),
                Expanded(
                  child: Text(
                    DateFormat.yMMMM(locale).format(_displayedMonth),
                    textAlign: TextAlign.center,
                    style: typography.title,
                  ),
                ),
                IconButton(
                  key: const ValueKey<String>('diary_calendar_next_month'),
                  onPressed: () => _shiftMonth(1),
                  icon: Icon(
                    Icons.chevron_right_rounded,
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ),
            SizedBox(height: spacing.sm),
            Row(
              children: <Widget>[
                for (final label in weekdayLabels)
                  Expanded(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: typography.caption.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: spacing.sm),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: totalCells,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 1,
              ),
              itemBuilder: (context, index) {
                final dayNumber = index - firstWeekdayOffset + 1;
                if (dayNumber < 1 || dayNumber > daysInMonth) {
                  return const SizedBox.shrink();
                }
                final date = DateTime(
                  _displayedMonth.year,
                  _displayedMonth.month,
                  dayNumber,
                );
                final dateIso = formatDateIso(date);
                final isSelected = dateIso == widget.selectedDateIso;
                final isToday = dateIso == todayIso;
                final stats = widget.datesWithLogs[dateIso];
                final dotColor = stats == null
                    ? null
                    : stats.ratio > 1.05
                    ? colors.warning
                    : stats.ratio >= 0.8
                    ? colors.brandPrimary
                    : colors.brandAccent;

                return InkWell(
                  key: ValueKey<String>('diary_calendar_day_$dateIso'),
                  borderRadius: BorderRadius.circular(spacing.radiusMd),
                  onTap: () {
                    widget.onSelectDate(date);
                    Navigator.of(context).pop();
                  },
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colors.brandPrimary
                          : colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(spacing.radiusMd),
                      border: Border.all(
                        color: isSelected
                            ? colors.brandPrimary
                            : (isToday
                                  ? colors.brandPrimary
                                  : colors.borderSubtle),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Text(
                          '$dayNumber',
                          style: typography.label.copyWith(
                            color: isSelected
                                ? colors.onBrandPrimary
                                : colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: dotColor == null
                                ? Colors.transparent
                                : (isSelected ? colors.brandAccent : dotColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            SizedBox(height: spacing.md),
            Wrap(
              spacing: spacing.md,
              runSpacing: spacing.xs,
              alignment: WrapAlignment.center,
              children: <Widget>[
                _LegendItem(
                  color: colors.brandAccent,
                  label: l10n.diaryCalendarUnder,
                ),
                _LegendItem(
                  color: colors.brandPrimary,
                  label: l10n.diaryCalendarOnTarget,
                ),
                _LegendItem(
                  color: colors.warning,
                  label: l10n.diaryCalendarOver,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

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
        Text(label, style: typography.caption),
      ],
    );
  }
}
