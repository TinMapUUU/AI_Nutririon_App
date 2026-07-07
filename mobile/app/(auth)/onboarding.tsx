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
import { Info } from "lucide-react-native";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { DatePicker } from "@/components/ui/DatePicker";
import { Input } from "@/components/ui/Input";
import { ScrollPicker } from "@/components/ui/ScrollPicker";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";
import type { ActivityLevel, Gender, UserGoal, WeightGoalResponse } from "@/types/api";

const steps = ["Thong tin", "Muc tieu", "Van dong", "Ket qua"];

const goals: Array<{ label: string; value: UserGoal }> = [
  { label: "Giam can", value: "lose_weight" },
  { label: "Duy tri", value: "maintain" },
  { label: "Tang co", value: "gain_muscle" },
];

const activityLevels: Array<{ label: string; value: ActivityLevel }> = [
  { label: "It van dong", value: "sedentary" },
  { label: "Nhe", value: "light" },
  { label: "Vua", value: "moderate" },
  { label: "Nhieu", value: "active" },
  { label: "Rat nhieu", value: "very_active" },
];

const genders: Array<{ label: string; value: Gender }> = [
  { label: "Nam", value: "male" },
  { label: "Nu", value: "female" },
  { label: "Khac", value: "other" },
];

const weeklyRateOptions = [0.25, 0.5, 0.75, 1];

export default function OnboardingScreen() {
  const router = useRouter();
  const { backendUser, completeOnboarding, error, finishOnboarding, isLoading } = useAuthStore();
  const profile = backendUser?.profile;

  const [step, setStep] = useState(0);
  const [result, setResult] = useState<WeightGoalResponse | null>(null);
  const [name, setName] = useState(backendUser?.name ?? "");
  const [age, setAge] = useState(backendUser?.age ?? 30);
  const [gender, setGender] = useState<Gender>(backendUser?.gender ?? "male");
  const [height, setHeight] = useState(profile?.height_cm ? Math.round(profile.height_cm) : 170);
  const [weight, setWeight] = useState(profile?.weight_kg ? Math.round(profile.weight_kg) : 60);
  const [targetWeight, setTargetWeight] = useState(formatInitialNumber(profile?.target_weight_kg));
  const [targetDate, setTargetDate] = useState(profile?.target_date ?? getFutureDate(84));
  const [weeklyGoal, setWeeklyGoal] = useState(formatInitialNumber(profile?.weekly_goal_kg));
  const [selectedWeeklyRate, setSelectedWeeklyRate] = useState<string | null>(
    formatInitialNumber(profile?.weekly_goal_kg) || null
  );
  const [activeSuggestionRate, setActiveSuggestionRate] = useState<number | null>(null);
  const [goal, setGoal] = useState<UserGoal>(profile?.goal ?? "lose_weight");
  const [activityLevel, setActivityLevel] = useState<ActivityLevel>(profile?.activity_level ?? "moderate");

  const canContinue = useMemo(() => {
    if (step === 0) {
      return (
        name.trim().length >= 2 &&
        age >= 10 &&
        age <= 100 &&
        height >= 100 &&
        height <= 250 &&
        weight >= 30 &&
        weight <= 200
      );
    }
    if (step === 1) {
      return goal === "maintain" || parseOptionalNumber(targetWeight) !== undefined;
    }
    return true;
  }, [age, goal, height, name, step, targetWeight, weight]);

  const defaultSuggestedWeeklyRate = useMemo(
    () => getSuggestedWeeklyRate(parseOptionalNumber(targetWeight), weight),
    [targetWeight, weight]
  );

  const targetEstimate = useMemo(() => {
    const delta = Math.abs((parseOptionalNumber(targetWeight) ?? weight) - weight);
    const weeklyRate = parseOptionalNumber(weeklyGoal) ?? defaultSuggestedWeeklyRate;
    if (goal === "maintain" || delta <= 0 || weeklyRate <= 0) {
      return null;
    }
    const weeks = Math.ceil(delta / weeklyRate);
    return `~${weeks} tuan | ${weeklyRate} kg/tuan de dat muc tieu`;
  }, [defaultSuggestedWeeklyRate, goal, targetWeight, weeklyGoal, weight]);

  function handleNext() {
    if (!canContinue) {
      return;
    }
    setStep((current) => Math.min(current + 1, 2));
  }

  async function handleSubmit() {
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
      });
      setResult(nextResult);
      setStep(3);
    } catch {
      Alert.alert("Onboarding that bai", "Kiem tra thong tin va thu lai.");
    }
  }

  function handleUseSuggestedDate() {
    if (!result?.suggested_target_date) {
      return;
    }
    setTargetDate(result.suggested_target_date);
    setResult(null);
    setStep(1);
  }

  function handleDone() {
    finishOnboarding();
    router.replace("/(tabs)");
  }

  function handleTargetWeightChange(value: string) {
    setTargetWeight(value);
    setActiveSuggestionRate(null);
    if (!selectedWeeklyRate) {
      setWeeklyGoal("");
    }
  }

  function applyTargetSuggestion() {
    const nextTargetWeight = parseOptionalNumber(targetWeight);
    if (!nextTargetWeight) {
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
  }

  function handleWeeklyRateChange(value: string) {
    setWeeklyGoal(value);
    setSelectedWeeklyRate(value);
    setActiveSuggestionRate(null);
  }

  function renderStep() {
    if (step === 0) {
      return (
        <>
          <Input label="Ho ten" onChangeText={setName} value={name} />
          <Text style={styles.label}>Gioi tinh</Text>
          <SegmentedControl items={genders} value={gender} onChange={setGender} />
          <View style={styles.pickerGrid}>
            <ScrollPicker label="Tuoi" min={10} max={100} onChange={setAge} suffix="tuoi" value={age} />
            <ScrollPicker label="Chieu cao" min={100} max={250} onChange={setHeight} suffix="cm" value={height} />
            <ScrollPicker label="Can nang" min={30} max={200} onChange={setWeight} suffix="kg" value={weight} />
          </View>
        </>
      );
    }

    if (step === 1) {
      return (
        <>
          <Text style={styles.label}>Muc tieu</Text>
          <SegmentedControl items={goals} value={goal} onChange={setGoal} />
          {goal !== "maintain" ? (
            <>
              <View style={styles.targetWeightRow}>
                <View style={styles.targetWeightInput}>
                  <Input
                    keyboardType="decimal-pad"
                    label="Can nang muc tieu"
                    onChangeText={handleTargetWeightChange}
                    placeholder="kg"
                    value={targetWeight}
                  />
                </View>
                {parseOptionalNumber(targetWeight) ? (
                  <Button
                    onPress={applyTargetSuggestion}
                    title="De xuat"
                    variant="secondary"
                    style={styles.suggestionButton}
                  />
                ) : null}
              </View>
              <Text style={styles.label}>Toc do moi tuan</Text>
              <SegmentedControl
                items={weeklyRateOptions.map((item) => ({ label: `${item} kg`, value: String(item) }))}
                value={selectedWeeklyRate}
                onChange={handleWeeklyRateChange}
              />
              {activeSuggestionRate ? (
                <Text style={[styles.suggestionText, { color: getSuggestionColor(activeSuggestionRate) }]}>
                  De xuat: {activeSuggestionRate}kg/tuan de dat muc tieu an toan
                </Text>
              ) : null}
              <Text style={styles.label}>Ngay muc tieu</Text>
              <DatePicker
                minDate={formatDateValue(startOfToday())}
                onDateSelect={setTargetDate}
                selectedDate={targetDate}
              />
              {targetEstimate ? <Text style={styles.hint}>{targetEstimate}</Text> : null}
            </>
          ) : (
            <Text style={styles.hint}>Giu dang se tinh calo duy tri, khong can toc do hoac ngay muc tieu.</Text>
          )}
        </>
      );
    }

    if (step === 2) {
      return (
        <>
          <Text style={styles.label}>Muc van dong</Text>
          <SegmentedControl items={activityLevels} value={activityLevel} onChange={setActivityLevel} />
          <Text style={styles.hint}>
            BMR va TDEE se duoc tinh bang cong thuc Mifflin-St Jeor, sau do chia macro theo muc
            tieu cua ban.
          </Text>
        </>
      );
    }

    return (
      <ResultPanel
        result={result}
        onDone={handleDone}
        onUseSuggestedDate={handleUseSuggestedDate}
      />
    );
  }

  return (
    <KeyboardAvoidingView
      behavior={Platform.select({ ios: "padding", android: undefined })}
      style={styles.container}
    >
      <ScrollView contentContainerStyle={styles.content} keyboardShouldPersistTaps="handled">
        <View>
          <Text style={styles.title}>Thiet lap muc tieu</Text>
          <Text style={styles.subtitle}>AI Nutrition se tinh calo va macro ngay dua tren muc tieu cua ban.</Text>
        </View>

        <ProgressIndicator currentStep={step} />

        <Card style={styles.form}>
          {renderStep()}
          {error ? <Text style={styles.error}>{error}</Text> : null}
          {step < 3 ? (
            <View style={styles.buttonRow}>
              {step > 0 ? (
                <Button
                  disabled={isLoading}
                  onPress={() => setStep((current) => Math.max(current - 1, 0))}
                  title="Quay lai"
                  variant="secondary"
                  style={styles.buttonFlex}
                />
              ) : null}
              {step < 2 ? (
                <Button
                  disabled={!canContinue}
                  onPress={handleNext}
                  title="Tiep tuc"
                  style={styles.buttonFlex}
                />
              ) : (
                <Button
                  disabled={!canContinue}
                  loading={isLoading}
                  onPress={handleSubmit}
                  title="Tinh muc tieu"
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

function ProgressIndicator({ currentStep }: { currentStep: number }) {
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
  result,
  onDone,
  onUseSuggestedDate,
}: {
  result: WeightGoalResponse | null;
  onDone: () => void;
  onUseSuggestedDate: () => void;
}) {
  const [expandedInfo, setExpandedInfo] = useState<"bmr" | "tdee" | null>(null);

  if (!result) {
    return (
      <>
        <Text style={styles.sectionTitle}>Dang cho ket qua</Text>
        <Text style={styles.hint}>Neu ket qua chua hien thi, thu lai sau khi ket noi backend on dinh.</Text>
        <Button onPress={onDone} title="Vao ung dung" />
      </>
    );
  }

  return (
    <>
      <Text style={styles.sectionTitle}>Muc tieu hang ngay</Text>
      <Text style={styles.calorieValue}>{result.daily_calorie_goal} kcal</Text>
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
            BMR (Basal Metabolic Rate) la luong calo co the dot khi nghi ngoi hoan toan. Mifflin-St
            Jeor: nam = 10 x can nang + 6.25 x chieu cao - 5 x tuoi + 5; nu = 10 x can nang +
            6.25 x chieu cao - 5 x tuoi - 161.
          </Text>
        ) : null}
        <InfoRow
          label="TDEE"
          value={`${result.tdee} kcal`}
          onInfoPress={() => setExpandedInfo((current) => (current === "tdee" ? null : "tdee"))}
        />
        {expandedInfo === "tdee" ? (
          <Text style={styles.infoText}>
            TDEE (Total Daily Energy Expenditure) la tong calo tieu thu moi ngay. TDEE = BMR x he
            so van dong: 1.2, 1.375, 1.55, 1.725 hoac 1.9.
          </Text>
        ) : null}
        <InfoRow label="Toc do" value={`${result.weekly_rate_kg} kg/tuan`} />
      </View>
      {!result.is_feasible ? (
        <View style={styles.warningBox}>
          <Text style={styles.warningTitle}>Muc tieu hien tai hoi gap.</Text>
          <Text style={styles.warningText}>
            He thong van luu muc tieu nay, nhung goi y ngay an toan hon de giu toc do hop ly.
          </Text>
          {result.suggested_target_date ? (
            <Button onPress={onUseSuggestedDate} title="Dung ngay de xuat" variant="secondary" />
          ) : null}
        </View>
      ) : null}
      <Button onPress={onDone} title="Vao ung dung" />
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

function parseOptionalNumber(value: string): number | undefined {
  const parsed = Number(value.replace(",", "."));
  return Number.isFinite(parsed) && parsed > 0 ? parsed : undefined;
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

function formatDateValue(date: Date): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

function formatInitialNumber(value: number | null | undefined): string {
  return value ? String(value) : "";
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
    backgroundColor: colors.primary,
    borderColor: colors.primary,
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
    color: colors.primary,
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
  pickerGrid: {
    gap: spacing.md,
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
  error: {
    color: colors.danger,
    fontSize: typography.caption,
    fontWeight: "700",
  },
});
