import { useCallback, useEffect, useMemo, useState, type ReactNode } from "react";
import {
  Alert,
  Modal,
  Platform,
  Pressable,
  RefreshControl,
  ScrollView,
  StyleSheet,
  Text,
  useWindowDimensions,
  View,
} from "react-native";
import { useFocusEffect, useRouter } from "expo-router";
import { Activity, Calculator, ChevronRight, Save, Settings, Sparkles, Target, Utensils, UserRound, X } from "lucide-react-native";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { DatePicker } from "@/components/ui/DatePicker";
import { Input } from "@/components/ui/Input";
import { NutritionHeatmap } from "@/components/profile/NutritionHeatmap";
import { PasswordReminderBanner } from "@/components/auth/PasswordReminderBanner";
import { AdBanner } from "@/components/AdBanner";
import {
  ActivityHabitPicker,
  activityInfoEquals,
  calculatePreviewBmr,
  estimateTdeeChange,
  getActivityLevelFromInfo,
  normalizeActivityInfo,
  type ActivityField,
} from "@/components/ui/ActivityHabitPicker";
import { getApiErrorMessage, getEntitlement, getWeightGoalRecommendation, syncRevenueCatEntitlement } from "@/lib/api";
import { openRevenueCatCheckout, type PremiumProductId } from "@/lib/payments";
import { formatResetDate } from "@/lib/quota";
import { getSubscriptionPurchaseState } from "@/lib/subscriptionPurchasePolicy";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";
import { useSubscriptionStore } from "@/stores/subscriptionStore";
import { useUsageStore } from "@/stores/usageStore";
import { getRevenueCatEntitlement } from "@/services/revenueCatService";
import type {
  ActivityInfo,
  Subscription,
  TDEEChangeEstimate,
  UsageQuota,
  UserProfile,
  UserProfileUpdatePayload,
  WeightGoalPayload,
  WeightGoalResponse,
} from "@/types/api";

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
  const { i18n, t } = useTranslation(["profile", "auth", "common"]);
  const { width } = useWindowDimensions();
  const insets = useSafeAreaInsets();
  const {
    backendUser,
    activeWeightGoal,
    loadActiveWeightGoal,
    loadWeightGoalHistory,
    updateProfileMeasurement,
    updateWeightGoal,
    isLoading: authLoading,
  } = useAuthStore();
  const {
    backendSubscription,
    backendSyncPending,
    customerInfo,
    currentPlanProductId,
    error: subscriptionStoreError,
    initializeSubscription,
    isInitialized: subscriptionStoreInitialized,
    isLoading: subscriptionStoreLoading,
    isNativeAvailable,
    isPremium,
    openManageSubscription,
    refreshCustomerInfo,
    restorePurchases,
  } = useSubscriptionStore();
  const {
    error: usageError,
    isLoading: usageLoading,
    refreshUsage,
    resetUsage,
    summary: usageSummary,
  } = useUsageStore();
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
  const [editSection, setEditSection] = useState<"personal" | "goal" | "activity" | null>(null);
  const [nutritionExpanded, setNutritionExpanded] = useState(false);
  const [recommendationLoading, setRecommendationLoading] = useState(false);
  const isWide = width >= 980;
  const profile = backendUser?.profile;
  const displayedSubscription = backendSubscription ?? subscription;
  const activeProductId = currentPlanProductId ?? displayedSubscription?.product_id;
  const displayedPlan =
    activeProductId === "premium_lifetime"
      ? t("dashboard.lifetimePremium")
      : activeProductId === "premium_annual"
      ? t("dashboard.annualPremium")
      : activeProductId === "premium_monthly"
      ? t("dashboard.monthlyPremium")
      : isPremium
      ? t("dashboard.premiumPlan")
      : t("dashboard.freePlan");
  const displayedStatus = isPremium
    ? t("dashboard.activeStatus")
    : displayedSubscription?.status ?? t("dashboard.inactiveStatus");
  const subscriptionLoading = loading || subscriptionStoreLoading;
  const subscriptionError = error ?? subscriptionStoreError;
  const upgradeButtonLoading = Platform.OS === "web" ? subscriptionLoading : loading;
  const showNativeSubscriptionActions = Platform.OS !== "web" && isNativeAvailable;
  const localizedGoals = [
    { label: t("goals.loseWeight"), value: "lose_weight" as const },
    { label: t("goals.maintain"), value: "maintain" as const },
    { label: t("goals.gainMuscle"), value: "gain_muscle" as const },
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

  useFocusEffect(
    useCallback(() => {
      let active = true;
      if (backendUser?.id) {
        void refreshUsage({ silent: Boolean(useUsageStore.getState().summary) });
      }
      void refreshCustomerInfo().then(() => {
        if (!__DEV__ || !active) {
          return;
        }
        const state = useSubscriptionStore.getState();
        const entitlement = getRevenueCatEntitlement(state.customerInfo);
        console.debug("[Profile] subscription_card", {
          active_entitlement_keys: state.customerInfo
            ? Object.keys(state.customerInfo.entitlements.active)
            : [],
          backend_subscription_response: state.backendSubscription,
          backend_sync_pending: state.backendSyncPending,
          current_revenuecat_app_user_id: state.appUserId,
          expiration_date: entitlement?.expirationDate ?? null,
          is_premium: state.isPremium,
          plan_displayed:
            entitlement?.productIdentifier === "premium_lifetime"
              ? "lifetime_premium"
              : state.isPremium
              ? "premium"
              : state.backendSubscription?.plan ?? "free",
          premium_entitlement: entitlement ?? null,
          premium_product_identifier: entitlement?.productIdentifier ?? null,
        });
      });

      return () => {
        active = false;
      };
    }, [backendUser?.id, refreshCustomerInfo, refreshUsage]),
  );

  useEffect(() => {
    if (!backendUser?.id) {
      resetUsage();
    }
  }, [backendUser?.id, resetUsage]);

  useEffect(() => {
    const nextActivityInfo = normalizeActivityInfo(profile);
    const nextGoal = profile?.goal ?? activeWeightGoal?.goal;
    const nextActivityLevel = profile?.activity_level ?? activeWeightGoal?.activity_level ?? getActivityLevelFromInfo(nextActivityInfo);
    const nextTargetDate = profile?.target_date ?? activeWeightGoal?.target_date ?? "";
    setHeight(formatInitialInteger(profile?.height_cm, 170));
    setWeight(formatInitialInteger(profile?.weight_kg ?? activeWeightGoal?.current_weight_kg, 60));
    setTargetWeight(formatInitialNumber(profile?.target_weight_kg ?? activeWeightGoal?.target_weight_kg));
    setTargetDate(nextTargetDate);
    if (!isEditingTargetDate) {
      setDraftTargetDate(nextTargetDate || getFutureDate(84));
    }
    setWeeklyGoal(formatInitialNumber(profile?.weekly_goal_kg ?? activeWeightGoal?.weekly_rate_kg));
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
    const nextGoal = profile?.goal ?? activeWeightGoal?.goal;
    const nextActivityLevel = profile?.activity_level ?? activeWeightGoal?.activity_level ?? getActivityLevelFromInfo(nextActivityInfo);
    const nextTargetDate = profile?.target_date ?? activeWeightGoal?.target_date ?? "";

    setHeight(formatInitialInteger(profile?.height_cm, 170));
    setWeight(formatInitialInteger(profile?.weight_kg ?? activeWeightGoal?.current_weight_kg, 60));
    setTargetWeight(formatInitialNumber(profile?.target_weight_kg ?? activeWeightGoal?.target_weight_kg));
    setTargetDate(nextTargetDate);
    setDraftTargetDate(nextTargetDate || getFutureDate(84));
    setIsEditingTargetDate(false);
    setWeeklyGoal(formatInitialNumber(profile?.weekly_goal_kg ?? activeWeightGoal?.weekly_rate_kg));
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

  function buildWeightGoalPayload(overrides: Partial<WeightGoalPayload> = {}): WeightGoalPayload {
    return {
      height_cm: height,
      weight_kg: weight,
      target_weight_kg: targetWeightValue,
      target_date: targetDate.trim() || undefined,
      weekly_goal_kg: parseOptionalNumber(weeklyGoal),
      goal,
      activity_level: getActivityLevelFromInfo(activityInfo),
      activity_type: activityInfo.activity_type,
      sessions_per_week: activityInfo.sessions_per_week,
      minutes_per_session: activityInfo.minutes_per_session,
      workout_style: activityInfo.workout_style,
      ...overrides,
    };
  }

  async function confirmRecommendedGoal(
    payload: WeightGoalPayload,
    keepCurrentGoal: () => Promise<void>,
    acceptRecommendedGoal: () => Promise<void>,
  ) {
    setRecommendationLoading(true);
    try {
      const recommendation = await getWeightGoalRecommendation(payload);
      const currentCalories = activeWeightGoal?.daily_calorie_goal ?? profile?.daily_calorie_goal ?? 0;

      const runAction = (action: () => Promise<void>) => {
        void action().catch(() => {
          Alert.alert(t("alerts.updateFailedTitle"), t("alerts.updateFailedMessage"));
        });
      };
      Alert.alert(
        t("recommendation.title"),
        t("recommendation.message", {
          current: currentCalories > 0 ? currentCalories : "--",
          recommended: recommendation.daily_calorie_goal,
        }),
        [
          { text: t("dashboard.cancel"), style: "cancel" },
          { text: t("recommendation.keep"), onPress: () => runAction(keepCurrentGoal) },
          { text: t("recommendation.apply"), onPress: () => runAction(acceptRecommendedGoal) },
        ],
      );
    } finally {
      setRecommendationLoading(false);
    }
  }

  async function handleSaveProfile() {
    setSaveMessage(null);
    try {
      const payload = buildWeightGoalPayload();
      const profilePayload: UserProfileUpdatePayload = {
        height_cm: payload.height_cm,
        weight_kg: payload.weight_kg,
        target_weight_kg: payload.target_weight_kg ?? null,
        target_date: payload.target_date ?? null,
        weekly_goal_kg: payload.weekly_goal_kg ?? null,
        goal: payload.goal,
        activity_level: payload.activity_level,
        activity_type: payload.activity_type ?? null,
        sessions_per_week: payload.sessions_per_week ?? null,
        minutes_per_session: payload.minutes_per_session ?? null,
        workout_style: payload.workout_style ?? null,
      };
      const finalize = (message: string) => {
        setSaveMessage(message);
        setActivityLevel(getActivityLevelFromInfo(activityInfo));
        setSavedActivityInfo(activityInfo);
        setActivityChangedField(null);
        setActivityChangeEstimate(null);
        setEditSection(null);
      };

      await confirmRecommendedGoal(
        payload,
        async () => {
          await updateProfileMeasurement(profilePayload);
          finalize(t("recommendation.kept"));
        },
        async () => {
          const nextGoal = await updateWeightGoal(payload);
          finalize(
            isActivityDirty
              ? t("messages.activityUpdated")
              : t("messages.goalUpdated", { kcal: nextGoal.daily_calorie_goal }),
          );
        },
      );
    } catch (err: unknown) {
      const errObj = err as { response?: { status?: number; data?: { detail?: string } }; status?: number; message?: string };
      const userAge = backendUser?.age ?? null;
      const isWeightLoss = goal === "lose_weight";
      const isUnderageWeightLoss = isWeightLoss && userAge !== null && userAge < 18;
      const detail = typeof errObj?.response?.data?.detail === "string" ? errObj.response.data.detail : "";
      const is422Underage =
        (errObj?.response?.status === 422 || errObj?.status === 422) &&
        isWeightLoss &&
        ((userAge !== null && userAge < 18) ||
          detail.includes("18") ||
          detail.includes("thâm hụt") ||
          detail.includes("deficit"));

      if (isUnderageWeightLoss || is422Underage) {
        Alert.alert(
          t("auth:onboarding.alerts.under18WeightLossTitle"),
          t("auth:onboarding.alerts.under18WeightLossMessage"),
          [
            {
              text: t("auth:onboarding.alerts.switchToMaintain"),
              onPress: () => {
                setGoal("maintain");
                setTargetWeight("");
                setTargetDate("");
                setWeeklyGoal("");
              },
            },
            {
              text: t("dashboard.cancel"),
              style: "cancel",
              onPress: () => {
                resetProfileDrafts();
                setEditSection(null);
              },
            },
          ],
        );
        return;
      }
      Alert.alert(t("alerts.updateFailedTitle"), t("alerts.updateFailedMessage"));
    }
  }

  function handleActivityInfoChange(nextValue: ActivityInfo, changedField: ActivityField) {
    setActivityInfo(nextValue);
    setActivityLevel(getActivityLevelFromInfo(nextValue));
    setActivityChangedField(changedField);
    setActivityChangeEstimate(estimateTdeeChange(savedActivityInfo, nextValue, activityPreviewBmr, weight));
    setSaveMessage(null);
  }

  function startMeasurementEdit(field: MeasurementField) {
    const isHeight = field === "height";
    const currentValue = isHeight ? height : weight;
    Alert.alert(
      isHeight ? t("alerts.changeHeightTitle") : t("alerts.updateWeightTitle"),
      isHeight
        ? t("alerts.currentHeight", { value: currentValue })
        : t("alerts.currentWeight", { value: currentValue }),
      [
        { text: t("actions.cancel", { ns: "common" }), style: "cancel" },
        {
          text: isHeight ? t("actions.change") : t("actions.update"),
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
        t("alerts.invalidValueTitle"),
        isHeight ? t("alerts.invalidHeight") : t("alerts.invalidWeight"),
      );
      return;
    }

    try {
      const roundedValue = Math.round(nextValue);
      const profilePayload = isHeight ? { height_cm: roundedValue } : { weight_kg: roundedValue };
      const goalPayload = buildWeightGoalPayload(profilePayload);
      const finalize = () => {
        if (isHeight) {
          setHeight(roundedValue);
        } else {
          setWeight(roundedValue);
        }
        setEditingMeasurement(null);
        setSaveMessage(isHeight ? t("messages.heightUpdated") : t("messages.weightUpdated"));
      };
      await confirmRecommendedGoal(
        goalPayload,
        async () => {
          await updateProfileMeasurement(profilePayload);
          finalize();
        },
        async () => {
          await updateWeightGoal(goalPayload);
          finalize();
        },
      );
    } catch {
      Alert.alert(t("alerts.updateFailedTitle"), t("alerts.updateFailedMessage"));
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
      Alert.alert(t("alerts.missingTargetWeightTitle"), t("alerts.missingTargetWeightMessage"));
      return;
    }

    if (deadlineValidation?.status === "danger") {
      Alert.alert(t("alerts.deadlineTooSoonTitle"), t("alerts.deadlineTooSoonMessage"));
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
      setSaveMessage(t("messages.deadlineUpdated", { kcal: nextGoal.daily_calorie_goal }));
    } catch {
      Alert.alert(t("alerts.updateFailedTitle"), t("alerts.updateFailedMessage"));
    }
  }

  function handleRefresh() {
    void loadSubscription();
    void refreshCustomerInfo();
    void refreshUsage();
    void loadActiveWeightGoal();
    void loadWeightGoalHistory();
  }

  async function handleUpgrade(productId: PremiumProductId) {
    if (!backendUser?.id) {
      Alert.alert(t("alerts.loginRequiredTitle"), t("alerts.loginRequiredMessage"));
      return;
    }

    const purchaseState = getSubscriptionPurchaseState({
      error: subscriptionStoreError,
      isInitialized: subscriptionStoreInitialized,
      isLoading: subscriptionStoreLoading,
      isPremium,
    });
    if (purchaseState !== "eligible") {
      router.push("/paywall");
      return;
    }

    if (Platform.OS !== "web") {
      router.push("/paywall");
      return;
    }

    setLoading(true);
    setError(null);
    try {
      const opened = await openRevenueCatCheckout(productId, backendUser.id);
      if (!opened) {
        Alert.alert(
          t("alerts.checkoutMissingTitle"),
          t("alerts.checkoutMissingMessage"),
        );
        return;
      }
      const entitlement = await syncRevenueCatEntitlement(backendUser.id);
      setSubscription(entitlement.subscription);
      void refreshUsage();
    } catch (error) {
      setError(getApiErrorMessage(error));
    } finally {
      setLoading(false);
    }
  }

  async function handleRestorePurchases() {
    if (!backendUser?.id) {
      Alert.alert(t("alerts.loginRequiredTitle"), t("alerts.loginRequiredMessage"));
      return;
    }

    setLoading(true);
    setError(null);
    try {
      await initializeSubscription(backendUser.id);
      const restored = await restorePurchases();
      const entitlement = await getEntitlement();
      setSubscription(entitlement.subscription);
      void refreshUsage();
      Alert.alert(
        restored ? t("alerts.restoreSuccessTitle") : t("alerts.restoreEmptyTitle"),
        restored ? t("alerts.restoreSuccessMessage") : t("alerts.restoreEmptyMessage"),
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
      Alert.alert(t("alerts.manageUnavailableTitle"), t("alerts.manageUnavailableMessage"));
    }
  }

  const dailyTarget = activeWeightGoal?.daily_calorie_goal ?? profile?.daily_calorie_goal ?? 0;
  const displayWeight = profile?.weight_kg ?? activeWeightGoal?.current_weight_kg;
  const displayWeeklyGoal = parseOptionalNumber(weeklyGoal);
  const canConfirmTargetDate = Boolean(targetWeightValue) && deadlineValidation?.status !== "danger";
  const activityTypeLabel = activityInfo.activity_type.length
    ? activityInfo.activity_type.map((value) => formatActivityType(value, (i18n.resolvedLanguage ?? i18n.language ?? "vi").startsWith("en"))).join(", ")
    : "--";
  const usageLocale = i18n.resolvedLanguage ?? i18n.language ?? "vi";
  const usageResetDate = usageSummary
    ? formatResetDate(usageSummary.reset_at, usageLocale)
    : null;
  const isEnglish = usageLocale.startsWith("en");
  const identityLabel =
    backendUser?.email?.split("@")[0]?.trim() || (isEnglish ? "Your profile" : "Hồ sơ của bạn");
  const maintainingWeight = goal === "maintain" || targetWeightValue == null;

  return (
    <ScrollView
      contentContainerStyle={[styles.page, { paddingBottom: Math.max(insets.bottom, spacing.md) + 74 }]}
      refreshControl={<RefreshControl refreshing={subscriptionLoading} onRefresh={handleRefresh} />}
    >
      <View style={styles.content}>
        <View style={styles.header}>
          <View style={styles.headerSpacer} />
          <Text style={styles.title}>{t("title")}</Text>
          <Pressable
            accessibilityLabel={t("actions.settings")}
            accessibilityRole="button"
            onPress={() => router.push("/settings")}
            style={styles.iconButton}
          >
            <Settings color={colors.primaryCTA} size={20} />
          </Pressable>
        </View>

        <View style={styles.identity}>
          <View style={styles.avatar}>
            <UserRound color={colors.primaryCTA} size={32} />
          </View>
          <View style={styles.identityCopy}>
            <Text style={styles.greeting}>{isEnglish ? "Hello," : "Xin chào,"}</Text>
            <Text numberOfLines={1} style={styles.identityName}>{identityLabel}</Text>
            <Text numberOfLines={1} style={styles.identityEmail}>{backendUser?.email ?? "--"}</Text>
          </View>
        </View>

        <PasswordReminderBanner />

        <Card style={styles.weightProgressCard}>
          <View style={styles.sectionHeading}>
            <Text style={styles.sectionTitle}>{t("dashboard.weightProgress")}</Text>
            <Text style={styles.goalBadge}>{localizedGoals.find((item) => item.value === goal)?.label}</Text>
          </View>

          <View style={styles.bodyMetricRow}>
            <CompactStat label={t("dashboard.currentWeight")} value={formatUnit(displayWeight, "kg")} />
            <CompactStat label={t("dashboard.targetWeight")} value={formatUnit(targetWeightValue, "kg")} />
          </View>

          {maintainingWeight ? (
            <View style={styles.maintainPanel}>
              <View style={styles.maintainVisual}>
                <View style={styles.maintainLine} />
                <View style={styles.maintainLabelWrap}>
                  <Text style={styles.maintainLabel}>
                    {localizedGoals.find((item) => item.value === "maintain")?.label}
                  </Text>
                </View>
              </View>
              <Text style={styles.maintainDescription}>
                {isEnglish
                  ? "Your current goal is to keep your weight stable."
                  : "Mục tiêu hiện tại của bạn là duy trì cân nặng ổn định."}
              </Text>
            </View>
          ) : (
            <>
              <View style={styles.goalPath}>
                <View style={styles.goalPoint} />
                <View style={styles.goalPathLine} />
                <View style={[styles.goalPoint, styles.goalPointTarget]} />
              </View>
              <Text style={styles.goalSummaryLine}>
                {formatUnit(dailyTarget, "kcal")} · {displayWeeklyGoal ? t("values.weeklyKg", { value: formatNumber(displayWeeklyGoal) }) : "--"} · {!targetDate ? "--" : formatDisplayDate(targetDate)}
              </Text>
            </>
          )}
        </Card>

        <View style={styles.navigationGroup}>
          <ProfileNavigationRow
            icon={<UserRound color={colors.primaryCTA} size={22} />}
            isFirst
            onPress={() => setEditSection("personal")}
            title={t("dashboard.personalInformation")}
            summary={[
              displayAge ? t("values.age", { value: displayAge }) : "--",
              formatUnit(profile?.height_cm, "cm"),
              formatUnit(displayWeight, "kg"),
            ].join(" · ")}
          />
          <ProfileNavigationRow
            icon={<Target color={colors.primaryCTA} size={22} />}
            onPress={() => setEditSection("goal")}
            title={t("dashboard.goalSettings")}
            summary={[
              formatUnit(targetWeightValue, "kg"),
              localizedGoals.find((item) => item.value === goal)?.label ?? "--",
              displayWeeklyGoal ? t("values.weeklyKg", { value: formatNumber(displayWeeklyGoal) }) : "--",
            ].join(" · ")}
          />
        </View>

        <Card style={styles.groupCard}>
          <Text style={styles.sectionTitle}>{t("dashboard.activityAndMetrics")}</Text>
          <ProfileNavigationRow
            icon={<Activity color={colors.primaryCTA} size={22} />}
            isFirst
            onPress={() => setEditSection("activity")}
            title={t("dashboard.activitySettings")}
            summary={`${t(`activityLevels.${activityLevel}`)} · ${activityTypeLabel}`}
          />
          <ProfileNavigationRow
            icon={<Calculator color={colors.primaryCTA} size={22} />}
            onPress={() => setNutritionExpanded((current) => !current)}
            title={t("dashboard.nutritionTargets")}
            summary={`BMR ${formatUnit(activeWeightGoal?.bmr, "kcal")} · TDEE ${formatUnit(activeWeightGoal?.tdee, "kcal")}`}
          />
        </Card>

        {nutritionExpanded ? (
          <Card style={styles.compactCard}>
            <Text style={styles.sectionTitle}>{t("dashboard.nutritionTargets")}</Text>
            <View style={styles.nutritionRow}>
              <CompactStat label="BMR" value={formatUnit(activeWeightGoal?.bmr, "kcal")} />
              <CompactStat label="TDEE" value={formatUnit(activeWeightGoal?.tdee, "kcal")} />
            </View>
            <View style={styles.nutritionRow}>
              <CompactStat label={t("dashboard.protein")} value={formatMacro(activeWeightGoal?.protein_g ?? profile?.daily_protein_goal_g)} />
              <CompactStat label={t("dashboard.carbs")} value={formatMacro(activeWeightGoal?.carb_g ?? profile?.daily_carbs_goal_g)} />
              <CompactStat label={t("dashboard.fat")} value={formatMacro(activeWeightGoal?.fat_g ?? profile?.daily_fat_goal_g)} />
            </View>
          </Card>
        ) : null}

        <NutritionHeatmap isPremium={isPremium} userId={backendUser?.id} />

        <Card style={styles.groupCard}>
          <View style={styles.sectionHeading}>
            <Text style={styles.sectionTitle}>{t("dashboard.aiPersonalization")}</Text>
            <View style={styles.premiumMarker}><Sparkles color={colors.lavenderText} size={18} /></View>
          </View>
          <ProfileNavigationRow
            icon={<Utensils color={colors.primaryCTA} size={22} />}
            isFirst
            onPress={() => router.push("/preferences")}
            title={t("dashboard.foodPreferences")}
            summary={[...(profile?.cuisine_preferences ?? []), ...(profile?.dietary_preferences ?? []), ...(profile?.allergies ?? [])].slice(0, 3).join(" · ") || t("dashboard.notConfigured")}
          />
          <ProfileNavigationRow
            icon={<Sparkles color={colors.lavenderText} size={22} />}
            onPress={() => router.push("/nutrition-insights")}
            title={t("dashboard.coachAndWeekly")}
            summary={isPremium ? t("dashboard.insightsReady") : t("dashboard.insightsPremium")}
          />
        </Card>

        <Card style={styles.compactCard}>
          <Text style={styles.sectionTitle}>{t("usage.monthlyTitle")}</Text>
          {!usageSummary && (usageLoading || !usageError) ? (
            <UsageSkeleton />
          ) : usageSummary ? (
            <>
              <UsageProgress
                label={t("usage.foodScan")}
                quota={usageSummary.quotas.nutrition_scan}
                remainingText={t("usage.remainingFormat", {
                  limit: usageSummary.quotas.nutrition_scan.limit,
                  remaining: usageSummary.quotas.nutrition_scan.remaining,
                })}
              />
              <UsageProgress
                label={t("usage.recipeAi")}
                quota={usageSummary.quotas.recipe_ai}
                remainingText={t("usage.remainingFormat", {
                  limit: usageSummary.quotas.recipe_ai.limit,
                  remaining: usageSummary.quotas.recipe_ai.remaining,
                })}
              />
              {usageResetDate ? (
                <Text style={styles.usageReset}>
                  {t("usage.renewsOn", { date: usageResetDate })}
                </Text>
              ) : null}
              {usageError ? (
                <Pressable
                  accessibilityRole="button"
                  onPress={() => void refreshUsage()}
                >
                  <Text style={styles.usageRetry}>{t("usage.retry")}</Text>
                </Pressable>
              ) : null}
            </>
          ) : (
            <View style={styles.usageError}>
              <Text style={styles.error}>{t("usage.loadError")}</Text>
              <Pressable
                accessibilityRole="button"
                onPress={() => void refreshUsage()}
              >
                <Text style={styles.usageRetry}>{t("usage.retry")}</Text>
              </Pressable>
            </View>
          )}
          <View style={styles.cardDivider} />
          <View style={styles.sectionHeading}>
            <View>
              <Text style={styles.sectionTitle}>{t("dashboard.currentPlan")}</Text>
              <Text style={styles.plan}>{displayedPlan}</Text>
            </View>
            {isPremium ? <View style={styles.premiumMarker}><Sparkles color={colors.lavenderText} size={18} /></View> : null}
          </View>
          <InfoRow label={t("dashboard.status")} value={displayedStatus} />
          {backendSyncPending ? (
            <Text style={styles.meta}>
              {t("dashboard.syncPending")}. {t("dashboard.premiumStillActive")}
            </Text>
          ) : null}
          {subscriptionError ? (
            <View style={styles.usageError}>
              <Text style={styles.error}>{t("dashboard.subscriptionUnavailable")}</Text>
              <Pressable
                accessibilityRole="button"
                onPress={() => {
                  void refreshCustomerInfo();
                  void loadSubscription();
                }}
              >
                <Text style={styles.usageRetry}>{t("dashboard.retry")}</Text>
              </Pressable>
            </View>
          ) : null}
          <Button onPress={() => router.push("/paywall")} title={t("dashboard.comparePlans")} />
        </Card>

        {saveMessage ? <Text style={styles.success}>{saveMessage}</Text> : null}

        {/* Ad Banner - cuối màn hình Profile, cách xa các thao tác quan trọng */}
        <AdBanner />
      </View>

      <Modal animationType="slide" onRequestClose={() => { resetProfileDrafts(); setEditSection(null); }} transparent visible={editSection !== null}>
        <View style={styles.modalBackdrop}>
          <View style={[styles.modalSheet, { paddingBottom: Math.max(insets.bottom, spacing.lg) }]}>
            <View style={styles.modalHeader}>
              <Text style={styles.sectionTitle}>
                {editSection === "personal"
                  ? t("dashboard.editProfile")
                  : editSection === "goal"
                  ? t("dashboard.editGoal")
                  : t("dashboard.editActivity")}
              </Text>
              <Pressable accessibilityLabel={t("actions.close", { ns: "common" })} accessibilityRole="button" onPress={() => { resetProfileDrafts(); setEditSection(null); }} style={styles.iconButton}>
                <X color={colors.text} size={20} />
              </Pressable>
            </View>
            <ScrollView contentContainerStyle={styles.modalContent} keyboardShouldPersistTaps="handled">
              {editSection === "personal" ? (
                <>
                  <Input keyboardType="numeric" label={t("fields.height")} onChangeText={(value) => setHeight(parseRequiredNumber(value))} placeholder="cm" value={String(height)} />
                  <Input keyboardType="decimal-pad" label={t("fields.currentWeight")} onChangeText={(value) => setWeight(parseRequiredNumber(value))} placeholder="kg" value={String(weight)} />
                </>
              ) : null}
              {editSection === "goal" ? (
                <>
                  <Input keyboardType="decimal-pad" label={t("fields.targetWeight")} onChangeText={setTargetWeight} placeholder="kg" value={targetWeight} />
                  <Text style={styles.label}>{t("fields.goal")}</Text>
                  <SegmentedControl items={localizedGoals} value={goal} onChange={setGoal} />
                  {goal !== "maintain" ? (
                    <>
                      <DatePicker minDate={formatDateValue(startOfToday())} onDateSelect={(value) => { setDraftTargetDate(value); setTargetDate(value); }} selectedDate={targetDate || draftTargetDate} />
                      <ProfileDeadlinePanel goal={goal} onUseSuggestedDate={(value) => { setDraftTargetDate(value); setTargetDate(value); }} targetWeight={targetWeightValue} validation={deadlineValidation} />
                    </>
                  ) : null}
                </>
              ) : null}
              {editSection === "activity" ? (
                <ActivityHabitPicker bmr={activityPreviewBmr} weight={weight} changedField={activityChangedField} changeEstimate={activityChangeEstimate} onChange={handleActivityInfoChange} value={activityInfo} />
              ) : null}
              {activeWeightGoal && !activeWeightGoal.is_feasible ? <Text style={styles.error}>{t("warnings.goalTooFastMessage")}</Text> : null}
              <View style={styles.profileActions}>
                <Button disabled={authLoading || recommendationLoading} onPress={() => { resetProfileDrafts(); setEditSection(null); }} title={t("dashboard.cancel")} variant="secondary" style={styles.profileActionButton} />
                <Button disabled={!canSave || !hasProfileChanges || recommendationLoading} icon={<Save color={colors.ctaText} size={18} />} loading={authLoading || recommendationLoading} onPress={handleSaveProfile} title={t("dashboard.saveChanges")} style={styles.profileActionButton} />
              </View>
            </ScrollView>
          </View>
        </View>
      </Modal>
    </ScrollView>
  );
}

function CompactStat({ label, value }: { label: string; value: string }) {
  return (
    <View style={styles.compactStat}>
      <Text numberOfLines={1} adjustsFontSizeToFit style={styles.compactStatValue}>{value}</Text>
      <Text numberOfLines={2} style={styles.metricLabel}>{label}</Text>
    </View>
  );
}

function UsageProgress({
  label,
  quota,
  remainingText,
}: {
  label: string;
  quota: UsageQuota;
  remainingText: string;
}) {
  const usedRatio =
    quota.limit > 0
      ? Math.min(Math.max(quota.used / quota.limit, 0), 1)
      : 0;

  return (
    <View style={styles.usageRow}>
      <View style={styles.usageCopy}>
        <Text style={styles.usageLabel}>{label}</Text>
        <Text style={styles.usageRemaining}>{remainingText}</Text>
      </View>
      <View
        accessibilityRole="progressbar"
        accessibilityValue={{
          max: Math.max(0, quota.limit),
          min: 0,
          now: Math.min(Math.max(0, quota.used), Math.max(0, quota.limit)),
        }}
        style={styles.usageTrack}
      >
        <View style={[styles.usageFill, { width: `${usedRatio * 100}%` }]} />
      </View>
    </View>
  );
}

function UsageSkeleton() {
  return (
    <View style={styles.usageSkeleton}>
      {[0, 1].map((item) => (
        <View key={item} style={styles.usageSkeletonRow}>
          <View style={styles.usageSkeletonLabel} />
          <View style={styles.usageSkeletonTrack} />
        </View>
      ))}
    </View>
  );
}

function ProfileNavigationRow({
  icon,
  isFirst = false,
  onPress,
  summary,
  title,
}: {
  icon: ReactNode;
  isFirst?: boolean;
  onPress: () => void;
  summary: string;
  title: string;
}) {
  return (
    <Pressable
      accessibilityRole="button"
      onPress={onPress}
      style={({ pressed }) => [
        styles.navigationRow,
        !isFirst ? styles.navigationRowDivider : null,
        pressed ? styles.navigationRowPressed : null,
      ]}
    >
      <View style={styles.navigationIcon}>{icon}</View>
      <View style={styles.navigationCopy}>
        <Text style={styles.navigationTitle}>{title}</Text>
        <Text numberOfLines={2} style={styles.navigationSummary}>{summary}</Text>
      </View>
      <ChevronRight color={colors.textMuted} size={20} />
    </Pressable>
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

function formatActivityType(value: string, isEnglish: boolean): string {
  const key = value.startsWith("sub:") ? value.split(":").at(-1) ?? "other" : value;
  const labels: Record<string, [string, string]> = {
    walking: ["Đi bộ", "Walking"], gym: ["Tập gym", "Gym"], running: ["Chạy bộ", "Running"],
    cycling: ["Đạp xe", "Cycling"], swimming: ["Bơi", "Swimming"], yoga: ["Yoga", "Yoga"],
    sports: ["Thể thao", "Sports"], martial_arts: ["Võ thuật", "Martial arts"],
    home_workout: ["Tập tại nhà", "Home workout"], sedentary: ["Ít vận động", "Sedentary"], other: ["Khác", "Other"],
  };
  const label = labels[key];
  return label ? label[isEnglish ? 1 : 0] : formatEnum(key);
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

function formatUnit(value: number | null | undefined, unit: string): string {
  return value != null && Number.isFinite(value) && value > 0 ? `${formatNumber(value)} ${unit}` : "--";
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
    weight !== Math.round(profile.weight_kg ?? activeWeightGoal?.current_weight_kg ?? 0) ||
    !optionalNumberEquals(parseOptionalNumber(targetWeight), profile.target_weight_kg ?? activeWeightGoal?.target_weight_kg) ||
    (targetDate.trim() || "") !== (profile.target_date ?? activeWeightGoal?.target_date ?? "") ||
    goal !== (profile.goal ?? activeWeightGoal?.goal) ||
    activityLevel !== (profile.activity_level ?? activeWeightGoal?.activity_level)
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
    padding: spacing.lg,
    paddingBottom: 96,
  },
  content: {
    width: "100%",
    maxWidth: 720,
    alignSelf: "center",
    gap: spacing.lg,
  },
  header: {
    alignItems: "center",
    flexDirection: "row",
    gap: spacing.md,
    justifyContent: "space-between",
    paddingTop: spacing.sm,
  },
  headerWide: {
    flexDirection: "row",
    alignItems: "flex-end",
    justifyContent: "space-between",
  },
  headerSpacer: {
    height: 44,
    width: 44,
  },
  headerText: {
    flex: 1,
    gap: spacing.xs,
  },
  eyebrow: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "900",
    textTransform: "uppercase",
  },
  title: {
    color: colors.primaryCTA,
    flex: 1,
    fontSize: typography.title,
    fontWeight: "900",
    textAlign: "center",
  },
  subtitle: {
    color: colors.textMuted,
    fontSize: typography.body,
  },
  settingsButton: {
    width: 180,
  },
  identity: {
    alignItems: "center",
    flexDirection: "row",
    gap: spacing.lg,
    paddingHorizontal: spacing.sm,
  },
  avatar: {
    alignItems: "center",
    backgroundColor: colors.surfaceMuted,
    borderColor: colors.border,
    borderRadius: radius.pill,
    borderWidth: 1,
    height: 72,
    justifyContent: "center",
    width: 72,
  },
  identityCopy: {
    flex: 1,
    gap: spacing.xs,
    minWidth: 0,
  },
  greeting: {
    color: colors.textMuted,
    fontSize: typography.body,
  },
  identityName: {
    color: colors.primaryCTA,
    fontSize: typography.heading,
    fontWeight: "900",
  },
  identityEmail: {
    color: colors.textMuted,
    fontSize: typography.caption,
  },
  metricLabel: {
    color: colors.textMuted,
    flex: 1,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  iconButton: {
    alignItems: "center",
    backgroundColor: colors.surfaceMuted,
    borderRadius: radius.pill,
    height: 48,
    justifyContent: "center",
    width: 48,
  },
  compactCard: {
    gap: spacing.md,
  },
  weightProgressCard: {
    gap: spacing.lg,
  },
  bodyMetricRow: {
    flexDirection: "row",
    gap: spacing.md,
  },
  goalSummaryLine: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
    lineHeight: 18,
  },
  maintainPanel: {
    gap: spacing.md,
  },
  maintainVisual: {
    alignItems: "center",
    backgroundColor: colors.surfaceMuted,
    borderColor: colors.border,
    borderRadius: radius.md,
    borderStyle: "dashed",
    borderWidth: 1,
    height: 150,
    justifyContent: "center",
    overflow: "hidden",
    paddingHorizontal: spacing.lg,
  },
  maintainLine: {
    backgroundColor: colors.primarySoft,
    borderRadius: radius.pill,
    height: 8,
    position: "absolute",
    transform: [{ rotate: "-8deg" }],
    width: "110%",
  },
  maintainLabelWrap: {
    backgroundColor: colors.surface,
    borderRadius: radius.pill,
    paddingHorizontal: spacing.lg,
    paddingVertical: spacing.sm,
  },
  maintainLabel: {
    color: colors.textMuted,
    fontSize: typography.subheading,
    fontWeight: "800",
  },
  maintainDescription: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
  },
  goalPath: {
    alignItems: "center",
    flexDirection: "row",
    paddingHorizontal: spacing.sm,
  },
  goalPathLine: {
    backgroundColor: colors.primarySoft,
    flex: 1,
    height: 6,
  },
  goalPoint: {
    backgroundColor: colors.primaryCTA,
    borderRadius: radius.pill,
    height: 14,
    width: 14,
  },
  goalPointTarget: {
    backgroundColor: colors.surface,
    borderColor: colors.primaryCTA,
    borderWidth: 3,
  },
  sectionHeading: {
    alignItems: "center",
    flexDirection: "row",
    gap: spacing.md,
    justifyContent: "space-between",
  },
  goalBadge: {
    backgroundColor: colors.surfaceMuted,
    borderRadius: radius.pill,
    color: colors.primaryDark,
    fontSize: typography.caption,
    fontWeight: "800",
    overflow: "hidden",
    paddingHorizontal: spacing.md,
    paddingVertical: spacing.sm,
  },
  nutritionRow: {
    borderTopColor: colors.border,
    borderTopWidth: 1,
    flexDirection: "row",
    gap: spacing.sm,
    paddingTop: spacing.md,
  },
  compactStat: {
    flex: 1,
    gap: spacing.xs,
    minWidth: 0,
  },
  compactStatValue: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  usageRow: {
    gap: spacing.sm,
  },
  usageCopy: {
    alignItems: "center",
    flexDirection: "row",
    gap: spacing.sm,
    justifyContent: "space-between",
  },
  usageLabel: {
    color: colors.text,
    flex: 1,
    fontSize: typography.body,
    fontWeight: "900",
  },
  usageRemaining: {
    color: colors.textMuted,
    flexShrink: 1,
    fontSize: typography.caption,
    fontWeight: "700",
    textAlign: "right",
  },
  usageTrack: {
    backgroundColor: colors.surfaceMuted,
    borderRadius: radius.pill,
    height: 7,
    overflow: "hidden",
  },
  usageFill: {
    backgroundColor: colors.primary,
    borderRadius: radius.pill,
    height: "100%",
  },
  usageReset: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  usageError: {
    gap: spacing.sm,
  },
  usageRetry: {
    color: colors.primaryDark,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  usageSkeleton: {
    gap: spacing.md,
  },
  usageSkeletonRow: {
    gap: spacing.sm,
  },
  usageSkeletonLabel: {
    backgroundColor: colors.surfaceMuted,
    borderRadius: radius.pill,
    height: 16,
    width: "58%",
  },
  usageSkeletonTrack: {
    backgroundColor: colors.surfaceMuted,
    borderRadius: radius.pill,
    height: 7,
    width: "100%",
  },
  navigationGroup: {
    backgroundColor: colors.surface,
    borderColor: colors.border,
    borderRadius: radius.lg,
    borderWidth: 1,
    overflow: "hidden",
  },
  groupCard: {
    gap: spacing.md,
    padding: 0,
    overflow: "hidden",
  },
  cardDivider: {
    backgroundColor: colors.border,
    height: 1,
  },
  navigationRow: {
    alignItems: "center",
    backgroundColor: colors.surface,
    flexDirection: "row",
    gap: spacing.md,
    minHeight: 76,
    paddingHorizontal: spacing.lg,
    paddingVertical: spacing.md,
  },
  navigationRowDivider: {
    borderTopColor: colors.border,
    borderTopWidth: 1,
  },
  navigationRowPressed: {
    backgroundColor: colors.surfaceMuted,
  },
  navigationIcon: {
    alignItems: "center",
    backgroundColor: colors.surfaceMuted,
    borderRadius: radius.pill,
    height: 46,
    justifyContent: "center",
    width: 46,
  },
  navigationCopy: {
    flex: 1,
    gap: spacing.xs,
  },
  navigationTitle: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  navigationSummary: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  modalBackdrop: {
    backgroundColor: "rgba(20,35,24,0.35)",
    flex: 1,
    justifyContent: "flex-end",
  },
  modalSheet: {
    backgroundColor: colors.background,
    borderTopLeftRadius: radius.lg,
    borderTopRightRadius: radius.lg,
    maxHeight: "90%",
    paddingHorizontal: spacing.lg,
    paddingTop: spacing.lg,
  },
  modalHeader: {
    alignItems: "center",
    flexDirection: "row",
    justifyContent: "space-between",
    marginBottom: spacing.md,
  },
  modalContent: {
    gap: spacing.lg,
    paddingBottom: spacing.xl,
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
    color: colors.success,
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
    backgroundColor: colors.primaryCTA,
    borderColor: colors.primaryCTA,
  },
  segmentText: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  segmentTextActive: {
    color: colors.ctaText,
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
    color: colors.primaryCTA,
    fontSize: typography.heading,
    fontWeight: "900",
    textTransform: "capitalize",
  },
  premiumMarker: {
    alignItems: "center",
    backgroundColor: colors.accentLavender,
    borderRadius: radius.pill,
    height: 40,
    justifyContent: "center",
    width: 40,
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
    backgroundColor: colors.warningBackground,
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
    backgroundColor: colors.surfaceMuted,
  },
  deadlineBoxDanger: {
    borderColor: colors.danger,
    backgroundColor: colors.surface,
  },
  deadlineTitle: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  deadlineSafeTitle: {
    color: colors.success,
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
    color: colors.success,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  error: {
    color: colors.danger,
    fontSize: typography.caption,
    fontWeight: "700",
  },
});
