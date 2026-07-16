import { Pressable, StyleSheet, Text, View } from "react-native";
import { useTranslation } from "react-i18next";

import { colors, radius, spacing, typography } from "@/constants/theme";
import type {
  ActivityInfo,
  ActivityLevel,
  ActivityType,
  Gender,
  TDEEChangeEstimate,
  UserProfile,
  WorkoutStyle,
} from "@/types/api";

export type ActivityField = "activity_type" | "sessions_per_week" | "minutes_per_session" | "workout_style";

type ActivityHabitPickerProps = {
  value: ActivityInfo;
  onChange: (value: ActivityInfo, changedField: ActivityField, previousValue: ActivityInfo) => void;
  bmr?: number | null;
  changedField?: ActivityField | null;
  changeEstimate?: TDEEChangeEstimate | null;
  showPreview?: boolean;
};

const ACTIVITY_OPTIONS: Array<{ labelKey: string; value: ActivityType }> = [
  { labelKey: "profile:activityPicker.activities.gym", value: "gym" },
  { labelKey: "profile:activityPicker.activities.running", value: "running" },
  { labelKey: "profile:activityPicker.activities.swimming", value: "swimming" },
  { labelKey: "profile:activityPicker.activities.sports", value: "sports" },
  { labelKey: "profile:activityPicker.activities.walking", value: "walking" },
  { labelKey: "profile:activityPicker.activities.other", value: "other" },
];

const SESSION_OPTIONS = [1, 2, 3, 4, 5, 6, 7];
const MINUTE_OPTIONS: Array<{ label: string; value: number }> = [
  { label: "30ph", value: 30 },
  { label: "1h", value: 60 },
  { label: "1.5h", value: 90 },
  { label: "2h", value: 120 },
  { label: "2h+", value: 150 },
];
const STYLE_OPTIONS: Array<{ titleKey: string; descriptionKey: string; value: WorkoutStyle }> = [
  {
    titleKey: "profile:activityPicker.styles.interval.title",
    descriptionKey: "profile:activityPicker.styles.interval.description",
    value: "interval",
  },
  {
    titleKey: "profile:activityPicker.styles.continuous.title",
    descriptionKey: "profile:activityPicker.styles.continuous.description",
    value: "continuous",
  },
  {
    titleKey: "profile:activityPicker.styles.mixed.title",
    descriptionKey: "profile:activityPicker.styles.mixed.description",
    value: "mixed",
  },
];

export const DEFAULT_ACTIVITY_INFO: ActivityInfo = {
  activity_type: ["gym"],
  sessions_per_week: 3,
  minutes_per_session: 60,
  workout_style: "mixed",
};

export function ActivityHabitPicker({
  value,
  onChange,
  bmr,
  changedField,
  changeEstimate,
  showPreview = true,
}: ActivityHabitPickerProps) {
  const { t } = useTranslation(["profile"]);
  const summary = getActivitySummary(value);
  const previewTdee = bmr ? estimateActivityTdee(bmr, value) : null;

  function update(changedField: ActivityField, nextValue: Partial<ActivityInfo>) {
    onChange({ ...value, ...nextValue }, changedField, value);
  }

  function toggleActivity(activityType: ActivityType) {
    const current: ActivityType[] = value.activity_type.length ? value.activity_type : ["other"];
    const exists = current.includes(activityType);
    const nextTypes = exists ? current.filter((item) => item !== activityType) : [...current, activityType];
    update("activity_type", { activity_type: nextTypes.length ? nextTypes : ["other"] });
  }

  return (
    <View style={styles.container}>
      <View style={styles.section}>
        <Text style={styles.label}>{t("profile:activityPicker.activityType")}</Text>
        <View style={styles.activityGrid}>
          {ACTIVITY_OPTIONS.map((item) => {
            const selected = value.activity_type.includes(item.value);
            return (
              <Pressable
                accessibilityRole="button"
                key={item.value}
                onPress={() => toggleActivity(item.value)}
                style={[styles.activityCell, selected ? styles.optionActive : null]}
              >
                <Text style={[styles.activityText, selected ? styles.optionTextActive : null]}>{t(item.labelKey)}</Text>
              </Pressable>
            );
          })}
        </View>
        {changedField === "activity_type" ? <ActivityChangeNotice estimate={changeEstimate} /> : null}
      </View>

      <View style={styles.section}>
        <Text style={styles.label}>{t("profile:activityPicker.sessionsLabel")}</Text>
        <Text style={styles.note}>{t("profile:activityPicker.sessionsNote")}</Text>
        <View style={styles.optionRow}>
          {SESSION_OPTIONS.map((item) => {
            const selected = value.sessions_per_week === item;
            return (
              <Pressable
                accessibilityRole="button"
                key={item}
                onPress={() => update("sessions_per_week", { sessions_per_week: item })}
                style={[styles.smallOption, selected ? styles.optionActive : null]}
              >
                <Text style={[styles.optionText, selected ? styles.optionTextActive : null]}>{item}</Text>
              </Pressable>
            );
          })}
        </View>
        {changedField === "sessions_per_week" ? <ActivityChangeNotice estimate={changeEstimate} /> : null}
      </View>

      <View style={styles.section}>
        <Text style={styles.label}>{t("profile:activityPicker.minutesLabel")}</Text>
        <Text style={styles.note}>{t("profile:activityPicker.minutesNote")}</Text>
        <View style={styles.optionRow}>
          {MINUTE_OPTIONS.map((item) => {
            const selected = value.minutes_per_session === item.value;
            return (
              <Pressable
                accessibilityRole="button"
                key={item.value}
                onPress={() => update("minutes_per_session", { minutes_per_session: item.value })}
                style={[styles.minuteOption, selected ? styles.optionActive : null]}
              >
                <Text style={[styles.optionText, selected ? styles.optionTextActive : null]}>{item.label}</Text>
              </Pressable>
            );
          })}
        </View>
        {changedField === "minutes_per_session" ? <ActivityChangeNotice estimate={changeEstimate} /> : null}
      </View>

      <View style={styles.section}>
        <Text style={styles.label}>{t("profile:activityPicker.styleLabel")}</Text>
        <View style={styles.styleList}>
          {STYLE_OPTIONS.map((item) => {
            const selected = value.workout_style === item.value;
            return (
              <Pressable
                accessibilityRole="button"
                key={item.value}
                onPress={() => update("workout_style", { workout_style: item.value })}
                style={[styles.styleCard, selected ? styles.styleCardActive : null]}
              >
                <Text style={[styles.styleTitle, selected ? styles.optionTextActive : null]}>{t(item.titleKey)}</Text>
                <Text style={[styles.styleDescription, selected ? styles.styleDescriptionActive : null]}>
                  {t(item.descriptionKey)}
                </Text>
              </Pressable>
            );
          })}
        </View>
        {changedField === "workout_style" ? <ActivityChangeNotice estimate={changeEstimate} /> : null}
      </View>

      {showPreview ? (
        <View style={styles.previewCard}>
          <Text style={styles.previewTitle}>{t("profile:activityPicker.preview.title")}</Text>
          <Text style={styles.previewLine}>
            {t("profile:activityPicker.preview.weeklyActivity", { hours: formatHours(summary.weeklyMinutes) })}
          </Text>
          <Text style={styles.previewLine}>
            {t("profile:activityPicker.preview.level", { level: t(`profile:activityLevels.${summary.level}`) })}
          </Text>
          <Text style={styles.previewValue}>
            {previewTdee
              ? t("profile:activityPicker.preview.tdee", { kcal: Math.round(previewTdee).toLocaleString("en-US") })
              : t("profile:activityPicker.preview.tdeeEmpty")}
          </Text>
        </View>
      ) : null}
    </View>
  );
}

export function normalizeActivityInfo(profile?: Partial<UserProfile> | null): ActivityInfo {
  return {
    activity_type: sanitizeActivityTypes(profile?.activity_type),
    sessions_per_week: clampInteger(profile?.sessions_per_week, 1, 7, DEFAULT_ACTIVITY_INFO.sessions_per_week),
    minutes_per_session: normalizeMinutes(profile?.minutes_per_session),
    workout_style: normalizeWorkoutStyle(profile?.workout_style),
  };
}

export function getActivityLevelFromInfo(info: ActivityInfo): ActivityLevel {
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

export function estimateActivityTdee(bmr: number, info: ActivityInfo): number {
  return bmr * getActivityMultiplier(info);
}

export function estimateTdeeChange(oldInfo: ActivityInfo, newInfo: ActivityInfo, bmr?: number | null): TDEEChangeEstimate | null {
  if (!bmr) {
    return null;
  }
  const oldTdee = Math.round(estimateActivityTdee(bmr, oldInfo));
  const newTdee = Math.round(estimateActivityTdee(bmr, newInfo));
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
  return (
    left.sessions_per_week === right.sessions_per_week &&
    left.minutes_per_session === right.minutes_per_session &&
    left.workout_style === right.workout_style &&
    left.activity_type.length === right.activity_type.length &&
    left.activity_type.every((item) => right.activity_type.includes(item))
  );
}

function ActivityChangeNotice({ estimate }: { estimate?: TDEEChangeEstimate | null }) {
  const { t } = useTranslation(["profile"]);

  if (!estimate) {
    return null;
  }
  const increase = estimate.difference >= 0;
  return (
    <View style={[styles.noticeCard, increase ? styles.noticeIncrease : styles.noticeDecrease]}>
      <Text style={styles.noticeTitle}>
        {increase ? t("profile:activityPicker.notice.increaseTitle") : t("profile:activityPicker.notice.decreaseTitle")}
      </Text>
      <Text style={styles.noticeText}>
        {t("profile:activityPicker.notice.change", {
          direction: increase
            ? t("profile:activityPicker.notice.increaseVerb")
            : t("profile:activityPicker.notice.decreaseVerb"),
          difference: formatSignedNumber(estimate.difference),
          percent: formatSignedNumber(estimate.percent_change),
        })}
      </Text>
      <Text style={styles.noticeText}>{t("profile:activityPicker.notice.averageHint")}</Text>
      <Text style={styles.noticeText}>{t("profile:activityPicker.notice.saveHint")}</Text>
    </View>
  );
}

function getActivitySummary(info: ActivityInfo): { weeklyMinutes: number; level: ActivityLevel } {
  const weeklyMinutes = info.sessions_per_week * info.minutes_per_session;
  return {
    weeklyMinutes,
    level: getActivityLevelFromInfo(info),
  };
}

function getActivityMultiplier(info: ActivityInfo): number {
  const level = getActivityLevelFromInfo(info);
  const base = {
    sedentary: 1.2,
    light: 1.375,
    moderate: 1.55,
    active: 1.725,
    very_active: 1.9,
  }[level];
  const styleFactor = {
    interval: 0.9,
    continuous: 1.1,
    mixed: 1.0,
  }[info.workout_style];
  return Math.min(Math.max(base * styleFactor, 1.2), 1.9);
}

function sanitizeActivityTypes(value: ActivityType[] | null | undefined): ActivityType[] {
  if (!value?.length) {
    return DEFAULT_ACTIVITY_INFO.activity_type;
  }
  const allowed = new Set(ACTIVITY_OPTIONS.map((item) => item.value));
  const next = value.filter((item) => allowed.has(item));
  return next.length ? next : DEFAULT_ACTIVITY_INFO.activity_type;
}

function normalizeWorkoutStyle(value: WorkoutStyle | null | undefined): WorkoutStyle {
  return value === "interval" || value === "continuous" || value === "mixed" ? value : DEFAULT_ACTIVITY_INFO.workout_style;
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
  activityGrid: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.sm,
  },
  activityCell: {
    width: "48%",
    minHeight: 54,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    alignItems: "center",
    justifyContent: "center",
    paddingHorizontal: spacing.sm,
  },
  activityText: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
    textAlign: "center",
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
    borderColor: colors.primary,
    backgroundColor: colors.primary,
  },
  optionText: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  optionTextActive: {
    color: colors.surface,
  },
  styleList: {
    gap: spacing.sm,
  },
  styleCard: {
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    padding: spacing.md,
    gap: spacing.xs,
  },
  styleCardActive: {
    borderColor: colors.primary,
    backgroundColor: colors.primary,
  },
  styleTitle: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  styleDescription: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
    lineHeight: 18,
  },
  styleDescriptionActive: {
    color: colors.surface,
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
    color: colors.primary,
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
    backgroundColor: "#EAF7F0",
  },
  noticeDecrease: {
    borderColor: colors.accent,
    backgroundColor: "#FFF7E6",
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
