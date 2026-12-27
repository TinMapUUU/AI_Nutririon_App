import 'package:flutter/foundation.dart';

enum Daypart { morning, afternoon, evening }

@immutable
class CalorieState {
  const CalorieState({
    required this.consumed,
    required this.progress,
    required this.remaining,
    required this.target,
    required this.isOverTarget,
  });

  final double consumed;
  final double progress;
  final double? remaining;
  final double? target;
  final bool isOverTarget;
}

/// Exact port of `mobile/lib/home.ts::getDaypart`.
Daypart getDaypart(int hour) {
  if (hour >= 5 && hour < 12) return Daypart.morning;
  if (hour >= 12 && hour < 18) return Daypart.afternoon;
  return Daypart.evening;
}

double normalizeNonnegativeNumber(double value) {
  if (!value.isFinite || value <= 0) return 0;
  return value;
}

/// Exact port of `mobile/lib/home.ts::getCalorieState` with `isOverTarget`.
CalorieState getCalorieState(double consumed, double target) {
  final safeConsumed = normalizeNonnegativeNumber(consumed);
  final safeTarget = target.isFinite && target > 0 ? target : null;
  final remaining = safeTarget == null ? null : safeTarget - safeConsumed;
  final progress = safeTarget == null
      ? 0.0
      : (safeConsumed / safeTarget).clamp(0.0, 1.0);
  return CalorieState(
    consumed: safeConsumed,
    progress: progress,
    remaining: remaining,
    target: safeTarget,
    isOverTarget: remaining != null && remaining < 0,
  );
}

bool canReuseDailySummary({
  required bool hasSummary,
  required String? lastFetchDate,
  required String requestedDate,
}) {
  return hasSummary && lastFetchDate == requestedDate;
}

String formatDateIso(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
