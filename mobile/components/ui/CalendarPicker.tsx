import { useEffect, useMemo, useState } from "react";
import {
  Modal,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from "react-native";
import { Calendar } from "react-native-calendars";
import { useTranslation } from "react-i18next";

import { colors, radius, spacing, typography } from "@/constants/theme";

type CalendarPickerProps = {
  selectedDate: string;
  onDateSelect: (date: string) => void;
  datesWithLogs: Array<{ date: string; ratio: number }>;
  onMonthChange: (month: string) => void;
};

type CalendarDay = {
  dateString: string;
};

type CalendarMonth = {
  year: number;
  month: number;
};

type MarkedDate = {
  selected?: boolean;
  selectedColor?: string;
  selectedTextColor?: string;
  textColor?: string;
  startingDay?: boolean;
  endingDay?: boolean;
  color?: string;
  customContainerStyle?: {
    borderWidth: number;
    borderColor: string;
  };
};

type MarkedDates = Record<string, MarkedDate>;

const START_YEAR = 2020;
const SELECTED_COLOR = colors.primaryCTA;
const LOW_COLOR = colors.warningText;
const OK_COLOR = colors.success;
const HIGH_COLOR = colors.accent;
const MONTHS = Array.from({ length: 12 }, (_, index) => index + 1);

export function CalendarPicker({
  selectedDate,
  onDateSelect,
  datesWithLogs,
  onMonthChange,
}: CalendarPickerProps) {
  const { t } = useTranslation("common");
  const [visibleMonth, setVisibleMonth] = useState(getMonthStart(selectedDate));
  const [isPickerOpen, setIsPickerOpen] = useState(false);
  const [pendingYear, setPendingYear] = useState(parseYearMonth(visibleMonth).year);
  const [pendingMonth, setPendingMonth] = useState(parseYearMonth(visibleMonth).month);

  const currentYear = new Date().getFullYear();
  const years = useMemo(
    () => Array.from({ length: currentYear - START_YEAR + 1 }, (_, index) => START_YEAR + index),
    [currentYear],
  );

  useEffect(() => {
    const selectedMonth = getMonthStart(selectedDate);
    setVisibleMonth((current) => (getMonthValue(current) === getMonthValue(selectedMonth) ? current : selectedMonth));
  }, [selectedDate]);

  useEffect(() => {
    onMonthChange(getMonthValue(visibleMonth));
  }, [onMonthChange, visibleMonth]);

  const markedDates = useMemo<MarkedDates>(() => {
    const nextMarked: MarkedDates = {};
    const sortedLogs = [...datesWithLogs].sort((left, right) => left.date.localeCompare(right.date));
    const logDates = new Set(sortedLogs.map((item) => item.date));

    for (const item of sortedLogs) {
      nextMarked[item.date] = createPeriodMark({
        ratio: item.ratio,
        isStart: !logDates.has(shiftDateValue(item.date, -1)),
        isEnd: !logDates.has(shiftDateValue(item.date, 1)),
      });
    }

    const selectedLog = sortedLogs.find((item) => item.date === selectedDate);
    nextMarked[selectedDate] = selectedLog
      ? {
          ...nextMarked[selectedDate],
          selected: true,
          selectedColor: SELECTED_COLOR,
          customContainerStyle: {
            borderWidth: 2,
            borderColor: SELECTED_COLOR,
          },
        }
      : {
          selected: true,
          selectedColor: SELECTED_COLOR,
          selectedTextColor: colors.surface,
          startingDay: true,
          endingDay: true,
          color: SELECTED_COLOR,
        };

    return nextMarked;
  }, [datesWithLogs, selectedDate]);

  function openPicker() {
    const current = parseYearMonth(visibleMonth);
    setPendingYear(current.year);
    setPendingMonth(current.month);
    setIsPickerOpen(true);
  }

  function handleMonthChange(month: CalendarMonth) {
    const nextMonth = formatMonthStart(month.year, month.month);
    setVisibleMonth(nextMonth);
  }

  function confirmPicker() {
    const nextMonth = formatMonthStart(pendingYear, pendingMonth);
    setVisibleMonth(nextMonth);
    setIsPickerOpen(false);
  }

  function getHeaderLabel(dateValue: string): string {
    const { year, month } = parseYearMonth(dateValue);
    return t("calendar.header", {
      month,
      monthName: t(`calendar.monthNames.${month}`),
      year,
    });
  }

  return (
    <View style={styles.container}>
      <Calendar
        key={visibleMonth}
        current={visibleMonth}
        enableSwipeMonths
        firstDay={1}
        hideExtraDays={false}
        markedDates={markedDates}
        markingType="period"
        maxDate={formatDateValue(new Date())}
        onDayPress={(day: CalendarDay) => onDateSelect(day.dateString)}
        onMonthChange={handleMonthChange}
        renderHeader={() => (
          <TouchableOpacity accessibilityRole="button" onPress={openPicker} style={styles.headerButton}>
            <Text style={styles.headerTitle}>{getHeaderLabel(visibleMonth)}</Text>
          </TouchableOpacity>
        )}
        theme={{
          arrowColor: colors.text,
          calendarBackground: colors.surface,
          dayTextColor: colors.text,
          monthTextColor: colors.text,
          selectedDayBackgroundColor: SELECTED_COLOR,
          selectedDayTextColor: colors.surface,
          textDayFontWeight: "800",
          textDisabledColor: colors.textMuted,
          textMonthFontWeight: "900",
          textSectionTitleColor: colors.textMuted,
          todayTextColor: colors.primary,
        }}
      />
      <View style={styles.legend}>
        <Text style={styles.legendText}>{t("calendar.legend.under")}</Text>
        <Text style={styles.legendText}>{t("calendar.legend.balanced")}</Text>
        <Text style={styles.legendText}>{t("calendar.legend.over")}</Text>
      </View>

      <Modal animationType="fade" transparent visible={isPickerOpen} onRequestClose={() => setIsPickerOpen(false)}>
        <Pressable style={styles.modalBackdrop} onPress={() => setIsPickerOpen(false)}>
          <Pressable style={styles.modalCard}>
            <Text style={styles.modalTitle}>{t("calendar.pickMonthYear")}</Text>
            <Text style={styles.modalLabel}>{t("calendar.year")}</Text>
            <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.yearList}>
              {years.map((year) => (
                <Pressable
                  accessibilityRole="button"
                  key={year}
                  onPress={() => setPendingYear(year)}
                  style={[styles.yearButton, pendingYear === year ? styles.optionActive : null]}
                >
                  <Text style={[styles.optionText, pendingYear === year ? styles.optionTextActive : null]}>{year}</Text>
                </Pressable>
              ))}
            </ScrollView>

            <Text style={styles.modalLabel}>{t("calendar.month")}</Text>
            <View style={styles.monthGrid}>
              {MONTHS.map((month) => (
                <Pressable
                  accessibilityRole="button"
                  key={month}
                  onPress={() => setPendingMonth(month)}
                  style={[styles.monthButton, pendingMonth === month ? styles.optionActive : null]}
                >
                  <Text style={[styles.optionText, pendingMonth === month ? styles.optionTextActive : null]}>
                    {t("calendar.monthShort", { month })}
                  </Text>
                </Pressable>
              ))}
            </View>

            <View style={styles.modalActions}>
              <Pressable accessibilityRole="button" onPress={() => setIsPickerOpen(false)} style={styles.actionButton}>
                <Text style={styles.actionText}>{t("actions.close")}</Text>
              </Pressable>
              <Pressable accessibilityRole="button" onPress={confirmPicker} style={[styles.actionButton, styles.confirmButton]}>
                <Text style={[styles.actionText, styles.confirmText]}>{t("actions.confirm")}</Text>
              </Pressable>
            </View>
          </Pressable>
        </Pressable>
      </Modal>
    </View>
  );
}

function getRatioColor(ratio: number): string {
  if (ratio < 0.8) {
    return LOW_COLOR;
  }
  if (ratio <= 1.1) {
    return OK_COLOR;
  }
  return HIGH_COLOR;
}

function createPeriodMark({
  ratio,
  isStart,
  isEnd,
}: {
  ratio: number;
  isStart: boolean;
  isEnd: boolean;
}): MarkedDate {
  const color = getRatioColor(ratio);

  if (isStart && isEnd) {
    return {
      startingDay: true,
      endingDay: true,
      color,
      textColor: colors.surface,
    };
  }

  if (isStart) {
    return {
      startingDay: true,
      color,
      textColor: colors.surface,
    };
  }

  if (isEnd) {
    return {
      endingDay: true,
      color,
      textColor: colors.surface,
    };
  }

  return {
    color,
    textColor: colors.surface,
  };
}

function formatDateValue(date: Date): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

function shiftDateValue(dateValue: string, days: number): string {
  const parts = dateValue.split("-");
  const year = Number(parts[0]);
  const month = Number(parts[1]);
  const day = Number(parts[2]);
  const date = new Date(year, month - 1, day);
  date.setDate(date.getDate() + days);
  return formatDateValue(date);
}

function getMonthStart(dateValue: string): string {
  return `${dateValue.slice(0, 7)}-01`;
}

function getMonthValue(dateValue: string): string {
  return dateValue.slice(0, 7);
}

function formatMonthStart(year: number, month: number): string {
  return `${year}-${String(month).padStart(2, "0")}-01`;
}

function parseYearMonth(dateValue: string): { year: number; month: number } {
  const parts = dateValue.split("-");
  const year = Number(parts[0]);
  const month = Number(parts[1]);
  return {
    year: Number.isFinite(year) ? year : new Date().getFullYear(),
    month: Number.isFinite(month) ? month : new Date().getMonth() + 1,
  };
}

const styles = StyleSheet.create({
  container: {
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    overflow: "hidden",
    paddingBottom: spacing.sm,
  },
  headerButton: {
    minHeight: 36,
    alignItems: "center",
    justifyContent: "center",
    paddingHorizontal: spacing.md,
  },
  headerTitle: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  legend: {
    flexDirection: "row",
    flexWrap: "wrap",
    justifyContent: "center",
    gap: spacing.md,
    borderTopWidth: 1,
    borderTopColor: colors.border,
    paddingHorizontal: spacing.md,
    paddingTop: spacing.sm,
  },
  legendText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  modalBackdrop: {
    flex: 1,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: "rgba(20, 35, 24, 0.36)",
    padding: spacing.xl,
  },
  modalCard: {
    width: "100%",
    maxWidth: 420,
    borderRadius: radius.lg,
    backgroundColor: colors.surface,
    padding: spacing.lg,
    gap: spacing.md,
  },
  modalTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  modalLabel: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  yearList: {
    gap: spacing.sm,
  },
  yearButton: {
    minHeight: 38,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
    alignItems: "center",
    justifyContent: "center",
    paddingHorizontal: spacing.md,
    backgroundColor: colors.surface,
  },
  monthGrid: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.sm,
  },
  monthButton: {
    width: "22.5%",
    minHeight: 40,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surface,
  },
  optionActive: {
    borderColor: SELECTED_COLOR,
    backgroundColor: SELECTED_COLOR,
  },
  optionText: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  optionTextActive: {
    color: colors.surface,
  },
  modalActions: {
    flexDirection: "row",
    justifyContent: "flex-end",
    gap: spacing.sm,
  },
  actionButton: {
    minHeight: 42,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    alignItems: "center",
    justifyContent: "center",
    paddingHorizontal: spacing.lg,
    backgroundColor: colors.surface,
  },
  confirmButton: {
    borderColor: SELECTED_COLOR,
    backgroundColor: SELECTED_COLOR,
  },
  actionText: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  confirmText: {
    color: colors.surface,
  },
});
