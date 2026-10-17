import { useMemo, useState } from "react";
import {
  Alert,
  KeyboardAvoidingView,
  Platform,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from "react-native";
import { useRouter } from "expo-router";
import type { TFunction } from "i18next";
import { Info } from "lucide-react-native";
import { useTranslation } from "react-i18next";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { DatePicker } from "@/components/ui/DatePicker";
import { Input } from "@/components/ui/Input";
import {
  ActivityHabitPicker,
  calculatePreviewBmr,
  getActivityLevelFromInfo,
  normalizeActivityInfo,
} from "@/components/ui/ActivityHabitPicker";
import { ScrollPicker } from "@/components/ui/ScrollPicker";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";
import type { Gender, UserGoal, WeightGoalResponse } from "@/types/api";

const weeklyRateOptions = [0.25, 0.5, 0.75, 1];
const MAX_WEEKLY_LOSS = 1.0;
const MAX_WEEKLY_GAIN = 0.5;
type PersonalPickerKey = "age" | "height" | "weight";
type DeadlineValidationState = {
  status: "safe" | "warning" | "danger";
  minWeeks: number;
  minDate: string;
  actualWeeks: number;
  actualRate: number;
  delta: number;
  maxWeeklyRate: number;
  requestedWeeklyRate: number;
};
type SubmittedGoalPlan = {
  weeklyGoal: number;
  targetDate: string;
  goal: UserGoal;
};

export default function OnboardingScreen() {
  const router = useRouter();
  const { t } = useTranslation(["auth", "common"]);
  const { backendUser, completeOnboarding, error, finishOnboarding, isLoading } = useAuthStore();
  const profile = backendUser?.profile;

  const [step, setStep] = useState(0);
  const [result, setResult] = useState<WeightGoalResponse | null>(null);
  const [name, setName] = useState(backendUser?.name ?? "");
  const [age, setAge] = useState<number | null>(backendUser?.age ?? null);
  const [gender, setGender] = useState<Gender>(backendUser?.gender ?? "male");
  const [height, setHeight] = useState<number | null>(profile?.height_cm ? Math.round(profile.height_cm) : null);
  const [weight, setWeight] = useState<number | null>(profile?.weight_kg ? Math.round(profile.weight_kg) : null);
  const [targetWeight, setTargetWeight] = useState(formatInitialNumber(profile?.target_weight_kg));
  const [targetDate, setTargetDate] = useState(profile?.target_date ?? getFutureDate(84));
  const [weeklyGoal, setWeeklyGoal] = useState(formatInitialNumber(profile?.weekly_goal_kg));
  const [selectedWeeklyRate, setSelectedWeeklyRate] = useState<string | null>(
    formatInitialNumber(profile?.weekly_goal_kg) || null
  );
  const [activeSuggestionRate, setActiveSuggestionRate] = useState<number | null>(null);
  const [goal, setGoal] = useState<UserGoal>(profile?.goal ?? "lose_weight");
  const [activityInfo, setActivityInfo] = useState(() => normalizeActivityInfo(profile));
  const [activePersonalPicker, setActivePersonalPicker] = useState<PersonalPickerKey | null>(null);
  const [riskAccepted, setRiskAccepted] = useState(false);
  const [submittedPlan, setSubmittedPlan] = useState<SubmittedGoalPlan | null>(null);

  const targetWeightValue = useMemo(() => parseOptionalNumber(targetWeight), [targetWeight]);

  const defaultSuggestedWeeklyRate = useMemo(
    () => getSuggestedWeeklyRate(targetWeightValue, weight ?? 60),
    [targetWeightValue, weight]
  );

  const weeklyRateValue = useMemo(
    () => parseOptionalNumber(weeklyGoal) ?? defaultSuggestedWeeklyRate,
    [defaultSuggestedWeeklyRate, weeklyGoal]
  );

  const activityLevel = useMemo(() => getActivityLevelFromInfo(activityInfo), [activityInfo]);

  const activityPreviewBmr = useMemo(
    () => calculatePreviewBmr(gender, weight, height, age),
    [age, gender, height, weight]
  );
  const localizedSteps = [
    t("auth:onboarding.steps.info"),
    t("auth:onboarding.steps.goal"),
    t("auth:onboarding.steps.activity"),
    t("auth:onboarding.steps.result"),
  ];
  const localizedGoals: Array<{ label: string; value: UserGoal }> = [
    { label: t("auth:onboarding.goals.loseWeight"), value: "lose_weight" },
    { label: t("auth:onboarding.goals.maintain"), value: "maintain" },
    { label: t("auth:onboarding.goals.gainMuscle"), value: "gain_muscle" },
  ];
  const localizedGenders: Array<{ label: string; value: Gender }> = [
    { label: t("auth:onboarding.genders.male"), value: "male" },
    { label: t("auth:onboarding.genders.female"), value: "female" },
    { label: t("auth:onboarding.genders.other"), value: "other" },
  ];

  const deadlineValidation = useMemo(
    () => validateTargetDeadline({
      currentWeight: weight,
      targetWeight: targetWeightValue,
      weeklyRate: weeklyRateValue,
      targetDate,
      goal,
    }),
    [goal, targetDate, targetWeightValue, weeklyRateValue, weight]
  );

  const canContinue = useMemo(() => {
    if (step === 0) {
      return (
        name.trim().length >= 2 &&
        isInRange(age, 10, 100) &&
        isInRange(height, 100, 250) &&
        isInRange(weight, 30, 200)
      );
    }
    if (step === 1) {
      if (goal === "maintain") {
        return true;
      }
      if (targetWeightValue === undefined || !deadlineValidation) {
        return false;
      }
      if (deadlineValidation.status === "danger") {
        return false;
      }
      if (deadlineValidation.status === "warning" && !riskAccepted) {
        return false;
      }
      return true;
    }
    return true;
  }, [age, deadlineValidation, goal, height, name, riskAccepted, step, targetWeightValue, weight]);

  function handleNext() {
    if (!canContinue) {
      return;
    }
    setStep((current) => Math.min(current + 1, 2));
  }

  async function handleSubmit() {
    if (age === null || height === null || weight === null) {
      return;
    }

    try {
      const nextWeeklyGoal = parseOptionalNumber(weeklyGoal) ?? defaultSuggestedWeeklyRate;
      const nextResult = await completeOnboarding({
        name: name.trim(),
        age,
        gender,
        height_cm: height,
        weight_kg: weight,
        target_weight_kg: goal === "maintain" ? undefined : parseOptionalNumber(targetWeight),
        target_date: goal === "maintain" ? undefined : targetDate,
        weekly_goal_kg: goal === "maintain" ? undefined : nextWeeklyGoal,
        goal,
        activity_level: activityLevel,
        activity_type: activityInfo.activity_type,
        sessions_per_week: activityInfo.sessions_per_week,
        minutes_per_session: activityInfo.minutes_per_session,
        workout_style: activityInfo.workout_style,
      });
      setSubmittedPlan({
        weeklyGoal: nextWeeklyGoal,
        targetDate,
        goal,
      });
      setResult(nextResult);
      setStep(3);
    } catch (err: unknown) {
      const errObj = err as { response?: { status?: number; data?: { detail?: string } }; status?: number; message?: string };
      const isWeightLoss = goal === "lose_weight";
      const isUnderageWeightLoss = isWeightLoss && age < 18;
      const detail = typeof errObj?.response?.data?.detail === "string" ? errObj.response.data.detail : "";
      const is422Underage =
        (errObj?.response?.status === 422 || errObj?.status === 422) &&
        isWeightLoss &&
        (age < 18 ||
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
                setStep(1);
              },
            },
          ]
        );
        return;
      }
      Alert.alert(t("auth:onboarding.alerts.failedTitle"), t("auth:onboarding.alerts.failedMessage"));
    }
  }

  function handleDone() {
    finishOnboarding();
    router.replace("/(tabs)");
  }

  function handleTargetWeightChange(value: string) {
    setTargetWeight(value);
    setActiveSuggestionRate(null);
    setRiskAccepted(false);
    if (!selectedWeeklyRate) {
      setWeeklyGoal("");
    }
  }

  function applyTargetSuggestion() {
    const nextTargetWeight = parseOptionalNumber(targetWeight);
    if (!nextTargetWeight || weight === null) {
      return;
    }

    const nextWeeklyRate = getSuggestedWeeklyRate(nextTargetWeight, weight);
    const signedDelta = weight - nextTargetWeight;
    if (signedDelta > 0.5) {
      setGoal("lose_weight");
    } else if (signedDelta < -0.5) {
      setGoal("gain_muscle");
    } else {
      setGoal("maintain");
    }

    setWeeklyGoal(String(nextWeeklyRate));
    setSelectedWeeklyRate(null);
    setActiveSuggestionRate(nextWeeklyRate);
    setRiskAccepted(false);
  }

  function handleWeeklyRateChange(value: string) {
    setWeeklyGoal(value);
    setSelectedWeeklyRate(value);
    setActiveSuggestionRate(null);
    setRiskAccepted(false);
  }

  function handleGoalChange(value: UserGoal) {
    setGoal(value);
    setRiskAccepted(false);
  }

  function handleTargetDateSelect(value: string) {
    setTargetDate(value);
    setRiskAccepted(false);
  }

  function useSuggestedDeadline(value: string) {
    setTargetDate(value);
    setRiskAccepted(false);
  }

  function applyResultSuggestion() {
    if (!result) {
      return;
    }
    setWeeklyGoal(String(result.weekly_rate_kg));
    setSelectedWeeklyRate(String(result.weekly_rate_kg));
    if (result.suggested_target_date) {
      setTargetDate(result.suggested_target_date);
    }
    setSubmittedPlan({
      weeklyGoal: result.weekly_rate_kg,
      targetDate: result.suggested_target_date ?? targetDate,
      goal,
    });
  }

  function renderStep() {
    if (step === 0) {
      return (
        <>
          <Input label={t("auth:onboarding.fields.name")} onChangeText={setName} value={name} />
          <Text style={styles.label}>{t("auth:onboarding.fields.gender")}</Text>
          <SegmentedControl items={localizedGenders} value={gender} onChange={setGender} />
          <View style={styles.personalRows}>
            <InlineNumberPicker
              activePicker={activePersonalPicker}
              fallbackValue={30}
              id="age"
              label={t("auth:onboarding.fields.age")}
              max={100}
              min={10}
              onConfirm={(value) => {
                setAge(value);
                setActivePersonalPicker(null);
              }}
              onOpen={setActivePersonalPicker}
              suffix={t("auth:onboarding.units.age")}
              value={age}
            />
            <InlineNumberPicker
              activePicker={activePersonalPicker}
              fallbackValue={170}
              id="height"
              label={t("auth:onboarding.fields.height")}
              max={250}
              min={100}
              onConfirm={(value) => {
                setHeight(value);
                setActivePersonalPicker(null);
              }}
              onOpen={setActivePersonalPicker}
              suffix="cm"
              value={height}
            />
            <InlineNumberPicker
              activePicker={activePersonalPicker}
              fallbackValue={60}
              id="weight"
              label={t("auth:onboarding.fields.currentWeight")}
              max={200}
              min={30}
              onConfirm={(value) => {
                setWeight(value);
                setActivePersonalPicker(null);
              }}
              onOpen={setActivePersonalPicker}
              suffix="kg"
              value={weight}
            />
          </View>
        </>
      );
    }

    if (step === 1) {
      return (
        <>
          <Text style={styles.label}>{t("auth:onboarding.fields.goal")}</Text>
          <SegmentedControl items={localizedGoals} value={goal} onChange={handleGoalChange} />
          {goal !== "maintain" ? (
            <>
              <View style={styles.targetWeightRow}>
                <View style={styles.targetWeightInput}>
                  <Input
                    keyboardType="decimal-pad"
                    label={t("auth:onboarding.fields.targetWeight")}
                    onChangeText={handleTargetWeightChange}
                    placeholder="kg"
                    value={targetWeight}
                  />
                </View>
                {parseOptionalNumber(targetWeight) ? (
                  <Button
                    onPress={applyTargetSuggestion}
                    title={t("auth:onboarding.actions.suggest")}
                    variant="secondary"
                    style={styles.suggestionButton}
                  />
                ) : null}
              </View>
              <Text style={styles.label}>{t("auth:onboarding.fields.weeklySpeed")}</Text>
              <SegmentedControl
                items={weeklyRateOptions.map((item) => ({ label: `${item} kg`, value: String(item) }))}
                value={selectedWeeklyRate}
                onChange={handleWeeklyRateChange}
              />
              {activeSuggestionRate ? (
                <Text style={[styles.suggestionText, { color: getSuggestionColor(activeSuggestionRate) }]}>
                  {t("auth:onboarding.suggestion.safeRate", { value: activeSuggestionRate })}
                </Text>
              ) : null}
              <Text style={styles.label}>{t("auth:onboarding.fields.targetDate")}</Text>
              <View style={deadlineValidation?.status === "danger" ? styles.deadlineCalendarDanger : null}>
                <DatePicker
                  minDate={formatDateValue(startOfToday())}
                  onDateSelect={handleTargetDateSelect}
                  selectedDate={targetDate}
                />
              </View>
              {deadlineValidation ? (
                <DeadlineValidationPanel
                  accepted={riskAccepted}
                  onAcceptChange={setRiskAccepted}
                  onUseSuggestedDate={useSuggestedDeadline}
                  validation={deadlineValidation}
                />
              ) : null}
            </>
          ) : (
            <Text style={styles.hint}>{t("auth:onboarding.maintainHint")}</Text>
          )}
        </>
      );
    }

    if (step === 2) {
      return (
        <>
          <ActivityHabitPicker
            bmr={activityPreviewBmr}
            weight={weight}
            onChange={(nextValue) => setActivityInfo(nextValue)}
            value={activityInfo}
          />
        </>
      );
    }

    return (
      <ResultPanel
        gender={gender}
        onApplySuggestion={applyResultSuggestion}
        result={result}
        submittedPlan={submittedPlan}
        onDone={handleDone}
      />
    );
  }

  return (
    <KeyboardAvoidingView
      behavior={Platform.select({ ios: "padding", android: undefined })}
      style={styles.container}
    >
      <ScrollView
        contentContainerStyle={styles.content}
        keyboardShouldPersistTaps="handled"
      >
        <View>
          <Text style={styles.title}>{t("auth:onboarding.title")}</Text>
          <Text style={styles.subtitle}>{t("auth:onboarding.subtitle")}</Text>
        </View>

        <ProgressIndicator currentStep={step} steps={localizedSteps} />

        <Card style={styles.form}>
          {renderStep()}
          {error ? <Text style={styles.error}>{error}</Text> : null}
          {step < 3 ? (
            <View style={styles.buttonRow}>
              {step > 0 ? (
                <Button
                  disabled={isLoading}
                  onPress={() => setStep((current) => Math.max(current - 1, 0))}
                  title={t("common:actions.back")}
                  variant="secondary"
                  style={styles.buttonFlex}
                />
              ) : null}
              {step < 2 ? (
                <Button
                  disabled={!canContinue}
                  onPress={handleNext}
                  title={t("common:actions.continue")}
                  style={styles.buttonFlex}
                />
              ) : (
                <Button
                  disabled={!canContinue}
                  loading={isLoading}
                  onPress={handleSubmit}
                  title={t("auth:onboarding.actions.calculateGoal")}
                  style={styles.buttonFlex}
                />
              )}
            </View>
          ) : null}
        </Card>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}

function ProgressIndicator({ currentStep, steps }: { currentStep: number; steps: string[] }) {
  return (
    <View style={styles.progress}>
      {steps.map((label, index) => (
        <View key={label} style={styles.progressItem}>
          <View style={[styles.progressDot, index <= currentStep ? styles.progressDotActive : null]}>
            <Text style={[styles.progressNumber, index <= currentStep ? styles.progressNumberActive : null]}>
              {index + 1}
            </Text>
          </View>
          <Text style={[styles.progressLabel, index === currentStep ? styles.progressLabelActive : null]}>
            {label}
          </Text>
        </View>
      ))}
    </View>
  );
}

function ResultPanel({
  gender,
  onApplySuggestion,
  result,
  submittedPlan,
  onDone,
}: {
  gender: Gender;
  onApplySuggestion: () => void;
  result: WeightGoalResponse | null;
  submittedPlan: SubmittedGoalPlan | null;
  onDone: () => void;
}) {
  const { t } = useTranslation(["auth"]);
  const [expandedInfo, setExpandedInfo] = useState<"bmr" | "tdee" | null>(null);
  const [showDiffPanel, setShowDiffPanel] = useState(true);

  if (!result) {
    return (
      <>
        <Text style={styles.sectionTitle}>{t("onboarding.result.waitingTitle")}</Text>
        <Text style={styles.hint}>{t("onboarding.result.waitingHint")}</Text>
        <Button onPress={onDone} title={t("onboarding.actions.enterApp")} />
      </>
    );
  }

  const diffItems = getSuggestionDiffItems(result, submittedPlan, gender, t);

  return (
    <>
      <Text style={styles.sectionTitle}>{t("onboarding.result.dailyGoal")}</Text>
      <Text style={styles.calorieValue}>{result.daily_calorie_goal} kcal</Text>
      {showDiffPanel && diffItems.length > 0 ? (
        <SuggestionDiffPanel
          items={diffItems}
          onApply={() => {
            onApplySuggestion();
            setShowDiffPanel(false);
          }}
          onKeep={() => setShowDiffPanel(false)}
        />
      ) : null}
      <View style={styles.metricGrid}>
        <Metric label="Protein" value={`${result.protein_g}g`} />
        <Metric label="Carb" value={`${result.carb_g}g`} />
        <Metric label="Fat" value={`${result.fat_g}g`} />
      </View>
      <View style={styles.infoBox}>
        <InfoRow
          label="BMR"
          value={`${result.bmr} kcal`}
          onInfoPress={() => setExpandedInfo((current) => (current === "bmr" ? null : "bmr"))}
        />
        {expandedInfo === "bmr" ? (
          <Text style={styles.infoText}>
            {t("onboarding.result.bmrDescription")}
          </Text>
        ) : null}
        <InfoRow
          label="TDEE"
          value={`${result.tdee} kcal`}
          onInfoPress={() => setExpandedInfo((current) => (current === "tdee" ? null : "tdee"))}
        />
        {expandedInfo === "tdee" ? (
          <Text style={styles.infoText}>
            {t("onboarding.result.tdeeDescription")}
          </Text>
        ) : null}
        <InfoRow label={t("onboarding.fields.weeklySpeed")} value={t("onboarding.values.kgPerWeek", { value: result.weekly_rate_kg })} />
      </View>
      {!result.is_feasible ? (
        <View style={styles.warningBox}>
          <Text style={styles.warningTitle}>{t("onboarding.result.fastGoalTitle")}</Text>
          <Text style={styles.warningText}>
            {t("onboarding.result.fastGoalMessage")}
          </Text>
        </View>
      ) : null}
      <Button onPress={onDone} title={t("onboarding.actions.enterApp")} />
    </>
  );
}

function Metric({ label, value }: { label: string; value: string }) {
  return (
    <View style={styles.metric}>
      <Text style={styles.metricValue}>{value}</Text>
      <Text style={styles.metricLabel}>{label}</Text>
    </View>
  );
}

function DeadlineValidationPanel({
  accepted,
  onAcceptChange,
  onUseSuggestedDate,
  validation,
}: {
  accepted: boolean;
  onAcceptChange: (value: boolean) => void;
  onUseSuggestedDate: (date: string) => void;
  validation: DeadlineValidationState;
}) {
  const { t } = useTranslation(["auth"]);
  const minDateLabel = formatDisplayDate(validation.minDate);

  if (validation.status === "danger") {
    return (
    <View style={[styles.deadlineBox, styles.deadlineBoxDanger]}>
      <Text style={styles.deadlineTitle}>{t("onboarding.deadline.dangerTitle")}</Text>
      <Text style={styles.deadlineText}>
        {t("onboarding.deadline.dangerMessage", {
          delta: formatNumber(validation.delta),
          minDate: minDateLabel,
          minWeeks: validation.minWeeks,
          rate: formatNumber(validation.requestedWeeklyRate),
        })}
      </Text>
        <Button
          onPress={() => onUseSuggestedDate(validation.minDate)}
          title={t("onboarding.deadline.chooseSuggestedDate", { date: minDateLabel })}
          variant="secondary"
        />
      </View>
    );
  }

  if (validation.status === "warning") {
    return (
      <View style={[styles.deadlineBox, styles.deadlineBoxWarning]}>
        <Text style={styles.deadlineTitle}>{t("onboarding.deadline.warningTitle")}</Text>
        <Text style={styles.deadlineText}>
          {t("onboarding.deadline.warningMessage", {
            actualRate: formatNumber(validation.actualRate),
            maxRate: formatNumber(validation.maxWeeklyRate),
          })}
        </Text>
        <Pressable
          accessibilityRole="checkbox"
          accessibilityState={{ checked: accepted }}
          onPress={() => onAcceptChange(!accepted)}
          style={styles.riskRow}
        >
          <View style={[styles.checkbox, accepted ? styles.checkboxChecked : null]}>
            {accepted ? <Text style={styles.checkboxText}>✓</Text> : null}
          </View>
          <Text style={styles.riskText}>{t("onboarding.deadline.acceptRisk")}</Text>
        </Pressable>
      </View>
    );
  }

  return (
    <View style={[styles.deadlineBox, styles.deadlineBoxSafe]}>
      <Text style={styles.deadlineTitle}>{t("onboarding.deadline.safeTitle")}</Text>
      <Text style={styles.deadlineText}>
        {t("onboarding.deadline.safeMessage", {
          rate: formatNumber(validation.actualRate),
          weeks: formatNumber(validation.actualWeeks),
        })}
      </Text>
      <Text style={styles.deadlineMeta}>
        {t("onboarding.deadline.safeMeta", { minDate: minDateLabel, minWeeks: validation.minWeeks })}
      </Text>
    </View>
  );
}

function SuggestionDiffPanel({
  items,
  onApply,
  onKeep,
}: {
  items: Array<{ label: string; oldValue: string; newValue: string; reason: string }>;
  onApply: () => void;
  onKeep: () => void;
}) {
  const { t } = useTranslation(["auth"]);

  return (
    <View style={styles.diffPanel}>
      <Text style={styles.diffTitle}>{t("onboarding.diff.title")}</Text>
      {items.map((item) => (
        <View key={item.label} style={styles.diffItem}>
          <Text style={styles.diffLabel}>{item.label}</Text>
          <View style={styles.diffValueRow}>
            <Text style={styles.diffOldValue}>{item.oldValue}</Text>
            <Text style={styles.diffArrow}>→</Text>
            <Text style={styles.diffNewValue}>{item.newValue}</Text>
          </View>
          <Text style={styles.diffReason}>{item.reason}</Text>
        </View>
      ))}
      <Button onPress={onApply} title={t("onboarding.diff.apply")} />
      <Button onPress={onKeep} title={t("onboarding.diff.keep")} variant="secondary" />
    </View>
  );
}

function InfoRow({
  label,
  value,
  onInfoPress,
}: {
  label: string;
  value: string;
  onInfoPress?: () => void;
}) {
  return (
    <View style={styles.infoRow}>
      <View style={styles.infoLabelRow}>
        <Text style={styles.infoLabel}>{label}</Text>
        {onInfoPress ? (
          <Pressable accessibilityRole="button" onPress={onInfoPress} style={styles.infoButton}>
            <Info color={colors.primary} size={14} />
          </Pressable>
        ) : null}
      </View>
      <Text style={styles.infoValue}>{value}</Text>
    </View>
  );
}

function SegmentedControl<T extends string>({
  items,
  value,
  onChange,
}: {
  items: Array<{ label: string; value: T }>;
  value: T | null;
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

function InlineNumberPicker({
  activePicker,
  fallbackValue,
  id,
  label,
  max,
  min,
  onConfirm,
  onOpen,
  suffix,
  value,
}: {
  activePicker: PersonalPickerKey | null;
  fallbackValue: number;
  id: PersonalPickerKey;
  label: string;
  max: number;
  min: number;
  onConfirm: (value: number) => void;
  onOpen: (id: PersonalPickerKey) => void;
  suffix: string;
  value: number | null;
}) {
  const { t } = useTranslation(["auth"]);
  const isActive = activePicker === id;
  const [draftValue, setDraftValue] = useState(value ?? fallbackValue);

  return (
    <View style={styles.personalField}>
      <Pressable
        accessibilityRole="button"
        onPress={() => onOpen(id)}
        style={({ pressed }) => [
          styles.pickerRow,
          isActive ? styles.pickerRowActive : null,
          pressed ? styles.pickerRowPressed : null,
        ]}
      >
        <Text style={styles.pickerRowLabel}>{label}</Text>
        <Text style={[styles.pickerRowValue, value === null ? styles.pickerRowPlaceholder : null]}>
          {value === null ? `-- ${suffix}` : `${value} ${suffix}`}
        </Text>
      </Pressable>

      {isActive ? (
        <View style={styles.inlinePickerPanel}>
          <ScrollPicker
            label={t("onboarding.picker.select", { label: label.toLowerCase() })}
            max={max}
            min={min}
            onChange={setDraftValue}
            suffix={suffix}
            value={draftValue}
          />
          <View style={styles.inlinePickerActions}>
            <Button onPress={() => onConfirm(draftValue)} title="OK" />
          </View>
        </View>
      ) : null}
    </View>
  );
}

function isInRange(value: number | null, min: number, max: number): value is number {
  return value !== null && value >= min && value <= max;
}

function parseOptionalNumber(value: string): number | undefined {
  const parsed = Number(value.replace(",", "."));
  return Number.isFinite(parsed) && parsed > 0 ? parsed : undefined;
}

function validateTargetDeadline({
  currentWeight,
  targetWeight,
  weeklyRate,
  targetDate,
  goal,
}: {
  currentWeight: number | null;
  targetWeight: number | undefined;
  weeklyRate: number;
  targetDate: string;
  goal: UserGoal;
}): DeadlineValidationState | null {
  if (goal === "maintain" || currentWeight === null || targetWeight === undefined || weeklyRate <= 0) {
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
  const minWeeks = Math.max(Math.ceil(delta / weeklyRate), 1);
  const minDate = addDays(today, minWeeks * 7);
  const daysAvailable = Math.max((selectedDate.getTime() - today.getTime()) / 86400000, 0);
  const actualWeeks = daysAvailable / 7;
  const actualRate = actualWeeks > 0 ? delta / actualWeeks : delta;
  const maxWeeklyRate = getDeadlineMaxWeeklyRate(goal, currentWeight, targetWeight);
  const base = {
    minWeeks,
    minDate: formatDateValue(minDate),
    actualWeeks,
    actualRate,
    delta,
    maxWeeklyRate,
    requestedWeeklyRate: weeklyRate,
  };

  if (selectedDate < minDate) {
    return { ...base, status: "danger" };
  }

  if (actualRate > maxWeeklyRate) {
    return { ...base, status: actualRate <= maxWeeklyRate * 1.5 ? "warning" : "danger" };
  }

  return { ...base, status: "safe" };
}

function getDeadlineMaxWeeklyRate(goal: UserGoal, currentWeight: number, targetWeight: number): number {
  if (goal === "gain_muscle" || targetWeight > currentWeight) {
    return MAX_WEEKLY_GAIN;
  }
  return MAX_WEEKLY_LOSS;
}

function getSuggestedWeeklyRate(targetWeight: number | undefined, currentWeight: number): number {
  const delta = Math.abs((targetWeight ?? currentWeight) - currentWeight);
  const safeRate = Math.min(Math.max(delta / 10, 0.25), 1);
  return Math.round(safeRate * 100) / 100;
}

function getSuggestionColor(rate: number): string {
  if (rate > 1) {
    return colors.danger;
  }
  if (rate > 0.5) {
    return colors.accent;
  }
  return colors.primary;
}

function startOfToday(): Date {
  const today = new Date();
  today.setHours(0, 0, 0, 0);
  return today;
}

function getFutureDate(daysFromToday: number): string {
  const date = startOfToday();
  date.setDate(date.getDate() + Math.max(daysFromToday, 1));
  return formatDateValue(date);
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

function formatDisplayDate(value: string): string {
  const date = parseDateValue(value);
  if (!date) {
    return value;
  }
  return `${String(date.getDate()).padStart(2, "0")}/${String(date.getMonth() + 1).padStart(2, "0")}/${date.getFullYear()}`;
}

function formatInitialNumber(value: number | null | undefined): string {
  return value ? String(value) : "";
}

function formatNumber(value: number): string {
  if (!Number.isFinite(value)) {
    return "0";
  }
  return Number.isInteger(value) ? String(value) : value.toFixed(2).replace(/0+$/, "").replace(/\.$/, "");
}

function getSuggestionDiffItems(
  result: WeightGoalResponse,
  submittedPlan: SubmittedGoalPlan | null,
  gender: Gender,
  t: TFunction,
): Array<{ label: string; oldValue: string; newValue: string; reason: string }> {
  if (!submittedPlan || result.is_feasible) {
    return [];
  }

  const items: Array<{ label: string; oldValue: string; newValue: string; reason: string }> = [];
  if (Math.abs(submittedPlan.weeklyGoal - result.weekly_rate_kg) >= 0.001) {
    items.push({
      label:
        submittedPlan.goal === "gain_muscle"
          ? t("auth:onboarding.diff.gainRate")
          : t("auth:onboarding.diff.lossRate"),
      oldValue: t("auth:onboarding.values.kgPerWeek", { value: formatNumber(submittedPlan.weeklyGoal) }),
      newValue: t("auth:onboarding.values.kgPerWeek", { value: formatNumber(result.weekly_rate_kg) }),
      reason: t("auth:onboarding.diff.saferReason"),
    });
  }

  if (result.suggested_target_date && result.suggested_target_date !== submittedPlan.targetDate) {
    items.push({
      label: t("auth:onboarding.diff.deadline"),
      oldValue: formatDisplayDate(submittedPlan.targetDate),
      newValue: formatDisplayDate(result.suggested_target_date),
      reason: t("auth:onboarding.diff.deadlineReason"),
    });
  }

  const oldCalories = calculateDailyCalories(result.tdee, submittedPlan.goal, submittedPlan.weeklyGoal, gender);
  if (oldCalories !== result.daily_calorie_goal) {
    items.push({
      label: t("auth:onboarding.diff.dailyCalories"),
      oldValue: t("auth:onboarding.values.kcal", { value: oldCalories.toLocaleString("en-US") }),
      newValue: t("auth:onboarding.values.kcal", { value: result.daily_calorie_goal.toLocaleString("en-US") }),
      reason: t("auth:onboarding.diff.calorieReason"),
    });
  }

  return items;
}

function calculateDailyCalories(tdee: number, goal: UserGoal, weeklyRate: number, gender: Gender): number {
  const dailyAdjustment = (weeklyRate * 7700) / 7;
  const rawCalories =
    goal === "lose_weight" ? tdee - dailyAdjustment : goal === "gain_muscle" ? tdee + dailyAdjustment : tdee;
  const floor = gender === "female" ? 1200 : 1500;
  return Math.round(Math.max(rawCalories, floor));
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.background,
  },
  content: {
    padding: spacing.xl,
    gap: spacing.lg,
  },
  title: {
    color: colors.text,
    fontSize: typography.title,
    fontWeight: "900",
  },
  subtitle: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
    marginTop: spacing.sm,
  },
  progress: {
    flexDirection: "row",
    gap: spacing.sm,
  },
  progressItem: {
    flex: 1,
    alignItems: "center",
    gap: spacing.xs,
  },
  progressDot: {
    width: 32,
    height: 32,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surface,
  },
  progressDotActive: {
    backgroundColor: colors.primaryCTA,
    borderColor: colors.primaryCTA,
  },
  progressNumber: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  progressNumberActive: {
    color: colors.surface,
  },
  progressLabel: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
    textAlign: "center",
  },
  progressLabelActive: {
    color: colors.primaryCTA,
  },
  form: {
    gap: spacing.md,
  },
  sectionTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  inline: {
    flexDirection: "row",
    gap: spacing.md,
  },
  inlineInput: {
    flex: 1,
  },
  personalRows: {
    gap: spacing.md,
  },
  personalField: {
    gap: spacing.sm,
  },
  pickerRow: {
    minHeight: 58,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    paddingHorizontal: spacing.md,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
  },
  pickerRowActive: {
    borderColor: colors.primary,
    backgroundColor: colors.surfaceMuted,
  },
  pickerRowPressed: {
    opacity: 0.82,
  },
  pickerRowLabel: {
    flex: 1,
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "800",
  },
  pickerRowValue: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  pickerRowPlaceholder: {
    color: colors.textMuted,
    fontWeight: "700",
  },
  inlinePickerPanel: {
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surfaceMuted,
    padding: spacing.md,
    gap: spacing.md,
  },
  inlinePickerActions: {
    alignSelf: "flex-end",
    minWidth: 120,
  },
  targetWeightRow: {
    flexDirection: "row",
    alignItems: "flex-end",
    gap: spacing.sm,
  },
  targetWeightInput: {
    flex: 1,
  },
  suggestionButton: {
    minHeight: 46,
    marginBottom: 1,
  },
  label: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  hint: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  suggestionText: {
    fontSize: typography.caption,
    fontWeight: "800",
    lineHeight: 18,
  },
  deadlineCalendarDanger: {
    borderRadius: radius.md,
    borderWidth: 2,
    borderColor: colors.danger,
    overflow: "hidden",
  },
  deadlineBox: {
    borderRadius: radius.md,
    borderWidth: 1,
    padding: spacing.md,
    gap: spacing.sm,
  },
  deadlineBoxDanger: {
    borderColor: colors.danger,
    backgroundColor: colors.surface,
  },
  deadlineBoxWarning: {
    borderColor: colors.accent,
    backgroundColor: colors.warningBackground,
  },
  deadlineBoxSafe: {
    borderColor: colors.primary,
    backgroundColor: colors.surfaceMuted,
  },
  deadlineTitle: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  deadlineText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
    lineHeight: 18,
  },
  deadlineMeta: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  riskRow: {
    minHeight: 40,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
  },
  checkbox: {
    width: 22,
    height: 22,
    borderRadius: radius.sm,
    borderWidth: 1,
    borderColor: colors.border,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surface,
  },
  checkboxChecked: {
    borderColor: colors.primaryCTA,
    backgroundColor: colors.primaryCTA,
  },
  checkboxText: {
    color: colors.surface,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  riskText: {
    flex: 1,
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  diffPanel: {
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.primary,
    backgroundColor: colors.surfaceMuted,
    padding: spacing.md,
    gap: spacing.md,
  },
  diffTitle: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  diffItem: {
    gap: spacing.xs,
  },
  diffLabel: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  diffValueRow: {
    flexDirection: "row",
    flexWrap: "wrap",
    alignItems: "center",
    gap: spacing.sm,
  },
  diffOldValue: {
    color: colors.textMuted,
    fontSize: typography.body,
    fontWeight: "800",
    textDecorationLine: "line-through",
  },
  diffArrow: {
    color: colors.textMuted,
    fontSize: typography.body,
    fontWeight: "900",
  },
  diffNewValue: {
    color: colors.primaryCTA,
    fontSize: typography.body,
    fontWeight: "900",
  },
  diffReason: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontStyle: "italic",
    lineHeight: 18,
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
  buttonRow: {
    flexDirection: "row",
    gap: spacing.md,
  },
  buttonFlex: {
    flex: 1,
  },
  calorieValue: {
    color: colors.primary,
    fontSize: 36,
    fontWeight: "900",
  },
  metricGrid: {
    flexDirection: "row",
    gap: spacing.sm,
  },
  metric: {
    flex: 1,
    borderRadius: radius.md,
    backgroundColor: colors.surfaceMuted,
    padding: spacing.md,
    gap: spacing.xs,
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
  infoBox: {
    gap: spacing.sm,
  },
  infoRow: {
    minHeight: 32,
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
  infoLabelRow: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.xs,
  },
  infoButton: {
    width: 24,
    height: 24,
    borderRadius: radius.pill,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surfaceMuted,
  },
  infoValue: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  infoText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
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
  error: {
    color: colors.danger,
    fontSize: typography.caption,
    fontWeight: "700",
  },
});
