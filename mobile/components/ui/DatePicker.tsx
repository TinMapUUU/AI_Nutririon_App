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

type DatePickerProps = {
  selectedDate: string | null;
  onDateSelect: (date: string) => void;
  minDate?: string;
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
  disabled?: boolean;
  disableTouchEvent?: boolean;
};

type MarkedDates = Record<string, MarkedDate>;

const SELECTED_COLOR = colors.primaryCTA;
const YEAR_RANGE = 10;
const MONTHS = Array.from({ length: 12 }, (_, index) => index + 1);

export function DatePicker({
  selectedDate,
  onDateSelect,
  minDate = formatDateValue(new Date()),
}: DatePickerProps) {
  const { t } = useTranslation("common");
  const initialMonth = selectedDate ?? getMonthStart(minDate);
  const [visibleMonth, setVisibleMonth] = useState(getMonthStart(initialMonth));
  const [isPickerOpen, setIsPickerOpen] = useState(false);
  const [pendingYear, setPendingYear] = useState(parseYearMonth(visibleMonth).year);
  const [pendingMonth, setPendingMonth] = useState(parseYearMonth(visibleMonth).month);

  const minYearMonth = parseYearMonth(minDate);
  const years = useMemo(
    () => Array.from({ length: YEAR_RANGE + 1 }, (_, index) => minYearMonth.year + index),
    [minYearMonth.year],
  );

  useEffect(() => {
    if (!selectedDate) {
      return;
    }
    const selectedMonth = getMonthStart(selectedDate);
    setVisibleMonth((current) => (current.slice(0, 7) === selectedMonth.slice(0, 7) ? current : selectedMonth));
  }, [selectedDate]);

  const markedDates = useMemo<MarkedDates>(() => {
    const nextMarked = getDisabledPastDates(visibleMonth, minDate);

    if (selectedDate) {
      nextMarked[selectedDate] = {
        ...(nextMarked[selectedDate] ?? {}),
        disabled: false,
        disableTouchEvent: false,
        selected: true,
        selectedColor: SELECTED_COLOR,
        selectedTextColor: colors.surface,
      };
    }

    return nextMarked;
  }, [minDate, selectedDate, visibleMonth]);

  function openPicker() {
    const current = parseYearMonth(visibleMonth);
    setPendingYear(current.year);
    setPendingMonth(current.month);
    setIsPickerOpen(true);
  }

  function handleDayPress(day: CalendarDay) {
    if (day.dateString < minDate) {
      return;
    }
    onDateSelect(day.dateString);
  }

  function handleMonthChange(month: CalendarMonth) {
    setVisibleMonth(formatMonthStart(month.year, month.month));
  }

  function handleYearPress(year: number) {
    setPendingYear(year);
    if (year === minYearMonth.year && pendingMonth < minYearMonth.month) {
      setPendingMonth(minYearMonth.month);
    }
  }

  function confirmPicker() {
    if (isPastMonth(pendingYear, pendingMonth, minDate)) {
      return;
    }
    setVisibleMonth(formatMonthStart(pendingYear, pendingMonth));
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
        disableAllTouchEventsForDisabledDays
        enableSwipeMonths
        firstDay={1}
        hideExtraDays={false}
        markedDates={markedDates}
        minDate={minDate}
        onDayPress={handleDayPress}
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
                  onPress={() => handleYearPress(year)}
                  style={[styles.yearButton, pendingYear === year ? styles.optionActive : null]}
                >
                  <Text style={[styles.optionText, pendingYear === year ? styles.optionTextActive : null]}>{year}</Text>
                </Pressable>
              ))}
            </ScrollView>

            <Text style={styles.modalLabel}>{t("calendar.month")}</Text>
            <View style={styles.monthGrid}>
              {MONTHS.map((month) => {
                const disabled = isPastMonth(pendingYear, month, minDate);
                return (
                  <Pressable
                    accessibilityRole="button"
                    disabled={disabled}
                    key={month}
                    onPress={() => setPendingMonth(month)}
                    style={[
                      styles.monthButton,
                      pendingMonth === month ? styles.optionActive : null,
                      disabled ? styles.optionDisabled : null,
                    ]}
                  >
                    <Text
                      style={[
                        styles.optionText,
                        pendingMonth === month ? styles.optionTextActive : null,
                        disabled ? styles.optionTextDisabled : null,
                      ]}
                    >
                      {t("calendar.monthShort", { month })}
                    </Text>
                  </Pressable>
                );
              })}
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

function getDisabledPastDates(visibleMonth: string, minDate: string): MarkedDates {
  const markedDates: MarkedDates = {};
  const { year, month } = parseYearMonth(visibleMonth);
  const daysInMonth = new Date(year, month, 0).getDate();

  for (let day = 1; day <= daysInMonth; day += 1) {
    const dateValue = `${year}-${String(month).padStart(2, "0")}-${String(day).padStart(2, "0")}`;
    if (dateValue >= minDate) {
      continue;
    }
    markedDates[dateValue] = {
      disabled: true,
      disableTouchEvent: true,
    };
  }

  return markedDates;
}

function isPastMonth(year: number, month: number, minDate: string): boolean {
  const minYearMonth = parseYearMonth(minDate);
  return year < minYearMonth.year || (year === minYearMonth.year && month < minYearMonth.month);
}

function formatDateValue(date: Date): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

function getMonthStart(dateValue: string): string {
  return `${dateValue.slice(0, 7)}-01`;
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
  optionDisabled: {
    opacity: 0.45,
  },
  optionText: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  optionTextActive: {
    color: colors.surface,
  },
  optionTextDisabled: {
    color: colors.textMuted,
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
