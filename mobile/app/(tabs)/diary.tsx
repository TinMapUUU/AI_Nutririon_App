import { useCallback, useEffect, useRef, useState } from "react";
import {
  ActivityIndicator,
  Image,
  KeyboardAvoidingView,
  Modal,
  Platform,
  Pressable,
  RefreshControl,
  ScrollView,
  StyleSheet,
  Text,
  TextInput,
  View,
} from "react-native";
import { useFocusEffect, useLocalSearchParams } from "expo-router";
import { CalendarDays, ChevronDown, ChevronUp, Lock, Plus, Search, Utensils, X } from "lucide-react-native";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { CalendarPicker } from "@/components/ui/CalendarPicker";
import { Card } from "@/components/ui/Card";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { getApiErrorMessage } from "@/lib/api";
import { getRecipeDisplayName } from "@/lib/recipe";
import { useFoodStore } from "@/stores/foodStore";
import { useSubscriptionStore } from "@/stores/subscriptionStore";
import { AdBanner } from "@/components/AdBanner";
import type { FoodLogResponse, FoodSearchResult, MealType, MicronutrientAmounts } from "@/types/api";

type SheetMode = "search" | "manual";

const FIBER_GOAL_G = 30;
const MICRONUTRIENT_DEFINITIONS = [
  { group: "vitamins", key: "vitamin_a_mcg", labelKey: "diary:scan.nutrientLabels.vitaminA", unit: "mcg" },
  { group: "vitamins", key: "vitamin_c_mg", labelKey: "diary:scan.nutrientLabels.vitaminC", unit: "mg" },
  { group: "vitamins", key: "vitamin_d_mcg", labelKey: "diary:scan.nutrientLabels.vitaminD", unit: "mcg" },
  { group: "vitamins", key: "vitamin_e_mg", labelKey: "diary:scan.nutrientLabels.vitaminE", unit: "mg" },
  { group: "vitamins", key: "vitamin_b12_mcg", labelKey: "diary:scan.nutrientLabels.vitaminB12", unit: "mcg" },
  { group: "minerals", key: "calcium_mg", labelKey: "diary:scan.nutrientLabels.calcium", unit: "mg" },
  { group: "minerals", key: "iron_mg", labelKey: "diary:scan.nutrientLabels.iron", unit: "mg" },
  { group: "minerals", key: "magnesium_mg", labelKey: "diary:scan.nutrientLabels.magnesium", unit: "mg" },
  { group: "minerals", key: "potassium_mg", labelKey: "diary:scan.nutrientLabels.potassium", unit: "mg" },
  { group: "minerals", key: "zinc_mg", labelKey: "diary:scan.nutrientLabels.zinc", unit: "mg" },
  { group: "minerals", key: "phosphorus_mg", labelKey: "diary:scan.nutrientLabels.phosphorus", unit: "mg" },
] as const;

function getFoodName(log: FoodLogResponse, locale: string, deletedRecipeLabel: string): string {
  if (log.recipe) {
    return getRecipeDisplayName(log.recipe, locale, deletedRecipeLabel);
  }
  if (log.food) {
    return (locale.startsWith("en") ? log.food.name || log.food.name_vi : log.food.name_vi || log.food.name) ?? deletedRecipeLabel;
  }
  return deletedRecipeLabel;
}

function getLogSourceLabel(log: FoodLogResponse, recipeLabel: string, foodLabel: string): string {
  if (log.recipe || (!log.food && log.calories_total > 0)) {
    return recipeLabel;
  }
  return foodLabel;
}

function getLogQuantityLabel(log: FoodLogResponse, servingLabel: string): string {
  if (log.recipe || log.servings_logged) {
    return `${formatNumber(log.servings_logged ?? 1)} ${servingLabel}`;
  }
  return `${Math.round(log.quantity_g)} g`;
}

function getSearchFoodName(food: FoodSearchResult, locale: string): string {
  return (locale.startsWith("en") ? food.name || food.name_vi : food.name_vi || food.name) ?? "";
}

function getLogCalories(log: FoodLogResponse): number {
  return Number(log.calories_total ?? 0);
}

function getMealTotal(logs: FoodLogResponse[]): number {
  return logs.reduce((total, log) => total + getLogCalories(log), 0);
}

function getMealLabel(mealType: MealType | null, mealSections: Array<{ label: string; value: MealType }>): string {
  return mealSections.find((section) => section.value === mealType)?.label ?? "";
}

function getMealMacroTotal(logs: FoodLogResponse[], key: "protein_total_g" | "carbs_total_g" | "fat_total_g"): number {
  return logs.reduce((total, log) => total + Number(log[key] ?? 0), 0);
}

function getDefaultQuantity(food: FoodSearchResult): number {
  const servingSize = Number(food.serving_size_g ?? 0);
  return Number.isFinite(servingSize) && servingSize > 0 ? servingSize : 100;
}

function getLoggedAt(dateValue: string): string {
  return `${dateValue}T12:00:00.000Z`;
}

function isMealType(value: unknown): value is MealType {
  return value === "breakfast" || value === "lunch" || value === "dinner" || value === "snack";
}

function normalizeParam(value: string | string[] | undefined): string | undefined {
  return Array.isArray(value) ? value[0] : value;
}

function parsePositiveNumber(value: string): number {
  return Number(value.replace(",", "."));
}

function parseOptionalNonnegativeNumber(value: string): number {
  return value.trim() ? parsePositiveNumber(value) : 0;
}

function formatNumber(value: number): string {
  return Number.isInteger(value) ? String(value) : value.toFixed(2).replace(/0+$/, "").replace(/\.$/, "");
}

function getMealEmoji(mealType: MealType): string {
  const emoji: Record<MealType, string> = {
    breakfast: "🌅",
    lunch: "☀️",
    dinner: "🌙",
    snack: "🍎",
  };
  return emoji[mealType];
}

function getProgressColor(value: number, goal?: number): string {
  if (!goal || goal <= 0 || value / goal < 0.8) return colors.success;
  if (value / goal <= 1) return colors.primaryCTA;
  return colors.accent;
}

function NutrientProgressRow({
  label,
  value,
  goal,
  unit,
  inverse = false,
}: {
  label: string;
  value: number;
  goal?: number;
  unit: string;
  inverse?: boolean;
}) {
  const ratio = goal && goal > 0 ? value / goal : 0;
  const width = `${Math.round(Math.min(Math.max(ratio, 0), 1) * 100)}%` as `${number}%`;
  return (
    <View style={styles.nutrientRow}>
      <View style={styles.nutrientRowHeader}>
        <Text style={[styles.nutrientLabel, inverse ? styles.inverseTextMuted : null]}>{label}</Text>
        <Text style={[styles.nutrientValue, inverse ? styles.inverseText : null]}>
          {formatNumber(value)}{goal ? ` / ${formatNumber(goal)}` : ""} {unit}
        </Text>
      </View>
      {goal ? (
        <View style={[styles.nutrientTrack, inverse ? styles.nutrientTrackInverse : null]}>
          <View style={[styles.nutrientFill, { backgroundColor: getProgressColor(value, goal), width }]} />
        </View>
      ) : null}
    </View>
  );
}

function MealTrayBar({ protein, carbs, fat }: { protein: number; carbs: number; fat: number }) {
  const total = Math.max(protein + carbs + fat, 1);
  return (
    <View accessibilityRole="progressbar" style={styles.mealTray}>
      <View style={[styles.mealTraySegment, { backgroundColor: colors.protein, flex: protein / total }]} />
      <View style={[styles.mealTraySegment, { backgroundColor: colors.carbs, flex: carbs / total }]} />
      <View style={[styles.mealTraySegment, { backgroundColor: colors.fat, flex: fat / total }]} />
    </View>
  );
}

export default function DiaryScreen() {
  const { i18n, t } = useTranslation(["common", "diary"]);
  const insets = useSafeAreaInsets();
  const {
    selectedDate,
    datesWithLogs,
    dailySummary,
    isLoading,
    isRefreshing,
    fetchDailySummary,
    fetchDatesWithLogs,
    setSelectedDate,
    shouldRefetchDailySummary,
    searchFoods,
    createFood,
    createFoodLog,
    deleteFoodLog,
    error,
  } = useFoodStore();
  const params = useLocalSearchParams<{
    meal_type?: string;
    mode?: string;
    open?: string;
  }>();
  const routeOpenRef = useRef<string | null>(null);
  const searchInputRef = useRef<TextInput | null>(null);
  const selectedDateRef = useRef(selectedDate);
  const summaryFetchDebounceRef = useRef<ReturnType<typeof setTimeout> | null>(null);
  const [activeMealType, setActiveMealType] = useState<MealType | null>(null);
  const [sheetMode, setSheetMode] = useState<SheetMode>("search");
  const [searchQuery, setSearchQuery] = useState("");
  const [searchResults, setSearchResults] = useState<FoodSearchResult[]>([]);
  const [selectedFood, setSelectedFood] = useState<FoodSearchResult | null>(null);
  const [quantity, setQuantity] = useState("100");
  const [manualName, setManualName] = useState("");
  const [manualCalories, setManualCalories] = useState("");
  const [manualProtein, setManualProtein] = useState("");
  const [manualCarbs, setManualCarbs] = useState("");
  const [manualFat, setManualFat] = useState("");
  const [isSearchLoading, setIsSearchLoading] = useState(false);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [sheetError, setSheetError] = useState<string | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<FoodLogResponse | null>(null);
  const [isDeleting, setIsDeleting] = useState(false);
  const [deleteError, setDeleteError] = useState<string | null>(null);
  const [isCalendarOpen, setIsCalendarOpen] = useState(false);
  const locale = (i18n.resolvedLanguage ?? i18n.language).startsWith("en") ? "en-US" : "vi-VN";
  const mealSections: Array<{ label: string; value: MealType }> = [
    { label: t("diary:meals.breakfast"), value: "breakfast" },
    { label: t("diary:meals.lunch"), value: "lunch" },
    { label: t("diary:meals.dinner"), value: "dinner" },
    { label: t("diary:meals.snack"), value: "snack" },
  ];
  const deletedRecipeLabel = t("diary:screen.deletedRecipe");
  const isPremium = useSubscriptionStore((state) => state.isPremium || state.backendEntitled);
  const [expandedMeals, setExpandedMeals] = useState<MealType[]>([]);
  const [expandedLogId, setExpandedLogId] = useState<string | null>(null);
  const [detailedLogId, setDetailedLogId] = useState<string | null>(null);
  const [isSummaryExpanded, setIsSummaryExpanded] = useState(true);

  const load = useCallback(async (force = false) => {
    if (force || shouldRefetchDailySummary(selectedDateRef.current)) {
      try {
        await fetchDailySummary(selectedDateRef.current);
      } catch {
        // Error state is stored in foodStore and shown inline.
      }
    }
  }, [fetchDailySummary, shouldRefetchDailySummary]);

  const loadDatesWithLogs = useCallback(
    async (month: string) => {
      try {
        await fetchDatesWithLogs(month);
      } catch {
        // Calendar dots are a secondary hint; daily logs remain usable.
      }
    },
    [fetchDatesWithLogs]
  );

  const selectCalendarDate = useCallback(
    (date: string) => {
      selectedDateRef.current = date;
      setSelectedDate(date);
      if (summaryFetchDebounceRef.current) {
        clearTimeout(summaryFetchDebounceRef.current);
      }
      summaryFetchDebounceRef.current = setTimeout(() => {
        void fetchDailySummary(date);
      }, 300);
    },
    [fetchDailySummary, setSelectedDate]
  );

  useEffect(() => {
    selectedDateRef.current = selectedDate;
    setExpandedLogId(null);
  }, [selectedDate]);

  useEffect(() => {
    return () => {
      if (summaryFetchDebounceRef.current) {
        clearTimeout(summaryFetchDebounceRef.current);
      }
    };
  }, []);

  useFocusEffect(
    useCallback(() => {
      void load();
    }, [load])
  );

  useEffect(() => {
    const routeOpen = normalizeParam(params.open);
    if (!routeOpen || routeOpenRef.current === routeOpen) {
      return;
    }

    routeOpenRef.current = routeOpen;
    const routeMealType = normalizeParam(params.meal_type);
    const routeMode = normalizeParam(params.mode);
    openAddSheet(isMealType(routeMealType) ? routeMealType : "lunch", routeMode === "manual" ? "manual" : "search");
  }, [params.meal_type, params.mode, params.open]);

  useEffect(() => {
    if (!activeMealType) {
      return;
    }

    const query = searchQuery.trim();
    if (query.length < 1) {
      setSearchResults([]);
      setIsSearchLoading(false);
      setSheetError(null);
      return;
    }

    let isActive = true;
    const timeoutId = setTimeout(async () => {
      setIsSearchLoading(true);
      setSheetError(null);

      try {
        const results = await searchFoods(query);
        if (isActive) {
          setSearchResults(results);
        }
      } catch {
        if (isActive) {
          setSearchResults([]);
          setSheetError(t("diary:errors.searchFailed"));
        }
      } finally {
        if (isActive) {
          setIsSearchLoading(false);
        }
      }
    }, 300);

    return () => {
      isActive = false;
      clearTimeout(timeoutId);
    };
  }, [activeMealType, searchFoods, searchQuery, t]);

  function resetSheetState() {
    setSheetMode("search");
    setSearchQuery("");
    setSearchResults([]);
    setSelectedFood(null);
    setQuantity("100");
    setManualName("");
    setManualCalories("");
    setManualProtein("");
    setManualCarbs("");
    setManualFat("");
    setIsSearchLoading(false);
    setSheetError(null);
  }

  function openAddSheet(mealType: MealType, mode: SheetMode = "search") {
    resetSheetState();
    setSheetMode(mode);
    setActiveMealType(mealType);
  }

  function closeAddSheet() {
    setActiveMealType(null);
    resetSheetState();
  }

  function handleSelectFood(food: FoodSearchResult) {
    setSelectedFood(food);
    setQuantity(String(Math.round(getDefaultQuantity(food))));
    setSheetError(null);
  }

  async function handleAddFoodLog() {
    if (!selectedFood || !activeMealType) {
      return;
    }

    const quantityValue = Number(quantity.replace(",", "."));
    if (!Number.isFinite(quantityValue) || quantityValue <= 0) {
      setSheetError(t("diary:errors.invalidGram"));
      return;
    }

    setIsSubmitting(true);
    setSheetError(null);
    try {
      await createFoodLog({
        food_id: selectedFood.id,
        quantity_g: quantityValue,
        meal_type: activeMealType,
        logged_at: getLoggedAt(selectedDate),
      });
      closeAddSheet();
    } catch {
      setSheetError(t("diary:errors.addFoodFailed"));
    } finally {
      setIsSubmitting(false);
    }
  }

  async function handleAddManualFoodLog() {
    if (!activeMealType) {
      return;
    }

    const name = manualName.trim();
    const quantityValue = parsePositiveNumber(quantity);
    const caloriesValue = parsePositiveNumber(manualCalories);
    const proteinValue = parseOptionalNonnegativeNumber(manualProtein);
    const carbsValue = parseOptionalNonnegativeNumber(manualCarbs);
    const fatValue = parseOptionalNonnegativeNumber(manualFat);

    if (!name) {
      setSheetError(t("diary:errors.missingFoodName"));
      return;
    }

    if (!Number.isFinite(quantityValue) || quantityValue <= 0) {
      setSheetError(t("diary:errors.invalidGram"));
      return;
    }

    if (!Number.isFinite(caloriesValue) || caloriesValue < 0) {
      setSheetError(t("diary:errors.invalidCalories"));
      return;
    }

    if (
      !Number.isFinite(proteinValue) ||
      !Number.isFinite(carbsValue) ||
      !Number.isFinite(fatValue) ||
      proteinValue < 0 ||
      carbsValue < 0 ||
      fatValue < 0
    ) {
      setSheetError(t("diary:errors.invalidMacros"));
      return;
    }

    setIsSubmitting(true);
    setSheetError(null);
    try {
      const food = await createFood({
        name,
        name_vi: name,
        calories_per_100g: caloriesValue,
        protein_g: proteinValue,
        carbs_g: carbsValue,
        fat_g: fatValue,
        serving_size_g: quantityValue,
        source: "user_created",
      });

      await createFoodLog({
        food_id: food.id,
        quantity_g: quantityValue,
        meal_type: activeMealType,
        logged_at: getLoggedAt(selectedDate),
      });
      closeAddSheet();
    } catch {
      setSheetError(t("diary:errors.createManualFailed"));
    } finally {
      setIsSubmitting(false);
    }
  }

  async function deleteLog(log: FoodLogResponse) {
    setIsDeleting(true);
    setDeleteError(null);
    try {
      await deleteFoodLog(log.id);
      setDeleteTarget(null);
    } catch {
      setDeleteError(t("diary:errors.deleteFailed"));
    } finally {
      setIsDeleting(false);
    }
  }

  function confirmDeleteLog(log: FoodLogResponse) {
    setDeleteError(null);
    setDeleteTarget(log);
  }

  const logs = dailySummary?.logs ?? [];
  const totalCalories = Number(dailySummary?.total_calories ?? 0);
  const calorieGoal = Number(dailySummary?.calorie_goal ?? 0);
  const progress = calorieGoal > 0 ? Math.min(totalCalories / calorieGoal, 1) : 0;
  const progressWidth = `${Math.round(progress * 100)}%` as `${number}%`;
  const isSheetOpen = activeMealType !== null;
  const selectedQuantity = Number(quantity.replace(",", "."));
  const previewCalories =
    selectedFood && Number.isFinite(selectedQuantity) && selectedQuantity > 0
      ? (selectedFood.calories_per_100g * selectedQuantity) / 100
      : 0;
  const manualQuantity = parsePositiveNumber(quantity);
  const manualCaloriesValue = parsePositiveNumber(manualCalories);
  const manualPreviewCalories =
    Number.isFinite(manualQuantity) && manualQuantity > 0 && Number.isFinite(manualCaloriesValue)
      ? (manualCaloriesValue * manualQuantity) / 100
      : 0;
  const errorMessage = error ? getApiErrorMessage(error) : null;
  const isInitialLoading = isLoading && !dailySummary;
  const referenceGoals = dailySummary?.reference_goals ?? {};
  const getMicronutrientRows = (
    vitamins: MicronutrientAmounts | null | undefined,
    minerals: MicronutrientAmounts | null | undefined,
  ) => MICRONUTRIENT_DEFINITIONS.flatMap((definition) => {
    const source = definition.group === "vitamins" ? vitamins : minerals;
    const value = source?.[definition.key];
    return typeof value === "number" && Number.isFinite(value)
      ? [{
          key: definition.key,
          label: t(definition.labelKey),
          unit: definition.unit,
          value,
          goal: referenceGoals[definition.key],
        }]
      : [];
  });
  const dailyMicronutrientRows = getMicronutrientRows(
    dailySummary?.total_vitamins,
    dailySummary?.total_minerals,
  );
  const dailyMacroRows = [
    { key: "protein", label: t("common:nutrition.protein"), value: dailySummary?.total_protein_g ?? 0, goal: dailySummary?.protein_goal_g ?? undefined },
    { key: "carbs", label: t("common:nutrition.carbs"), value: dailySummary?.total_carbs_g ?? 0, goal: dailySummary?.carbs_goal_g ?? undefined },
    { key: "fat", label: t("common:nutrition.fat"), value: dailySummary?.total_fat_g ?? 0, goal: dailySummary?.fat_goal_g ?? undefined },
    { key: "fiber", label: t("diary:screen.fiber"), value: dailySummary?.total_fiber_g ?? 0, goal: FIBER_GOAL_G },
  ];
  const quickSuggestions = [...new Map(
    logs.flatMap((log) => log.food ? [[log.food.id, getFoodName(log, locale, deletedRecipeLabel)] as const] : []),
  ).entries()].slice(0, 5);

  return (
    <>
      <ScrollView
        contentContainerStyle={[
          styles.content,
          { paddingBottom: Math.max(insets.bottom, spacing.xl) }
        ]}
        refreshControl={
          <RefreshControl
            refreshing={isLoading || isRefreshing}
            onRefresh={() => void load(true)}
          />
        }
      >
        <View style={styles.header}>
          <Text style={styles.title}>{t("diary:screen.title")}</Text>
          <Pressable
            accessibilityRole="button"
            onPress={() => setIsCalendarOpen(true)}
            style={styles.calendarButton}
          >
            <CalendarDays color={colors.primaryCTA} size={24} />
          </Pressable>
        </View>

        {errorMessage ? <Text style={styles.error}>{errorMessage}</Text> : null}

        {isInitialLoading ? (
          <Card style={styles.loadingCard}>
            <ActivityIndicator color={colors.primary} />
            <Text style={styles.loadingText}>{t("diary:screen.loading")}</Text>
          </Card>
        ) : null}

        <View style={styles.mealList}>
          {mealSections.map((section) => {
            const sectionLogs = logs.filter((log) => log.meal_type === section.value);
            const sectionCalories = getMealTotal(sectionLogs);
            const isExpanded = expandedMeals.includes(section.value);

            return (
              <View key={section.value} style={styles.mealSection}>
                <Pressable
                  accessibilityRole="button"
                  onPress={() => setExpandedMeals((current) => current.includes(section.value) ? current.filter((item) => item !== section.value) : [...current, section.value])}
                  style={styles.mealHeader}
                >
                  <View style={styles.mealHeadingRow}>
                    <Text style={styles.mealEmoji}>{getMealEmoji(section.value)}</Text>
                    <Text style={styles.mealTitle}>{section.label}</Text>
                    {sectionLogs.length ? (
                      <Text style={styles.mealTotal}>{Math.round(sectionCalories)} kcal</Text>
                    ) : null}
                  </View>
                  {isExpanded ? <ChevronUp color={colors.textMuted} size={20} /> : <ChevronDown color={colors.textMuted} size={20} />}
                </Pressable>

                {isExpanded && sectionLogs.length ? (
                  <View style={styles.mealMacros}>
                    <Text style={styles.macroText}>P {Math.round(getMealMacroTotal(sectionLogs, "protein_total_g"))}g</Text>
                    <Text style={styles.macroText}>C {Math.round(getMealMacroTotal(sectionLogs, "carbs_total_g"))}g</Text>
                    <Text style={styles.macroText}>F {Math.round(getMealMacroTotal(sectionLogs, "fat_total_g"))}g</Text>
                  </View>
                ) : null}

                {sectionLogs.length ? (
                  <View style={styles.foodList}>
                    {sectionLogs.map((log) => {
                      const imageUrl = log.image_url ?? log.recipe?.image_url ?? log.food?.image_url;
                      const isLogExpanded = expandedLogId === log.id;
                      const itemMicronutrientRows = getMicronutrientRows(log.vitamins, log.minerals);
                      const itemMacroRows = [
                        { key: "protein", label: t("common:nutrition.protein"), value: log.protein_total_g, goal: dailySummary?.protein_goal_g ?? undefined },
                        { key: "carbs", label: t("common:nutrition.carbs"), value: log.carbs_total_g, goal: dailySummary?.carbs_goal_g ?? undefined },
                        { key: "fat", label: t("common:nutrition.fat"), value: log.fat_total_g, goal: dailySummary?.fat_goal_g ?? undefined },
                        { key: "fiber", label: t("diary:screen.fiber"), value: log.fiber_total_g ?? 0, goal: FIBER_GOAL_G },
                      ];
                      const dominantMacro = [...itemMacroRows]
                        .filter((item) => item.key !== "fiber")
                        .sort((left, right) => right.value - left.value)[0];
                      const dominantMicronutrient = itemMicronutrientRows
                        .map((item) => ({ ...item, ratio: item.goal && item.goal > 0 ? item.value / item.goal : 0 }))
                        .sort((left, right) => right.ratio - left.ratio)[0];
                      const dailyMacroTotal = dominantMacro?.key === "protein"
                        ? Number(dailySummary?.total_protein_g ?? 0)
                        : dominantMacro?.key === "carbs"
                        ? Number(dailySummary?.total_carbs_g ?? 0)
                        : Number(dailySummary?.total_fat_g ?? 0);
                      const contribution = dominantMacro && dailyMacroTotal > 0
                        ? Math.min(Math.round(dominantMacro.value / dailyMacroTotal * 100), 100)
                        : 0;
                      const showDetailed = detailedLogId === log.id;
                      return (
                        <View key={log.id} style={styles.foodCard}>
                          <Pressable
                            accessibilityHint={t("diary:accessibility.longPressDelete")}
                            accessibilityRole="button"
                            accessibilityState={{ expanded: isLogExpanded }}
                            delayLongPress={450}
                            onLongPress={() => confirmDeleteLog(log)}
                            onPress={() => {
                              setExpandedLogId((current) => current === log.id ? null : log.id);
                              setDetailedLogId(null);
                            }}
                            style={({ pressed }) => [styles.foodRow, pressed ? styles.foodRowPressed : null]}
                          >
                            {imageUrl ? (
                              <Image source={{ uri: imageUrl }} style={styles.foodImage} />
                            ) : (
                              <View style={styles.foodImageFallback}>
                                <Utensils color={colors.primaryCTA} size={20} />
                              </View>
                            )}
                            <View style={styles.foodText}>
                              <Text style={styles.foodName}>{getFoodName(log, locale, deletedRecipeLabel)}</Text>
                              <Text style={styles.foodMeta}>{getLogQuantityLabel(log, t("diary:units.serving"))}</Text>
                              {dominantMacro ? (
                                <View style={styles.glanceTag}>
                                  <Text numberOfLines={1} style={styles.glanceTagText}>
                                    {dominantMacro.label}{isPremium && dominantMicronutrient ? ` · ${dominantMicronutrient.label}` : ""}
                                  </Text>
                                </View>
                              ) : null}
                            </View>
                            <View style={styles.foodTrailing}>
                              <Text style={styles.foodCalories}>{Math.round(getLogCalories(log))} kcal</Text>
                              {isLogExpanded ? <ChevronUp color={colors.textMuted} size={18} /> : <ChevronDown color={colors.textMuted} size={18} />}
                            </View>
                          </Pressable>
                          {isLogExpanded ? (
                            <View style={styles.foodDetails}>
                              <MealTrayBar protein={log.protein_total_g} carbs={log.carbs_total_g} fat={log.fat_total_g} />
                              <View style={styles.mealTrayLegend}>
                                <Text style={styles.mealTrayLabel}>{t("common:nutrition.protein")}</Text>
                                <Text style={styles.mealTrayLabel}>{t("common:nutrition.carbs")}</Text>
                                <Text style={styles.mealTrayLabel}>{t("common:nutrition.fat")}</Text>
                              </View>
                              {dominantMacro && contribution > 0 ? (
                                <Text style={styles.contextInsight}>
                                  {t("diary:screen.contribution", { name: getFoodName(log, locale, deletedRecipeLabel), percent: contribution, nutrient: dominantMacro.label })}
                                </Text>
                              ) : null}
                              <View style={styles.friendlyBadges}>
                                {dominantMacro ? <Text style={styles.friendlyBadge}>{t("diary:screen.nutrientSteady", { nutrient: dominantMacro.label })}</Text> : null}
                                {isPremium && dominantMicronutrient ? <Text style={styles.friendlyBadge}>{t("diary:screen.nutrientAvailable", { nutrient: dominantMicronutrient.label })}</Text> : null}
                              </View>
                              <Button
                                onPress={() => setDetailedLogId((current) => current === log.id ? null : log.id)}
                                title={showDetailed ? t("diary:screen.hideDetailedData") : t("diary:screen.viewDetailedData")}
                                variant="secondary"
                              />
                              {showDetailed ? (
                                <View style={styles.detailedNutrition}>
                                  <Text style={styles.nutrientSectionTitle}>{t("diary:screen.macros")}</Text>
                                  {itemMacroRows.map((item) => (
                                    <NutrientProgressRow key={item.key} label={item.label} value={item.value} goal={item.goal} unit="g" />
                                  ))}
                                </View>
                              ) : null}
                              {!isPremium ? (
                                <View style={styles.lockedMicronutrientHeader}>
                                  <Lock color={colors.text} size={18} />
                                  <Text style={styles.premiumTitle}>{t("diary:screen.micronutrientsShort")} • Premium</Text>
                                </View>
                              ) : showDetailed && itemMicronutrientRows.length ? (
                                <View style={styles.micronutrientSection}>
                                  <Text style={styles.nutrientSectionTitle}>{t("diary:screen.micronutrientsShort")}</Text>
                                  {itemMicronutrientRows.map((item) => (
                                    <NutrientProgressRow key={item.key} label={item.label} value={item.value} goal={item.goal} unit={item.unit} />
                                  ))}
                                </View>
                              ) : null}
                            </View>
                          ) : null}
                        </View>
                      );
                    })}
                  </View>
                ) : null}

                <Pressable
                  accessibilityLabel={t("diary:accessibility.addFoodToMeal", { meal: section.label })}
                  accessibilityRole="button"
                  onPress={() => openAddSheet(section.value)}
                  style={styles.addMealButton}
                >
                  <Plus color={colors.primaryCTA} size={20} />
                  <Text style={styles.addMealText}>{t("diary:screen.addFood")}</Text>
                </Pressable>
              </View>
            );
          })}
        </View>

        {/* Ad Banner - giữa meal list và summary, cách xa nút "+ Thêm món" */}
        <AdBanner />

        <Card style={styles.summaryCard}>
          <Pressable accessibilityRole="button" onPress={() => setIsSummaryExpanded((value) => !value)} style={styles.summaryHeader}>
            <Text style={styles.summaryTitle}>{t("diary:screen.dailySummary")}</Text>
            <Text style={styles.summaryValue}>
              {Math.round(totalCalories)} / {Math.round(calorieGoal)} kcal
            </Text>
            {isSummaryExpanded ? <ChevronUp color={colors.ctaText} size={20} /> : <ChevronDown color={colors.ctaText} size={20} />}
          </Pressable>
          <View style={styles.progressTrack}>
            <View style={[styles.progressFill, { width: progressWidth }]} />
          </View>
          <Text style={styles.summaryMeta}>
            {t("diary:screen.remainingKcal", { kcal: Math.max(Math.round(calorieGoal - totalCalories), 0) })}
          </Text>
          {isSummaryExpanded ? (
            <>
              <View style={styles.summaryMacros}>
                <Text style={[styles.nutrientSectionTitle, styles.inverseText]}>{t("diary:screen.macros")}</Text>
                {dailyMacroRows.map((item) => (
                  <NutrientProgressRow inverse key={item.key} label={item.label} value={item.value} goal={item.goal} unit="g" />
                ))}
              </View>
              {isPremium && dailyMicronutrientRows.length ? (
                <View style={styles.dailyMicronutrientSection}>
                  <Text style={styles.nutrientSectionTitle}>{t("diary:screen.micronutrientsShort")}</Text>
                  {dailyMicronutrientRows.map((item) => (
                    <NutrientProgressRow key={item.key} label={item.label} value={item.value} goal={item.goal} unit={item.unit} />
                  ))}
                </View>
              ) : null}
            </>
          ) : null}
        </Card>
      </ScrollView>

      <Modal
        animationType="fade"
        onRequestClose={() => setIsCalendarOpen(false)}
        transparent
        visible={isCalendarOpen}
      >
        <View style={styles.calendarModalRoot}>
          <Pressable onPress={() => setIsCalendarOpen(false)} style={StyleSheet.absoluteFillObject} />
          <Card style={styles.calendarModalCard}>
            <View style={styles.calendarModalHeader}>
              <Text style={styles.calendarModalTitle}>{t("common:calendar.pickMonthYear")}</Text>
              <Pressable onPress={() => setIsCalendarOpen(false)} style={styles.closeButton}>
                <X color={colors.text} size={18} />
              </Pressable>
            </View>
            <CalendarPicker
              selectedDate={selectedDate}
              onDateSelect={(date) => {
                selectCalendarDate(date);
                setIsCalendarOpen(false);
              }}
              datesWithLogs={datesWithLogs}
              onMonthChange={loadDatesWithLogs}
            />
          </Card>
        </View>
      </Modal>

      <Modal
        animationType="slide"
        onRequestClose={closeAddSheet}
        onShow={() => {
          setTimeout(() => searchInputRef.current?.focus(), 50);
        }}
        transparent
        visible={isSheetOpen}
      >
        <KeyboardAvoidingView behavior={Platform.OS === "ios" ? "padding" : undefined} style={styles.modalRoot}>
          <Pressable disabled={isSubmitting} onPress={closeAddSheet} style={StyleSheet.absoluteFillObject} />
          <View style={[styles.sheet, { paddingBottom: Math.max(insets.bottom, spacing.lg) }]}>
            <View style={styles.grabber} />
            <View style={styles.sheetHeader}>
              <View>
                <Text style={styles.sheetTitle}>{t("diary:screen.addFood")}</Text>
                <Text style={styles.sheetMeal}>
                  {activeMealType ? getMealEmoji(activeMealType) : ""} {getMealLabel(activeMealType, mealSections)}
                </Text>
              </View>
              <Pressable
                accessibilityLabel={t("common:actions.close")}
                accessibilityRole="button"
                disabled={isSubmitting}
                onPress={closeAddSheet}
                style={styles.closeButton}
              >
                <X color={colors.text} size={18} />
              </Pressable>
            </View>

            <ScrollView contentContainerStyle={styles.sheetContent} keyboardShouldPersistTaps="handled">
              <View style={styles.mealPills}>
                {mealSections.map((section) => {
                  const selected = activeMealType === section.value;
                  return (
                    <Pressable
                      accessibilityRole="button"
                      accessibilityState={{ selected }}
                      key={section.value}
                      onPress={() => setActiveMealType(section.value)}
                      style={[styles.mealPill, selected ? styles.mealPillSelected : null]}
                    >
                      <Text style={[styles.mealPillText, selected ? styles.mealPillTextSelected : null]}>{section.label}</Text>
                    </Pressable>
                  );
                })}
              </View>
              <View style={styles.modeSwitch}>
                <Pressable
                  accessibilityRole="button"
                  disabled={isSubmitting}
                  onPress={() => {
                    setSheetMode("search");
                    setSheetError(null);
                  }}
                  style={[styles.modeButton, sheetMode === "search" ? styles.modeButtonActive : null]}
                >
                  <Text style={[styles.modeText, sheetMode === "search" ? styles.modeTextActive : null]}>
                    {t("diary:screen.searchDb")}
                  </Text>
                </Pressable>
                <Pressable
                  accessibilityRole="button"
                  disabled={isSubmitting}
                  onPress={() => {
                    setSheetMode("manual");
                    setSelectedFood(null);
                    setSheetError(null);
                  }}
                  style={[styles.modeButton, sheetMode === "manual" ? styles.modeButtonActive : null]}
                >
                  <Text style={[styles.modeText, sheetMode === "manual" ? styles.modeTextActive : null]}>
                    {t("diary:screen.manualEntry")}
                  </Text>
                </Pressable>
              </View>

              {sheetError ? <Text style={styles.sheetError}>{sheetError}</Text> : null}

              {sheetMode === "search" ? (
                <>
                  <View style={styles.searchBox}>
                    <Search color={colors.textMuted} size={18} />
                    <TextInput
                      autoCapitalize="none"
                      editable={!isSubmitting}
                      onChangeText={(value) => {
                        setSearchQuery(value);
                        setSelectedFood(null);
                      }}
                      placeholder={t("diary:screen.searchPlaceholder")}
                      placeholderTextColor={colors.textMuted}
                      ref={searchInputRef}
                      returnKeyType="search"
                      style={styles.searchInput}
                      value={searchQuery}
                    />
                  </View>

                  {!selectedFood && !searchQuery.trim() && quickSuggestions.length ? (
                    <View style={styles.quickSuggestions}>
                      <Text style={styles.inputLabel}>{t("diary:screen.quickSuggestions")}</Text>
                      <View style={styles.quickSuggestionChips}>
                        {quickSuggestions.map(([id, name]) => (
                          <Pressable accessibilityRole="button" key={id} onPress={() => setSearchQuery(name)} style={styles.quickSuggestionChip}>
                            <Text style={styles.quickSuggestionText}>{name}</Text>
                          </Pressable>
                        ))}
                      </View>
                    </View>
                  ) : null}

                  {selectedFood ? (
                    <View style={styles.formCard}>
                      <View style={styles.selectedHeader}>
                        <View style={styles.selectedText}>
                          <Text style={styles.selectedName}>{getSearchFoodName(selectedFood, locale)}</Text>
                          <Text style={styles.selectedMeta}>
                            {Math.round(selectedFood.calories_per_100g)} {t("diary:screen.kcalPer100g")}
                          </Text>
                        </View>
                        <Pressable accessibilityRole="button" disabled={isSubmitting} onPress={() => setSelectedFood(null)} style={styles.changeButton}>
                          <Text style={styles.changeText}>{t("diary:screen.changeFood")}</Text>
                        </Pressable>
                      </View>

                      <View style={styles.quantityGroup}>
                        <Text style={styles.inputLabel}>{t("diary:screen.gram")}</Text>
                        <TextInput
                          editable={!isSubmitting}
                          keyboardType="decimal-pad"
                          onChangeText={setQuantity}
                          placeholder="100"
                          placeholderTextColor={colors.textMuted}
                          style={styles.quantityInput}
                          value={quantity}
                        />
                      </View>

                      <View style={styles.previewCard}>
                        <Text style={styles.previewTitle}>{t("diary:screen.preview")}</Text>
                        <Text style={styles.previewText}>
                          {getSearchFoodName(selectedFood, locale)} {"\u00B7"}{" "}
                          {Number.isFinite(selectedQuantity) ? selectedQuantity : 0} g {"\u00B7"}{" "}
                          {Math.round(previewCalories)} kcal
                        </Text>
                      </View>

                      <Button loading={isSubmitting} onPress={handleAddFoodLog} title={t("diary:screen.addToMeal")} />
                    </View>
                  ) : null}

                  {!selectedFood ? (
                    <View style={styles.results}>
                      {isSearchLoading ? (
                        <View style={styles.inlineLoading}>
                          <ActivityIndicator color={colors.primary} />
                          <Text style={styles.loadingText}>{t("diary:screen.searching")}</Text>
                        </View>
                      ) : null}

                      {!isSearchLoading && searchQuery.trim().length > 0 && searchResults.length === 0 ? (
                        <View style={styles.emptySearchCard}>
                          <Text style={styles.sheetEmpty}>{t("diary:screen.noSearchResults")}</Text>
                          <Button onPress={() => setSheetMode("manual")} title={t("diary:screen.manualFood")} variant="secondary" />
                        </View>
                      ) : null}

                      {!isSearchLoading && searchQuery.trim().length === 0 ? (
                        <Text style={styles.sheetEmpty}>{t("diary:screen.searchHint")}</Text>
                      ) : null}

                      {searchResults.map((food) => (
                        <Pressable accessibilityRole="button" key={food.id} onPress={() => handleSelectFood(food)} style={styles.resultRow}>
                          <View style={styles.resultText}>
                            <Text style={styles.resultName}>{getSearchFoodName(food, locale)}</Text>
                            <Text style={styles.resultMeta}>
                              {Math.round(food.calories_per_100g)} {t("diary:screen.kcalPer100g")}
                            </Text>
                          </View>
                          <Text style={styles.pickText}>{t("diary:screen.pick")}</Text>
                        </Pressable>
                      ))}
                    </View>
                  ) : null}
                </>
              ) : (
                <View style={styles.formCard}>
                  <View style={styles.quantityGroup}>
                    <Text style={styles.inputLabel}>{t("diary:screen.foodName")}</Text>
                    <TextInput
                      editable={!isSubmitting}
                      onChangeText={setManualName}
                      placeholder={t("diary:screen.manualNamePlaceholder")}
                      placeholderTextColor={colors.textMuted}
                      style={styles.quantityInput}
                      value={manualName}
                    />
                  </View>

                  <View style={styles.inlineInputs}>
                    <View style={styles.inlineInput}>
                      <Text style={styles.inputLabel}>{t("diary:screen.gramsEaten")}</Text>
                      <TextInput
                        editable={!isSubmitting}
                        keyboardType="decimal-pad"
                        onChangeText={setQuantity}
                        placeholder="150"
                        placeholderTextColor={colors.textMuted}
                        style={styles.quantityInput}
                        value={quantity}
                      />
                    </View>
                    <View style={styles.inlineInput}>
                      <Text style={styles.inputLabel}>{t("diary:screen.kcalPer100g")}</Text>
                      <TextInput
                        editable={!isSubmitting}
                        keyboardType="decimal-pad"
                        onChangeText={setManualCalories}
                        placeholder="180"
                        placeholderTextColor={colors.textMuted}
                        style={styles.quantityInput}
                        value={manualCalories}
                      />
                    </View>
                  </View>

                  <View style={styles.inlineInputs}>
                    <View style={styles.inlineInput}>
                      <Text style={styles.inputLabel}>{t("diary:screen.optionalMacro", { label: t("diary:screen.proteinPer100g") })}</Text>
                      <TextInput
                        editable={!isSubmitting}
                        keyboardType="decimal-pad"
                        onChangeText={setManualProtein}
                        placeholder="0"
                        placeholderTextColor={colors.textMuted}
                        style={styles.quantityInput}
                        value={manualProtein}
                      />
                    </View>
                    <View style={styles.inlineInput}>
                      <Text style={styles.inputLabel}>{t("diary:screen.optionalMacro", { label: t("diary:screen.carbsPer100g") })}</Text>
                      <TextInput
                        editable={!isSubmitting}
                        keyboardType="decimal-pad"
                        onChangeText={setManualCarbs}
                        placeholder="0"
                        placeholderTextColor={colors.textMuted}
                        style={styles.quantityInput}
                        value={manualCarbs}
                      />
                    </View>
                    <View style={styles.inlineInput}>
                      <Text style={styles.inputLabel}>{t("diary:screen.optionalMacro", { label: t("diary:screen.fatPer100g") })}</Text>
                      <TextInput
                        editable={!isSubmitting}
                        keyboardType="decimal-pad"
                        onChangeText={setManualFat}
                        placeholder="0"
                        placeholderTextColor={colors.textMuted}
                        style={styles.quantityInput}
                        value={manualFat}
                      />
                    </View>
                  </View>

                  <View style={styles.previewCard}>
                    <Text style={styles.previewTitle}>{t("diary:screen.preview")}</Text>
                    <Text style={styles.previewText}>
                      {manualName.trim() || t("diary:screen.manualFoodFallback")} {"\u00B7"}{" "}
                      {Number.isFinite(manualQuantity) ? manualQuantity : 0} g {"\u00B7"}{" "}
                      {Math.round(manualPreviewCalories)} kcal
                    </Text>
                  </View>

                  <Button loading={isSubmitting} onPress={handleAddManualFoodLog} title={t("diary:screen.createAndAdd")} />
                </View>
              )}
            </ScrollView>
          </View>
        </KeyboardAvoidingView>
      </Modal>

      <Modal
        animationType="fade"
        onRequestClose={() => {
          if (!isDeleting) {
            setDeleteTarget(null);
          }
        }}
        transparent
        visible={deleteTarget !== null}
      >
        <View style={styles.confirmRoot}>
          <Pressable
            disabled={isDeleting}
            onPress={() => setDeleteTarget(null)}
            style={StyleSheet.absoluteFillObject}
          />
          <View style={styles.confirmDialog}>
            <View style={styles.confirmIcon}>
              <X color={colors.danger} size={22} />
            </View>
            <Text style={styles.confirmTitle}>
              {t("diary:delete.title", {
                name: deleteTarget ? getFoodName(deleteTarget, locale, deletedRecipeLabel) : t("diary:delete.thisItem"),
              })}
            </Text>
            <Text style={styles.confirmText}>{t("diary:delete.message")}</Text>
            {deleteError ? <Text style={styles.confirmError}>{deleteError}</Text> : null}
            <View style={styles.confirmActions}>
              <Button
                disabled={isDeleting}
                onPress={() => setDeleteTarget(null)}
                style={styles.confirmButton}
                title={t("common:actions.cancel")}
                variant="secondary"
              />
              <Button
                loading={isDeleting}
                onPress={() => {
                  if (deleteTarget) {
                    void deleteLog(deleteTarget);
                  }
                }}
                style={styles.confirmButton}
                title={t("diary:delete.confirm")}
                variant="danger"
              />
            </View>
          </View>
        </View>
      </Modal>
    </>
  );
}

const styles = StyleSheet.create({
  content: {
    width: "100%",
    maxWidth: 560,
    alignSelf: "center",
    paddingHorizontal: 20,
    paddingTop: spacing.xl,
    gap: 22,
    backgroundColor: colors.background,
    paddingBottom: 112,
  },
  header: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.lg,
  },
  eyebrow: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "900",
    textTransform: "uppercase",
  },
  title: {
    color: colors.text,
    fontSize: 30,
    fontWeight: "900",
  },
  calendarButton: {
    width: 52,
    height: 52,
    borderRadius: radius.pill,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surfaceMuted,
  },
  loadingCard: {
    minHeight: 96,
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.sm,
  },
  loadingText: {
    color: colors.textMuted,
    fontSize: typography.body,
  },
  emptyCard: {
    gap: spacing.xs,
  },
  emptyTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  emptyText: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
  },
  mealList: {
    gap: 24,
  },
  mealSection: {
    gap: 12,
  },
  mealHeader: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
  },
  mealTitle: {
    color: colors.textMuted,
    fontSize: 17,
    fontWeight: "900",
  },
  mealMacros: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.md,
    paddingHorizontal: spacing.sm,
  },
  macroText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  mealHeadingRow: {
    flexDirection: "row",
    alignItems: "center",
    gap: 7,
  },
  mealEmoji: { fontSize: 18 },
  mealTotal: {
    color: colors.text,
    fontSize: 16,
    fontWeight: "900",
  },
  foodList: {
    gap: 10,
  },
  foodCard: {
    borderRadius: radius.lg,
    backgroundColor: colors.surface,
    overflow: "hidden",
  },
  foodRow: {
    minHeight: 82,
    padding: 12,
    flexDirection: "row",
    alignItems: "center",
    gap: 12,
  },
  foodRowPressed: {
    opacity: 0.72,
  },
  foodImage: {
    width: 56,
    height: 56,
    borderRadius: 11,
  },
  foodImageFallback: {
    width: 56,
    height: 56,
    borderRadius: 11,
    backgroundColor: colors.surfaceMuted,
    alignItems: "center",
    justifyContent: "center",
  },
  foodText: {
    flex: 1,
  },
  foodName: {
    color: colors.text,
    fontSize: 17,
    fontWeight: "900",
  },
  foodMeta: {
    color: colors.textMuted,
    fontSize: typography.caption,
    marginTop: spacing.xs,
  },
  glanceTag: { alignSelf: "flex-start", maxWidth: "100%", marginTop: spacing.sm, borderRadius: radius.pill, backgroundColor: colors.primarySoft, paddingHorizontal: spacing.sm, paddingVertical: spacing.xs },
  glanceTagText: { color: colors.primaryCTA, fontSize: 10, fontWeight: "900" },
  foodCalories: {
    color: colors.text,
    fontSize: 16,
    fontWeight: "900",
  },
  foodTrailing: {
    alignItems: "flex-end",
    gap: spacing.sm,
  },
  foodDetails: {
    gap: spacing.md,
    padding: spacing.md,
    paddingTop: spacing.lg,
    borderTopWidth: 1,
    borderTopColor: colors.border,
  },
  mealTray: { height: 10, flexDirection: "row", overflow: "hidden", borderRadius: radius.pill, backgroundColor: colors.surfaceMuted },
  mealTraySegment: { minWidth: 2, height: "100%" },
  mealTrayLegend: { flexDirection: "row", justifyContent: "space-between", gap: spacing.sm },
  mealTrayLabel: { color: colors.textMuted, fontSize: 10, fontWeight: "800" },
  contextInsight: { color: colors.text, fontSize: typography.body, lineHeight: 22, fontWeight: "700" },
  friendlyBadges: { flexDirection: "row", flexWrap: "wrap", gap: spacing.sm },
  friendlyBadge: { color: colors.primaryCTA, fontSize: typography.caption, fontWeight: "800", borderRadius: radius.pill, backgroundColor: colors.primarySoft, paddingHorizontal: spacing.md, paddingVertical: spacing.sm },
  detailedNutrition: { gap: spacing.md },
  addMealButton: {
    minHeight: 62,
    borderRadius: radius.lg,
    borderWidth: 1,
    borderStyle: "dashed",
    borderColor: colors.border,
    backgroundColor: colors.surface,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "center",
    gap: 8,
  },
  addMealText: {
    color: colors.primaryCTA,
    fontSize: 16,
    fontWeight: "900",
  },
  summaryCard: {
    gap: spacing.md,
    borderWidth: 0,
    marginTop: 4,
    backgroundColor: colors.primaryCTA,
  },
  summaryHeader: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
  },
  summaryTitle: {
    color: colors.ctaText,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  summaryValue: {
    color: colors.ctaText,
    fontSize: typography.body,
    fontWeight: "900",
    textAlign: "right",
  },
  progressTrack: {
    height: 12,
    borderRadius: radius.pill,
    backgroundColor: colors.surface,
    overflow: "hidden",
  },
  progressFill: {
    height: "100%",
    borderRadius: radius.pill,
    backgroundColor: colors.accent,
  },
  summaryMeta: {
    color: colors.ctaText,
    fontSize: typography.body,
    fontWeight: "800",
    textAlign: "right",
  },
  summaryMacros: {
    gap: spacing.md,
  },
  nutrientSectionTitle: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  nutrientRow: {
    gap: spacing.sm,
  },
  nutrientRowHeader: {
    flexDirection: "row",
    justifyContent: "space-between",
    alignItems: "center",
    gap: spacing.md,
  },
  nutrientLabel: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  nutrientValue: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
    textAlign: "right",
  },
  nutrientTrack: {
    height: 7,
    borderRadius: radius.pill,
    backgroundColor: colors.surfaceMuted,
    overflow: "hidden",
  },
  nutrientTrackInverse: { backgroundColor: colors.surface },
  inverseText: { color: colors.ctaText },
  inverseTextMuted: { color: colors.ctaText, opacity: 0.82 },
  nutrientFill: {
    height: "100%",
    borderRadius: radius.pill,
  },
  micronutrientSection: {
    gap: spacing.md,
    paddingTop: spacing.sm,
  },
  dailyMicronutrientSection: {
    gap: spacing.md,
    padding: spacing.md,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.accentLavender,
    backgroundColor: colors.surface,
  },
  lockedMicronutrientHeader: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
    padding: spacing.md,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.accentLavender,
  },
  premiumTitle: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  disclaimer: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  calendarModalRoot: {
    flex: 1,
    justifyContent: "center",
    padding: 20,
    backgroundColor: "rgba(20, 35, 24, 0.42)",
  },
  calendarModalCard: {
    width: "100%",
    maxWidth: 520,
    alignSelf: "center",
    gap: spacing.lg,
    padding: 18,
  },
  calendarModalHeader: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
  },
  calendarModalTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  error: {
    color: colors.danger,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  modalRoot: {
    flex: 1,
    justifyContent: "flex-end",
    backgroundColor: "rgba(20, 35, 24, 0.42)",
    paddingHorizontal: spacing.md,
  },
  sheet: {
    width: "100%",
    maxWidth: 720,
    maxHeight: "92%",
    alignSelf: "center",
    borderTopLeftRadius: 28,
    borderTopRightRadius: 28,
    backgroundColor: colors.surface,
    paddingHorizontal: spacing.lg,
    paddingTop: spacing.sm,
    borderWidth: 1,
    borderColor: colors.border,
  },
  grabber: {
    width: 48,
    height: 5,
    borderRadius: radius.pill,
    backgroundColor: colors.border,
    alignSelf: "center",
    marginBottom: spacing.md,
  },
  sheetHeader: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
  },
  sheetTitle: {
    color: colors.text,
    fontSize: 28,
    fontWeight: "900",
  },
  sheetMeal: {
    color: colors.textMuted,
    fontSize: 17,
    fontWeight: "800",
    marginTop: 5,
  },
  closeButton: {
    width: 40,
    height: 40,
    borderRadius: radius.pill,
    backgroundColor: colors.surfaceMuted,
    alignItems: "center",
    justifyContent: "center",
  },
  sheetContent: {
    gap: spacing.md,
    paddingTop: spacing.lg,
    paddingBottom: spacing.md,
  },
  mealPills: { flexDirection: "row", flexWrap: "wrap", gap: spacing.sm },
  mealPill: { minHeight: 44, alignItems: "center", justifyContent: "center", borderWidth: 1, borderColor: colors.border, borderRadius: radius.pill, backgroundColor: colors.surface, paddingHorizontal: spacing.md },
  mealPillSelected: { borderColor: colors.primaryCTA, backgroundColor: colors.primaryCTA },
  mealPillText: { color: colors.text, fontSize: typography.caption, fontWeight: "800" },
  mealPillTextSelected: { color: colors.ctaText },
  modeSwitch: {
    minHeight: 48,
    borderRadius: radius.md,
    backgroundColor: colors.surfaceMuted,
    borderWidth: 1,
    borderColor: colors.border,
    padding: spacing.xs,
    flexDirection: "row",
    gap: spacing.xs,
  },
  modeButton: {
    flex: 1,
    minHeight: 38,
    borderRadius: radius.sm,
    alignItems: "center",
    justifyContent: "center",
    paddingHorizontal: spacing.sm,
  },
  modeButtonActive: {
    backgroundColor: colors.surface,
    borderWidth: 1,
    borderColor: colors.border,
  },
  modeText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  modeTextActive: {
    color: colors.primaryDark,
  },
  searchBox: {
    minHeight: 48,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surfaceMuted,
    paddingHorizontal: spacing.md,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
  },
  searchInput: {
    flex: 1,
    minHeight: 48,
    color: colors.text,
    fontSize: typography.body,
  },
  quickSuggestions: { gap: spacing.sm },
  quickSuggestionChips: { flexDirection: "row", flexWrap: "wrap", gap: spacing.sm },
  quickSuggestionChip: { minHeight: 40, justifyContent: "center", borderWidth: 1, borderColor: colors.border, borderRadius: radius.pill, backgroundColor: colors.primarySoft, paddingHorizontal: spacing.md },
  quickSuggestionText: { color: colors.primaryCTA, fontSize: typography.caption, fontWeight: "800" },
  sheetError: {
    color: colors.danger,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  results: {
    gap: spacing.sm,
  },
  inlineLoading: {
    minHeight: 72,
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.sm,
  },
  sheetEmpty: {
    color: colors.textMuted,
    fontSize: typography.body,
    textAlign: "center",
    paddingVertical: spacing.lg,
  },
  emptySearchCard: {
    borderRadius: radius.md,
    backgroundColor: colors.surfaceMuted,
    padding: spacing.md,
    gap: spacing.md,
  },
  resultRow: {
    minHeight: 62,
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
  pickText: {
    color: colors.primaryCTA,
    fontSize: typography.body,
    fontWeight: "900",
  },
  formCard: {
    gap: spacing.md,
  },
  selectedHeader: {
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surfaceMuted,
    padding: spacing.md,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
  },
  selectedText: {
    flex: 1,
  },
  selectedName: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  selectedMeta: {
    color: colors.textMuted,
    fontSize: typography.caption,
    marginTop: spacing.xs,
  },
  changeButton: {
    minHeight: 36,
    borderRadius: radius.pill,
    backgroundColor: colors.surface,
    borderWidth: 1,
    borderColor: colors.border,
    alignItems: "center",
    justifyContent: "center",
    paddingHorizontal: spacing.md,
  },
  changeText: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  quantityGroup: {
    gap: spacing.xs,
  },
  inlineInputs: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.md,
  },
  inlineInput: {
    minWidth: 140,
    flex: 1,
    gap: spacing.xs,
  },
  inputLabel: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  quantityInput: {
    minHeight: 48,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    color: colors.text,
    fontSize: typography.body,
    paddingHorizontal: spacing.md,
  },
  previewCard: {
    borderRadius: radius.md,
    backgroundColor: colors.surfaceMuted,
    padding: spacing.md,
    gap: spacing.xs,
  },
  previewTitle: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
    textTransform: "uppercase",
  },
  previewText: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "800",
  },
  confirmRoot: {
    flex: 1,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: "rgba(20, 35, 24, 0.42)",
    padding: spacing.xl,
  },
  confirmDialog: {
    width: "100%",
    maxWidth: 420,
    borderRadius: radius.lg,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    padding: spacing.xl,
    gap: spacing.md,
    alignItems: "center",
  },
  confirmIcon: {
    width: 48,
    height: 48,
    borderRadius: radius.pill,
    backgroundColor: colors.surface,
    alignItems: "center",
    justifyContent: "center",
  },
  confirmTitle: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
    textAlign: "center",
  },
  confirmText: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
    textAlign: "center",
  },
  confirmError: {
    color: colors.danger,
    fontSize: typography.caption,
    fontWeight: "700",
    textAlign: "center",
  },
  confirmActions: {
    width: "100%",
    flexDirection: "row",
    gap: spacing.md,
  },
  confirmButton: {
    flex: 1,
  },
});
