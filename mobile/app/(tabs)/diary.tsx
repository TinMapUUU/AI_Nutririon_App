import { useCallback, useEffect, useState } from "react";
import {
  Alert,
  Pressable,
  RefreshControl,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from "react-native";
import { ChevronLeft, ChevronRight, Search } from "lucide-react-native";

import { FoodLogItem } from "@/components/food/FoodLogItem";
import { NutritionCard } from "@/components/food/NutritionCard";
import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { formatDateInput, useFoodStore } from "@/stores/foodStore";
import type { FoodSearchResult, MealType } from "@/types/api";

const mealOptions: Array<{ label: string; value: MealType }> = [
  { label: "Sang", value: "breakfast" },
  { label: "Trua", value: "lunch" },
  { label: "Toi", value: "dinner" },
  { label: "Phu", value: "snack" },
];

export default function DiaryScreen() {
  const {
    selectedDate,
    dailySummary,
    isLoading,
    fetchDailySummary,
    setSelectedDate,
    searchFoods,
    createFoodLog,
    deleteFoodLog,
    error,
  } = useFoodStore();
  const [query, setQuery] = useState("");
  const [results, setResults] = useState<FoodSearchResult[]>([]);
  const [quantity, setQuantity] = useState("150");
  const [mealType, setMealType] = useState<MealType>("lunch");

  const load = useCallback(async () => {
    try {
      await fetchDailySummary(selectedDate);
    } catch {
      // Error state is stored in foodStore and shown inline.
    }
  }, [fetchDailySummary, selectedDate]);

  useEffect(() => {
    void load();
  }, [load]);

  async function handleSearch() {
    try {
      setResults(await searchFoods(query));
    } catch {
      Alert.alert("Tim kiem that bai", "Kiem tra ket noi backend.");
    }
  }

  async function addFood(food: FoodSearchResult) {
    const quantityValue = Number(quantity);
    if (!Number.isFinite(quantityValue) || quantityValue <= 0) {
      Alert.alert("So luong khong hop le", "Nhap gram lon hon 0.");
      return;
    }

    try {
      await createFoodLog({
        food_id: food.id,
        quantity_g: quantityValue,
        meal_type: mealType,
      });
      setResults([]);
      setQuery("");
    } catch {
      Alert.alert("Them mon that bai", "Khong the tao food log.");
    }
  }

  async function handleDelete(logId: string) {
    try {
      await deleteFoodLog(logId);
    } catch {
      Alert.alert("Xoa that bai", "Khong the xoa food log nay.");
    }
  }

  function shiftDate(delta: number) {
    const next = new Date(`${selectedDate}T00:00:00`);
    next.setDate(next.getDate() + delta);
    setSelectedDate(formatDateInput(next));
  }

  return (
    <ScrollView
      contentContainerStyle={styles.content}
      refreshControl={<RefreshControl refreshing={isLoading} onRefresh={load} />}
    >
      <View style={styles.header}>
        <Text style={styles.title}>Diary</Text>
        <View style={styles.dateControls}>
          <Pressable accessibilityRole="button" onPress={() => shiftDate(-1)} style={styles.iconButton}>
            <ChevronLeft color={colors.text} size={20} />
          </Pressable>
          <Text style={styles.date}>{selectedDate}</Text>
          <Pressable accessibilityRole="button" onPress={() => shiftDate(1)} style={styles.iconButton}>
            <ChevronRight color={colors.text} size={20} />
          </Pressable>
        </View>
      </View>

      <NutritionCard
        calories={dailySummary?.total_calories ?? 0}
        carbs={dailySummary?.total_carbs_g ?? 0}
        fat={dailySummary?.total_fat_g ?? 0}
        protein={dailySummary?.total_protein_g ?? 0}
      />

      <Card style={styles.searchCard}>
        <Input
          autoCapitalize="none"
          label="Tim mon an"
          onChangeText={setQuery}
          onSubmitEditing={handleSearch}
          placeholder="Com ga, pho bo..."
          value={query}
        />
        <View style={styles.inline}>
          <Input
            keyboardType="decimal-pad"
            label="Gram"
            onChangeText={setQuantity}
            value={quantity}
            containerStyle={styles.inlineInput}
          />
          <View style={styles.mealColumn}>
            <Text style={styles.label}>Bua</Text>
            <View style={styles.segmented}>
              {mealOptions.map((item) => (
                <Pressable
                  accessibilityRole="button"
                  key={item.value}
                  onPress={() => setMealType(item.value)}
                  style={[styles.segment, mealType === item.value ? styles.segmentActive : null]}
                >
                  <Text style={[styles.segmentText, mealType === item.value ? styles.segmentTextActive : null]}>
                    {item.label}
                  </Text>
                </Pressable>
              ))}
            </View>
          </View>
        </View>
        <Button icon={<Search color={colors.surface} size={18} />} onPress={handleSearch} title="Tim kiem" />
        {error ? <Text style={styles.error}>{error}</Text> : null}

        {results.map((food) => (
          <Pressable accessibilityRole="button" key={food.id} onPress={() => addFood(food)} style={styles.result}>
            <View style={styles.resultText}>
              <Text style={styles.resultName}>{food.name_vi || food.name}</Text>
              <Text style={styles.resultMeta}>
                {Math.round(food.calories_per_100g)} kcal/100g - P {food.protein_g.toFixed(1)}g
              </Text>
            </View>
            <Text style={styles.addText}>Them</Text>
          </Pressable>
        ))}
      </Card>

      <View style={styles.logList}>
        <Text style={styles.sectionTitle}>Da ghi nhan</Text>
        {dailySummary?.logs.length ? (
          dailySummary.logs.map((log) => <FoodLogItem key={log.id} log={log} onDelete={handleDelete} />)
        ) : (
          <Card>
            <Text style={styles.empty}>Chua co mon nao trong ngay nay.</Text>
          </Card>
        )}
      </View>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  content: {
    padding: spacing.xl,
    gap: spacing.lg,
    backgroundColor: colors.background,
  },
  header: {
    paddingTop: spacing.lg,
    gap: spacing.md,
  },
  title: {
    color: colors.text,
    fontSize: typography.title,
    fontWeight: "900",
  },
  dateControls: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
  },
  iconButton: {
    width: 44,
    height: 44,
    borderRadius: radius.pill,
    backgroundColor: colors.surface,
    borderWidth: 1,
    borderColor: colors.border,
    alignItems: "center",
    justifyContent: "center",
  },
  date: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "800",
  },
  searchCard: {
    gap: spacing.md,
  },
  inline: {
    flexDirection: "row",
    gap: spacing.md,
  },
  inlineInput: {
    flex: 0.8,
  },
  mealColumn: {
    flex: 1.2,
    gap: spacing.xs,
  },
  label: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  segmented: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.xs,
  },
  segment: {
    minHeight: 32,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
    paddingHorizontal: spacing.sm,
    alignItems: "center",
    justifyContent: "center",
  },
  segmentActive: {
    backgroundColor: colors.primary,
    borderColor: colors.primary,
  },
  segmentText: {
    color: colors.text,
    fontSize: 11,
    fontWeight: "800",
  },
  segmentTextActive: {
    color: colors.surface,
  },
  result: {
    minHeight: 58,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    padding: spacing.md,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
  },
  resultText: {
    flex: 1,
  },
  resultName: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "800",
  },
  resultMeta: {
    color: colors.textMuted,
    fontSize: typography.caption,
    marginTop: spacing.xs,
  },
  addText: {
    color: colors.primary,
    fontWeight: "900",
  },
  logList: {
    gap: spacing.md,
  },
  sectionTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  empty: {
    color: colors.textMuted,
    fontSize: typography.body,
    textAlign: "center",
  },
  error: {
    color: colors.danger,
    fontSize: typography.caption,
    fontWeight: "700",
  },
});
