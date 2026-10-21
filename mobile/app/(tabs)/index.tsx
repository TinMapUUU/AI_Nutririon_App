import { useCallback, useEffect, useRef, useState } from "react";
import {
  Image,
  Pressable,
  RefreshControl,
  ScrollView,
  StyleSheet,
  Text,
  useWindowDimensions,
  View,
} from "react-native";
import { useFocusEffect, useRouter } from "expo-router";
import {
  Camera,
  CloudOff,
  MessageCircle,
  Plus,
  RefreshCw,
  Sparkles,
  Utensils,
} from "lucide-react-native";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";
import Svg, { Circle } from "react-native-svg";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { colors, lineHeights, radius, spacing, typography } from "@/constants/theme";
import { getCoachInsight, getProfile } from "@/lib/api";
import { getCalorieState, getDaypart, normalizeNonnegativeNumber } from "@/lib/home";
import { getRecipeDisplayName } from "@/lib/recipe";
import { useAuthStore } from "@/stores/authStore";
import { useFoodStore } from "@/stores/foodStore";
import { useSubscriptionStore } from "@/stores/subscriptionStore";
import { AdBanner } from "@/components/AdBanner";
import { PasswordReminderBanner } from "@/components/auth/PasswordReminderBanner";
import type { CoachInsight, FoodLogResponse, UserProfile } from "@/types/api";

export default function DashboardScreen() {
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { fontScale, width } = useWindowDimensions();
  const { i18n, t } = useTranslation(["common", "diary"]);
  const { backendUser } = useAuthStore();
  const {
    selectedDate,
    dailySummary,
    fetchDailySummary,
    setSelectedDate,
    isLoading,
    isRefreshing,
    error,
    lastFetchDate,
    lastFetchTime,
    shouldRefetchDailySummary,
  } = useFoodStore();
  const selectedDateRef = useRef(selectedDate);
  const summaryFetchDebounceRef = useRef<ReturnType<typeof setTimeout> | null>(null);
  const [profile, setProfile] = useState<UserProfile | null>(backendUser?.profile ?? null);
  const [coach, setCoach] = useState<CoachInsight | null>(null);
  const [isProfileLoading, setIsProfileLoading] = useState(false);
  const isPremium = useSubscriptionStore((state) => state.isPremium || state.backendEntitled);
  const language = (i18n.resolvedLanguage ?? i18n.language).startsWith("en") ? "en" : "vi";
  const locale = language === "en" ? "en-US" : "vi-VN";
  const useCompactActions = width < 380 || fontScale > 1.2;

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

  useEffect(() => {
    if (!isPremium) {
      setCoach(null);
      return;
    }
    let active = true;
    void getCoachInsight(selectedDate)
      .then((insight) => { if (active) setCoach(insight); })
      .catch(() => { if (active) setCoach(null); });
    return () => { active = false; };
  }, [isPremium, selectedDate]);

  const calorieState = getCalorieState(
    dailySummary?.total_calories ?? 0,
    dailySummary?.calorie_goal ?? profile?.daily_calorie_goal ?? 0,
  );
  const calorieGoal = calorieState.target ?? 0;
  const calories = calorieState.consumed;
  const remaining = calorieState.remaining;
  const protein = normalizeNonnegativeNumber(dailySummary?.total_protein_g ?? 0);
  const carbs = normalizeNonnegativeNumber(dailySummary?.total_carbs_g ?? 0);
  const fat = normalizeNonnegativeNumber(dailySummary?.total_fat_g ?? 0);

  const proteinGoal = profile?.daily_protein_goal_g ?? null;
  const carbsGoal = profile?.daily_carbs_goal_g ?? null;
  const fatGoal = profile?.daily_fat_goal_g ?? null;
  const hasCachedSummary = Boolean(dailySummary && lastFetchDate === selectedDate);
  const daypart = getDaypart(new Date().getHours());
  const fallbackCoachText = !dailySummary?.logs.length
    ? t("diary:home.coach.noMeals")
    : remaining !== null && remaining < 0
    ? t("diary:home.coach.overGoal")
    : calorieGoal > 0 && remaining !== null && remaining > calorieGoal * 0.35
    ? t("diary:home.coach.manyCaloriesLeft")
    : t("diary:home.coach.onTrack");
  const coachText = coach?.observations[0] ?? coach?.next_actions[0] ?? fallbackCoachText;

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
      contentContainerStyle={[styles.page, { paddingBottom: 116 + insets.bottom }]}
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
            <Text maxFontSizeMultiplier={1.5} style={styles.greeting}>
              {t(`diary:home.greetings.${daypart}`, { name: backendUser?.name ?? t("common:pronouns.you") })}
            </Text>
            <Text style={styles.subtitle}>
              {calorieGoal > 0
                ? remaining !== null && remaining < 0
                  ? t("diary:home.overGoal", { kcal: formatNumber(Math.abs(remaining), locale) })
                  : t("diary:home.remainingGoal", { kcal: formatNumber(remaining ?? 0, locale) })
                : t("diary:home.completeProfile")}
            </Text>
          </View>
          <View style={styles.avatar}>
            <Text style={styles.avatarText}>{getInitial(backendUser?.name ?? backendUser?.email)}</Text>
          </View>
        </View>

        {error ? (
          <View style={styles.dataNotice}>
            <CloudOff color={colors.warningText} size={20} />
            <View style={styles.dataNoticeCopy}>
              <Text style={styles.dataNoticeTitle}>
                {hasCachedSummary ? t("diary:home.cachedTitle") : t("diary:home.loadErrorTitle")}
              </Text>
              <Text style={styles.dataNoticeText}>
                {hasCachedSummary && lastFetchTime
                  ? t("diary:home.cachedAt", { time: new Date(lastFetchTime).toLocaleTimeString(locale, { hour: "2-digit", minute: "2-digit" }) })
                  : t("diary:home.loadErrorDescription")}
              </Text>
            </View>
            <Pressable accessibilityLabel={t("diary:home.retry")} accessibilityRole="button" onPress={() => void load(true)} style={styles.retryButton}>
              <RefreshCw color={colors.warningText} size={19} />
            </Pressable>
          </View>
        ) : null}

        <Card style={styles.overviewCard}>
          <Text style={styles.sectionTitle}>{t("diary:home.dailyOverview")}</Text>
          <WeekStrip locale={locale} onSelect={selectDate} selectedDate={selectedDate} />
          {isLoading && !dailySummary ? (
            <HomeNutritionSkeleton label={t("diary:home.loading")} />
          ) : error && !dailySummary ? (
            <View style={styles.loadingArea}>
              <Text style={styles.emptyText}>{t("diary:home.loadErrorDescription")}</Text>
            </View>
          ) : (
            <>
              <CompletionArc
                calorieGoal={calorieGoal}
                calories={calories}
                locale={locale}
                remaining={remaining}
                t={t}
              />
              <View style={styles.macroDivider} />
              <MacroProgressBars
                carbs={carbs}
                carbsGoal={carbsGoal}
                fat={fat}
                fatGoal={fatGoal}
                protein={protein}
                proteinGoal={proteinGoal}
                locale={locale}
                t={t}
              />
            </>
          )}
        </Card>

        {/* Ad Banner - đặt sau overview, cách xa Quick Actions */}
        <AdBanner />

        <PasswordReminderBanner />

        <View style={styles.actionStack}>
          <View style={[styles.actionRow, useCompactActions ? styles.actionRowCompact : null]}>
            <Button icon={<Camera color={colors.ctaText} size={18} />} onPress={() => router.push("/(tabs)/scan")} title={t("diary:home.scanMeal")} style={styles.actionButton} />
            <Button icon={<Plus color={colors.primaryCTA} size={18} />} onPress={openManualDiary} title={t("diary:home.addManual")} variant="secondary" style={styles.actionButton} />
          </View>
          <Button icon={<Utensils color={colors.primaryCTA} size={18} />} onPress={() => router.push("/(tabs)/diary")} title={t("diary:home.viewDiary")} variant="secondary" />
        </View>

        <Card style={styles.coachCard}>
          <Sparkles color={colors.accentLavender} size={72} style={styles.coachMark} />
          <View style={styles.aiBadge}>
            <Sparkles color={colors.lavenderText} size={14} />
            <Text style={styles.aiBadgeText}>AI COACH</Text>
          </View>
          <Text style={styles.coachEyebrow}>{t("diary:home.coach.notice")}</Text>
          <Text style={styles.coachText}>{coachText}</Text>
          {coach?.next_actions.length ? (
            <View style={styles.coachActions}>
              {coach.next_actions.slice(0, 2).map((action) => (
                <Pressable accessibilityRole="button" key={action} onPress={() => router.push("/nutrition-insights")} style={styles.coachAction}>
                  <Text numberOfLines={2} style={styles.coachActionText}>{action}</Text>
                </Pressable>
              ))}
            </View>
          ) : null}
          <Pressable accessibilityRole="button" onPress={() => router.push("/nutrition-insights")} style={styles.coachInput}>
            <MessageCircle color={colors.primaryCTA} size={18} />
            <Text style={styles.coachInputText}>{t("diary:home.coach.ask")}</Text>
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
                onPress={() => router.push("/(tabs)/diary")}
              />
            ))
          ) : (
            <Card style={styles.emptyMeals}>
              <Text style={styles.emptyTitle}>{t("diary:home.emptyTitle")}</Text>
              <Text style={styles.emptyText}>{t("diary:home.emptyDescription")}</Text>
              <Button onPress={() => router.push("/(tabs)/scan")} title={t("diary:home.scanMeal")} style={styles.emptyAction} />
            </Card>
          )}
        </View>
      </View>

      <Pressable accessibilityRole="button" onPress={openManualDiary} style={[styles.fab, { bottom: 92 + insets.bottom }]}>
        <Plus color={colors.ctaText} size={28} />
      </Pressable>
    </ScrollView>
  );
}

function formatDayName(date: Date, locale: string): string {
  if (locale.startsWith("vi")) {
    const day = date.getDay();
    if (day === 0) return "CN";
    return `T${day + 1}`;
  }
  return new Intl.DateTimeFormat(locale, { weekday: "short" }).format(date);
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
              {formatDayName(date, locale)}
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

function CompletionArc({
  calorieGoal,
  calories,
  locale,
  remaining,
  t,
}: {
  calorieGoal: number;
  calories: number;
  locale: string;
  remaining: number | null;
  t: (key: string) => string;
}) {
  const size = 160;
  const strokeWidth = 14;
  const radiusValue = (size - strokeWidth) / 2 - 2;
  const circumference = 2 * Math.PI * radiusValue;

  const arcAngle = 270;
  const arcLength = circumference * (arcAngle / 360);
  const completion = calorieGoal > 0 ? Math.min(calories / calorieGoal, 1) : 0;
  const progressLength = arcLength * completion;

  return (
    <View style={styles.ringWrap}>
      <Svg height={size} width={size}>
        <Circle
          cx={size / 2}
          cy={size / 2}
          fill="transparent"
          r={radiusValue}
          stroke={colors.surfaceMuted}
          strokeDasharray={`${arcLength} ${circumference}`}
          strokeLinecap="round"
          strokeWidth={strokeWidth}
          rotation="135"
          origin={`${size / 2}, ${size / 2}`}
        />
        {progressLength > 0 ? (
          <Circle
            cx={size / 2}
            cy={size / 2}
            fill="transparent"
            r={radiusValue}
            stroke={colors.primaryCTA}
            strokeDasharray={`${progressLength} ${circumference}`}
            strokeLinecap="round"
            strokeWidth={strokeWidth}
            rotation="135"
            origin={`${size / 2}, ${size / 2}`}
          />
        ) : null}
      </Svg>
      <View style={styles.ringCenter}>
        <Text maxFontSizeMultiplier={1.3} style={styles.ringSubLabel}>
          {remaining !== null && remaining < 0
            ? t("diary:home.calorie.over")
            : t("diary:home.calorie.remaining")}
        </Text>
        <Text maxFontSizeMultiplier={1.3} style={styles.ringValue}>
          {calorieGoal > 0 && remaining !== null
            ? `${remaining < 0 ? "+" : ""}${Math.round(Math.abs(remaining))}`
            : "--"}
        </Text>
        <Text maxFontSizeMultiplier={1.3} style={styles.ringUnit}>kcal</Text>
        {calorieGoal > 0 ? (
          <Text maxFontSizeMultiplier={1.3} style={styles.ringConsumed}>
            {formatNumber(calories, locale)} / {formatNumber(calorieGoal, locale)} kcal
          </Text>
        ) : null}
      </View>
    </View>
  );
}

function MacroProgressBars({
  carbs,
  carbsGoal,
  fat,
  fatGoal,
  locale,
  protein,
  proteinGoal,
  t,
}: {
  carbs: number;
  carbsGoal: number | null;
  fat: number;
  fatGoal: number | null;
  locale: string;
  protein: number;
  proteinGoal: number | null;
  t: (key: string) => string;
}) {
  const proteinProgress = proteinGoal && proteinGoal > 0 ? Math.min(protein / proteinGoal, 1) : 0;
  const carbsProgress = carbsGoal && carbsGoal > 0 ? Math.min(carbs / carbsGoal, 1) : 0;
  const fatProgress = fatGoal && fatGoal > 0 ? Math.min(fat / fatGoal, 1) : 0;

  return (
    <View style={styles.macroRow}>
      <View style={styles.macroItem}>
        <View style={styles.macroTrack}>
          <View
            style={[
              styles.macroFill,
              { width: `${Math.max(Math.round(proteinProgress * 100), protein > 0 ? 6 : 0)}%`, backgroundColor: colors.protein },
            ]}
          />
        </View>
        <Text style={styles.macroLabel}>{t("diary:home.macros.protein")}</Text>
        <Text style={styles.macroValue}>{formatMacroValue(protein, proteinGoal, locale)}</Text>
      </View>

      <View style={styles.macroItem}>
        <View style={styles.macroTrack}>
          <View
            style={[
              styles.macroFill,
              { width: `${Math.max(Math.round(carbsProgress * 100), carbs > 0 ? 6 : 0)}%`, backgroundColor: colors.carbs },
            ]}
          />
        </View>
        <Text style={styles.macroLabel}>{t("diary:home.macros.carbs")}</Text>
        <Text style={styles.macroValue}>{formatMacroValue(carbs, carbsGoal, locale)}</Text>
      </View>

      <View style={styles.macroItem}>
        <View style={styles.macroTrack}>
          <View
            style={[
              styles.macroFill,
              { width: `${Math.max(Math.round(fatProgress * 100), fat > 0 ? 6 : 0)}%`, backgroundColor: colors.fat },
            ]}
          />
        </View>
        <Text style={styles.macroLabel}>{t("diary:home.macros.fat")}</Text>
        <Text style={styles.macroValue}>{formatMacroValue(fat, fatGoal, locale)}</Text>
      </View>
    </View>
  );
}

function MealRow({
  fallback,
  locale,
  log,
  mealLabel,
  onPress,
}: {
  fallback: string;
  locale: string;
  log: FoodLogResponse;
  mealLabel: string;
  onPress: () => void;
}) {
  const imageUrl = log.image_url ?? log.recipe?.image_url ?? log.food?.image_url;
  const localizedFoodName = locale.startsWith("en")
    ? log.food?.name ?? log.food?.name_vi
    : log.food?.name_vi ?? log.food?.name;
  const name = log.recipe
    ? getRecipeDisplayName(log.recipe, locale, fallback)
    : localizedFoodName ?? fallback;
  const time = new Date(log.logged_at).toLocaleTimeString(locale, { hour: "2-digit", minute: "2-digit" });
  return (
    <Pressable accessibilityRole="button" onPress={onPress} style={styles.mealCard}>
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
    </Pressable>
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

function formatMacroValue(consumed: number, goal: number | null, locale: string): string {
  const consumedValue = formatNumber(consumed, locale);
  return goal && goal > 0
    ? `${consumedValue} g / ${formatNumber(goal, locale)} g`
    : `${consumedValue} g / --`;
}

function HomeNutritionSkeleton({ label }: { label: string }) {
  return (
    <View accessibilityLabel={label} style={styles.skeletonWrap}>
      <View style={styles.skeletonRing} />
      <View style={styles.skeletonMacroRow}>
        <View style={styles.skeletonMacro} />
        <View style={styles.skeletonMacro} />
        <View style={styles.skeletonMacro} />
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  page: {
    minHeight: "100%",
    backgroundColor: colors.background,
    paddingHorizontal: 20,
    paddingTop: spacing.lg,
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
  headerCopy: { flex: 1, minWidth: 0, gap: 4 },
  greeting: {
    color: colors.primaryCTA,
    flexShrink: 1,
    fontSize: typography.title,
    lineHeight: lineHeights.title,
    fontWeight: "900",
  },
  subtitle: { color: colors.textMuted, fontSize: typography.body, lineHeight: lineHeights.body },
  avatar: {
    width: 52,
    height: 52,
    borderRadius: radius.pill,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surfaceMuted,
    flexShrink: 0,
  },
  avatarText: { color: colors.primaryCTA, fontSize: 20, fontWeight: "900" },
  actionStack: { gap: spacing.sm },
  actionRow: { flexDirection: "row", gap: 12 },
  actionRowCompact: { flexDirection: "column" },
  actionButton: { flex: 1, minWidth: 0, paddingHorizontal: 8 },
  dataNotice: {
    minHeight: 64,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.md,
    borderRadius: radius.md,
    backgroundColor: colors.warningBackground,
    padding: spacing.md,
  },
  dataNoticeCopy: { flex: 1, gap: 2 },
  dataNoticeTitle: { color: colors.warningText, fontSize: 13, fontWeight: "900" },
  dataNoticeText: { color: colors.warningText, fontSize: 12, lineHeight: 17 },
  retryButton: { width: 48, height: 48, alignItems: "center", justifyContent: "center" },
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
  overviewCard: { gap: 16, borderWidth: 1, borderColor: colors.border, padding: 20 },
  sectionTitle: { color: colors.primaryCTA, fontSize: 22, lineHeight: 28, fontWeight: "900" },
  weekRow: { flexDirection: "row", justifyContent: "space-between" },
  dayItem: { alignItems: "center", flex: 1, gap: 6, minWidth: 0 },
  dayName: { color: colors.textMuted, fontSize: 12, textTransform: "uppercase", fontWeight: "700" },
  dayNameSelected: { color: colors.primaryCTA, fontWeight: "900" },
  dayCircle: { width: 38, height: 38, borderRadius: 19, alignItems: "center", justifyContent: "center" },
  dayCircleSelected: { backgroundColor: colors.primaryCTA },
  dayNumber: { color: colors.textMuted, fontSize: 14, fontWeight: "800" },
  dayNumberSelected: { color: colors.ctaText, fontWeight: "900" },
  loadingArea: { minHeight: 174, alignItems: "center", justifyContent: "center" },
  ringWrap: { width: 160, height: 160, alignSelf: "center", alignItems: "center", justifyContent: "center", marginVertical: 4 },
  ringCenter: { position: "absolute", alignItems: "center", justifyContent: "center" },
  ringSubLabel: { color: colors.textMuted, fontSize: 12, fontWeight: "700" },
  ringValue: { color: colors.primaryCTA, fontSize: 32, fontWeight: "900", marginVertical: 1 },
  ringUnit: { color: colors.textMuted, fontSize: 12, fontWeight: "700" },
  ringConsumed: { color: colors.textMuted, fontSize: 10, fontWeight: "700", marginTop: 3 },
  macroDivider: { height: 1, backgroundColor: colors.border, marginVertical: 4 },
  macroRow: { flexDirection: "row", justifyContent: "space-between", gap: 12, paddingTop: 4 },
  macroItem: { flex: 1, gap: 6 },
  macroTrack: { height: 8, borderRadius: 4, backgroundColor: colors.surfaceMuted, overflow: "hidden" },
  macroFill: { height: "100%", borderRadius: 4 },
  macroLabel: { color: colors.textMuted, fontSize: 11, fontWeight: "800", letterSpacing: 0.5 },
  macroValue: { color: colors.primaryCTA, fontSize: 13, lineHeight: 18, fontWeight: "900" },
  skeletonWrap: { minHeight: 250, alignItems: "center", justifyContent: "center", gap: spacing.xl },
  skeletonRing: {
    width: 152,
    height: 152,
    borderRadius: 76,
    borderWidth: 14,
    borderColor: colors.surfaceMuted,
  },
  skeletonMacroRow: { width: "100%", flexDirection: "row", gap: spacing.md },
  skeletonMacro: { flex: 1, height: 42, borderRadius: radius.sm, backgroundColor: colors.surfaceMuted },
  coachCard: { minHeight: 188, borderColor: colors.accentLavender, borderWidth: 1.5, gap: spacing.md, overflow: "hidden", padding: 20 },
  aiBadge: { alignSelf: "flex-start", flexDirection: "row", alignItems: "center", gap: 5, borderRadius: radius.pill, backgroundColor: colors.accentLavender, paddingHorizontal: 11, paddingVertical: 6 },
  aiBadgeText: { color: colors.lavenderText, fontSize: 12, fontWeight: "900" },
  coachMark: { position: "absolute", right: 18, top: 8, opacity: 0.22 },
  coachEyebrow: { color: colors.primaryCTA, fontSize: typography.caption, fontWeight: "900", textTransform: "uppercase" },
  coachText: { color: colors.text, fontSize: 16, lineHeight: 25, paddingRight: 10 },
  coachActions: { flexDirection: "row", flexWrap: "wrap", gap: spacing.sm },
  coachAction: { alignSelf: "flex-start", minHeight: 40, justifyContent: "center", borderRadius: radius.pill, borderWidth: 1, borderColor: colors.accentLavender, paddingHorizontal: 14 },
  coachActionText: { color: colors.primaryCTA, fontSize: 12, fontWeight: "800" },
  coachInput: { minHeight: 48, flexDirection: "row", alignItems: "center", gap: spacing.sm, borderWidth: 1, borderColor: colors.border, borderRadius: radius.md, backgroundColor: colors.surface, paddingHorizontal: spacing.md },
  coachInputText: { flex: 1, color: colors.textMuted, fontSize: typography.body },
  mealsHeader: { marginTop: 2 },
  mealList: { gap: 10 },
  mealCard: { minHeight: 78, flexDirection: "row", alignItems: "center", gap: 12, borderWidth: 1, borderColor: colors.border, borderRadius: radius.lg, backgroundColor: colors.surface, padding: 12 },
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
  emptyAction: { marginTop: spacing.sm, minWidth: 180 },
  fab: { position: "absolute", right: 24, bottom: 92, width: 58, height: 58, borderRadius: 29, backgroundColor: colors.primaryCTA, alignItems: "center", justifyContent: "center", elevation: 6, shadowColor: colors.text, shadowOpacity: 0.2, shadowRadius: 10, shadowOffset: { width: 0, height: 5 } },
});
