import { StyleSheet, Text, View, type ColorValue } from "react-native";
import { useTranslation } from "react-i18next";

import { Card } from "@/components/ui/Card";
import { colors, spacing, typography } from "@/constants/theme";

type NutritionCardProps = {
  calories: number;
  protein: number;
  carbs: number;
  fat: number;
};

export function NutritionCard({ calories, protein, carbs, fat }: NutritionCardProps) {
  const { t } = useTranslation("common");

  return (
    <Card>
      <Text style={styles.title}>{t("nutrition.totalTitle")}</Text>
      <View style={styles.row}>
        <Macro label={t("nutrition.calories")} value={`${Math.round(calories)}`} unit={t("units.kcal")} color={colors.primary} />
        <Macro label={t("nutrition.protein")} value={protein.toFixed(1)} unit={t("units.gram")} color={colors.protein} />
        <Macro label={t("nutrition.carbs")} value={carbs.toFixed(1)} unit={t("units.gram")} color={colors.carbs} />
        <Macro label={t("nutrition.fat")} value={fat.toFixed(1)} unit={t("units.gram")} color={colors.fat} />
      </View>
    </Card>
  );
}

function Macro({
  label,
  value,
  unit,
  color,
}: {
  label: string;
  value: string;
  unit: string;
  color: ColorValue;
}) {
  return (
    <View style={styles.macro}>
      <View style={[styles.dot, { backgroundColor: color }]} />
      <Text style={styles.value}>{value}</Text>
      <Text style={styles.unit}>{unit}</Text>
      <Text style={styles.label}>{label}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  title: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "800",
    marginBottom: spacing.md,
  },
  row: {
    flexDirection: "row",
    justifyContent: "space-between",
    gap: spacing.sm,
  },
  macro: {
    flex: 1,
    alignItems: "center",
    gap: spacing.xs,
  },
  dot: {
    width: 8,
    height: 8,
    borderRadius: 4,
  },
  value: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "800",
  },
  unit: {
    color: colors.textMuted,
    fontSize: typography.caption,
  },
  label: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "600",
  },
});
