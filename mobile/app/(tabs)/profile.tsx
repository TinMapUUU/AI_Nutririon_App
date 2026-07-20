import { useCallback, useEffect, useMemo, useState } from "react";
import {
  Alert,
  Platform,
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
import { useTranslation } from "react-i18next";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { DatePicker } from "@/components/ui/DatePicker";
import { Input } from "@/components/ui/Input";
import {
  ActivityHabitPicker,
  activityInfoEquals,
  calculatePreviewBmr,
  estimateTdeeChange,
  getActivityLevelFromInfo,
  normalizeActivityInfo,
  type ActivityField,
} from "@/components/ui/ActivityHabitPicker";
import { getApiErrorMessage, getEntitlement, syncRevenueCatEntitlement } from "@/lib/api";
import { openRevenueCatCheckout, type PremiumProductId } from "@/lib/payments";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";
import { useSubscriptionStore } from "@/stores/subscriptionStore";
import type { ActivityInfo, Subscription, TDEEChangeEstimate, UserProfile, WeightGoalResponse } from "@/types/api";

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
type MeasurementField = "height" | "weight";
type DeadlineValidationState = {
  status: "safe" | "danger";
  minWeeks: number;
  minDate: string;
  actualWeeks: number;
  actualRate: number;
  delta: number;
  maxWeeklyRate: number;
};

const MAX_WEEKLY_LOSS = 1.0;
const MAX_WEEKLY_GAIN = 0.5;

export default function ProfileScreen() {
  const router = useRouter();
  const { t } = useTranslation(["common", "profile"]);
  const { width } = useWindowDimensions();
  const {
    backendUser,
    activeWeightGoal,
    loadActiveWeightGoal,
    loadWeightGoalHistory,
    updateProfileMeasurement,
    updateWeightGoal,
    weightGoalHistory,
    isLoading: authLoading,
  } = useAuthStore();
  const {
    backendSubscription,
    error: subscriptionStoreError,
    initializeSubscription,
    isLoading: subscriptionStoreLoading,
    isNativeAvailable,
    openManageSubscription,
    purchaseProduct,
    refreshCustomerInfo,
    restorePurchases,
  } = useSubscriptionStore();
  const [subscription, setSubscription] = useState<Subscription | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [saveMessage, setSaveMessage] = useState<string | null>(null);
  const [height, setHeight] = useState(170);
  const [weight, setWeight] = useState(60);
  const [editingMeasurement, setEditingMeasurement] = useState<MeasurementField | null>(null);
  const [measurementDraft, setMeasurementDraft] = useState("");
  const [targetWeight, setTargetWeight] = useState("");
  const [targetDate, setTargetDate] = useState("");
  const [draftTargetDate, setDraftTargetDate] = useState("");
  const [isEditingTargetDate, setIsEditingTargetDate] = useState(false);
  const [weeklyGoal, setWeeklyGoal] = useState("");
  const [goal, setGoal] = useState<GoalValue>("maintain");
  const [activityLevel, setActivityLevel] = useState<ActivityValue>("moderate");
  const [activityInfo, setActivityInfo] = useState<ActivityInfo>(() => normalizeActivityInfo(null));
  const [savedActivityInfo, setSavedActivityInfo] = useState<ActivityInfo>(() => normalizeActivityInfo(null));
  const [activityChangedField, setActivityChangedField] = useState<ActivityField | null>(null);
  const [activityChangeEstimate, setActivityChangeEstimate] = useState<TDEEChangeEstimate | null>(null);
  const isWide = width >= 980;
  const profile = backendUser?.profile;
  const displayedSubscription = backendSubscription ?? subscription;
  const subscriptionLoading = loading || subscriptionStoreLoading;
  const subscriptionError = error ?? subscriptionStoreError;
  const showNativeSubscriptionActions = Platform.OS !== "web" && isNativeAvailable;
  const localizedGoals = [
    { label: t("profile:goals.loseWeight"), value: "lose_weight" as const },
    { label: t("profile:goals.maintain"), value: "maintain" as const },
    { label: t("profile:goals.gainMuscle"), value: "gain_muscle" as const },
  ];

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
    if (backendSubscription) {
      setSubscription(backendSubscription);
    }
  }, [backendSubscription]);

  useEffect(() => {
    const nextActivityInfo = normalizeActivityInfo(profile);
    const nextGoal = activeWeightGoal?.goal ?? profile?.goal;
    const nextActivityLevel = activeWeightGoal?.activity_level ?? profile?.activity_level ?? getActivityLevelFromInfo(nextActivityInfo);
    const nextTargetDate = activeWeightGoal?.target_date ?? profile?.target_date ?? "";
    setHeight(formatInitialInteger(profile?.height_cm, 170));
    setWeight(formatInitialInteger(activeWeightGoal?.current_weight_kg ?? profile?.weight_kg, 60));
    setTargetWeight(formatInitialNumber(activeWeightGoal?.target_weight_kg ?? profile?.target_weight_kg));
    setTargetDate(nextTargetDate);
    if (!isEditingTargetDate) {
      setDraftTargetDate(nextTargetDate || getFutureDate(84));
    }
    setWeeklyGoal(formatInitialNumber(activeWeightGoal?.weekly_rate_kg ?? profile?.weekly_goal_kg));
    setGoal(isGoalValue(nextGoal) ? nextGoal : "maintain");
    setActivityLevel(isActivityValue(nextActivityLevel) ? nextActivityLevel : "moderate");
    setActivityInfo(nextActivityInfo);
    setSavedActivityInfo(nextActivityInfo);
    setActivityChangedField(null);
    setActivityChangeEstimate(null);
  }, [activeWeightGoal, backendUser, isEditingTargetDate]);

  const canSave = useMemo(() => {
    return height > 80 && weight > 25;
  }, [height, weight]);

  const targetWeightValue = useMemo(() => parseOptionalNumber(targetWeight), [targetWeight]);
  const displayAge = getDisplayAge(backendUser?.dob, backendUser?.age);
  const activityPreviewBmr = useMemo(
    () => activeWeightGoal?.bmr ?? calculatePreviewBmr(backendUser?.gender, weight, height, displayAge),
    [activeWeightGoal?.bmr, backendUser?.gender, displayAge, height, weight],
  );
  const isActivityDirty = useMemo(
    () => !activityInfoEquals(activityInfo, savedActivityInfo),
    [activityInfo, savedActivityInfo],
  );

  const deadlineValidation = useMemo(
    () =>
      validateProfileDeadline({
        currentWeight: weight,
        targetWeight: targetWeightValue,
        targetDate: draftTargetDate,
        goal,
      }),
    [draftTargetDate, goal, targetWeightValue, weight],
  );

  const hasWeightGoalChanges = useMemo(
    () =>
      hasWeightGoalChanged({
        activeWeightGoal,
        activityLevel: getActivityLevelFromInfo(activityInfo),
        goal,
        height,
        profile,
        targetDate,
        targetWeight,
        weight,
      }),
    [activeWeightGoal, activityInfo, goal, height, profile, targetDate, targetWeight, weight],
  );

  const hasProfileChanges = hasWeightGoalChanges || isActivityDirty;

  function resetProfileDrafts() {
    const nextActivityInfo = normalizeActivityInfo(profile);
    const nextGoal = activeWeightGoal?.goal ?? profile?.goal;
    const nextActivityLevel = activeWeightGoal?.activity_level ?? profile?.activity_level ?? getActivityLevelFromInfo(nextActivityInfo);
    const nextTargetDate = activeWeightGoal?.target_date ?? profile?.target_date ?? "";

    setHeight(formatInitialInteger(profile?.height_cm, 170));
    setWeight(formatInitialInteger(activeWeightGoal?.current_weight_kg ?? profile?.weight_kg, 60));
    setTargetWeight(formatInitialNumber(activeWeightGoal?.target_weight_kg ?? profile?.target_weight_kg));
    setTargetDate(nextTargetDate);
    setDraftTargetDate(nextTargetDate || getFutureDate(84));
    setIsEditingTargetDate(false);
    setWeeklyGoal(formatInitialNumber(activeWeightGoal?.weekly_rate_kg ?? profile?.weekly_goal_kg));
    setGoal(isGoalValue(nextGoal) ? nextGoal : "maintain");
    setActivityLevel(isActivityValue(nextActivityLevel) ? nextActivityLevel : "moderate");
    setActivityInfo(nextActivityInfo);
    setSavedActivityInfo(nextActivityInfo);
    setActivityChangedField(null);
    setActivityChangeEstimate(null);
    setEditingMeasurement(null);
    setMeasurementDraft("");
    setSaveMessage(null);
  }

  async function handleSaveProfile() {
    setSaveMessage(null);
    try {
      let nextGoal: WeightGoalResponse | null = null;

      if (hasProfileChanges) {
        nextGoal = await updateWeightGoal({
          height_cm: height,
          weight_kg: weight,
          target_weight_kg: targetWeightValue,
          target_date: targetDate.trim() || undefined,
          goal,
          activity_level: getActivityLevelFromInfo(activityInfo),
          activity_type: activityInfo.activity_type,
          sessions_per_week: activityInfo.sessions_per_week,
          minutes_per_session: activityInfo.minutes_per_session,
          workout_style: activityInfo.workout_style,
        });
      }

      if (!nextGoal) {
        nextGoal = activeWeightGoal;
      }
      setSaveMessage(
        isActivityDirty
          ? t("profile:messages.activityUpdated")
          : nextGoal
          ? t("profile:messages.goalUpdated", { kcal: nextGoal.daily_calorie_goal })
          : t("profile:messages.profileUpdated"),
      );
      setActivityLevel(getActivityLevelFromInfo(activityInfo));
      setSavedActivityInfo(activityInfo);
      setActivityChangedField(null);
      setActivityChangeEstimate(null);
    } catch {
      Alert.alert(t("profile:alerts.updateFailedTitle"), t("profile:alerts.updateFailedMessage"));
    }
  }

  function handleActivityInfoChange(nextValue: ActivityInfo, changedField: ActivityField) {
    setActivityInfo(nextValue);
    setActivityLevel(getActivityLevelFromInfo(nextValue));
    setActivityChangedField(changedField);
    setActivityChangeEstimate(estimateTdeeChange(savedActivityInfo, nextValue, activityPreviewBmr));
    setSaveMessage(null);
  }

  function startMeasurementEdit(field: MeasurementField) {
    const isHeight = field === "height";
    const currentValue = isHeight ? height : weight;
    Alert.alert(
      isHeight ? t("profile:alerts.changeHeightTitle") : t("profile:alerts.updateWeightTitle"),
      isHeight
        ? t("profile:alerts.currentHeight", { value: currentValue })
        : t("profile:alerts.currentWeight", { value: currentValue }),
      [
        { text: t("common:actions.cancel"), style: "cancel" },
        {
          text: isHeight ? t("profile:actions.change") : t("profile:actions.update"),
          onPress: () => {
            setEditingMeasurement(field);
            setMeasurementDraft(String(currentValue));
            setSaveMessage(null);
          },
        },
      ],
    );
  }

  async function saveMeasurementEdit() {
    if (!editingMeasurement) {
      return;
    }

    const nextValue = parseRequiredNumber(measurementDraft);
    const isHeight = editingMeasurement === "height";
    const min = isHeight ? 100 : 30;
    const max = isHeight ? 250 : 200;

    if (!Number.isFinite(nextValue) || nextValue < min || nextValue > max) {
      Alert.alert(
        t("profile:alerts.invalidValueTitle"),
        isHeight ? t("profile:alerts.invalidHeight") : t("profile:alerts.invalidWeight"),
      );
      return;
    }

    try {
      const roundedValue = Math.round(nextValue);
      await updateProfileMeasurement(isHeight ? { height_cm: roundedValue } : { weight_kg: roundedValue });
      if (isHeight) {
        setHeight(roundedValue);
      } else {
        setWeight(roundedValue);
      }
      setEditingMeasurement(null);
      setSaveMessage(isHeight ? t("profile:messages.heightUpdated") : t("profile:messages.weightUpdated"));
    } catch {
      Alert.alert(t("profile:alerts.updateFailedTitle"), t("profile:alerts.updateFailedMessage"));
    }
  }

  function startTargetDateEdit() {
    setDraftTargetDate(targetDate || getFutureDate(84));
    setIsEditingTargetDate(true);
    setSaveMessage(null);
  }

  function cancelTargetDateEdit() {
    setDraftTargetDate(targetDate || getFutureDate(84));
    setIsEditingTargetDate(false);
  }

  function useSuggestedTargetDate(value: string) {
    setDraftTargetDate(value);
  }

  async function saveTargetDateEdit() {
    if (!targetWeightValue) {
      Alert.alert(t("profile:alerts.missingTargetWeightTitle"), t("profile:alerts.missingTargetWeightMessage"));
      return;
    }

    if (deadlineValidation?.status === "danger") {
      Alert.alert(t("profile:alerts.deadlineTooSoonTitle"), t("profile:alerts.deadlineTooSoonMessage"));
      return;
    }

    try {
      const nextGoal = await updateWeightGoal({
        height_cm: height,
        weight_kg: weight,
        target_weight_kg: targetWeightValue,
        target_date: draftTargetDate,
        goal,
        activity_level: getActivityLevelFromInfo(activityInfo),
        activity_type: activityInfo.activity_type,
        sessions_per_week: activityInfo.sessions_per_week,
        minutes_per_session: activityInfo.minutes_per_session,
        workout_style: activityInfo.workout_style,
      });
      setTargetDate(draftTargetDate);
      setIsEditingTargetDate(false);
      setSaveMessage(t("profile:messages.deadlineUpdated", { kcal: nextGoal.daily_calorie_goal }));
    } catch {
      Alert.alert(t("profile:alerts.updateFailedTitle"), t("profile:alerts.updateFailedMessage"));
    }
  }

  function handleRefresh() {
    void loadSubscription();
    void refreshCustomerInfo();
    void loadActiveWeightGoal();
    void loadWeightGoalHistory();
  }

  async function handleUpgrade(productId: PremiumProductId) {
    if (!backendUser?.id) {
      Alert.alert(t("profile:alerts.loginRequiredTitle"), t("profile:alerts.loginRequiredMessage"));
      return;
    }

    setLoading(true);
    setError(null);
    try {
      if (Platform.OS === "web" || !isNativeAvailable) {
        const opened = await openRevenueCatCheckout(productId, backendUser.id);
        if (!opened) {
          Alert.alert(
            t("profile:alerts.checkoutMissingTitle"),
            t("profile:alerts.checkoutMissingMessage"),
          );
          return;
        }
        const entitlement = await syncRevenueCatEntitlement(backendUser.id);
        setSubscription(entitlement.subscription);
        return;
      }

      await initializeSubscription(backendUser.id);
      const purchased = await purchaseProduct(productId);
      if (purchased) {
        const entitlement = await getEntitlement();
        setSubscription(entitlement.subscription);
        Alert.alert(t("profile:alerts.purchaseSuccessTitle"), t("profile:alerts.purchaseSuccessMessage"));
      }
    } catch (error) {
      setError(getApiErrorMessage(error));
    } finally {
      setLoading(false);
    }
  }

  async function handleRestorePurchases() {
    if (!backendUser?.id) {
      Alert.alert(t("profile:alerts.loginRequiredTitle"), t("profile:alerts.loginRequiredMessage"));
      return;
    }

    setLoading(true);
    setError(null);
    try {
      await initializeSubscription(backendUser.id);
      const restored = await restorePurchases();
      const entitlement = await getEntitlement();
      setSubscription(entitlement.subscription);
      Alert.alert(
        restored ? t("profile:alerts.restoreSuccessTitle") : t("profile:alerts.restoreEmptyTitle"),
        restored ? t("profile:alerts.restoreSuccessMessage") : t("profile:alerts.restoreEmptyMessage"),
      );
    } catch (error) {
      setError(getApiErrorMessage(error));
    } finally {
      setLoading(false);
    }
  }

  async function handleManageSubscription() {
    const opened = await openManageSubscription();
    if (!opened) {
      Alert.alert(t("profile:alerts.manageUnavailableTitle"), t("profile:alerts.manageUnavailableMessage"));
    }
  }

  const dailyTarget = activeWeightGoal?.daily_calorie_goal ?? profile?.daily_calorie_goal ?? 0;
  const displayWeight = activeWeightGoal?.current_weight_kg ?? profile?.weight_kg;
  const displayWeeklyGoal = parseOptionalNumber(weeklyGoal);
  const canConfirmTargetDate = Boolean(targetWeightValue) && deadlineValidation?.status !== "danger";

  return (
    <ScrollView
      contentContainerStyle={styles.page}
      refreshControl={<RefreshControl refreshing={subscriptionLoading} onRefresh={handleRefresh} />}
    >
      <View style={styles.content}>
        <View style={[styles.header, isWide ? styles.headerWide : null]}>
          <View style={styles.headerText}>
            <Text style={styles.eyebrow}>{t("profile:eyebrow")}</Text>
            <Text style={styles.title}>{t("profile:title")}</Text>
            <Text style={styles.subtitle}>{backendUser?.email}</Text>
          </View>
          <Button
            icon={<Settings color={colors.text} size={18} />}
            onPress={() => router.push("/(tabs)/settings")}
            title={t("profile:actions.settings")}
            variant="secondary"
            style={isWide ? styles.settingsButton : null}
          />
        </View>

        <View style={styles.metricGrid}>
          <ProfileMetric label={t("profile:metrics.age")} value={displayAge ? `${displayAge}` : "--"} />
          <ProfileMetric label={t("profile:metrics.height")} value={height ? `${height}cm` : "--"} />
          <ProfileMetric label={t("profile:metrics.weight")} value={displayWeight ? `${displayWeight}kg` : "--"} />
          <ProfileMetric label={t("profile:metrics.dailyGoal")} value={dailyTarget ? `${dailyTarget} kcal` : "--"} />
          <ProfileMetric label={t("profile:metrics.currentPlan")} value={displayedSubscription?.plan ?? "free"} />
        </View>

        <View style={[styles.mainGrid, isWide ? styles.mainGridWide : null]}>
          <Card style={[styles.formPanel, isWide ? styles.formPanelWide : null]}>
            <View style={styles.iconTitleRow}>
              <Target color={colors.primary} size={20} />
              <Text style={styles.sectionTitle}>{t("profile:weightGoal.title")}</Text>
            </View>

            <View style={styles.staticInfoList}>
              <StaticProfileRow
                label={t("profile:fields.age")}
                note={t("profile:notes.ageAutoUpdate")}
                value={displayAge ? t("profile:values.age", { value: displayAge }) : "--"}
              />
              <StaticProfileRow
                label={t("profile:fields.height")}
                note={t("profile:notes.heightStable")}
                onPress={() => startMeasurementEdit("height")}
                value={`${height}cm`}
              />
              <StaticProfileRow
                label={t("profile:fields.currentWeight")}
                note={t("profile:notes.weightReminder")}
                noteVariant="success"
                onPress={() => startMeasurementEdit("weight")}
                value={`${weight}kg`}
              />
            </View>

            {editingMeasurement ? (
              <View style={styles.measurementEditor}>
                <Input
                  keyboardType="numeric"
                  label={editingMeasurement === "height" ? t("profile:fields.newHeight") : t("profile:fields.newWeight")}
                  onChangeText={setMeasurementDraft}
                  placeholder={editingMeasurement === "height" ? "cm" : "kg"}
                  value={measurementDraft}
                />
                <View style={styles.measurementActions}>
                  <Button
                    disabled={authLoading}
                    onPress={() => setEditingMeasurement(null)}
                    title={t("common:actions.cancel")}
                    variant="secondary"
                    style={styles.measurementButton}
                  />
                  <Button
                    loading={authLoading}
                    onPress={saveMeasurementEdit}
                    title={t("common:actions.save")}
                    style={styles.measurementButton}
                  />
                </View>
              </View>
            ) : null}

            <View style={styles.inputGrid}>
              <Input
                keyboardType="decimal-pad"
                label={t("profile:fields.targetWeight")}
                onChangeText={setTargetWeight}
                placeholder="kg"
                value={targetWeight}
              />
            </View>

            <View style={styles.staticInfoList}>
              <StaticProfileRow
                label={t("profile:fields.weeklySpeed")}
                note={t("profile:notes.autoByTargetDate")}
                value={displayWeeklyGoal ? t("profile:values.weeklyKg", { value: formatNumber(displayWeeklyGoal) }) : "--"}
              />
              <StaticProfileRow
                label={t("profile:fields.targetDate")}
                note={goal === "maintain" ? t("profile:notes.maintainNoDeadline") : t("profile:notes.tapCalendarRecalculate")}
                onPress={goal === "maintain" ? undefined : startTargetDateEdit}
                value={goal === "maintain" ? "--" : targetDate ? formatDisplayDate(targetDate) : "--"}
              />
            </View>

            {isEditingTargetDate ? (
              <View style={styles.targetDateEditor}>
                <DatePicker
                  minDate={formatDateValue(startOfToday())}
                  onDateSelect={setDraftTargetDate}
                  selectedDate={draftTargetDate}
                />
                <ProfileDeadlinePanel
                  goal={goal}
                  onUseSuggestedDate={useSuggestedTargetDate}
                  targetWeight={targetWeightValue}
                  validation={deadlineValidation}
                />
                <View style={styles.measurementActions}>
                  <Button
                    disabled={authLoading}
                    onPress={cancelTargetDateEdit}
                    title={t("common:actions.cancel")}
                    variant="secondary"
                    style={styles.measurementButton}
                  />
                  <Button
                    disabled={!canConfirmTargetDate}
                    loading={authLoading}
                    onPress={saveTargetDateEdit}
                    title={t("profile:actions.confirmDate")}
                    style={styles.measurementButton}
                  />
                </View>
              </View>
            ) : null}

            <Text style={styles.label}>{t("profile:fields.goal")}</Text>
            <SegmentedControl items={localizedGoals} value={goal} onChange={setGoal} />

            <View style={styles.activitySection}>
              <Text style={styles.sectionTitle}>{t("profile:activity.title")}</Text>
              <ActivityHabitPicker
                bmr={activityPreviewBmr}
                changedField={activityChangedField}
                changeEstimate={activityChangeEstimate}
                onChange={handleActivityInfoChange}
                value={activityInfo}
              />
            </View>

            {activeWeightGoal && !activeWeightGoal.is_feasible ? (
              <View style={styles.warningBox}>
                <Text style={styles.warningTitle}>{t("profile:warnings.goalTooFastTitle")}</Text>
                <Text style={styles.warningText}>
                  {t("profile:warnings.goalTooFastMessage")}
                </Text>
                {activeWeightGoal.suggested_target_date ? (
                  <Button
                    onPress={() => setTargetDate(activeWeightGoal.suggested_target_date ?? "")}
                    title={t("profile:actions.useSuggestedDate")}
                    variant="secondary"
                  />
                ) : null}
              </View>
            ) : null}

            {saveMessage ? <Text style={styles.success}>{saveMessage}</Text> : null}
            <View style={styles.profileActions}>
              <Button
                disabled={!hasProfileChanges || authLoading}
                onPress={resetProfileDrafts}
                title={t("common:actions.cancelChanges")}
                variant="secondary"
                style={styles.profileActionButton}
              />
              <Button
                disabled={!canSave || !hasProfileChanges}
                icon={<Save color={colors.surface} size={18} />}
                loading={authLoading}
                onPress={handleSaveProfile}
                title={t("common:actions.saveChanges")}
                style={styles.profileActionButton}
              />
            </View>
          </Card>

          <View style={[styles.sideColumn, isWide ? styles.sideColumnWide : null]}>
            <Card style={styles.sidePanel}>
              <View style={styles.iconTitleRow}>
                <Target color={colors.primary} size={20} />
                <Text style={styles.sectionTitle}>{t("profile:personalGoal.title")}</Text>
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
                <Text style={styles.historyTitle}>{t("profile:history.recent")}</Text>
                {weightGoalHistory.slice(0, 3).map((item) => (
                  <InfoRow
                    key={item.id}
                    label={formatDate(item.calculated_at)}
                    value={`${item.daily_calorie_goal} kcal`}
                  />
                ))}
                {weightGoalHistory.length === 0 ? (
                  <Text style={styles.meta}>{t("profile:history.empty")}</Text>
                ) : null}
              </View>
            </Card>

            <Card style={styles.sidePanel}>
              <View style={styles.iconTitleRow}>
                <Crown color={colors.accent} size={20} />
                <Text style={styles.sectionTitle}>{t("profile:subscription.title")}</Text>
              </View>
              <Text style={styles.plan}>{displayedSubscription?.plan ?? "free"}</Text>
              <InfoRow label="Status" value={displayedSubscription?.status ?? "active"} />
              {displayedSubscription?.product_id ? <InfoRow label="Product" value={displayedSubscription.product_id} /> : null}
              <Text style={styles.meta}>
                {t("profile:subscription.summary")}
              </Text>
              {subscriptionError ? <Text style={styles.error}>{subscriptionError}</Text> : null}
              <Button
                loading={subscriptionLoading}
                onPress={() => void handleUpgrade("premium_monthly")}
                title={t("profile:subscription.plus")}
              />
              <Button
                loading={subscriptionLoading}
                onPress={() => void handleUpgrade("premium_annual")}
                title={t("profile:subscription.pro")}
                variant="secondary"
              />
              <Button
                loading={subscriptionLoading}
                onPress={() => void handleUpgrade("premium_lifetime")}
                title={t("profile:subscription.lifetime")}
                variant="secondary"
              />
              {showNativeSubscriptionActions ? (
                <>
                  <Button
                    loading={subscriptionLoading}
                    onPress={() => void handleRestorePurchases()}
                    title={t("profile:subscription.restore")}
                    variant="secondary"
                  />
                  {displayedSubscription?.plan === "premium" ? (
                    <Button
                      onPress={() => void handleManageSubscription()}
                      title={t("profile:subscription.manage")}
                      variant="ghost"
                    />
                  ) : null}
                </>
              ) : null}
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

function StaticProfileRow({
  label,
  note,
  noteVariant,
  onPress,
  value,
}: {
  label: string;
  note: string;
  noteVariant?: "success";
  onPress?: () => void;
  value: string;
}) {
  const content = (
    <>
      <View style={styles.staticInfoText}>
        <Text style={styles.infoLabel}>{label}</Text>
        <Text style={[styles.staticInfoNote, noteVariant === "success" ? styles.staticInfoNoteSuccess : null]}>
          {note}
        </Text>
      </View>
      <Text style={styles.staticInfoValue}>{value}</Text>
    </>
  );

  if (!onPress) {
    return <View style={styles.staticInfoRow}>{content}</View>;
  }

  return (
    <Pressable
      accessibilityRole="button"
      onPress={onPress}
      style={({ pressed }) => [styles.staticInfoRow, pressed ? styles.staticInfoRowPressed : null]}
    >
      {content}
    </Pressable>
  );
}

function ProfileDeadlinePanel({
  goal,
  onUseSuggestedDate,
  targetWeight,
  validation,
}: {
  goal: GoalValue;
  onUseSuggestedDate: (date: string) => void;
  targetWeight: number | undefined;
  validation: DeadlineValidationState | null;
}) {
  const { t } = useTranslation("profile");

  if (goal === "maintain") {
    return (
      <View style={styles.deadlineBox}>
        <Text style={styles.deadlineTitle}>{t("deadline.maintainTitle")}</Text>
        <Text style={styles.deadlineText}>{t("deadline.maintainText")}</Text>
      </View>
    );
  }

  if (!targetWeight) {
    return (
      <View style={styles.deadlineBox}>
        <Text style={styles.deadlineTitle}>{t("deadline.missingTargetTitle")}</Text>
        <Text style={styles.deadlineText}>{t("deadline.missingTargetText")}</Text>
      </View>
    );
  }

  if (!validation) {
    return null;
  }

  const minDateLabel = formatDisplayDate(validation.minDate);

  if (validation.status === "danger") {
    return (
      <View style={[styles.deadlineBox, styles.deadlineBoxDanger]}>
        <Text style={styles.deadlineDangerTitle}>{t("deadline.tooSoonTitle")}</Text>
        <Text style={styles.deadlineText}>
          {t("deadline.tooSoonMinimum", {
            delta: formatNumber(validation.delta),
            minDate: minDateLabel,
            minWeeks: validation.minWeeks,
          })}
        </Text>
        <Text style={styles.deadlineText}>
          {t("deadline.tooSoonRate", {
            actualRate: formatNumber(validation.actualRate),
            maxWeeklyRate: formatNumber(validation.maxWeeklyRate),
          })}
        </Text>
        <Button onPress={() => onUseSuggestedDate(validation.minDate)} title={t("deadline.useSuggestedDate")} variant="secondary" />
      </View>
    );
  }

  return (
    <View style={[styles.deadlineBox, styles.deadlineBoxSafe]}>
      <Text style={styles.deadlineSafeTitle}>{t("deadline.safeTitle")}</Text>
      <Text style={styles.deadlineText}>
        {t("deadline.safeText", {
          actualRate: formatNumber(validation.actualRate),
          actualWeeks: formatNumber(validation.actualWeeks),
        })}
      </Text>
    </View>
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

function getDisplayAge(dob: string | null | undefined, age: number | null | undefined): number | null {
  if (dob) {
    const birthYear = Number(dob.slice(0, 4));
    if (Number.isInteger(birthYear) && birthYear > 1900) {
      return new Date().getFullYear() - birthYear;
    }
  }

  return age ?? null;
}

function formatEnum(value: string | null | undefined): string {
  return value ? value.replace(/_/g, " ") : "--";
}

function formatDate(value: string): string {
  return value.slice(0, 10);
}

function formatDisplayDate(value: string): string {
  const date = parseDateValue(value);
  if (!date) {
    return value;
  }
  return `${String(date.getDate()).padStart(2, "0")}/${String(date.getMonth() + 1).padStart(2, "0")}/${date.getFullYear()}`;
}

function formatNumber(value: number): string {
  if (!Number.isFinite(value)) {
    return "0";
  }
  return Number.isInteger(value) ? String(value) : value.toFixed(2).replace(/0+$/, "").replace(/\.$/, "");
}

function formatMacro(value: number | null | undefined): string {
  return value ? `${value}g` : "--";
}

function validateProfileDeadline({
  currentWeight,
  targetWeight,
  targetDate,
  goal,
}: {
  currentWeight: number;
  targetWeight: number | undefined;
  targetDate: string;
  goal: GoalValue;
}): DeadlineValidationState | null {
  if (goal === "maintain" || targetWeight === undefined) {
    return null;
  }

  const delta = Math.abs(targetWeight - currentWeight);
  if (delta <= 0) {
    return null;
  }

  const selectedDate = parseDateValue(targetDate);
  if (!selectedDate) {
    return null;
  }

  const today = startOfToday();
  const maxWeeklyRate = getDeadlineMaxWeeklyRate(goal, currentWeight, targetWeight);
  const minWeeks = Math.max(Math.ceil(delta / maxWeeklyRate), 1);
  const minDate = addDays(today, minWeeks * 7);
  const daysAvailable = Math.max((selectedDate.getTime() - today.getTime()) / 86400000, 0);
  const actualWeeks = daysAvailable / 7;
  const actualRate = actualWeeks > 0 ? delta / actualWeeks : delta;

  return {
    status: selectedDate < minDate || actualRate > maxWeeklyRate ? "danger" : "safe",
    minWeeks,
    minDate: formatDateValue(minDate),
    actualWeeks,
    actualRate,
    delta,
    maxWeeklyRate,
  };
}

function getDeadlineMaxWeeklyRate(goal: GoalValue, currentWeight: number, targetWeight: number): number {
  if (goal === "gain_muscle" || targetWeight > currentWeight) {
    return MAX_WEEKLY_GAIN;
  }
  return MAX_WEEKLY_LOSS;
}

function startOfToday(): Date {
  const today = new Date();
  today.setHours(0, 0, 0, 0);
  return today;
}

function getFutureDate(daysFromToday: number): string {
  return formatDateValue(addDays(startOfToday(), Math.max(daysFromToday, 1)));
}

function addDays(date: Date, days: number): Date {
  const next = new Date(date);
  next.setDate(next.getDate() + days);
  return next;
}

function parseDateValue(value: string): Date | null {
  const [year, month, day] = value.split("-").map((part) => Number(part));
  if (!year || !month || !day) {
    return null;
  }
  const date = new Date(year, month - 1, day);
  date.setHours(0, 0, 0, 0);
  return date;
}

function formatDateValue(date: Date): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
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
  weight,
}: {
  activeWeightGoal: WeightGoalResponse | null;
  activityLevel: ActivityValue;
  goal: GoalValue;
  height: number;
  profile: UserProfile | null | undefined;
  targetDate: string;
  targetWeight: string;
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
  staticInfoList: {
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surfaceMuted,
    overflow: "hidden",
  },
  staticInfoRow: {
    minHeight: 68,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
    borderTopWidth: 1,
    borderTopColor: colors.border,
    paddingHorizontal: spacing.md,
    paddingVertical: spacing.sm,
  },
  staticInfoRowPressed: {
    backgroundColor: colors.surface,
  },
  staticInfoText: {
    flex: 1,
    gap: spacing.xs,
  },
  staticInfoValue: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  staticInfoNote: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "600",
  },
  staticInfoNoteSuccess: {
    color: colors.primary,
    fontWeight: "800",
  },
  measurementEditor: {
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    padding: spacing.md,
    gap: spacing.md,
  },
  targetDateEditor: {
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    padding: spacing.md,
    gap: spacing.md,
  },
  activitySection: {
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    padding: spacing.md,
    gap: spacing.md,
  },
  profileActions: {
    flexDirection: "row",
    gap: spacing.md,
  },
  profileActionButton: {
    flex: 1,
  },
  measurementActions: {
    flexDirection: "row",
    gap: spacing.md,
  },
  measurementButton: {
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
  deadlineBox: {
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surfaceMuted,
    padding: spacing.md,
    gap: spacing.sm,
  },
  deadlineBoxSafe: {
    borderColor: colors.primary,
    backgroundColor: "#EAF7F0",
  },
  deadlineBoxDanger: {
    borderColor: colors.danger,
    backgroundColor: "#FEECEC",
  },
  deadlineTitle: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  deadlineSafeTitle: {
    color: colors.primary,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  deadlineDangerTitle: {
    color: colors.danger,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  deadlineText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
    fontWeight: "700",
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
