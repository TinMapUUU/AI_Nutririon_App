import { Trash2 } from "lucide-react-native";
import { Pressable, StyleSheet, Text, View } from "react-native";

import { colors, radius, spacing, typography } from "@/constants/theme";
import type { FoodLogResponse } from "@/types/api";

type FoodLogItemProps = {
  log: FoodLogResponse;
  onDelete?: (id: string) => void;
};

const mealLabels: Record<FoodLogResponse["meal_type"], string> = {
  breakfast: "Sang",
  lunch: "Trua",
  dinner: "Toi",
  snack: "Phu",
};

export function FoodLogItem({ log, onDelete }: FoodLogItemProps) {
  const calories = (log.food.calories_per_100g * log.quantity_g) / 100;

  return (
    <View style={styles.container}>
      <View style={styles.content}>
        <Text style={styles.name}>{log.food.name_vi || log.food.name}</Text>
        <Text style={styles.meta}>
          {mealLabels[log.meal_type]} - {Math.round(log.quantity_g)}g - {Math.round(calories)} kcal
        </Text>
      </View>
      {onDelete ? (
        <Pressable
          accessibilityRole="button"
          hitSlop={12}
          onPress={() => onDelete(log.id)}
          style={styles.deleteButton}
        >
          <Trash2 color={colors.danger} size={18} />
        </Pressable>
      ) : null}
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    minHeight: 64,
    borderRadius: radius.md,
    backgroundColor: colors.surface,
    borderWidth: 1,
    borderColor: colors.border,
    padding: spacing.md,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.md,
  },
  content: {
    flex: 1,
    gap: spacing.xs,
  },
  name: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "800",
  },
  meta: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "600",
  },
  deleteButton: {
    width: 40,
    height: 40,
    alignItems: "center",
    justifyContent: "center",
  },
});
