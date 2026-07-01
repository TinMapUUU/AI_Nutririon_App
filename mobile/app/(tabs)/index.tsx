import { useCallback, useEffect } from "react";
import {
  RefreshControl,
  ScrollView,
  StyleSheet,
  Text,
  useWindowDimensions,
  View,
} from "react-native";
import { useRouter } from "expo-router";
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

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { MacroRing } from "@/components/ui/MacroRing";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";
import { useFoodStore } from "@/stores/foodStore";
import type { FoodLogResponse } from "@/types/api";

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

export default function DashboardScreen() {
  const router = useRouter();
  const { width } = useWindowDimensions();
  const { backendUser } = useAuthStore();
  const { dailySummary, fetchDailySummary, isLoading } = useFoodStore();
  const isWide = width >= 980;

  const load = useCallback(async () => {
    try {
      await fetchDailySummary();
    } catch {
      // Error state is stored in foodStore and rendered by Expo without crashing.
    }
  }, [fetchDailySummary]);

  useEffect(() => {
    void load();
  }, [load]);

  const profile = backendUser?.profile;
  const calorieGoal = dailySummary?.calorie_goal ?? profile?.daily_calorie_goal ?? 2000;
  const calories = dailySummary?.total_calories ?? 0;
  const protein = dailySummary?.total_protein_g ?? 0;
  const carbs = dailySummary?.total_carbs_g ?? 0;
  const fat = dailySummary?.total_fat_g ?? 0;
  const remaining = Math.max(calorieGoal - calories, 0);
  const mealCount = dailySummary?.logs.length ?? 0;
  const proteinGoal = profile?.daily_protein_goal_g ?? Math.round((calorieGoal * 0.3) / 4);
  const carbsGoal = profile?.daily_carbs_goal_g ?? Math.round((calorieGoal * 0.4) / 4);
  const fatGoal = profile?.daily_fat_goal_g ?? Math.round((calorieGoal * 0.3) / 9);
  const weight = profile?.weight_kg ?? null;
  const targetWeight = profile?.target_weight_kg ?? null;

  return (
    <ScrollView
      contentContainerStyle={styles.page}
      refreshControl={<RefreshControl refreshing={isLoading} onRefresh={load} />}
    >
      <View style={styles.content}>
        <View style={[styles.header, isWide ? styles.headerWide : null]}>
          <View style={styles.headerText}>
            <Text style={styles.eyebrow}>AI Nutrition</Text>
            <Text style={styles.greeting}>Xin chao, {backendUser?.name ?? "ban"}</Text>
            <Text style={styles.subtitle}>
              Hom nay con {formatKcal(remaining)} kcal de dat muc tieu.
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
              onPress={() => router.push("/(tabs)/diary")}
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
            value={formatKcal(remaining)}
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
            value={formatKcal(calorieGoal)}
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
              <View style={styles.statusPill}>
                <Text style={styles.statusPillText}>{Math.round(progressOf(calories, calorieGoal) * 100)}%</Text>
              </View>
            </View>

            <View style={[styles.calorieBody, isWide ? styles.calorieBodyWide : null]}>
              <MacroRing calories={calories} goal={calorieGoal} size={isWide ? 210 : 184} />
              <View style={styles.macroStack}>
                <MacroProgress label="Protein" value={protein} goal={proteinGoal} color={colors.protein} />
                <MacroProgress label="Carbs" value={carbs} goal={carbsGoal} color={colors.carbs} />
                <MacroProgress label="Fat" value={fat} goal={fatGoal} color={colors.fat} />
              </View>
            </View>
          </Card>

          <View style={[styles.sideColumn, isWide ? styles.sideColumnWide : null]}>
            <Card style={styles.sidePanel}>
              <View style={styles.iconTitleRow}>
                <Bot color={colors.primary} size={20} />
                <Text style={styles.sectionTitle}>AI coach</Text>
              </View>
              <Text style={styles.coachText}>{getCoachSummary(calories, calorieGoal, mealCount)}</Text>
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
                onPress={() => router.push("/(tabs)/diary")}
                title="Them"
                variant="ghost"
              />
            </View>

            <View style={styles.list}>
              {dailySummary?.logs.length ? (
                dailySummary.logs.slice(0, 5).map((log) => <MealRow key={log.id} log={log} />)
              ) : (
                <EmptyState
                  title="Chua co bua an nao"
                  description="Scan anh mon an hoac them thu cong de xem tong dinh duong trong ngay."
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

function MacroProgress({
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
    <View style={styles.macroProgress}>
      <View style={styles.macroProgressTop}>
        <Text style={styles.macroLabel}>{label}</Text>
        <Text style={styles.macroValue}>
          {value.toFixed(1)}g / {goal}g
        </Text>
      </View>
      <View style={styles.progressTrack}>
        <View style={[styles.progressFill, { width: `${Math.round(progress * 100)}%`, backgroundColor: color }]} />
      </View>
    </View>
  );
}

function MealRow({ log }: { log: FoodLogResponse }) {
  const calories = (log.food.calories_per_100g * log.quantity_g) / 100;

  return (
    <View style={styles.mealRow}>
      <View style={styles.mealBadge}>
        <Text style={styles.mealBadgeText}>{mealLabels[log.meal_type]}</Text>
      </View>
      <View style={styles.mealContent}>
        <Text style={styles.rowTitle}>{log.food.name_vi || log.food.name}</Text>
        <Text style={styles.rowMeta}>{Math.round(log.quantity_g)}g</Text>
      </View>
      <Text style={styles.rowKcal}>{Math.round(calories)} kcal</Text>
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
  macroStack: {
    flex: 1,
    width: "100%",
    gap: spacing.lg,
  },
  macroProgress: {
    gap: spacing.sm,
  },
  macroProgressTop: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
  },
  macroLabel: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "800",
  },
  macroValue: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  progressTrack: {
    height: 10,
    borderRadius: radius.pill,
    backgroundColor: colors.surfaceMuted,
    overflow: "hidden",
  },
  progressFill: {
    height: "100%",
    borderRadius: radius.pill,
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
