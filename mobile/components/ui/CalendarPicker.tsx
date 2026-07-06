import { useEffect, useMemo, useState } from "react";
import { Pressable, StyleSheet, Text, View } from "react-native";
import { ChevronLeft, ChevronRight } from "lucide-react-native";

import { colors, radius, spacing, typography } from "@/constants/theme";

type CalendarPickerProps = {
  selectedDate: string;
  onDateSelect: (date: string) => void;
  datesWithLogs: string[];
  onMonthChange: (month: string) => void;
};

const weekDays = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"];
const dayCellWidth = `${100 / 7}%` as `${number}%`;

function formatDateValue(date: Date): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

function parseMonthValue(monthValue: string): Date {
  const [yearText, monthText] = monthValue.split("-");
  const year = Number(yearText ?? 0);
  const month = Number(monthText ?? 1);
  return new Date(year, month - 1, 1);
}

function formatMonthValue(date: Date): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  return `${year}-${month}`;
}

function addMonths(monthValue: string, delta: number): string {
  const date = parseMonthValue(monthValue);
  date.setMonth(date.getMonth() + delta);
  return formatMonthValue(date);
}

function getMonthTitle(monthValue: string): string {
  const date = parseMonthValue(monthValue);
  return `Tháng ${date.getMonth() + 1}, ${date.getFullYear()}`;
}

export function CalendarPicker({
  selectedDate,
  onDateSelect,
  datesWithLogs,
  onMonthChange,
}: CalendarPickerProps) {
  const todayValue = formatDateValue(new Date());
  const [visibleMonth, setVisibleMonth] = useState(() => selectedDate.slice(0, 7) || todayValue.slice(0, 7));
  const datesWithLogsSet = useMemo(() => new Set(datesWithLogs), [datesWithLogs]);

  useEffect(() => {
    const selectedMonth = selectedDate.slice(0, 7);
    if (selectedMonth && selectedMonth !== visibleMonth) {
      setVisibleMonth(selectedMonth);
    }
  }, [selectedDate, visibleMonth]);

  useEffect(() => {
    onMonthChange(visibleMonth);
  }, [onMonthChange, visibleMonth]);

  const days = useMemo(() => {
    const firstDayOfMonth = parseMonthValue(visibleMonth);
    const mondayOffset = (firstDayOfMonth.getDay() + 6) % 7;
    const gridStart = new Date(firstDayOfMonth);
    gridStart.setDate(1 - mondayOffset);

    return Array.from({ length: 42 }, (_, index) => {
      const date = new Date(gridStart);
      date.setDate(gridStart.getDate() + index);
      const dateValue = formatDateValue(date);

      return {
        dateValue,
        day: date.getDate(),
        isCurrentMonth: date.getMonth() === firstDayOfMonth.getMonth(),
        isFuture: dateValue > todayValue,
      };
    });
  }, [todayValue, visibleMonth]);

  return (
    <View style={styles.container}>
      <View style={styles.header}>
        <Pressable
          accessibilityLabel="Tháng trước"
          accessibilityRole="button"
          onPress={() => setVisibleMonth((current) => addMonths(current, -1))}
          style={styles.monthButton}
        >
          <ChevronLeft color={colors.text} size={18} />
        </Pressable>
        <Text style={styles.monthTitle}>{getMonthTitle(visibleMonth)}</Text>
        <Pressable
          accessibilityLabel="Tháng sau"
          accessibilityRole="button"
          onPress={() => setVisibleMonth((current) => addMonths(current, 1))}
          style={styles.monthButton}
        >
          <ChevronRight color={colors.text} size={18} />
        </Pressable>
      </View>

      <View style={styles.weekRow}>
        {weekDays.map((day) => (
          <Text key={day} style={styles.weekDay}>
            {day}
          </Text>
        ))}
      </View>

      <View style={styles.grid}>
        {days.map((item) => {
          const isSelected = item.dateValue === selectedDate;
          const isToday = item.dateValue === todayValue;
          const hasLog = datesWithLogsSet.has(item.dateValue);
          const isDisabled = item.isFuture;

          return (
            <Pressable
              accessibilityLabel={item.dateValue}
              accessibilityRole="button"
              disabled={isDisabled}
              key={item.dateValue}
              onPress={() => onDateSelect(item.dateValue)}
              style={({ pressed }) => [
                styles.dayCell,
                !item.isCurrentMonth ? styles.dayCellMuted : null,
                isDisabled ? styles.dayCellDisabled : null,
                pressed && !isDisabled ? styles.dayCellPressed : null,
              ]}
            >
              <View
                style={[
                  styles.dayCircle,
                  isToday && !isSelected ? styles.todayCircle : null,
                  isSelected ? styles.selectedCircle : null,
                ]}
              >
                <Text
                  style={[
                    styles.dayText,
                    !item.isCurrentMonth ? styles.dayTextMuted : null,
                    isDisabled ? styles.dayTextDisabled : null,
                    isSelected ? styles.selectedDayText : null,
                  ]}
                >
                  {item.day}
                </Text>
              </View>
              <View style={[styles.dot, hasLog ? styles.dotActive : null]} />
            </Pressable>
          );
        })}
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    padding: spacing.md,
    gap: spacing.sm,
  },
  header: {
    minHeight: 40,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
  },
  monthButton: {
    width: 38,
    height: 38,
    borderRadius: radius.pill,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surfaceMuted,
    borderWidth: 1,
    borderColor: colors.border,
  },
  monthTitle: {
    flex: 1,
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
    textAlign: "center",
  },
  weekRow: {
    flexDirection: "row",
  },
  weekDay: {
    width: dayCellWidth,
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "900",
    textAlign: "center",
  },
  grid: {
    flexDirection: "row",
    flexWrap: "wrap",
  },
  dayCell: {
    width: dayCellWidth,
    aspectRatio: 1,
    alignItems: "center",
    justifyContent: "center",
    gap: 2,
  },
  dayCellMuted: {
    opacity: 0.42,
  },
  dayCellDisabled: {
    opacity: 0.24,
  },
  dayCellPressed: {
    opacity: 0.72,
  },
  dayCircle: {
    width: 34,
    height: 34,
    borderRadius: radius.pill,
    alignItems: "center",
    justifyContent: "center",
    borderWidth: 1,
    borderColor: "transparent",
  },
  todayCircle: {
    borderColor: colors.primary,
    backgroundColor: colors.surfaceMuted,
  },
  selectedCircle: {
    borderColor: colors.primary,
    backgroundColor: colors.primary,
  },
  dayText: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "800",
  },
  dayTextMuted: {
    color: colors.textMuted,
  },
  dayTextDisabled: {
    color: colors.textMuted,
  },
  selectedDayText: {
    color: colors.surface,
  },
  dot: {
    width: 5,
    height: 5,
    borderRadius: radius.pill,
    backgroundColor: "transparent",
  },
  dotActive: {
    backgroundColor: colors.primary,
  },
});
