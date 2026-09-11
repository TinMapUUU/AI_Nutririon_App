import { Pressable, StyleSheet, Text, View } from "react-native";
import { useTranslation } from "react-i18next";

import { ActivityPicker } from "@/components/ui/ActivityPicker";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { getActivityMET, INTENSITY_MULTIPLIERS } from "@/constants/metCatalog";
import type {
  ActivityInfo,
  ActivityIntensity,
  ActivityLevel,
  ActivityType,
  Gender,
  TDEEChangeEstimate,
  UserProfile,
  WorkoutStyle,
} from "@/types/api";

export type ActivityField =
  | "activity_type"
  | "sub_activity"
  | "sessions_per_week"
  | "minutes_per_session"
  | "workout_style";

type ActivityHabitPickerProps = {
  value: ActivityInfo;
  onChange: (value: ActivityInfo, changedField: ActivityField, previousValue: ActivityInfo) => void;
  bmr?: number | null;
  weight?: number | null;
  changedField?: ActivityField | null;
  changeEstimate?: TDEEChangeEstimate | null;
  showPreview?: boolean;
};

type IntensityOption = {
  emoji: string;
  key: ActivityIntensity;
  value: ActivityIntensity;
};

const BASE_ACTIVITY_TYPES: ActivityType[] = [
  "walking",
  "gym",
  "running",
  "cycling",
  "swimming",
  "yoga",
  "sports",
  "martial_arts",
  "home_workout",
  "other",
  "sedentary",
];
const SESSION_OPTIONS = [1, 2, 3, 4, 5, 6, 7];
const MINUTE_OPTIONS: Array<{ label: string; value: number }> = [
  { label: "30ph", value: 30 },
  { label: "1h", value: 60 },
  { label: "1.5h", value: 90 },
  { label: "2h", value: 120 },
  { label: "2h+", value: 150 },
];
const INTENSITY_OPTIONS: IntensityOption[] = [
  { emoji: "\uD83D\uDE0C", key: "light", value: "light" },
  { emoji: "\uD83D\uDE0A", key: "moderate", value: "moderate" },
  { emoji: "\uD83D\uDE24", key: "hard", value: "hard" },
  { emoji: "\uD83E\uDD75", key: "intense", value: "intense" },
];

export const DEFAULT_ACTIVITY_INFO: ActivityInfo = {
  activity_type: ["walking"],
  sessions_per_week: 3,
  minutes_per_session: 60,
  workout_style: "moderate",
  sub_activity: null,
};

export function ActivityHabitPicker({
  value,
  onChange,
  bmr,
  weight,
  changedField: _changedField,
  changeEstimate,
  showPreview = true,
}: ActivityHabitPickerProps) {
  const { t } = useTranslation("profile");
  const baseTypes = getBaseActivityTypes(value.activity_type);
  const isSedentary = baseTypes.includes("sedentary");
  const summary = getActivitySummary(value);
  const previewTdee = bmr && weight ? estimateActivityTdee(bmr, weight, value) : null;

  function update(changedField: ActivityField, nextValue: Partial<ActivityInfo>) {
    onChange({ ...value, ...nextValue }, changedField, value);
  }

  function handleChangeTypes(nextTypes: string[]) {
    const safeTypes = normalizeBaseTypes(nextTypes);
    const nextSubActivity = keepSubActivityForTypes(safeTypes, value.sub_activity);
    update("activity_type", {
      activity_type: composeActivityTypes(safeTypes, nextSubActivity),
      sub_activity: nextSubActivity,
    });
  }

  function handleChangeSubActivity(nextSubActivity: string | null) {
    update("sub_activity", {
      activity_type: composeActivityTypes(baseTypes, nextSubActivity),
      sub_activity: nextSubActivity,
    });
  }

  return (
    <View style={styles.container}>
      <View style={styles.section}>
        <Text style={styles.label}>{t("activityPicker.activityType")}</Text>
        <ActivityPicker
          onChangeSubActivity={handleChangeSubActivity}
          onChangeTypes={handleChangeTypes}
          selectedTypes={baseTypes}
          subActivity={value.sub_activity}
        />
      </View>

      {isSedentary ? (
        <Text style={styles.note}>{t("activityPicker.sedentaryNote")}</Text>
      ) : (
        <>
          <View style={styles.section}>
            <Text style={styles.label}>{t("activityPicker.sessionsLabel")}</Text>
            <Text style={styles.note}>{t("activityPicker.sessionsNote")}</Text>
            <View style={styles.optionRow}>
              {SESSION_OPTIONS.map((item) => {
                const selected = value.sessions_per_week === item;
                return (
                  <Pressable
                    accessibilityRole="button"
                    accessibilityState={{ selected }}
                    key={item}
                    onPress={() => update("sessions_per_week", { sessions_per_week: item })}
                    style={[styles.smallOption, selected ? styles.optionActive : null]}
                  >
                    <Text style={[styles.optionText, selected ? styles.optionTextActive : null]}>{item}</Text>
                  </Pressable>
                );
              })}
            </View>
          </View>

          <View style={styles.section}>
            <Text style={styles.label}>{t("activityPicker.minutesLabel")}</Text>
            <Text style={styles.note}>{t("activityPicker.minutesNote")}</Text>
            <View style={styles.optionRow}>
              {MINUTE_OPTIONS.map((item) => {
                const selected = value.minutes_per_session === item.value;
                return (
                  <Pressable
                    accessibilityRole="button"
                    accessibilityState={{ selected }}
                    key={item.value}
                    onPress={() => update("minutes_per_session", { minutes_per_session: item.value })}
                    style={[styles.minuteOption, selected ? styles.optionActive : null]}
                  >
                    <Text style={[styles.optionText, selected ? styles.optionTextActive : null]}>{item.label}</Text>
                  </Pressable>
                );
              })}
            </View>
          </View>

          <View style={styles.section}>
            <Text style={styles.label}>{t("activityPicker.styleLabel")}</Text>
            <Text style={styles.note}>{t("activityPicker.styleNote")}</Text>
            <View style={styles.intensityList}>
              {INTENSITY_OPTIONS.map((item) => {
                const selected = value.workout_style === item.value;
                return (
                  <Pressable
                    accessibilityRole="button"
                    accessibilityState={{ selected }}
                    key={item.value}
                    onPress={() => update("workout_style", { workout_style: item.value })}
                    style={[styles.intensityCard, selected ? styles.intensityCardActive : null]}
                  >
                    <View style={styles.intensityHeader}>
                      <Text style={styles.intensityEmoji}>{item.emoji}</Text>
                      <Text style={[styles.intensityTitle, selected ? styles.optionTextActive : null]}>
                        {t(`activityPicker.intensity.${item.key}.title`)}
                      </Text>
                      {selected ? <Text style={styles.inlineCheck}>{"\u2713"}</Text> : null}
                    </View>
                    <Text style={[styles.intensityText, selected ? styles.intensityTextActive : null]}>
                      {t(`activityPicker.intensity.${item.key}.description`)}
                    </Text>
                    <Text style={[styles.intensityText, selected ? styles.intensityTextActive : null]}>
                      {t(`activityPicker.intensity.${item.key}.examples`)}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          </View>
        </>
      )}

      {showPreview ? (
        <View style={styles.previewCard}>
          <Text style={styles.previewTitle}>{t("activityPicker.preview.title")}</Text>
          <Text style={styles.previewLine}>
            {t("activityPicker.preview.weeklyActivity", { hours: formatHours(summary.weeklyMinutes) })}
          </Text>
          <Text style={styles.previewLine}>
            {t("activityPicker.preview.level", { level: t(`activityPicker.levels.${summary.level}`) })}
          </Text>
          <Text style={styles.previewValue}>
            {previewTdee
              ? t("activityPicker.preview.tdee", { kcal: Math.round(previewTdee).toLocaleString("en-US") })
              : t("activityPicker.preview.tdeeEmpty")}
          </Text>
        </View>
      ) : null}

      {changeEstimate ? <ActivityChangeNotice estimate={changeEstimate} /> : null}
    </View>
  );
}

export function normalizeActivityInfo(profile?: Partial<UserProfile> | null): ActivityInfo {
  const { activityTypes, subActivity } = splitActivityTypes(profile?.activity_type);
  return {
    activity_type: composeActivityTypes(activityTypes, subActivity),
    sessions_per_week: clampInteger(profile?.sessions_per_week, 1, 7, DEFAULT_ACTIVITY_INFO.sessions_per_week),
    minutes_per_session: normalizeMinutes(profile?.minutes_per_session),
    workout_style: normalizeIntensity(profile?.workout_style),
    sub_activity: subActivity,
  };
}

export function getActivityLevelFromInfo(info: ActivityInfo): ActivityLevel {
  if (getBaseActivityTypes(info.activity_type).includes("sedentary")) {
    return "sedentary";
  }

  const weeklyMinutes = info.sessions_per_week * info.minutes_per_session;
  if (weeklyMinutes < 60) {
    return "sedentary";
  }
  if (weeklyMinutes < 150) {
    return "light";
  }
  if (weeklyMinutes < 300) {
    return "moderate";
  }
  if (weeklyMinutes <= 420) {
    return "active";
  }
  return "very_active";
}

export function estimateActivityTdee(bmr: number, weight: number, info: ActivityInfo): number {
  const baseTypes = getBaseActivityTypes(info.activity_type);

  // Sedentary case
  if (baseTypes.includes("sedentary")) {
    return bmr * 1.2;
  }

  // Get MET base from activity type or sub-activity
  const activityKey = info.sub_activity || baseTypes[0] || "other";
  const metBase = getActivityMET(activityKey);

  // Get intensity multiplier
  const intensityMultiplier = INTENSITY_MULTIPLIERS[info.workout_style] ?? 1.0;

  // Calculate MET final
  const metFinal = metBase * intensityMultiplier;

  // Calculate calories per session
  // Formula: (MET_final × 3.5 × weight_kg / 200) × minutes_per_session
  const caloriesPerSession = (metFinal * 3.5 * weight / 200) * info.minutes_per_session;

  // Calculate EEE daily
  // Formula: (calories_per_session × sessions_per_week) / 7
  const eeeDaily = (caloriesPerSession * info.sessions_per_week) / 7;

  // Calculate TDEE
  // Formula: (BMR × 1.2) + EEE_daily
  return bmr * 1.2 + eeeDaily;
}

export function estimateTdeeChange(
  oldInfo: ActivityInfo,
  newInfo: ActivityInfo,
  bmr?: number | null,
  weight?: number | null,
): TDEEChangeEstimate | null {
  if (!bmr || !weight) {
    return null;
  }
  const oldTdee = Math.round(estimateActivityTdee(bmr, weight, oldInfo));
  const newTdee = Math.round(estimateActivityTdee(bmr, weight, newInfo));
  const difference = newTdee - oldTdee;
  const percentChange = oldTdee ? Number(((difference / oldTdee) * 100).toFixed(1)) : 0;
  return {
    old_tdee: oldTdee,
    new_tdee: newTdee,
    difference,
    percent_change: percentChange,
    message: "",
  };
}

export function calculatePreviewBmr(
  gender: Gender | null | undefined,
  weightKg: number | null | undefined,
  heightCm: number | null | undefined,
  age: number | null | undefined,
): number | null {
  if (!weightKg || !heightCm || !age) {
    return null;
  }
  const base = 10 * weightKg + 6.25 * heightCm - 5 * age;
  return gender === "female" ? base - 161 : base + 5;
}

export function activityInfoEquals(left: ActivityInfo, right: ActivityInfo): boolean {
  const leftBaseTypes = getBaseActivityTypes(left.activity_type);
  const rightBaseTypes = getBaseActivityTypes(right.activity_type);
  return (
    left.sessions_per_week === right.sessions_per_week &&
    left.minutes_per_session === right.minutes_per_session &&
    left.workout_style === right.workout_style &&
    left.sub_activity === right.sub_activity &&
    leftBaseTypes.length === rightBaseTypes.length &&
    leftBaseTypes.every((item) => rightBaseTypes.includes(item))
  );
}

function ActivityChangeNotice({ estimate }: { estimate: TDEEChangeEstimate }) {
  const { t } = useTranslation("profile");

  if (estimate.difference === 0) {
    return (
      <View style={[styles.noticeCard, styles.noticeNeutral]}>
        <Text style={styles.noticeTitle}>{t("activityPicker.notice.neutralTitle")}</Text>
        <Text style={styles.noticeText}>{t("activityPicker.notice.neutralText")}</Text>
      </View>
    );
  }

  const increase = estimate.difference > 0;
  const difference = Math.abs(estimate.difference);
  const percent = formatSignedNumber(estimate.percent_change);

  return (
    <View style={[styles.noticeCard, increase ? styles.noticeIncrease : styles.noticeDecrease]}>
      <Text style={styles.noticeTitle}>
        {increase ? t("activityPicker.notice.increaseTitle") : t("activityPicker.notice.decreaseTitle")}
      </Text>
      <Text style={styles.noticeText}>
        {increase
          ? t("activityPicker.notice.increaseText", { difference, percent })
          : t("activityPicker.notice.decreaseText", { difference, percent })}
      </Text>
      <Text style={styles.noticeText}>
        {increase ? t("activityPicker.notice.increaseHint") : t("activityPicker.notice.decreaseHint")}
      </Text>
      <Text style={styles.noticeText}>{t("activityPicker.notice.saveReady")}</Text>
    </View>
  );
}

function getActivitySummary(info: ActivityInfo): { weeklyMinutes: number; level: ActivityLevel } {
  const isSedentary = getBaseActivityTypes(info.activity_type).includes("sedentary");
  const weeklyMinutes = isSedentary ? 0 : info.sessions_per_week * info.minutes_per_session;
  return {
    weeklyMinutes,
    level: getActivityLevelFromInfo(info),
  };
}

function getActivityMultiplier(info: ActivityInfo): number {
  if (getBaseActivityTypes(info.activity_type).includes("sedentary")) {
    return 1.2;
  }

  const weeklyMinutes = info.sessions_per_week * info.minutes_per_session;
  let multiplier = 1.2;
  if (weeklyMinutes < 60) {
    multiplier = 1.2;
  } else if (weeklyMinutes < 150) {
    multiplier = 1.375;
  } else if (weeklyMinutes < 300) {
    multiplier = 1.55;
  } else if (weeklyMinutes <= 420) {
    multiplier = 1.725;
  } else {
    multiplier = 1.9;
  }

  const intensityFactor = {
    light: 0.75,
    moderate: 1.0,
    hard: 1.3,
    intense: 1.6,
  }[info.workout_style];

  return Math.min(Math.max(multiplier * intensityFactor, 1.2), 1.9);
}

function splitActivityTypes(value: ActivityType[] | null | undefined): {
  activityTypes: ActivityType[];
  subActivity: string | null;
} {
  if (!value?.length) {
    return {
      activityTypes: getBaseActivityTypes(DEFAULT_ACTIVITY_INFO.activity_type),
      subActivity: DEFAULT_ACTIVITY_INFO.sub_activity,
    };
  }

  const subItem = value.find((item) => item.startsWith("sub:"));
  const subActivity = subItem ? subItem.slice(4) : null;
  const activityTypes = normalizeBaseTypes(value.filter((item) => !item.startsWith("sub:")));
  return { activityTypes, subActivity: keepSubActivityForTypes(activityTypes, subActivity) };
}

function composeActivityTypes(types: string[], subActivity: string | null | undefined): ActivityType[] {
  const baseTypes = normalizeBaseTypes(types);
  const next: ActivityType[] = [...baseTypes];
  const safeSubActivity = keepSubActivityForTypes(baseTypes, subActivity ?? null);
  if (safeSubActivity) {
    next.push(`sub:${safeSubActivity}` as ActivityType);
  }
  return next;
}

function getBaseActivityTypes(types: ActivityType[]): ActivityType[] {
  return normalizeBaseTypes(types.filter((item) => !item.startsWith("sub:")));
}

function normalizeBaseTypes(types: string[]): ActivityType[] {
  const allowed = new Set(BASE_ACTIVITY_TYPES);
  const unique = types.filter((item, index) => allowed.has(item as ActivityType) && types.indexOf(item) === index);
  if (unique.includes("sedentary")) {
    return ["sedentary"];
  }
  return unique.length ? (unique as ActivityType[]) : getBaseActivityTypes(DEFAULT_ACTIVITY_INFO.activity_type);
}

function keepSubActivityForTypes(types: string[], subActivity: string | null): string | null {
  if (!subActivity) {
    return null;
  }
  if (types.includes("sports") && subActivity.startsWith("sports:")) {
    return subActivity;
  }
  if (types.includes("martial_arts") && subActivity.startsWith("martial_arts:")) {
    return subActivity;
  }
  return null;
}

function normalizeIntensity(value: WorkoutStyle | null | undefined): ActivityIntensity {
  if (value === "light" || value === "moderate" || value === "hard" || value === "intense") {
    return value;
  }
  if (value === "continuous") {
    return "hard";
  }
  return DEFAULT_ACTIVITY_INFO.workout_style;
}

function normalizeMinutes(value: number | null | undefined): number {
  return MINUTE_OPTIONS.some((item) => item.value === value) ? (value as number) : DEFAULT_ACTIVITY_INFO.minutes_per_session;
}

function clampInteger(value: number | null | undefined, min: number, max: number, fallback: number): number {
  if (!Number.isFinite(value)) {
    return fallback;
  }
  return Math.min(Math.max(Math.round(value as number), min), max);
}

function formatHours(minutes: number): string {
  const hours = minutes / 60;
  return Number.isInteger(hours) ? String(hours) : hours.toFixed(1).replace(/0+$/, "").replace(/\.$/, "");
}

function formatSignedNumber(value: number): string {
  const formatted = Number.isInteger(value) ? String(value) : value.toFixed(1).replace(/0+$/, "").replace(/\.$/, "");
  return value > 0 ? `+${formatted}` : formatted;
}

const styles = StyleSheet.create({
  container: {
    gap: spacing.lg,
  },
  section: {
    gap: spacing.sm,
  },
  label: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  note: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "600",
    lineHeight: 18,
  },
  optionRow: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.sm,
  },
  smallOption: {
    minWidth: 40,
    minHeight: 40,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    alignItems: "center",
    justifyContent: "center",
    paddingHorizontal: spacing.sm,
  },
  minuteOption: {
    minWidth: 58,
    minHeight: 40,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    alignItems: "center",
    justifyContent: "center",
    paddingHorizontal: spacing.sm,
  },
  optionActive: {
    borderColor: colors.primaryCTA,
    backgroundColor: colors.primaryCTA,
  },
  optionText: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  optionTextActive: {
    color: colors.ctaText,
  },
  intensityList: {
    gap: spacing.sm,
  },
  intensityCard: {
    minHeight: 72,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    padding: spacing.md,
    gap: spacing.xs,
  },
  intensityCardActive: {
    borderColor: colors.primaryCTA,
    backgroundColor: colors.primaryCTA,
  },
  intensityHeader: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
  },
  intensityEmoji: {
    fontSize: 18,
  },
  intensityTitle: {
    flex: 1,
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  inlineCheck: {
    color: colors.surface,
    fontSize: typography.body,
    fontWeight: "900",
  },
  intensityText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
    lineHeight: 18,
  },
  intensityTextActive: {
    color: colors.ctaText,
  },
  previewCard: {
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.primary,
    backgroundColor: colors.surfaceMuted,
    padding: spacing.md,
    gap: spacing.xs,
  },
  previewTitle: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  previewLine: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  previewValue: {
    color: colors.primaryCTA,
    fontSize: typography.body,
    fontWeight: "900",
  },
  noticeCard: {
    borderRadius: radius.md,
    borderWidth: 1,
    padding: spacing.md,
    gap: spacing.xs,
  },
  noticeIncrease: {
    borderColor: colors.primary,
    backgroundColor: colors.surfaceMuted,
  },
  noticeDecrease: {
    borderColor: colors.accent,
    backgroundColor: colors.warningBackground,
  },
  noticeNeutral: {
    borderColor: colors.border,
    backgroundColor: colors.surfaceMuted,
  },
  noticeTitle: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  noticeText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
    lineHeight: 18,
  },
});
