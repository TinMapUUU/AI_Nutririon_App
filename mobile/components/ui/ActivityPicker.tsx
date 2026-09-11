import { Pressable, StyleSheet, Text, View } from "react-native";
import { useTranslation } from "react-i18next";

import { colors, radius, spacing, typography } from "@/constants/theme";
import type { ActivityType } from "@/types/api";

type ActivityPickerProps = {
  selectedTypes: string[];
  onChangeTypes: (types: string[]) => void;
  onChangeSubActivity: (sub: string | null) => void;
  subActivity?: string | null;
};

type ActivityOption = {
  icon: string;
  labelKey: string;
  value: ActivityType;
  fullWidth?: boolean;
};

type SubOption = {
  labelKey: string;
  value: string;
};

const ACTIVITY_OPTIONS: ActivityOption[] = [
  { icon: "\uD83D\uDEB6", labelKey: "activityPicker.activities.walking", value: "walking" },
  { icon: "\uD83C\uDFCB", labelKey: "activityPicker.activities.gym", value: "gym" },
  { icon: "\uD83C\uDFC3", labelKey: "activityPicker.activities.running", value: "running" },
  { icon: "\uD83D\uDEB4", labelKey: "activityPicker.activities.cycling", value: "cycling" },
  { icon: "\uD83C\uDFCA", labelKey: "activityPicker.activities.swimming", value: "swimming" },
  { icon: "\uD83E\uDDD8", labelKey: "activityPicker.activities.yoga", value: "yoga" },
  { icon: "\u26BD", labelKey: "activityPicker.activities.sports", value: "sports" },
  { icon: "\uD83E\uDD4A", labelKey: "activityPicker.activities.martial_arts", value: "martial_arts" },
  { icon: "\uD83C\uDFE0", labelKey: "activityPicker.activities.home_workout", value: "home_workout" },
  { icon: "\u2728", labelKey: "activityPicker.activities.other", value: "other" },
  {
    icon: "\uD83C\uDF3F",
    labelKey: "activityPicker.activities.sedentary",
    value: "sedentary",
    fullWidth: true,
  },
];

const TEAM_SPORT_OPTIONS: SubOption[] = [
  { labelKey: "activityPicker.subActivities.sports.football", value: "sports:football" },
  { labelKey: "activityPicker.subActivities.sports.basketball", value: "sports:basketball" },
  { labelKey: "activityPicker.subActivities.sports.volleyball", value: "sports:volleyball" },
  { labelKey: "activityPicker.subActivities.sports.badminton", value: "sports:badminton" },
  { labelKey: "activityPicker.subActivities.sports.pickleball", value: "sports:pickleball" },
  { labelKey: "activityPicker.subActivities.sports.tableTennis", value: "sports:table_tennis" },
  { labelKey: "activityPicker.subActivities.sports.other", value: "sports:other" },
];

const MARTIAL_ART_OPTIONS: SubOption[] = [
  { labelKey: "activityPicker.subActivities.martialArts.boxing", value: "martial_arts:boxing" },
  { labelKey: "activityPicker.subActivities.martialArts.muayThai", value: "martial_arts:muay_thai" },
  { labelKey: "activityPicker.subActivities.martialArts.judo", value: "martial_arts:judo" },
  { labelKey: "activityPicker.subActivities.martialArts.taekwondo", value: "martial_arts:taekwondo" },
  { labelKey: "activityPicker.subActivities.martialArts.jiuJitsu", value: "martial_arts:jiu_jitsu" },
  { labelKey: "activityPicker.subActivities.martialArts.other", value: "martial_arts:other" },
];

export function ActivityPicker({
  selectedTypes,
  onChangeTypes,
  onChangeSubActivity,
  subActivity,
}: ActivityPickerProps) {
  const { t } = useTranslation("profile");

  function toggleType(value: ActivityType) {
    if (value === "sedentary") {
      onChangeTypes(["sedentary"]);
      onChangeSubActivity(null);
      return;
    }

    const current = selectedTypes.filter((item) => item !== "sedentary");
    const exists = current.includes(value);
    const nextTypes = exists ? current.filter((item) => item !== value) : [...current, value];
    const safeTypes = nextTypes.length ? nextTypes : ["other"];

    if (exists && value === "sports" && subActivity?.startsWith("sports:")) {
      onChangeSubActivity(null);
    }
    if (exists && value === "martial_arts" && subActivity?.startsWith("martial_arts:")) {
      onChangeSubActivity(null);
    }

    onChangeTypes(safeTypes);
  }

  return (
    <View style={styles.container}>
      <View style={styles.grid}>
        {ACTIVITY_OPTIONS.map((item) => {
          const selected = selectedTypes.includes(item.value);
          return (
            <Pressable
              accessibilityRole="button"
              accessibilityState={{ selected }}
              key={item.value}
              onPress={() => toggleType(item.value)}
              style={({ pressed }) => [
                styles.card,
                item.fullWidth ? styles.cardFull : null,
                selected ? styles.cardSelected : null,
                pressed ? styles.cardPressed : null,
              ]}
            >
              <View style={styles.cardContent}>
                <Text style={styles.icon}>{item.icon}</Text>
                <Text style={[styles.label, selected ? styles.labelSelected : null]}>{t(item.labelKey)}</Text>
              </View>
              {selected ? (
                <View style={styles.checkBadge}>
                  <Text style={styles.checkText}>{"\u2713"}</Text>
                </View>
              ) : null}
            </Pressable>
          );
        })}
      </View>

      {selectedTypes.includes("sports") ? (
        <SubActivityGroup
          options={TEAM_SPORT_OPTIONS}
          selectedValue={subActivity}
          onSelect={onChangeSubActivity}
        />
      ) : null}

      {selectedTypes.includes("martial_arts") ? (
        <SubActivityGroup
          options={MARTIAL_ART_OPTIONS}
          selectedValue={subActivity}
          onSelect={onChangeSubActivity}
        />
      ) : null}
    </View>
  );
}

function SubActivityGroup({
  options,
  selectedValue,
  onSelect,
}: {
  options: SubOption[];
  selectedValue?: string | null;
  onSelect: (value: string) => void;
}) {
  const { t } = useTranslation("profile");

  return (
    <View style={styles.subGrid}>
      {options.map((item) => {
        const selected = selectedValue === item.value;
        return (
          <Pressable
            accessibilityRole="button"
            accessibilityState={{ selected }}
            key={item.value}
            onPress={() => onSelect(item.value)}
            style={[styles.subChip, selected ? styles.subChipSelected : null]}
          >
            <Text style={[styles.subChipText, selected ? styles.subChipTextSelected : null]}>
              {t(item.labelKey)}
            </Text>
            {selected ? <Text style={styles.subCheck}>{"\u2713"}</Text> : null}
          </Pressable>
        );
      })}
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    gap: spacing.sm,
  },
  grid: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.sm,
  },
  card: {
    width: "48%",
    minHeight: 56,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    justifyContent: "center",
    paddingHorizontal: spacing.sm,
    paddingVertical: spacing.sm,
    position: "relative",
  },
  cardFull: {
    width: "100%",
  },
  cardSelected: {
    borderColor: colors.primary,
    backgroundColor: colors.surfaceMuted,
  },
  cardPressed: {
    opacity: 0.82,
  },
  cardContent: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
    paddingRight: spacing.lg,
  },
  icon: {
    fontSize: 18,
  },
  label: {
    flex: 1,
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  labelSelected: {
    color: colors.primaryCTA,
  },
  checkBadge: {
    position: "absolute",
    right: 8,
    top: 8,
    width: 18,
    height: 18,
    borderRadius: radius.pill,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.primaryCTA,
  },
  checkText: {
    color: colors.ctaText,
    fontSize: 11,
    fontWeight: "900",
  },
  subGrid: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.sm,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surfaceMuted,
    padding: spacing.sm,
  },
  subChip: {
    minHeight: 36,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    paddingHorizontal: spacing.md,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.xs,
  },
  subChipSelected: {
    borderColor: colors.primaryCTA,
    backgroundColor: colors.primaryCTA,
  },
  subChipText: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  subChipTextSelected: {
    color: colors.ctaText,
  },
  subCheck: {
    color: colors.surface,
    fontSize: typography.caption,
    fontWeight: "900",
  },
});
