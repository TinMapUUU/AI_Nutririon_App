import { useCallback, useEffect, useRef, useState } from "react";
import {
  Animated,
  RefreshControl,
  ScrollView,
  StyleSheet,
  Text,
  useWindowDimensions,
  View,
} from "react-native";
import { useFocusEffect, useRouter } from "expo-router";
import {
  Bot,
  Camera,
  ChefHat,
  Flame,
  Plus,
  Scale,
  Sparkles,
  Target,
  Utensils,
} from "lucide-react-native";
import Svg, { Circle } from "react-native-svg";

import { Button } from "@/components/ui/Button";
import { CalendarPicker } from "@/components/ui/CalendarPicker";
import { Card } from "@/components/ui/Card";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { getProfile } from "@/lib/api";
import { useAuthStore } from "@/stores/authStore";
import { useFoodStore } from "@/stores/foodStore";
import type { FoodLogResponse, UserProfile } from "@/types/api";

const mealLabels: Record<FoodLogResponse["meal_type"], string> = {
  breakfast: "Sang",
  lunch: "Trua",
  dinner: "Toi",
  snack: "Phu",
};

const recommendations = [
  {
    title: "Com ga ap chao",
    meta: "Nhieu protein, de can khau phan",
    kcal: 520,
  },
  {
    title: "Goi cuon tom",
    meta: "Nhe bung, hop bua phu",
    kcal: 280,
  },
  {
    title: "Bun bo rau nhieu",
    meta: "Them rau de giu no lau hon",
    kcal: 610,
  },
];

const macroFatColor = "#EAB308";

export default function DashboardScreen() {
  const router = useRouter();
  const { width } = useWindowDimensions();
  const { backendUser } = useAuthStore();
  const {
    selectedDate,
    datesWithLogs,
    dailySummary,
    fetchDailySummary,
    fetchDatesWithLogs,
    setSelectedDate,
    isLoading,
    isRefreshing,
    shouldRefetchDailySummary,
  } = useFoodStore();
  const selectedDateRef = useRef(selectedDate);
  const summaryFetchDebounceRef = useRef<ReturnType<typeof setTimeout> | null>(null);
  const [profile, setProfile] = useState<UserProfile | null>(backendUser?.profile ?? null);
  const [isProfileLoading, setIsProfileLoading] = useState(false);
  const isWide = width >= 980;

  const load = useCallback(async (force = false) => {
    if (force || shouldRefetchDailySummary(selectedDateRef.current)) {
      try {
        await fetchDailySummary(selectedDateRef.current);
      } catch {
        // Error state is stored in foodStore and rendered by Expo without crashing.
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

  const loadDatesWithLogs = useCallback(
    async (month: string) => {
      try {
        await fetchDatesWithLogs(month);
      } catch {
        // Calendar dots are a secondary hint; daily summary remains usable.
      }
    },
    [fetchDatesWithLogs]
  );

  const selectCalendarDate = useCallback(
    (date: string) => {
      selectedDateRef.current = date;
      setSelectedDate(date);
      if (summaryFetchDebounceRef.current) {
        clearTimeout(summaryFetchDebounceRef.current);
      }
      summaryFetchDebounceRef.current = setTimeout(() => {
        void fetchDailySummary(date);
      }, 300);
    },
    [fetchDailySummary, setSelectedDate]
  );

  useEffect(() => {
    selectedDateRef.current = selectedDate;
  }, [selectedDate]);

  useEffect(() => {
    return () => {
      if (summaryFetchDebounceRef.current) {
        clearTimeout(summaryFetchDebounceRef.current);
      }
    };
  }, []);

  useFocusEffect(
    useCallback(() => {
      void load();
    }, [load])
  );

  const calorieGoal = dailySummary?.calorie_goal ?? profile?.daily_calorie_goal ?? null;
  const hasCalorieGoal = calorieGoal !== null && calorieGoal > 0;
  const displayCalorieGoal = calorieGoal ?? 0;
  const calories = dailySummary?.total_calories ?? 0;
  const protein = dailySummary?.total_protein_g ?? 0;
  const carbs = dailySummary?.total_carbs_g ?? 0;
  const fat = dailySummary?.total_fat_g ?? 0;
  const remaining = hasCalorieGoal ? Math.max(displayCalorieGoal - calories, 0) : 0;
  const mealCount = dailySummary?.logs.length ?? 0;
  const proteinGoal = profile?.daily_protein_goal_g ?? 0;
  const carbsGoal = profile?.daily_carbs_goal_g ?? 0;
  const fatGoal = profile?.daily_fat_goal_g ?? 0;
  const weight = profile?.weight_kg ?? null;
  const targetWeight = profile?.target_weight_kg ?? null;
  const isInitialSummaryLoading = (isLoading || isProfileLoading) && !dailySummary;

  function openManualDiary() {
    router.push({
      pathname: "/(tabs)/diary",
      params: {
        meal_type: "lunch",
        mode: "manual",
        open: Date.now().toString(),
      },
    });
  }

  return (
    <ScrollView
      contentContainerStyle={styles.page}
      refreshControl={
        <RefreshControl
          refreshing={isLoading || isRefreshing || isProfileLoading}
          onRefresh={() => void load(true)}
        />
      }
    >
      <View style={styles.content}>
        <View style={[styles.header, isWide ? styles.headerWide : null]}>
          <View style={styles.headerText}>
            <Text style={styles.eyebrow}>AI Nutrition</Text>
            <Text style={styles.greeting}>Xin chao, {backendUser?.name ?? "ban"}</Text>
            <Text style={styles.subtitle}>
              {hasCalorieGoal
                ? `Hom nay con ${formatKcal(remaining)} de dat muc tieu.`
                : "Hoan tat ho so de xem muc tieu."}
            </Text>
          </View>
          <View style={[styles.headerActions, isWide ? styles.headerActionsWide : null]}>
            <Button
              icon={<Camera color={colors.surface} size={18} />}
              onPress={() => router.push("/(tabs)/scan")}
              title="Scan bua an"
              style={isWide ? styles.actionButtonWide : null}
            />
            <Button
              icon={<Plus color={colors.text} size={18} />}
              onPress={openManualDiary}
              title="Them thu cong"
              variant="secondary"
              style={isWide ? styles.actionButtonWide : null}
            />
          </View>
        </View>

        <View style={styles.metricGrid}>
          <MetricCard
            icon={<Target color={colors.primary} size={20} />}
            label="Calories con lai"
            value={hasCalorieGoal ? formatKcal(remaining) : "--"}
            width={isWide ? "23.5%" : "48%"}
          />
          <MetricCard
            icon={<Flame color={colors.accent} size={20} />}
            label="Da nap"
            value={formatKcal(calories)}
            width={isWide ? "23.5%" : "48%"}
          />
          <MetricCard
            icon={<Utensils color={colors.protein} size={20} />}
            label="Bua an hom nay"
            value={`${mealCount}`}
            width={isWide ? "23.5%" : "48%"}
          />
          <MetricCard
            icon={<Scale color={colors.fat} size={20} />}
            label="Muc tieu ngay"
            value={hasCalorieGoal ? formatKcal(displayCalorieGoal) : "--"}
            width={isWide ? "23.5%" : "48%"}
          />
        </View>

        <View style={[styles.dashboardGrid, isWide ? styles.dashboardGridWide : null]}>
          <Card style={[styles.caloriePanel, isWide ? styles.mainPanel : null]}>
            <View style={styles.panelHeader}>
              <View>
                <Text style={styles.sectionTitle}>Tong quan ngay</Text>
                <Text style={styles.sectionSubtitle}>{dailySummary?.date ?? "Hom nay"}</Text>
              </View>
              {hasCalorieGoal ? (
                <View style={styles.statusPill}>
                  <Text style={styles.statusPillText}>{Math.round(progressOf(calories, displayCalorieGoal) * 100)}%</Text>
                </View>
              ) : null}
            </View>
            <CalendarPicker
              selectedDate={selectedDate}
              onDateSelect={selectCalendarDate}
              datesWithLogs={datesWithLogs}
              onMonthChange={loadDatesWithLogs}
            />

            {isInitialSummaryLoading ? (
              <HomeSkeleton />
            ) : hasCalorieGoal ? (
              <View style={[styles.calorieBody, isWide ? styles.calorieBodyWide : null]}>
                <CalorieRing calories={calories} goal={displayCalorieGoal} remaining={remaining} size={isWide ? 220 : 188} />
                <View style={styles.macroStack}>
                  <MacroBar label="Protein" value={protein} goal={proteinGoal} color={colors.protein} />
                  <MacroBar label="Carbs" value={carbs} goal={carbsGoal} color={colors.carbs} />
                  <MacroBar label="Fat" value={fat} goal={fatGoal} color={macroFatColor} />
                </View>
              </View>
            ) : (
              <View style={styles.goalMissing}>
                <Text style={styles.goalMissingTitle}>Hoan tat ho so de xem muc tieu</Text>
                <Text style={styles.goalMissingText}>Cap nhat chieu cao, can nang, muc tieu va muc do van dong trong Profile.</Text>
              </View>
            )}
          </Card>

          <View style={[styles.sideColumn, isWide ? styles.sideColumnWide : null]}>
            <Card style={styles.sidePanel}>
              <View style={styles.iconTitleRow}>
                <Bot color={colors.primary} size={20} />
                <Text style={styles.sectionTitle}>AI coach</Text>
              </View>
              <Text style={styles.coachText}>{getCoachSummary(calories, displayCalorieGoal, mealCount)}</Text>
              <Button
                icon={<Sparkles color={colors.text} size={18} />}
                onPress={() => router.push("/(tabs)/recipes")}
                title="Xem goi y"
                variant="secondary"
              />
            </Card>

            <Card style={styles.sidePanel}>
              <View style={styles.iconTitleRow}>
                <Scale color={colors.primary} size={20} />
                <Text style={styles.sectionTitle}>Tien do can nang</Text>
              </View>
              <View style={styles.weightRow}>
                <Text style={styles.weightValue}>{weight ? `${weight}kg` : "--"}</Text>
                <Text style={styles.weightArrow}>to</Text>
                <Text style={styles.weightValue}>{targetWeight ? `${targetWeight}kg` : "--"}</Text>
              </View>
              <Text style={styles.sectionSubtitle}>
                {profile?.weekly_goal_kg
                  ? `${profile.weekly_goal_kg}kg moi tuan`
                  : "Cap nhat trong Profile de theo doi tien do."}
              </Text>
            </Card>
          </View>
        </View>

        <View style={[styles.lowerGrid, isWide ? styles.lowerGridWide : null]}>
          <Card style={[styles.lowerPanel, isWide ? styles.lowerPanelWide : null]}>
            <View style={styles.panelHeader}>
              <View>
                <Text style={styles.sectionTitle}>Bua an hom nay</Text>
                <Text style={styles.sectionSubtitle}>{mealCount} muc da ghi nhan</Text>
              </View>
              <Button
                icon={<Plus color={colors.text} size={18} />}
                onPress={openManualDiary}
                title="Them"
                variant="ghost"
              />
            </View>

            <View style={styles.list}>
              {dailySummary?.logs.length ? (
                dailySummary.logs.slice(0, 5).map((log) => <MealRow key={log.id} log={log} />)
              ) : (
                <EmptyState
                  title="Chưa có bữa ăn ngày này. Scan món ăn để bắt đầu!"
                  description="Dữ liệu dinh dưỡng sẽ hiện ở đây sau khi bạn ghi bữa ăn."
                />
              )}
            </View>
          </Card>

          <Card style={[styles.lowerPanel, isWide ? styles.lowerPanelWide : null]}>
            <View style={styles.iconTitleRow}>
              <ChefHat color={colors.primary} size={20} />
              <Text style={styles.sectionTitle}>Goi y mon an</Text>
            </View>
            <View style={styles.list}>
              {recommendations.map((item) => (
                <View key={item.title} style={styles.recommendationRow}>
                  <View style={styles.recommendationText}>
                    <Text style={styles.rowTitle}>{item.title}</Text>
                    <Text style={styles.rowMeta}>{item.meta}</Text>
                  </View>
                  <Text style={styles.rowKcal}>{item.kcal} kcal</Text>
                </View>
              ))}
            </View>
          </Card>
        </View>
      </View>
    </ScrollView>
  );
}

function MetricCard({
  icon,
  label,
  value,
  width,
}: {
  icon: React.ReactNode;
  label: string;
  value: string;
  width: `${number}%`;
}) {
  return (
    <Card style={[styles.metricCard, { width }]}>
      <View style={styles.metricIcon}>{icon}</View>
      <Text style={styles.metricValue}>{value}</Text>
      <Text style={styles.metricLabel}>{label}</Text>
    </Card>
  );
}

function CalorieRing({
  calories,
  goal,
  remaining,
  size,
}: {
  calories: number;
  goal: number;
  remaining: number;
  size: number;
}) {
  const strokeWidth = 16;
  const radiusValue = (size - strokeWidth) / 2;
  const circumference = 2 * Math.PI * radiusValue;
  const rawProgress = goal > 0 ? calories / goal : 0;
  const progress = Math.min(rawProgress, 1);
  const strokeDashoffset = circumference * (1 - progress);
  const ringColor = rawProgress > 1 ? colors.danger : rawProgress >= 0.9 ? colors.accent : colors.primary;

  return (
    <View style={styles.ringColumn}>
      <View style={[styles.ringContainer, { width: size, height: size }]}>
        <Svg width={size} height={size}>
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
            stroke={ringColor}
            strokeDasharray={`${circumference} ${circumference}`}
            strokeDashoffset={strokeDashoffset}
            strokeLinecap="round"
            strokeWidth={strokeWidth}
          />
        </Svg>
        <View style={styles.ringCenter}>
          <Text style={styles.ringCalories}>{Math.round(calories).toLocaleString("en-US")}</Text>
          <Text style={styles.ringGoal}>/ {Math.round(goal).toLocaleString("en-US")} kcal</Text>
        </View>
      </View>
      <Text style={styles.remainingText}>Con lai {Math.round(remaining).toLocaleString("en-US")} kcal</Text>
    </View>
  );
}

function MacroBar({
  label,
  value,
  goal,
  color,
}: {
  label: string;
  value: number;
  goal: number;
  color: string;
}) {
  const progress = progressOf(value, goal);

  return (
    <View style={styles.macroBarRow}>
      <Text style={styles.macroBarLabel}>{label}</Text>
      <View style={styles.macroBarTrack}>
        <View style={[styles.macroBarFill, { width: `${Math.round(progress * 100)}%`, backgroundColor: color }]} />
      </View>
      <Text style={styles.macroBarValue}>
        {value.toFixed(1)}g / {Math.round(goal)}g
      </Text>
    </View>
  );
}

function MealRow({ log }: { log: FoodLogResponse }) {
  const name = log.recipe?.label ?? log.recipe?.name ?? log.food?.name_vi ?? log.food?.name ?? "Recipe da xoa";
  const quantityLabel = log.recipe || log.servings_logged
    ? `${log.servings_logged ?? 1} serving`
    : `${Math.round(log.quantity_g)}g`;

  return (
    <View style={styles.mealRow}>
      <View style={styles.mealBadge}>
        <Text style={styles.mealBadgeText}>{mealLabels[log.meal_type]}</Text>
      </View>
      <View style={styles.mealContent}>
        <Text style={styles.rowTitle}>{name}</Text>
        <Text style={styles.rowMeta}>{quantityLabel}</Text>
      </View>
      <Text style={styles.rowKcal}>{Math.round(log.calories_total)} kcal</Text>
    </View>
  );
}

function EmptyState({ title, description }: { title: string; description: string }) {
  return (
    <View style={styles.emptyState}>
      <Text style={styles.emptyTitle}>{title}</Text>
      <Text style={styles.emptyText}>{description}</Text>
    </View>
  );
}

function HomeSkeleton() {
  const opacity = useRef(new Animated.Value(0.4)).current;

  useEffect(() => {
    const animation = Animated.loop(
      Animated.sequence([
        Animated.timing(opacity, {
          toValue: 0.8,
          duration: 650,
          useNativeDriver: true,
        }),
        Animated.timing(opacity, {
          toValue: 0.4,
          duration: 650,
          useNativeDriver: true,
        }),
      ]),
    );

    animation.start();
    return () => animation.stop();
  }, [opacity]);

  return (
    <Animated.View style={[styles.skeletonPanel, { opacity }]}>
      <View style={styles.skeletonRing} />
      <View style={styles.skeletonStack}>
        <View style={styles.skeletonLineWide} />
        <View style={styles.skeletonLine} />
        <View style={styles.skeletonLineWide} />
      </View>
    </Animated.View>
  );
}

function progressOf(value: number, goal: number): number {
  if (goal <= 0) {
    return 0;
  }
  return Math.max(0, Math.min(value / goal, 1));
}

function formatKcal(value: number): string {
  return `${Math.round(value).toLocaleString("en-US")} kcal`;
}

function getCoachSummary(calories: number, goal: number, mealCount: number): string {
  if (mealCount === 0) {
    return "Ban chua ghi nhan bua nao. Nen bat dau bang bua gan nhat de AI co du lieu goi y.";
  }

  const remaining = goal - calories;
  if (remaining > 600) {
    return "Luong calo con kha nhieu. Uu tien mot bua co protein va tinh bot vua phai.";
  }
  if (remaining < 0) {
    return "Hom nay da vuot muc tieu. Bua tiep theo nen nhe hon va nhieu rau.";
  }
  return "Tien do on. Giu khau phan hien tai va them nuoc trong cac bua con lai.";
}

const styles = StyleSheet.create({
  page: {
    backgroundColor: colors.background,
    padding: spacing.xl,
    paddingBottom: 96,
  },
  content: {
    width: "100%",
    maxWidth: 1280,
    alignSelf: "center",
    gap: spacing.lg,
  },
  header: {
    gap: spacing.md,
    paddingTop: spacing.lg,
  },
  headerWide: {
    flexDirection: "row",
    alignItems: "flex-end",
    justifyContent: "space-between",
  },
  headerText: {
    flex: 1,
    gap: spacing.xs,
  },
  eyebrow: {
    color: colors.primary,
    fontSize: typography.caption,
    fontWeight: "900",
    textTransform: "uppercase",
  },
  greeting: {
    color: colors.text,
    fontSize: typography.title,
    fontWeight: "900",
  },
  subtitle: {
    color: colors.textMuted,
    fontSize: typography.body,
  },
  headerActions: {
    gap: spacing.sm,
  },
  headerActionsWide: {
    width: 360,
  },
  actionButtonWide: {
    width: "100%",
  },
  metricGrid: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.md,
  },
  metricCard: {
    minHeight: 124,
    gap: spacing.sm,
  },
  metricIcon: {
    width: 40,
    height: 40,
    borderRadius: radius.md,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surfaceMuted,
  },
  metricValue: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
  },
  metricLabel: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  dashboardGrid: {
    gap: spacing.lg,
  },
  dashboardGridWide: {
    flexDirection: "row",
    alignItems: "stretch",
  },
  mainPanel: {
    flex: 1.45,
  },
  caloriePanel: {
    gap: spacing.lg,
  },
  panelHeader: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
  },
  sectionTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  sectionSubtitle: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "600",
    marginTop: spacing.xs,
  },
  statusPill: {
    minWidth: 56,
    minHeight: 32,
    borderRadius: radius.pill,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surfaceMuted,
    paddingHorizontal: spacing.md,
  },
  statusPillText: {
    color: colors.primaryDark,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  calorieBody: {
    gap: spacing.xl,
    alignItems: "center",
  },
  calorieBodyWide: {
    flexDirection: "row",
    alignItems: "center",
  },
  loadingPanel: {
    minHeight: 260,
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.sm,
  },
  loadingText: {
    color: colors.textMuted,
    fontSize: typography.body,
    fontWeight: "700",
  },
  skeletonPanel: {
    minHeight: 260,
    flexDirection: "row",
    flexWrap: "wrap",
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.xl,
    borderRadius: radius.md,
    backgroundColor: colors.surfaceMuted,
    padding: spacing.xl,
  },
  skeletonRing: {
    width: 168,
    height: 168,
    borderRadius: 84,
    backgroundColor: colors.border,
  },
  skeletonStack: {
    flex: 1,
    minWidth: 180,
    gap: spacing.lg,
  },
  skeletonLine: {
    height: 16,
    width: "72%",
    borderRadius: radius.pill,
    backgroundColor: colors.border,
  },
  skeletonLineWide: {
    height: 16,
    width: "100%",
    borderRadius: radius.pill,
    backgroundColor: colors.border,
  },
  goalMissing: {
    minHeight: 240,
    borderRadius: radius.md,
    backgroundColor: colors.surfaceMuted,
    alignItems: "center",
    justifyContent: "center",
    padding: spacing.xl,
    gap: spacing.sm,
  },
  goalMissingTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
    textAlign: "center",
  },
  goalMissingText: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
    textAlign: "center",
  },
  ringColumn: {
    alignItems: "center",
    gap: spacing.md,
  },
  ringContainer: {
    alignItems: "center",
    justifyContent: "center",
  },
  ringCenter: {
    position: "absolute",
    alignItems: "center",
  },
  ringCalories: {
    color: colors.text,
    fontSize: 40,
    fontWeight: "900",
  },
  ringGoal: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  remainingText: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  macroStack: {
    flex: 1,
    width: "100%",
    gap: spacing.lg,
  },
  macroBarRow: {
    minHeight: 42,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.md,
  },
  macroBarLabel: {
    width: 70,
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "800",
  },
  macroBarTrack: {
    flex: 1,
    height: 12,
    borderRadius: radius.pill,
    backgroundColor: colors.surfaceMuted,
    overflow: "hidden",
  },
  macroBarFill: {
    height: "100%",
    borderRadius: radius.pill,
  },
  macroBarValue: {
    width: 112,
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "800",
    textAlign: "right",
  },
  sideColumn: {
    gap: spacing.lg,
  },
  sideColumnWide: {
    flex: 1,
  },
  sidePanel: {
    flex: 1,
    gap: spacing.md,
  },
  iconTitleRow: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
  },
  coachText: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
  },
  weightRow: {
    flexDirection: "row",
    alignItems: "baseline",
    gap: spacing.md,
  },
  weightValue: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
  },
  weightArrow: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  lowerGrid: {
    gap: spacing.lg,
  },
  lowerGridWide: {
    flexDirection: "row",
  },
  lowerPanel: {
    gap: spacing.md,
  },
  lowerPanelWide: {
    flex: 1,
  },
  list: {
    gap: spacing.sm,
  },
  mealRow: {
    minHeight: 64,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.md,
    borderTopWidth: 1,
    borderTopColor: colors.border,
    paddingTop: spacing.sm,
  },
  mealBadge: {
    minWidth: 48,
    minHeight: 32,
    borderRadius: radius.pill,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surfaceMuted,
    paddingHorizontal: spacing.sm,
  },
  mealBadgeText: {
    color: colors.primaryDark,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  mealContent: {
    flex: 1,
    gap: spacing.xs,
  },
  rowTitle: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "800",
  },
  rowMeta: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "600",
  },
  rowKcal: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  recommendationRow: {
    minHeight: 64,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
    borderTopWidth: 1,
    borderTopColor: colors.border,
    paddingTop: spacing.sm,
  },
  recommendationText: {
    flex: 1,
    gap: spacing.xs,
  },
  emptyState: {
    minHeight: 132,
    borderRadius: radius.md,
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.sm,
    backgroundColor: colors.surfaceMuted,
    padding: spacing.lg,
  },
  emptyTitle: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  emptyText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
    textAlign: "center",
  },
});
