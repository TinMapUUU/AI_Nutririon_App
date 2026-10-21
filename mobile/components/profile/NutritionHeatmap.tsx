import { useCallback, useMemo, useState } from "react";
import {
  Modal,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from "react-native";
import { useFocusEffect, useRouter } from "expo-router";
import { Lock, RefreshCw, X } from "lucide-react-native";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Card } from "@/components/ui/Card";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { getDailySummary, getDatesWithLogs } from "@/lib/api";
import {
  getHeatmapStatus,
  getMicronutrientDetails,
  getRollingDateKeys,
  getTopContributors,
  HEATMAP_METRICS,
  type HeatmapMetric,
  type HeatmapStatus,
} from "@/lib/profile-heatmap";
import type { DailySummary, FoodLogResponse } from "@/types/api";

type SummarySlot = {
  date: string;
  failed: boolean;
  summary: DailySummary | null;
};

type SelectedCell = {
  date: string;
  metric: HeatmapMetric;
};

type NutritionHeatmapProps = {
  isPremium: boolean;
  userId: string | null | undefined;
};

export function NutritionHeatmap({ isPremium, userId }: NutritionHeatmapProps) {
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { i18n, t } = useTranslation(["profile", "diary"]);
  const locale = i18n.resolvedLanguage ?? i18n.language ?? "vi";
  const [slots, setSlots] = useState<SummarySlot[]>(() =>
    getRollingDateKeys().map((date) => ({ date, failed: false, summary: null })),
  );
  const [selectedCell, setSelectedCell] = useState<SelectedCell | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(false);

  const loadWeek = useCallback(async (signal?: AbortSignal) => {
    if (!userId) {
      setSlots(getRollingDateKeys().map((date) => ({ date, failed: false, summary: null })));
      return;
    }

    setLoading(true);
    setError(false);
    const dates = getRollingDateKeys();
    try {
      const months = [...new Set(dates.map((date) => date.slice(0, 7)))];
      const monthRows = await Promise.all(months.map((month) => getDatesWithLogs(month, signal)));
      const loggedDates = new Set(monthRows.flat().map((item) => item.date));
      const datesToLoad = dates.filter((date) => loggedDates.has(date));
      const results = await Promise.allSettled(
        datesToLoad.map((date) => getDailySummary(date, signal)),
      );
      if (signal?.aborted) {
        return;
      }
      const summaries = new Map<string, DailySummary>();
      const failedDates = new Set<string>();
      results.forEach((result, index) => {
        const date = datesToLoad[index];
        if (result.status === "fulfilled" && date) {
          summaries.set(date, result.value);
        } else if (date) {
          failedDates.add(date);
        }
      });
      setSlots(dates.map((date) => ({
        date,
        failed: failedDates.has(date),
        summary: summaries.get(date) ?? null,
      })));
      setError(results.some((result) => result.status === "rejected"));
    } catch {
      if (!signal?.aborted) {
        setSlots(dates.map((date) => ({ date, failed: true, summary: null })));
        setError(true);
      }
    } finally {
      if (!signal?.aborted) {
        setLoading(false);
      }
    }
  }, [userId]);

  useFocusEffect(
    useCallback(() => {
      const controller = new AbortController();
      void loadWeek(controller.signal);
      return () => controller.abort();
    }, [loadWeek]),
  );

  const selectedSummary = useMemo(
    () => slots.find((slot) => slot.date === selectedCell?.date)?.summary ?? null,
    [selectedCell?.date, slots],
  );

  function openCell(date: string, metric: HeatmapMetric) {
    if (metric === "micronutrients" && !isPremium) {
      router.push("/paywall");
      return;
    }
    setSelectedCell({ date, metric });
  }

  return (
    <>
      <Card style={styles.card}>
        <View style={styles.headingRow}>
          <View style={styles.headingCopy}>
            <Text style={styles.title}>{t("heatmap.title")}</Text>
            <Text style={styles.subtitle}>{t("heatmap.subtitle")}</Text>
          </View>
          {error ? (
            <Pressable
              accessibilityLabel={t("heatmap.retry")}
              accessibilityRole="button"
              onPress={() => void loadWeek()}
              style={({ pressed }) => [styles.retryButton, pressed ? styles.pressed : null]}
            >
              <RefreshCw color={colors.primaryCTA} size={18} />
            </Pressable>
          ) : null}
        </View>

        <ScrollView
          accessibilityLabel={t("heatmap.title")}
          contentContainerStyle={styles.grid}
          horizontal
          showsHorizontalScrollIndicator={false}
        >
          <View>
            <View style={styles.row}>
              <View style={styles.metricLabelSpace} />
              {slots.map((slot) => (
                <View key={slot.date} style={styles.dayHeader}>
                  <Text style={styles.dayName}>{formatWeekday(slot.date, locale)}</Text>
                  <Text style={styles.dayNumber}>{Number(slot.date.slice(-2))}</Text>
                </View>
              ))}
            </View>
            {HEATMAP_METRICS.map((metric) => (
              <View key={metric} style={styles.row}>
                <Text numberOfLines={2} style={styles.metricLabel}>
                  {t(`heatmap.metrics.${metric}`)}
                  {metric === "micronutrients" && !isPremium ? " · Premium" : ""}
                </Text>
                {slots.map((slot) => {
                  const status = slot.failed
                    ? "unavailable"
                    : getHeatmapStatus(slot.summary, metric, isPremium);
                  return (
                    <Pressable
                      accessibilityLabel={t("heatmap.cellLabel", {
                        date: formatLongDate(slot.date, locale),
                        metric: t(`heatmap.metrics.${metric}`),
                        status: t(`heatmap.status.${status}`),
                      })}
                      accessibilityRole="button"
                      key={`${metric}-${slot.date}`}
                      onPress={() => slot.failed ? void loadWeek() : openCell(slot.date, metric)}
                      style={({ pressed }) => [styles.cellTarget, pressed ? styles.pressed : null]}
                    >
                      <View style={[styles.cell, statusStyle(status)]}>
                        {status === "locked" ? <Lock color={colors.lavenderText} size={12} /> : null}
                      </View>
                    </Pressable>
                  );
                })}
              </View>
            ))}
          </View>
        </ScrollView>

        <View style={styles.legend}>
          <LegendItem color={colors.warningBackground} label={t("heatmap.status.under")} />
          <LegendItem color={colors.success} label={t("heatmap.status.met")} />
          <LegendItem color={colors.primarySoft} label={t("heatmap.status.tracked")} />
        </View>
        <Text style={styles.note}>
          {loading ? t("heatmap.loading") : error ? t("heatmap.partialError") : t("heatmap.noUlNote")}
        </Text>
      </Card>

      <Modal
        animationType="slide"
        onRequestClose={() => setSelectedCell(null)}
        transparent
        visible={selectedCell !== null}
      >
        <View style={styles.modalRoot}>
          <Pressable
            accessibilityLabel={t("heatmap.close")}
            accessibilityRole="button"
            onPress={() => setSelectedCell(null)}
            style={styles.backdrop}
          />
          <View style={styles.sheet}>
            <View style={styles.modalHeader}>
              <View style={styles.headingCopy}>
                <Text style={styles.modalTitle}>
                  {selectedCell ? t(`heatmap.metrics.${selectedCell.metric}`) : ""}
                </Text>
                <Text style={styles.subtitle}>
                  {selectedCell ? formatLongDate(selectedCell.date, locale) : ""}
                </Text>
              </View>
              <Pressable
                accessibilityLabel={t("heatmap.close")}
                accessibilityRole="button"
                onPress={() => setSelectedCell(null)}
                style={({ pressed }) => [styles.closeButton, pressed ? styles.pressed : null]}
              >
                <X color={colors.text} size={20} />
              </Pressable>
            </View>
            <ScrollView contentContainerStyle={[styles.modalContent, { paddingBottom: Math.max(insets.bottom, spacing.xl) + spacing.lg }]}>
              {selectedCell && selectedSummary ? (
                <HeatmapDetail
                  locale={locale}
                  metric={selectedCell.metric}
                  summary={selectedSummary}
                />
              ) : (
                <Card style={styles.emptyCard}>
                  <Text style={styles.emptyTitle}>{t("heatmap.noDataTitle")}</Text>
                  <Text style={styles.subtitle}>{t("heatmap.noDataDescription")}</Text>
                </Card>
              )}
              <Text style={styles.disclaimer}>{t("heatmap.medicalDisclaimer")}</Text>
            </ScrollView>
          </View>
        </View>
      </Modal>
    </>
  );
}

function HeatmapDetail({
  locale,
  metric,
  summary,
}: {
  locale: string;
  metric: HeatmapMetric;
  summary: DailySummary;
}) {
  const { t } = useTranslation(["profile", "diary"]);

  if (metric === "micronutrients") {
    const rows = getMicronutrientDetails(summary).filter((row) => row.amount != null);
    if (!rows.length) {
      return (
        <Card style={styles.emptyCard}>
          <Text style={styles.emptyTitle}>{t("heatmap.noMicronutrients")}</Text>
          <Text style={styles.subtitle}>{t("heatmap.sourceCoverageNote")}</Text>
        </Card>
      );
    }
    return (
      <Card style={styles.detailCard}>
        <Text style={styles.detailHeading}>{t("heatmap.micronutrientDetails")}</Text>
        {rows.map((row, index) => {
          const topLog = summary.logs.find((log) => log.id === row.topLogId);
          const comparison = !row.complete || row.goal == null
            ? t("heatmap.dataIncomplete")
            : (row.amount ?? 0) >= row.goal
            ? t("heatmap.referenceMet")
            : t("heatmap.belowReference");
          return (
            <View key={row.key} style={[styles.detailRow, index ? styles.detailDivider : null]}>
              <View style={styles.detailCopy}>
                <Text style={styles.detailLabel}>{t(row.labelKey, { ns: "diary" })}</Text>
                <Text style={styles.detailMeta}>{comparison}</Text>
                {topLog ? (
                  <Text style={styles.detailMeta}>
                    {t("heatmap.topSource", { name: getLogName(topLog, locale) })}
                  </Text>
                ) : null}
              </View>
              <Text style={styles.detailValue}>{formatAmount(row.amount)} {row.unit}</Text>
            </View>
          );
        })}
        <Text style={styles.sourceNote}>{t("heatmap.sourceCoverageNote")}</Text>
      </Card>
    );
  }

  const value = metric === "calories"
    ? summary.total_calories
    : metric === "protein"
    ? summary.total_protein_g
    : summary.total_fiber_g;
  const goal = metric === "calories"
    ? summary.calorie_goal
    : metric === "protein"
    ? summary.protein_goal_g
    : null;
  const unit = metric === "calories" ? "kcal" : "g";
  const contributors = getTopContributors(summary, metric);

  return (
    <>
      <Card style={styles.metricDetailCard}>
        <Text style={styles.detailHeading}>{t("heatmap.dayTotal")}</Text>
        <Text style={styles.metricValue}>{formatAmount(value)} {unit}</Text>
        <Text style={styles.detailMeta}>
          {goal != null
            ? t("heatmap.savedGoal", { goal: formatAmount(goal), unit })
            : t("heatmap.noSavedGoal")}
        </Text>
      </Card>
      <Card style={styles.detailCard}>
        <Text style={styles.detailHeading}>{t("heatmap.topContributors")}</Text>
        {contributors.length ? contributors.map(({ amount, log }, index) => (
          <View key={log.id} style={[styles.detailRow, index ? styles.detailDivider : null]}>
            <Text numberOfLines={2} style={styles.detailLabel}>{index + 1}. {getLogName(log, locale)}</Text>
            <Text style={styles.detailValue}>{formatAmount(amount)} {unit}</Text>
          </View>
        )) : <Text style={styles.subtitle}>{t("heatmap.noContributorData")}</Text>}
      </Card>
    </>
  );
}

function LegendItem({ color, label }: { color: string; label: string }) {
  return (
    <View style={styles.legendItem}>
      <View style={[styles.legendDot, { backgroundColor: color }]} />
      <Text style={styles.legendText}>{label}</Text>
    </View>
  );
}

function statusStyle(status: HeatmapStatus) {
  if (status === "under") {
    return { backgroundColor: colors.warningBackground };
  }
  if (status === "met") {
    return { backgroundColor: colors.success };
  }
  if (status === "tracked") {
    return { backgroundColor: colors.primarySoft };
  }
  if (status === "locked") {
    return { backgroundColor: colors.accentLavender };
  }
  if (status === "unavailable") {
    return { backgroundColor: colors.surface, borderColor: colors.primaryCTA, borderWidth: 1 };
  }
  return { backgroundColor: colors.surfaceMuted, borderColor: colors.border, borderWidth: 1 };
}

function formatWeekday(date: string, locale: string) {
  return new Intl.DateTimeFormat(locale, { weekday: "short" }).format(new Date(`${date}T12:00:00`));
}

function formatLongDate(date: string, locale: string) {
  return new Intl.DateTimeFormat(locale, { day: "numeric", month: "short", year: "numeric" }).format(
    new Date(`${date}T12:00:00`),
  );
}

function formatAmount(value: number | null) {
  if (value == null || !Number.isFinite(value)) {
    return "--";
  }
  return new Intl.NumberFormat(undefined, { maximumFractionDigits: value < 10 ? 1 : 0 }).format(value);
}

function getLogName(log: FoodLogResponse, locale: string) {
  const language = locale.startsWith("en") ? "en" : "vi";
  if (log.food) {
    return language === "vi" ? log.food.name_vi || log.food.name : log.food.name;
  }
  if (log.recipe) {
    return log.recipe.localized_names?.[language]
      || log.recipe.name
      || log.recipe.original_name
      || log.recipe.label;
  }
  return language === "vi" ? "Món đã ghi" : "Logged food";
}

const styles = StyleSheet.create({
  card: {
    gap: spacing.lg,
  },
  headingRow: {
    alignItems: "center",
    flexDirection: "row",
    gap: spacing.md,
    justifyContent: "space-between",
  },
  headingCopy: {
    flex: 1,
    gap: spacing.xs,
  },
  title: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  subtitle: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  retryButton: {
    alignItems: "center",
    backgroundColor: colors.surfaceMuted,
    borderRadius: radius.pill,
    height: 48,
    justifyContent: "center",
    width: 48,
  },
  pressed: {
    opacity: 0.72,
  },
  grid: {
    paddingRight: spacing.sm,
  },
  row: {
    alignItems: "center",
    flexDirection: "row",
  },
  metricLabelSpace: {
    width: 96,
  },
  metricLabel: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "800",
    paddingRight: spacing.sm,
    width: 96,
  },
  dayHeader: {
    alignItems: "center",
    gap: spacing.xs,
    justifyContent: "center",
    minHeight: 48,
    width: 48,
  },
  dayName: {
    color: colors.textMuted,
    fontSize: 11,
    fontWeight: "700",
    textTransform: "capitalize",
  },
  dayNumber: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  cellTarget: {
    alignItems: "center",
    height: 48,
    justifyContent: "center",
    width: 48,
  },
  cell: {
    alignItems: "center",
    borderRadius: radius.sm,
    height: 32,
    justifyContent: "center",
    width: 32,
  },
  legend: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.md,
  },
  legendItem: {
    alignItems: "center",
    flexDirection: "row",
    gap: spacing.xs,
  },
  legendDot: {
    borderRadius: radius.pill,
    height: 10,
    width: 10,
  },
  legendText: {
    color: colors.textMuted,
    fontSize: typography.caption,
  },
  note: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  modalRoot: {
    flex: 1,
    justifyContent: "flex-end",
  },
  backdrop: {
    ...StyleSheet.absoluteFillObject,
    backgroundColor: colors.text,
    opacity: 0.35,
  },
  sheet: {
    backgroundColor: colors.background,
    borderTopLeftRadius: radius.xl,
    borderTopRightRadius: radius.xl,
    maxHeight: "90%",
    overflow: "hidden",
  },
  modalHeader: {
    alignItems: "center",
    borderBottomColor: colors.border,
    borderBottomWidth: 1,
    flexDirection: "row",
    gap: spacing.md,
    paddingHorizontal: spacing.lg,
    paddingVertical: spacing.md,
  },
  modalTitle: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
  },
  closeButton: {
    alignItems: "center",
    backgroundColor: colors.surface,
    borderColor: colors.border,
    borderRadius: radius.pill,
    borderWidth: 1,
    height: 48,
    justifyContent: "center",
    width: 48,
  },
  modalContent: {
    gap: spacing.lg,
    padding: spacing.lg,
  },
  emptyCard: {
    gap: spacing.sm,
    minHeight: 120,
    justifyContent: "center",
  },
  emptyTitle: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  disclaimer: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  detailCard: {
    gap: 0,
  },
  metricDetailCard: {
    gap: spacing.sm,
  },
  detailHeading: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
    marginBottom: spacing.md,
  },
  metricValue: {
    color: colors.primaryCTA,
    fontSize: typography.title,
    fontWeight: "900",
  },
  detailRow: {
    alignItems: "center",
    flexDirection: "row",
    gap: spacing.md,
    minHeight: 64,
    paddingVertical: spacing.sm,
  },
  detailDivider: {
    borderTopColor: colors.border,
    borderTopWidth: 1,
  },
  detailCopy: {
    flex: 1,
    gap: spacing.xs,
  },
  detailLabel: {
    color: colors.text,
    flex: 1,
    fontSize: typography.body,
    fontWeight: "800",
  },
  detailMeta: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  detailValue: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  sourceNote: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
    marginTop: spacing.md,
  },
});
