import { useCallback, useEffect, useRef, useState } from "react";
import {
  ActivityIndicator,
  Image,
  Pressable,
  RefreshControl,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from "react-native";
import { useFocusEffect, useRouter } from "expo-router";
import {
  Bot,
  Camera,
  Flag,
  Flame,
  Plus,
  Sparkles,
  Target,
  Utensils,
} from "lucide-react-native";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";
import Svg, { Circle } from "react-native-svg";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { getProfile } from "@/lib/api";
import { useAuthStore } from "@/stores/authStore";
import { useFoodStore } from "@/stores/foodStore";
import type { FoodLogResponse, UserProfile } from "@/types/api";

export default function DashboardScreen() {
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { i18n, t } = useTranslation(["common", "diary"]);
  const { backendUser } = useAuthStore();
  const {
    selectedDate,
    dailySummary,
    fetchDailySummary,
    setSelectedDate,
    isLoading,
    isRefreshing,
    shouldRefetchDailySummary,
  } = useFoodStore();
  const selectedDateRef = useRef(selectedDate);
  const summaryFetchDebounceRef = useRef<ReturnType<typeof setTimeout> | null>(null);
  const [profile, setProfile] = useState<UserProfile | null>(backendUser?.profile ?? null);
  const [isProfileLoading, setIsProfileLoading] = useState(false);
  const language = (i18n.resolvedLanguage ?? i18n.language).startsWith("en") ? "en" : "vi";
  const locale = language === "en" ? "en-US" : "vi-VN";

  const load = useCallback(async (force = false) => {
    if (force || shouldRefetchDailySummary(selectedDateRef.current)) {
      try {
        await fetchDailySummary(selectedDateRef.current);
      } catch {
        // foodStore owns the inline error state.
      }
    }

    if (force || !profile) {
      setIsProfileLoading(true);
      try {
        setProfile(await getProfile());
      } catch {
        setProfile(backendUser?.profile ?? null);
      } finally {
        setIsProfileLoading(false);
      }
    }
  }, [backendUser?.profile, fetchDailySummary, profile, shouldRefetchDailySummary]);

  useEffect(() => {
    selectedDateRef.current = selectedDate;
  }, [selectedDate]);

  useEffect(() => () => {
    if (summaryFetchDebounceRef.current) {
      clearTimeout(summaryFetchDebounceRef.current);
    }
  }, []);

  useFocusEffect(useCallback(() => {
    void load();
  }, [load]));

  const calorieGoal = dailySummary?.calorie_goal ?? profile?.daily_calorie_goal ?? 0;
  const calories = dailySummary?.total_calories ?? 0;
  const remaining = calorieGoal > 0 ? Math.max(calorieGoal - calories, 0) : 0;
  const mealCount = dailySummary?.logs.length ?? 0;
  const completion = calorieGoal > 0 ? Math.min(calories / calorieGoal, 1) : 0;
  const coachKey = getCoachSummaryKey(calories, calorieGoal, mealCount);

  function selectDate(date: string) {
    selectedDateRef.current = date;
    setSelectedDate(date);
    if (summaryFetchDebounceRef.current) {
      clearTimeout(summaryFetchDebounceRef.current);
    }
    summaryFetchDebounceRef.current = setTimeout(() => {
      void fetchDailySummary(date);
    }, 250);
  }

  function openManualDiary() {
    router.push({
      pathname: "/(tabs)/diary",
      params: { meal_type: "lunch", mode: "manual", open: Date.now().toString() },
    });
  }

  return (
    <ScrollView
      contentContainerStyle={[styles.page, { paddingTop: Math.max(insets.top, spacing.lg) }]}
      refreshControl={(
        <RefreshControl
          refreshing={isLoading || isRefreshing || isProfileLoading}
          onRefresh={() => void load(true)}
          tintColor={colors.primaryCTA}
        />
      )}
    >
      <View style={styles.content}>
        <View style={styles.header}>
          <View style={styles.headerCopy}>
            <Text style={styles.greeting} numberOfLines={1}>
              {t("diary:home.greeting", { name: backendUser?.name ?? t("common:pronouns.you") })}
            </Text>
            <Text style={styles.subtitle}>
              {calorieGoal > 0
                ? t("diary:home.remainingGoal", { kcal: formatNumber(remaining, locale) })
                : t("diary:home.completeProfile")}
            </Text>
          </View>
          <View style={styles.avatar}>
            <Text style={styles.avatarText}>{getInitial(backendUser?.name ?? backendUser?.email)}</Text>
          </View>
        </View>

        <View style={styles.actionRow}>
          <Button
            icon={<Camera color={colors.ctaText} size={18} />}
            onPress={() => router.push("/(tabs)/scan")}
            title={t("diary:home.scanMeal")}
            style={styles.actionButton}
          />
          <Button
            icon={<Plus color={colors.primaryCTA} size={18} />}
            onPress={openManualDiary}
            title={t("diary:home.addManual")}
            variant="secondary"
            style={styles.actionButton}
          />
        </View>

        <View style={styles.metricGrid}>
          <MetricCard
            icon={<Target color={colors.primary} size={17} />}
            label={t("diary:home.metrics.remainingCalories")}
            value={calorieGoal > 0 ? formatNumber(remaining, locale) : "--"}
            unit="kcal"
          />
          <MetricCard
            icon={<Flame color={colors.accent} size={17} />}
            label={t("diary:home.metrics.consumed")}
            value={formatNumber(calories, locale)}
            unit="kcal"
          />
          <MetricCard
            icon={<Utensils color={colors.primary} size={17} />}
            label={t("diary:home.metrics.mealsToday")}
            value={String(mealCount)}
            unit={language === "en" ? "meals" : "bữa"}
          />
          <MetricCard
            icon={<Flag color={colors.accent} size={17} />}
            label={t("diary:home.metrics.dailyGoal")}
            value={calorieGoal > 0 ? formatNumber(calorieGoal, locale) : "--"}
            unit="kcal"
          />
        </View>

        <Card style={styles.overviewCard}>
          <Text style={styles.sectionTitle}>{t("diary:home.dailyOverview")}</Text>
          <WeekStrip selectedDate={selectedDate} locale={locale} onSelect={selectDate} />
          {isLoading && !dailySummary ? (
            <View style={styles.loadingArea}>
              <ActivityIndicator color={colors.primaryCTA} size="large" />
            </View>
          ) : (
            <CompletionRing completion={completion} />
          )}
        </Card>

        <Card style={styles.coachCard}>
          <View style={styles.aiBadge}>
            <Sparkles color={colors.lavenderText} size={14} />
            <Text style={styles.aiBadgeText}>AI Coach</Text>
          </View>
          <Bot color={colors.accentLavender} size={72} strokeWidth={1.5} style={styles.coachMark} />
          <Text style={styles.coachText}>“{t(`diary:home.coach.${coachKey}`)}”</Text>
          <Pressable
            accessibilityRole="button"
            onPress={() => router.push("/(tabs)/recipes")}
            style={styles.coachAction}
          >
            <Text style={styles.coachActionText}>{t("diary:home.viewSuggestions")}</Text>
          </Pressable>
        </Card>

        <View style={styles.mealsHeader}>
          <Text style={styles.sectionTitle}>{t("diary:home.mealsToday")}</Text>
        </View>
        <View style={styles.mealList}>
          {dailySummary?.logs.length ? (
            dailySummary.logs.slice(0, 4).map((log) => (
              <MealRow
                key={log.id}
                log={log}
                locale={locale}
                fallback={t("diary:home.deletedRecipe")}
                mealLabel={t(`diary:mealTypes.${log.meal_type}`)}
              />
            ))
          ) : (
            <Card style={styles.emptyMeals}>
              <Text style={styles.emptyTitle}>{t("diary:home.emptyTitle")}</Text>
              <Text style={styles.emptyText}>{t("diary:home.emptyDescription")}</Text>
            </Card>
          )}
        </View>
      </View>

      <Pressable accessibilityRole="button" onPress={openManualDiary} style={styles.fab}>
        <Plus color={colors.ctaText} size={28} />
      </Pressable>
    </ScrollView>
  );
}

function MetricCard({
  icon,
  label,
  unit,
  value,
}: {
  icon: React.ReactNode;
  label: string;
  unit: string;
  value: string;
}) {
  return (
    <Card style={styles.metricCard}>
      <View style={styles.metricLabelRow}>
        {icon}
        <Text style={styles.metricLabel} numberOfLines={2}>{label}</Text>
      </View>
      <View style={styles.metricValueRow}>
        <Text style={styles.metricValue}>{value}</Text>
        <Text style={styles.metricUnit}>{unit}</Text>
      </View>
    </Card>
  );
}

function WeekStrip({
  locale,
  onSelect,
  selectedDate,
}: {
  locale: string;
  onSelect: (date: string) => void;
  selectedDate: string;
}) {
  const dates = getNearbyDates(selectedDate);
  return (
    <View style={styles.weekRow}>
      {dates.map((date) => {
        const key = formatDateKey(date);
        const selected = key === selectedDate;
        return (
          <Pressable
            accessibilityRole="button"
            accessibilityState={{ selected }}
            key={key}
            onPress={() => onSelect(key)}
            style={styles.dayItem}
          >
            <Text style={[styles.dayName, selected ? styles.dayNameSelected : null]}>
              {new Intl.DateTimeFormat(locale, { weekday: "short" }).format(date)}
            </Text>
            <View style={[styles.dayCircle, selected ? styles.dayCircleSelected : null]}>
              <Text style={[styles.dayNumber, selected ? styles.dayNumberSelected : null]}>
                {date.getDate()}
              </Text>
            </View>
          </Pressable>
        );
      })}
    </View>
  );
}

function CompletionRing({ completion }: { completion: number }) {
  const size = 150;
  const strokeWidth = 12;
  const radiusValue = (size - strokeWidth) / 2;
  const circumference = Math.PI * 2 * radiusValue;
  const percent = Math.round(completion * 100);
  return (
    <View style={styles.ringWrap}>
      <Svg height={size} width={size}>
        <Circle
          cx={size / 2}
          cy={size / 2}
          fill="transparent"
          r={radiusValue}
          stroke={colors.surfaceMuted}
          strokeWidth={strokeWidth}
        />
        <Circle
          cx={size / 2}
          cy={size / 2}
          fill="transparent"
          origin={`${size / 2}, ${size / 2}`}
          r={radiusValue}
          rotation="-90"
          stroke={colors.primary}
          strokeDasharray={`${circumference} ${circumference}`}
          strokeDashoffset={circumference * (1 - completion)}
          strokeLinecap="round"
          strokeWidth={strokeWidth}
        />
      </Svg>
      <View style={styles.ringCenter}>
        <Text style={styles.ringValue}>{percent}%</Text>
        <Text style={styles.ringLabel}>{percent === 100 ? "hoàn tất" : "hoàn thành"}</Text>
      </View>
    </View>
  );
}

function MealRow({
  fallback,
  locale,
  log,
  mealLabel,
}: {
  fallback: string;
  locale: string;
  log: FoodLogResponse;
  mealLabel: string;
}) {
  const imageUrl = log.image_url ?? log.recipe?.image_url ?? log.food?.image_url;
  const localizedFoodName = locale.startsWith("en")
    ? log.food?.name ?? log.food?.name_vi
    : log.food?.name_vi ?? log.food?.name;
  const name = log.recipe?.label ?? log.recipe?.name ?? localizedFoodName ?? fallback;
  const time = new Date(log.logged_at).toLocaleTimeString(locale, { hour: "2-digit", minute: "2-digit" });
  return (
    <Card style={styles.mealCard}>
      {imageUrl ? (
        <Image source={{ uri: imageUrl }} style={styles.mealImage} />
      ) : (
        <View style={styles.mealImageFallback}>
          <Utensils color={colors.primaryCTA} size={22} />
        </View>
      )}
      <View style={styles.mealCopy}>
        <Text numberOfLines={1} style={styles.mealName}>{name}</Text>
        <Text style={styles.mealMeta}>{mealLabel} · {time}</Text>
      </View>
      <View style={styles.mealKcalWrap}>
        <Text style={styles.mealKcal}>{Math.round(log.calories_total)}</Text>
        <Text style={styles.mealKcalUnit}>kcal</Text>
      </View>
    </Card>
  );
}

function getNearbyDates(value: string): Date[] {
  const selected = new Date(`${value}T12:00:00`);
  return Array.from({ length: 5 }, (_, index) => {
    const date = new Date(selected);
    date.setDate(selected.getDate() + index - 2);
    return date;
  });
}

function formatDateKey(date: Date): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

function formatNumber(value: number, locale: string): string {
  return Math.round(value).toLocaleString(locale);
}

function getInitial(value: string | null | undefined): string {
  return value?.trim().charAt(0).toUpperCase() || "M";
}

function getCoachSummaryKey(calories: number, goal: number, mealCount: number): string {
  if (mealCount === 0) return "noMeals";
  const remaining = goal - calories;
  if (remaining > 600) return "manyCaloriesLeft";
  if (remaining < 0) return "overGoal";
  return "onTrack";
}

const styles = StyleSheet.create({
  page: {
    minHeight: "100%",
    backgroundColor: colors.background,
    paddingHorizontal: 20,
    paddingBottom: 116,
  },
  content: {
    width: "100%",
    maxWidth: 560,
    alignSelf: "center",
    gap: 22,
  },
  header: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.lg,
  },
  headerCopy: { flex: 1, gap: 4 },
  greeting: {
    color: colors.primaryCTA,
    fontSize: 28,
    lineHeight: 34,
    fontWeight: "900",
  },
  subtitle: { color: colors.textMuted, fontSize: 15, lineHeight: 21 },
  avatar: {
    width: 52,
    height: 52,
    borderRadius: radius.pill,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surfaceMuted,
  },
  avatarText: { color: colors.primaryCTA, fontSize: 20, fontWeight: "900" },
  actionRow: { flexDirection: "row", gap: 12 },
  actionButton: { flex: 1, paddingHorizontal: 10 },
  metricGrid: { flexDirection: "row", flexWrap: "wrap", gap: 12 },
  metricCard: {
    width: "48%",
    minHeight: 132,
    justifyContent: "space-between",
    borderWidth: 1,
    borderColor: colors.border,
    padding: 16,
    elevation: 1,
    shadowColor: colors.text,
    shadowOpacity: 0.04,
    shadowRadius: 10,
    shadowOffset: { width: 0, height: 4 },
  },
  metricLabelRow: { flexDirection: "row", alignItems: "flex-start", gap: 7 },
  metricLabel: { flex: 1, color: colors.textMuted, fontSize: 13, lineHeight: 18, fontWeight: "700" },
  metricValueRow: { flexDirection: "row", alignItems: "baseline", gap: 4 },
  metricValue: { color: colors.primaryCTA, fontSize: 28, fontWeight: "900" },
  metricUnit: { color: colors.textMuted, fontSize: 12, fontWeight: "700" },
  overviewCard: { gap: 18, borderWidth: 1, borderColor: colors.border, padding: 20 },
  sectionTitle: { color: colors.primaryCTA, fontSize: 22, lineHeight: 28, fontWeight: "900" },
  weekRow: { flexDirection: "row", justifyContent: "space-between" },
  dayItem: { alignItems: "center", gap: 8, minWidth: 48 },
  dayName: { color: colors.textMuted, fontSize: 12, textTransform: "uppercase", fontWeight: "700" },
  dayNameSelected: { color: colors.primaryCTA, fontWeight: "900" },
  dayCircle: { width: 38, height: 38, borderRadius: 19, alignItems: "center", justifyContent: "center" },
  dayCircleSelected: { backgroundColor: colors.primaryCTA },
  dayNumber: { color: colors.textMuted, fontSize: 14, fontWeight: "800" },
  dayNumberSelected: { color: colors.ctaText },
  loadingArea: { minHeight: 174, alignItems: "center", justifyContent: "center" },
  ringWrap: { width: 150, height: 150, alignSelf: "center", alignItems: "center", justifyContent: "center", marginVertical: 8 },
  ringCenter: { position: "absolute", alignItems: "center" },
  ringValue: { color: colors.primaryCTA, fontSize: 29, fontWeight: "900" },
  ringLabel: { color: colors.textMuted, fontSize: 12, marginTop: 2 },
  coachCard: { minHeight: 188, borderColor: colors.accentLavender, borderWidth: 1.5, gap: 16, overflow: "hidden", padding: 20 },
  aiBadge: { alignSelf: "flex-start", flexDirection: "row", alignItems: "center", gap: 5, borderRadius: radius.pill, backgroundColor: colors.accentLavender, paddingHorizontal: 11, paddingVertical: 6 },
  aiBadgeText: { color: colors.lavenderText, fontSize: 12, fontWeight: "900" },
  coachMark: { position: "absolute", right: 18, top: 8, opacity: 0.22 },
  coachText: { color: colors.text, fontSize: 16, lineHeight: 25, paddingRight: 10 },
  coachAction: { alignSelf: "flex-start", minHeight: 40, justifyContent: "center", borderRadius: radius.pill, borderWidth: 1, borderColor: colors.accentLavender, paddingHorizontal: 14 },
  coachActionText: { color: colors.primaryCTA, fontSize: 12, fontWeight: "800" },
  mealsHeader: { marginTop: 2 },
  mealList: { gap: 10 },
  mealCard: { minHeight: 78, flexDirection: "row", alignItems: "center", gap: 12, borderWidth: 1, borderColor: colors.border, padding: 12 },
  mealImage: { width: 54, height: 54, borderRadius: 10 },
  mealImageFallback: { width: 54, height: 54, borderRadius: 10, alignItems: "center", justifyContent: "center", backgroundColor: colors.surfaceMuted },
  mealCopy: { flex: 1, gap: 4 },
  mealName: { color: colors.text, fontSize: 16, fontWeight: "900" },
  mealMeta: { color: colors.textMuted, fontSize: 12 },
  mealKcalWrap: { alignItems: "flex-end", gap: 2 },
  mealKcal: { color: colors.primaryCTA, fontSize: 18, fontWeight: "900" },
  mealKcalUnit: { color: colors.textMuted, fontSize: 11 },
  emptyMeals: { minHeight: 110, alignItems: "center", justifyContent: "center", gap: 6, borderStyle: "dashed" },
  emptyTitle: { color: colors.text, fontSize: 15, fontWeight: "900" },
  emptyText: { color: colors.textMuted, fontSize: 12, textAlign: "center" },
  fab: { position: "absolute", right: 24, bottom: 92, width: 58, height: 58, borderRadius: 29, backgroundColor: colors.primaryCTA, alignItems: "center", justifyContent: "center", elevation: 6, shadowColor: colors.text, shadowOpacity: 0.2, shadowRadius: 10, shadowOffset: { width: 0, height: 5 } },
});
