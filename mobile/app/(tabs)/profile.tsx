import { useCallback, useEffect, useMemo, useState } from "react";
import {
  Alert,
  Pressable,
  RefreshControl,
  ScrollView,
  StyleSheet,
  Text,
  useWindowDimensions,
  View,
} from "react-native";
import { useRouter } from "expo-router";
import { Crown, Save, Settings, Target } from "lucide-react-native";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { ScrollPicker } from "@/components/ui/ScrollPicker";
import { getApiErrorMessage, getEntitlement, syncRevenueCatEntitlement } from "@/lib/api";
import { openRevenueCatCheckout, type PremiumProductId } from "@/lib/payments";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";
import type { Subscription, UserProfile, WeightGoalResponse } from "@/types/api";

const goals = [
  { label: "Giam can", value: "lose_weight" },
  { label: "Duy tri", value: "maintain" },
  { label: "Tang co", value: "gain_muscle" },
] as const;

const activityLevels = [
  { label: "It van dong", value: "sedentary" },
  { label: "Nhe", value: "light" },
  { label: "Vua", value: "moderate" },
  { label: "Nhieu", value: "active" },
  { label: "Rat nhieu", value: "very_active" },
] as const;

type GoalValue = (typeof goals)[number]["value"];
type ActivityValue = (typeof activityLevels)[number]["value"];

export default function ProfileScreen() {
  const router = useRouter();
  const { width } = useWindowDimensions();
  const {
    backendUser,
    activeWeightGoal,
    loadActiveWeightGoal,
    loadWeightGoalHistory,
    updateProfileAge,
    updateWeightGoal,
    weightGoalHistory,
    isLoading: authLoading,
  } = useAuthStore();
  const [subscription, setSubscription] = useState<Subscription | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [saveMessage, setSaveMessage] = useState<string | null>(null);
  const [age, setAge] = useState(30);
  const [height, setHeight] = useState(170);
  const [weight, setWeight] = useState(60);
  const [targetWeight, setTargetWeight] = useState("");
  const [targetDate, setTargetDate] = useState("");
  const [weeklyGoal, setWeeklyGoal] = useState("");
  const [goal, setGoal] = useState<GoalValue>("maintain");
  const [activityLevel, setActivityLevel] = useState<ActivityValue>("moderate");
  const isWide = width >= 980;

  const loadSubscription = useCallback(async () => {
      setLoading(true);
      setError(null);
      try {
      const entitlement = await getEntitlement();
      setSubscription(entitlement.subscription);
    } catch (error) {
      const message = getApiErrorMessage(error);
      if (!message.toLowerCase().includes("not found")) {
        setError(message);
      }
      setSubscription(null);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void loadSubscription();
    void loadActiveWeightGoal();
    void loadWeightGoalHistory();
  }, [loadActiveWeightGoal, loadSubscription, loadWeightGoalHistory]);

  useEffect(() => {
    const profile = backendUser?.profile;
    const nextGoal = activeWeightGoal?.goal ?? profile?.goal;
    const nextActivityLevel = activeWeightGoal?.activity_level ?? profile?.activity_level;
    setAge(backendUser?.age ?? 30);
    setHeight(formatInitialInteger(profile?.height_cm, 170));
    setWeight(formatInitialInteger(activeWeightGoal?.current_weight_kg ?? profile?.weight_kg, 60));
    setTargetWeight(formatInitialNumber(activeWeightGoal?.target_weight_kg ?? profile?.target_weight_kg));
    setTargetDate(activeWeightGoal?.target_date ?? profile?.target_date ?? "");
    setWeeklyGoal(formatInitialNumber(activeWeightGoal?.weekly_rate_kg ?? profile?.weekly_goal_kg));
    setGoal(isGoalValue(nextGoal) ? nextGoal : "maintain");
    setActivityLevel(isActivityValue(nextActivityLevel) ? nextActivityLevel : "moderate");
  }, [activeWeightGoal, backendUser]);

  const canSave = useMemo(() => {
    return age >= 10 && age <= 100 && height > 80 && weight > 25;
  }, [age, height, weight]);

  async function handleSaveProfile() {
    setSaveMessage(null);
    try {
      let nextGoal: WeightGoalResponse | null = null;
      const ageChanged = age !== backendUser?.age;
      const goalChanged = hasWeightGoalChanged({
        activeWeightGoal,
        activityLevel,
        goal,
        height,
        profile,
        targetDate,
        targetWeight,
        weeklyGoal,
        weight,
      });

      if (ageChanged) {
        nextGoal = await updateProfileAge(age);
      }

      if (goalChanged) {
        nextGoal = await updateWeightGoal({
          height_cm: height,
          weight_kg: weight,
          target_weight_kg: parseOptionalNumber(targetWeight),
          target_date: targetDate.trim() || undefined,
          weekly_goal_kg: parseOptionalNumber(weeklyGoal),
          goal,
          activity_level: activityLevel,
        });
      }

      if (!nextGoal) {
        nextGoal = activeWeightGoal;
      }
      setSaveMessage(
        nextGoal ? `Da cap nhat muc tieu: ${nextGoal.daily_calorie_goal} kcal/ngay.` : "Da cap nhat profile.",
      );
    } catch {
      Alert.alert("Cap nhat that bai", "Kiem tra thong tin va thu lai.");
    }
  }

  function handleRefresh() {
    void loadSubscription();
    void loadActiveWeightGoal();
    void loadWeightGoalHistory();
  }

  async function handleUpgrade(productId: PremiumProductId) {
    if (!backendUser?.id) {
      Alert.alert("Can dang nhap", "Dang nhap lai truoc khi nang cap.");
      return;
    }

    setLoading(true);
    setError(null);
    try {
      const opened = await openRevenueCatCheckout(productId, backendUser.id);
      if (!opened) {
        Alert.alert(
          "Chua cau hinh checkout",
          "Them RevenueCat Web Billing URL vao EXPO_PUBLIC_REVENUECAT_PLUS_URL/PRO_URL/LIFETIME_URL.",
        );
        return;
      }
      const entitlement = await syncRevenueCatEntitlement(backendUser.id);
      setSubscription(entitlement.subscription);
    } catch (error) {
      setError(getApiErrorMessage(error));
    } finally {
      setLoading(false);
    }
  }

  const profile = backendUser?.profile;
  const dailyTarget = activeWeightGoal?.daily_calorie_goal ?? profile?.daily_calorie_goal ?? 0;
  const displayWeight = activeWeightGoal?.current_weight_kg ?? profile?.weight_kg;

  return (
    <ScrollView
      contentContainerStyle={styles.page}
      refreshControl={<RefreshControl refreshing={loading} onRefresh={handleRefresh} />}
    >
      <View style={styles.content}>
        <View style={[styles.header, isWide ? styles.headerWide : null]}>
          <View style={styles.headerText}>
            <Text style={styles.eyebrow}>Account</Text>
            <Text style={styles.title}>Profile</Text>
            <Text style={styles.subtitle}>{backendUser?.email}</Text>
          </View>
          <Button
            icon={<Settings color={colors.text} size={18} />}
            onPress={() => router.push("/(tabs)/settings")}
            title="Settings"
            variant="secondary"
            style={isWide ? styles.settingsButton : null}
          />
        </View>

        <View style={styles.metricGrid}>
          <ProfileMetric label="Tuoi" value={backendUser?.age ? `${backendUser.age}` : "--"} />
          <ProfileMetric label="Chieu cao" value={profile?.height_cm ? `${profile.height_cm}cm` : "--"} />
          <ProfileMetric label="Can nang" value={displayWeight ? `${displayWeight}kg` : "--"} />
          <ProfileMetric label="Muc tieu ngay" value={dailyTarget ? `${dailyTarget} kcal` : "--"} />
          <ProfileMetric label="Goi hien tai" value={subscription?.plan ?? "free"} />
        </View>

        <View style={[styles.mainGrid, isWide ? styles.mainGridWide : null]}>
          <Card style={[styles.formPanel, isWide ? styles.formPanelWide : null]}>
            <View style={styles.iconTitleRow}>
              <Target color={colors.primary} size={20} />
              <Text style={styles.sectionTitle}>Muc tieu can nang</Text>
            </View>

            <View style={[styles.inputGrid, isWide ? styles.inputGridWide : null]}>
              <ScrollPicker label="Tuoi" min={10} max={100} onChange={setAge} suffix="tuoi" value={age} />
              <ScrollPicker label="Chieu cao" min={100} max={250} onChange={setHeight} suffix="cm" value={height} />
              <ScrollPicker label="Can nang hien tai" min={30} max={200} onChange={setWeight} suffix="kg" value={weight} />
            </View>
            <View style={[styles.inputGrid, isWide ? styles.inputGridWide : null]}>
              <Input
                containerStyle={isWide ? styles.inlineInput : null}
                keyboardType="decimal-pad"
                label="Can nang muc tieu"
                onChangeText={setTargetWeight}
                placeholder="kg"
                value={targetWeight}
              />
              <Input
                containerStyle={isWide ? styles.inlineInput : null}
                keyboardType="decimal-pad"
                label="Toc do moi tuan"
                onChangeText={setWeeklyGoal}
                placeholder="kg"
                value={weeklyGoal}
              />
            </View>
            <Input
              keyboardType="numbers-and-punctuation"
              label="Ngay muc tieu"
              onChangeText={setTargetDate}
              placeholder="YYYY-MM-DD"
              value={targetDate}
            />

            <Text style={styles.label}>Muc tieu</Text>
            <SegmentedControl items={goals} value={goal} onChange={setGoal} />

            <Text style={styles.label}>Muc van dong</Text>
            <SegmentedControl items={activityLevels} value={activityLevel} onChange={setActivityLevel} />

            {activeWeightGoal && !activeWeightGoal.is_feasible ? (
              <View style={styles.warningBox}>
                <Text style={styles.warningTitle}>Muc tieu hien tai hoi gap.</Text>
                <Text style={styles.warningText}>
                  He thong da clamp toc do ve muc an toan va goi y ngay phu hop hon.
                </Text>
                {activeWeightGoal.suggested_target_date ? (
                  <Button
                    onPress={() => setTargetDate(activeWeightGoal.suggested_target_date ?? "")}
                    title="Dung ngay de xuat"
                    variant="secondary"
                  />
                ) : null}
              </View>
            ) : null}

            {saveMessage ? <Text style={styles.success}>{saveMessage}</Text> : null}
            <Button
              disabled={!canSave}
              icon={<Save color={colors.surface} size={18} />}
              loading={authLoading}
              onPress={handleSaveProfile}
              title="Luu thay doi"
            />
          </Card>

          <View style={[styles.sideColumn, isWide ? styles.sideColumnWide : null]}>
            <Card style={styles.sidePanel}>
              <View style={styles.iconTitleRow}>
                <Target color={colors.primary} size={20} />
                <Text style={styles.sectionTitle}>Muc tieu ca nhan</Text>
              </View>
              <InfoRow label="Goal" value={formatEnum(activeWeightGoal?.goal ?? profile?.goal)} />
              <InfoRow label="Activity" value={formatEnum(activeWeightGoal?.activity_level ?? profile?.activity_level)} />
              <InfoRow label="BMR" value={activeWeightGoal ? `${activeWeightGoal.bmr} kcal` : "--"} />
              <InfoRow label="TDEE" value={activeWeightGoal ? `${activeWeightGoal.tdee} kcal` : "--"} />
              <InfoRow
                label="Protein"
                value={formatMacro(activeWeightGoal?.protein_g ?? profile?.daily_protein_goal_g)}
              />
              <InfoRow
                label="Carbs"
                value={formatMacro(activeWeightGoal?.carb_g ?? profile?.daily_carbs_goal_g)}
              />
              <InfoRow
                label="Fat"
                value={formatMacro(activeWeightGoal?.fat_g ?? profile?.daily_fat_goal_g)}
              />
              <View style={styles.historyBox}>
                <Text style={styles.historyTitle}>Lich su gan day</Text>
                {weightGoalHistory.slice(0, 3).map((item) => (
                  <InfoRow
                    key={item.id}
                    label={formatDate(item.calculated_at)}
                    value={`${item.daily_calorie_goal} kcal`}
                  />
                ))}
                {weightGoalHistory.length === 0 ? (
                  <Text style={styles.meta}>Chua co lich su muc tieu.</Text>
                ) : null}
              </View>
            </Card>

            <Card style={styles.sidePanel}>
              <View style={styles.iconTitleRow}>
                <Crown color={colors.accent} size={20} />
                <Text style={styles.sectionTitle}>Subscription</Text>
              </View>
              <Text style={styles.plan}>{subscription?.plan ?? "free"}</Text>
              <InfoRow label="Status" value={subscription?.status ?? "active"} />
              {subscription?.product_id ? <InfoRow label="Product" value={subscription.product_id} /> : null}
              <Text style={styles.meta}>
                Plus 69.000d/thang, Pro 499.000d/nam, Lifetime 899.000d.
              </Text>
              {error ? <Text style={styles.error}>{error}</Text> : null}
              <Button
                loading={loading}
                onPress={() => void handleUpgrade("premium_monthly")}
                title="Plus - 69.000d/thang"
              />
              <Button
                loading={loading}
                onPress={() => void handleUpgrade("premium_annual")}
                title="Pro - tiet kiem 40%"
                variant="secondary"
              />
              <Button
                loading={loading}
                onPress={() => void handleUpgrade("premium_lifetime")}
                title="Lifetime - mua 1 lan"
                variant="secondary"
              />
            </Card>
          </View>
        </View>
      </View>
    </ScrollView>
  );
}

function ProfileMetric({ label, value }: { label: string; value: string }) {
  return (
    <Card style={styles.metricCard}>
      <Text style={styles.metricValue}>{value}</Text>
      <Text style={styles.metricLabel}>{label}</Text>
    </Card>
  );
}

function InfoRow({ label, value }: { label: string; value: string }) {
  return (
    <View style={styles.infoRow}>
      <Text style={styles.infoLabel}>{label}</Text>
      <Text style={styles.infoValue}>{value}</Text>
    </View>
  );
}

function SegmentedControl<T extends string>({
  items,
  value,
  onChange,
}: {
  items: ReadonlyArray<{ label: string; value: T }>;
  value: T;
  onChange: (value: T) => void;
}) {
  return (
    <View style={styles.segmented}>
      {items.map((item) => (
        <Pressable
          accessibilityRole="button"
          key={item.value}
          onPress={() => onChange(item.value)}
          style={[styles.segment, value === item.value ? styles.segmentActive : null]}
        >
          <Text style={[styles.segmentText, value === item.value ? styles.segmentTextActive : null]}>
            {item.label}
          </Text>
        </Pressable>
      ))}
    </View>
  );
}

function parseRequiredNumber(value: string): number {
  const parsed = Number(value.replace(",", "."));
  return Number.isFinite(parsed) ? parsed : 0;
}

function parseOptionalNumber(value: string): number | undefined {
  const parsed = Number(value.replace(",", "."));
  return Number.isFinite(parsed) && parsed > 0 ? parsed : undefined;
}

function formatInitialInteger(value: number | null | undefined, fallback: number): number {
  return value ? Math.round(value) : fallback;
}

function formatInitialNumber(value: number | null | undefined): string {
  return value ? String(value) : "";
}

function formatEnum(value: string | null | undefined): string {
  return value ? value.replace(/_/g, " ") : "--";
}

function formatDate(value: string): string {
  return value.slice(0, 10);
}

function formatMacro(value: number | null | undefined): string {
  return value ? `${value}g` : "--";
}

function isGoalValue(value: string | null | undefined): value is GoalValue {
  return goals.some((item) => item.value === value);
}

function isActivityValue(value: string | null | undefined): value is ActivityValue {
  return activityLevels.some((item) => item.value === value);
}

function hasWeightGoalChanged({
  activeWeightGoal,
  activityLevel,
  goal,
  height,
  profile,
  targetDate,
  targetWeight,
  weeklyGoal,
  weight,
}: {
  activeWeightGoal: WeightGoalResponse | null;
  activityLevel: ActivityValue;
  goal: GoalValue;
  height: number;
  profile: UserProfile | null | undefined;
  targetDate: string;
  targetWeight: string;
  weeklyGoal: string;
  weight: number;
}): boolean {
  if (!profile) {
    return true;
  }

  return (
    height !== Math.round(profile.height_cm ?? 0) ||
    weight !== Math.round(activeWeightGoal?.current_weight_kg ?? profile.weight_kg ?? 0) ||
    !optionalNumberEquals(parseOptionalNumber(targetWeight), activeWeightGoal?.target_weight_kg ?? profile.target_weight_kg) ||
    (targetDate.trim() || "") !== (activeWeightGoal?.target_date ?? profile.target_date ?? "") ||
    !optionalNumberEquals(parseOptionalNumber(weeklyGoal), activeWeightGoal?.weekly_rate_kg ?? profile.weekly_goal_kg) ||
    goal !== (activeWeightGoal?.goal ?? profile.goal) ||
    activityLevel !== (activeWeightGoal?.activity_level ?? profile.activity_level)
  );
}

function optionalNumberEquals(left: number | undefined, right: number | null | undefined): boolean {
  if (left === undefined && (right === null || right === undefined)) {
    return true;
  }
  if (left === undefined || right === null || right === undefined) {
    return false;
  }
  return Math.abs(left - right) < 0.001;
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
  title: {
    color: colors.text,
    fontSize: typography.title,
    fontWeight: "900",
  },
  subtitle: {
    color: colors.textMuted,
    fontSize: typography.body,
  },
  settingsButton: {
    width: 180,
  },
  metricGrid: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.md,
  },
  metricCard: {
    minWidth: 180,
    flex: 1,
    gap: spacing.xs,
  },
  metricValue: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
    textTransform: "capitalize",
  },
  metricLabel: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  mainGrid: {
    gap: spacing.lg,
  },
  mainGridWide: {
    flexDirection: "row",
    alignItems: "stretch",
  },
  formPanel: {
    gap: spacing.md,
  },
  formPanelWide: {
    flex: 1.4,
  },
  sideColumn: {
    gap: spacing.lg,
  },
  sideColumnWide: {
    flex: 1,
  },
  sidePanel: {
    gap: spacing.md,
  },
  iconTitleRow: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
  },
  sectionTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  inputGrid: {
    gap: spacing.md,
  },
  inputGridWide: {
    flexDirection: "row",
  },
  inlineInput: {
    flex: 1,
  },
  label: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  segmented: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.sm,
  },
  segment: {
    minHeight: 40,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
    paddingHorizontal: spacing.md,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surface,
  },
  segmentActive: {
    backgroundColor: colors.primary,
    borderColor: colors.primary,
  },
  segmentText: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  segmentTextActive: {
    color: colors.surface,
  },
  infoRow: {
    minHeight: 36,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
    borderTopWidth: 1,
    borderTopColor: colors.border,
    paddingTop: spacing.sm,
  },
  infoLabel: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  infoValue: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
    textTransform: "capitalize",
  },
  plan: {
    color: colors.primary,
    fontSize: typography.heading,
    fontWeight: "900",
    textTransform: "capitalize",
  },
  meta: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
  },
  warningBox: {
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.accent,
    backgroundColor: "#FFF7E6",
    padding: spacing.md,
    gap: spacing.sm,
  },
  warningTitle: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  warningText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  historyBox: {
    gap: spacing.sm,
    marginTop: spacing.sm,
  },
  historyTitle: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  success: {
    color: colors.primary,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  error: {
    color: colors.danger,
    fontSize: typography.caption,
    fontWeight: "700",
  },
});
