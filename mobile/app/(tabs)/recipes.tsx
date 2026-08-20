import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import {
  ActivityIndicator,
  Alert,
  Image,
  Modal,
  Pressable,
  RefreshControl,
  ScrollView,
  StyleSheet,
  Text,
  TextInput,
  View,
  useWindowDimensions,
} from "react-native";
import type { TFunction } from "i18next";
import * as ImagePicker from "expo-image-picker";
import type { ImagePickerAsset } from "expo-image-picker";
import { useFocusEffect, useRouter } from "expo-router";
import {
  ArrowLeft,
  Bookmark,
  BookOpen,
  Camera,
  Check,
  CheckCircle2,
  ChevronDown,
  ChevronUp,
  Clock,
  Flame,
  ImagePlus,
  Link,
  Pencil,
  Plus,
  Search,
  SlidersHorizontal,
  Sparkles,
  Upload,
  Users,
  X,
} from "lucide-react-native";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { colors, radius, spacing, typography } from "@/constants/theme";
import {
  createRecipe,
  generateRecipeFromName,
  generateRecipeFromUrl,
  getApiErrorMessage,
  getRecipeMicronutrients,
  identifyDishFromImage,
  localizeRecipeContent,
  optimizeRecipe,
  pinRecipe,
  updateRecipe,
} from "@/lib/api";
import { formatResetDate, getAIQuotaExhaustedDetail, isPremiumQuotaPlan } from "@/lib/quota";
import { getRecipeDisplayName, getRecipeTextForLocale, parseRecipeSteps, toggleExpandedRecipeStep } from "@/lib/recipe";
import { useFoodStore } from "@/stores/foodStore";
import { useUsageStore } from "@/stores/usageStore";
import { useSubscriptionStore } from "@/stores/subscriptionStore";
import type {
  AIQuotaExhaustedDetail,
  GeneratedRecipe,
  Recipe,
  RecipeCreatePayload,
  RecipeIngredient,
  RecipeNutritionReference,
  RecipeSource,
  SourceReliability,
  MicronutrientPanel,
} from "@/types/api";

type CreateTab = "url" | "image";
type ReviewMode = "create" | "edit";
type ImageFlowStatus = "idle" | "identifying" | "confirming" | "generating";

type RecipeDraft = {
  label: string;
  stored_label: string;
  original_name: string | null;
  localized_names: Record<string, string>;
  localized_recipe_texts: Record<string, string>;
  name_source: "AI" | "USER" | null;
  image_url: string | null;
  cook_time_minutes: number | null;
  servings: number;
  kcal: number;
  ingredients: RecipeIngredient[];
  recipe_text: string;
  note: string | null;
  source: RecipeSource;
  source_reliability: SourceReliability;
  pinned: boolean;
};

type ReviewState = {
  mode: ReviewMode;
  recipeId?: string;
  data: RecipeDraft;
};

type DishNameConfirmationState = {
  dishName: string;
  originalDishName: string;
  dishNameVi: string;
  dishNameEn: string;
  cuisine: string | null;
  alternatives: string[];
  imageUrl: string | null;
  nutritionReference: RecipeNutritionReference | null;
};

type IngredientSuggestionState = {
  dishName: string;
  suggestion: string;
  detail: string;
};

function sortRecipes(items: Recipe[]): Recipe[] {
  return [...items].sort((left, right) => {
    if (left.pinned !== right.pinned) {
      return Number(right.pinned) - Number(left.pinned);
    }
    return Date.parse(right.updated_at) - Date.parse(left.updated_at);
  });
}

function formatMeta(
  recipe: Pick<RecipeDraft, "cook_time_minutes" | "servings" | "kcal">,
  t: (key: string, options?: Record<string, unknown>) => string,
): string {
  const minutes = recipe.cook_time_minutes ?? 0;
  return t("recipes:meta.minutesPeopleKcal", {
    kcal: Math.round(recipe.kcal),
    minutes,
    servings: recipe.servings,
  });
}

function parseNumber(value: string): number {
  return Number(value.replace(",", "."));
}

function parseServingsValue(value: string, fallback: number): number {
  const number = parseNumber(value);
  return Number.isFinite(number) && number > 0 ? number : fallback;
}

function parseIngredientAmount(value?: string | null): number | null {
  const cleanValue = value?.trim().replace(",", ".");
  if (!cleanValue) {
    return null;
  }

  const fractionMatch = cleanValue.match(/^(\d+(?:\.\d+)?)\/(\d+(?:\.\d+)?)$/);
  if (fractionMatch) {
    const numerator = Number(fractionMatch[1]);
    const denominator = Number(fractionMatch[2]);
    return denominator ? numerator / denominator : null;
  }

  const mixedFractionMatch = cleanValue.match(/^(\d+(?:\.\d+)?)\s+(\d+(?:\.\d+)?)\/(\d+(?:\.\d+)?)$/);
  if (mixedFractionMatch) {
    const whole = Number(mixedFractionMatch[1]);
    const numerator = Number(mixedFractionMatch[2]);
    const denominator = Number(mixedFractionMatch[3]);
    return denominator ? whole + numerator / denominator : null;
  }

  if (!/^\d+(?:\.\d+)?$/.test(cleanValue)) {
    return null;
  }
  return Number(cleanValue);
}

function formatScaledNumber(value: number): string {
  if (Math.abs(value - Math.round(value)) < 0.01) {
    return String(Math.round(value));
  }
  return String(Number(value.toFixed(2))).replace(".", ",");
}

function ingredientName(ingredient: RecipeIngredient, fallbackLabel = "Nguyên liệu"): string {
  return ingredient.name?.trim() || ingredient.ingredient_text?.trim() || fallbackLabel;
}

function normalizeRecipeTextHeading(value: string): string {
  return value
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLowerCase();
}

function parseIngredientsFromRecipeText(recipeText: string): RecipeIngredient[] {
  const lines = recipeText.split(/\r?\n/);
  const ingredients: RecipeIngredient[] = [];
  let isInIngredients = false;
  let isOptionalSection = false;

  for (const rawLine of lines) {
    const line = rawLine.trim();
    const normalized = normalizeRecipeTextHeading(line);
    if (!line) {
      continue;
    }
    if (normalized.includes("nguyen lieu") || normalized.startsWith("ingredient")) {
      isInIngredients = true;
      isOptionalSection = normalized.includes("tuy chon") || normalized.includes("phu") || normalized.includes("optional");
      continue;
    }
    if (
      isInIngredients
      && (
        normalized.includes("cach nau")
        || normalized.includes("cach lam")
        || normalized.includes("thuc hien")
        || normalized.includes("huong dan")
        || normalized.startsWith("method")
        || normalized.startsWith("instruction")
        || normalized.startsWith("direction")
      )
    ) {
      break;
    }
    if (!isInIngredients) {
      continue;
    }

    const cleanLine = line
      .replace(/^[-•*]\s*/, "")
      .replace(/\s*\((tùy chọn|tuy chon|optional|nếu thích|neu thich)\)\s*$/i, "")
      .trim();
    if (!cleanLine) {
      continue;
    }

    const isOptional = /(tùy chọn|tuy chon|optional|nếu thích|neu thich|không bắt buộc|khong bat buoc)/i.test(line);
    const match = cleanLine.match(
      /^(\d+(?:[.,]\d+)?(?:\s+\d+\/\d+)?|\d+\/\d+)\s*(muỗng cà phê|muong ca phe|muỗng canh|muong canh|thìa cà phê|thia ca phe|thìa canh|thia canh|gram|g|kg|ml|l|quả|qua|trái|trai|củ|cu|tép|tep|nắm|nam|bó|bo|chén|chen|bát|bat|miếng|mieng|lát|lat)?\s+(.+)$/i
    );

    ingredients.push({
      name: match?.[3]?.trim() || cleanLine,
      amount: match?.[1]?.trim() || null,
      unit: match?.[2]?.trim() || null,
      is_required: !(isOptionalSection || isOptional),
    });
  }

  return ingredients;
}

function formatIngredientAmount(
  ingredient: RecipeIngredient,
  baseServings: number,
  currentServings: number
): string {
  const amount = ingredient.amount?.trim();
  const unit = ingredient.unit?.trim();
  if (!amount && !unit) {
    return "";
  }

  const number = parseIngredientAmount(amount);
  const scaleFactor = baseServings > 0 ? currentServings / baseServings : 1;
  const scaledAmount = number === null ? amount : formatScaledNumber(number * scaleFactor);
  const compactUnit = unit && ["g", "kg", "ml", "l"].includes(unit.toLowerCase());
  return [scaledAmount, unit].filter(Boolean).join(compactUnit ? "" : " ");
}

function scaledIngredientAmountValue(
  ingredient: RecipeIngredient,
  baseServings: number,
  currentServings: number
): string | null {
  const amount = ingredient.amount?.trim();
  if (!amount) {
    return null;
  }

  const number = parseIngredientAmount(amount);
  if (number === null) {
    return amount;
  }

  const scaleFactor = baseServings > 0 ? currentServings / baseServings : 1;
  return formatScaledNumber(number * scaleFactor);
}

function scaleIngredientForServings(
  ingredient: RecipeIngredient,
  baseServings: number,
  currentServings: number
): RecipeIngredient {
  return {
    name: ingredientName(ingredient),
    amount: scaledIngredientAmountValue(ingredient, baseServings, currentServings),
    unit: ingredient.unit?.trim() || null,
    is_required: ingredient.is_required !== false,
  };
}

function groupRecipeIngredients(ingredients: RecipeIngredient[]) {
  const cleanIngredients = ingredients.filter((ingredient) => ingredientName(ingredient));
  return {
    required: cleanIngredients.filter((ingredient) => ingredient.is_required !== false),
    optional: cleanIngredients.filter((ingredient) => ingredient.is_required === false),
  };
}

function formatIngredientLine(ingredient: RecipeIngredient): string {
  const amount = ingredient.amount?.trim();
  const unit = ingredient.unit?.trim();
  const name = ingredientName(ingredient);
  const compactUnit = unit && ["g", "kg", "ml", "l"].includes(unit.toLowerCase());
  const quantity = [amount, unit].filter(Boolean).join(compactUnit ? "" : " ");
  return `• ${[quantity, name].filter(Boolean).join(" ")}`;
}

function extractCookingSection(recipeText: string): string {
  const lines = recipeText.split(/\r?\n/);
  const startIndex = lines.findIndex((line) => {
    const normalized = normalizeRecipeTextHeading(line);
    return (
      normalized.includes("cach nau")
      || normalized.includes("cach lam")
      || normalized.includes("thuc hien")
      || normalized.includes("huong dan")
    );
  });

  if (startIndex < 0) {
    return recipeText.trim();
  }

  return lines.slice(startIndex).join("\n").trim();
}

function formatRecipeTextWithStructuredIngredients(recipeText: string, ingredients: RecipeIngredient[]): string {
  const grouped = groupRecipeIngredients(ingredients);
  if (!grouped.required.length && !grouped.optional.length) {
    return recipeText;
  }

  const ingredientLines = [
    "NGUYÊN LIỆU CHÍNH:",
    ...grouped.required.map(formatIngredientLine),
  ];
  if (grouped.optional.length) {
    ingredientLines.push("", "NGUYÊN LIỆU TÙY CHỌN:", ...grouped.optional.map(formatIngredientLine));
  }

  const cookingSection = extractCookingSection(recipeText);
  return [ingredientLines.join("\n"), cookingSection].filter(Boolean).join("\n\n");
}

function normalizeOptimizedKcal(kcal: number, servings: number): number {
  if (servings > 1 && kcal > 1200) {
    const perServing = kcal / servings;
    if (perServing >= 80 && perServing <= 1200) {
      return perServing;
    }
  }
  return kcal;
}

function recipeReferenceMatchesDish(dishName: string, referenceDishName: string): boolean {
  const cleanDishName = dishName.trim().toLowerCase();
  const cleanReferenceDishName = referenceDishName.trim().toLowerCase();
  return Boolean(
    cleanDishName
    && cleanReferenceDishName
    && (
      cleanDishName === cleanReferenceDishName
      || cleanDishName.includes(cleanReferenceDishName)
      || cleanReferenceDishName.includes(cleanDishName)
    )
  );
}

function getDefaultSourceReliability(source: RecipeSource): SourceReliability {
  return source === "image" ? "low" : "medium";
}

function getSourceBadge(
  recipe: Pick<RecipeDraft, "source" | "source_reliability">,
  t: (key: string) => string,
) {
  if (recipe.source === "image") {
    if (recipe.source_reliability === "high") {
      return {
        label: t("recipes:sourceBadge.imageHigh.label"),
        message: t("recipes:sourceBadge.imageHigh.message"),
        style: styles.sourceBadgeHigh,
      };
    }

    return {
      label: t("recipes:sourceBadge.imageLow.label"),
      message: t("recipes:sourceBadge.imageLow.message"),
      style: styles.sourceBadgeWarning,
    };
  }

  if (recipe.source_reliability === "high") {
    return {
      label: t("recipes:sourceBadge.sourceHigh.label"),
      message: t("recipes:sourceBadge.sourceHigh.message"),
      style: styles.sourceBadgeHigh,
    };
  }

  if (recipe.source_reliability === "medium") {
    return {
      label: t("recipes:sourceBadge.sourceMedium.label"),
      message: t("recipes:sourceBadge.sourceMedium.message"),
      style: styles.sourceBadgeMedium,
    };
  }

  return {
    label: t("recipes:sourceBadge.videoLow.label"),
    message: t("recipes:sourceBadge.videoLow.message"),
    style: styles.sourceBadgeWarning,
  };
}

function getRecord(value: unknown): Record<string, unknown> | null {
  return value && typeof value === "object" && !Array.isArray(value)
    ? value as Record<string, unknown>
    : null;
}

function getErrorData(error: unknown): unknown {
  const record = getRecord(error);
  const response = getRecord(record?.response);
  return response?.data;
}

function getIngredientSuggestion(error: unknown, fallbackDetail: string): IngredientSuggestionState | null {
  const data = getRecord(getErrorData(error));
  const detailValue = data?.detail;
  const payload = getRecord(detailValue) ?? data;
  const dishName = typeof payload?.dish_name === "string" ? payload.dish_name.trim() : "";
  const suggestion = typeof payload?.suggestion === "string" ? payload.suggestion.trim() : "";
  const detail = typeof payload?.detail === "string" ? payload.detail.trim() : "";

  if (!dishName || !suggestion) {
    return null;
  }

  return {
    dishName,
    suggestion,
    detail: detail || fallbackDetail,
  };
}

function showQuotaExhaustedAlert(
  detail: AIQuotaExhaustedDetail,
  t: TFunction,
  locale: string,
  onViewPlans: () => void,
): void {
  const premium = isPremiumQuotaPlan(detail.plan);
  const feature = t(`recipes:quotaExhausted.features.${detail.feature}`);
  const resetDate = formatResetDate(detail.reset_at, locale);
  const message = [
    t(
      premium
        ? "recipes:quotaExhausted.premiumDescription"
        : "recipes:quotaExhausted.freeDescription",
      { feature },
    ),
    t("recipes:quotaExhausted.remaining", {
      limit: detail.limit,
      remaining: detail.remaining,
    }),
    resetDate ? t("recipes:quotaExhausted.resetsOn", { date: resetDate }) : null,
    t("recipes:quotaExhausted.manualHint"),
  ]
    .filter((part): part is string => Boolean(part))
    .join("\n\n");

  Alert.alert(
    t("recipes:quotaExhausted.title"),
    message,
    premium
      ? [{ text: t("common:actions.close") }]
      : [
          { text: t("common:actions.later") },
          { onPress: onViewPlans, text: t("recipes:quotaExhausted.viewPremium") },
        ],
  );
}

async function readAssetAsDataUrl(asset: ImagePickerAsset): Promise<string | null> {
  try {
    const response = await fetch(asset.uri);
    const blob = await response.blob();
    return await new Promise<string | null>((resolve) => {
      const reader = new FileReader();
      reader.onloadend = () => {
        const result = reader.result;
        resolve(typeof result === "string" ? result : null);
      };
      reader.onerror = () => resolve(null);
      reader.readAsDataURL(blob);
    });
  } catch {
    return null;
  }
}

function toDraftFromGenerated(recipe: GeneratedRecipe, source: RecipeSource, locale: string): RecipeDraft {
  return {
    label: recipe.label,
    stored_label: recipe.label,
    original_name: recipe.original_name ?? recipe.label,
    localized_names: recipe.localized_names ?? {},
    localized_recipe_texts: { [locale]: recipe.recipe_text },
    name_source: recipe.name_source ?? "AI",
    image_url: recipe.image_url,
    cook_time_minutes: recipe.cook_time_minutes,
    servings: recipe.servings || 1,
    kcal: recipe.kcal,
    ingredients: recipe.ingredients ?? [],
    recipe_text: recipe.recipe_text,
    note: null,
    source,
    source_reliability: recipe.source_reliability ?? getDefaultSourceReliability(source),
    pinned: false,
  };
}

function toDraftFromRecipe(recipe: Recipe, locale: string): RecipeDraft {
  return {
    label: getRecipeDisplayName(recipe, locale),
    stored_label: recipe.label,
    original_name: recipe.original_name,
    localized_names: recipe.localized_names ?? {},
    localized_recipe_texts: recipe.localized_recipe_texts ?? {},
    name_source: recipe.name_source,
    image_url: recipe.image_url,
    cook_time_minutes: recipe.cook_time_minutes,
    servings: recipe.servings,
    kcal: recipe.kcal,
    ingredients: parseIngredientsFromRecipeText(recipe.recipe_text),
    recipe_text: getRecipeTextForLocale(recipe, locale),
    note: recipe.note,
    source: recipe.source,
    source_reliability: getDefaultSourceReliability(recipe.source),
    pinned: recipe.pinned,
  };
}

export default function RecipesScreen() {
  const { i18n, t } = useTranslation(["common", "recipes"]);
  const router = useRouter();
  const { width } = useWindowDimensions();
  const { recipes: storeRecipes, fetchRecipes, isLoading, error: storeError } = useFoodStore();
  const refreshUsage = useUsageStore((state) => state.refreshUsage);
  const [recipes, setRecipes] = useState<Recipe[]>([]);
  const [query, setQuery] = useState("");
  const [screenError, setScreenError] = useState<string | null>(null);
  const [isCreateOpen, setIsCreateOpen] = useState(false);
  const [activeTab, setActiveTab] = useState<CreateTab>("url");
  const [url, setUrl] = useState("");
  const [urlError, setUrlError] = useState<string | null>(null);
  const [imageError, setImageError] = useState<string | null>(null);
  const [isGeneratingUrl, setIsGeneratingUrl] = useState(false);
  const [imageStatus, setImageStatus] = useState<ImageFlowStatus>("idle");
  const [selectedImage, setSelectedImage] = useState<ImagePickerAsset | null>(null);
  const [selectedImageDataUrl, setSelectedImageDataUrl] = useState<string | null>(null);
  const [nameConfirmation, setNameConfirmation] = useState<DishNameConfirmationState | null>(null);
  const [ingredientSuggestion, setIngredientSuggestion] = useState<IngredientSuggestionState | null>(null);
  const [review, setReview] = useState<ReviewState | null>(null);
  const language = (i18n.resolvedLanguage ?? i18n.language ?? "vi").slice(0, 2);

  const columns = width >= 900 ? 3 : 2;
  const contentWidth = Math.max(width - spacing.xl * 2, 280);
  const cardWidth = Math.floor((contentWidth - spacing.md * (columns - 1)) / columns);

  const load = useCallback(async () => {
    try {
      setScreenError(null);
      await fetchRecipes(query || undefined, language);
    } catch {
      // foodStore keeps the API error for inline rendering.
    }
  }, [fetchRecipes, language, query]);

  useEffect(() => {
    setRecipes(sortRecipes(storeRecipes));
  }, [storeRecipes]);

  useFocusEffect(
    useCallback(() => {
      void load();
    }, [load])
  );

  const displayedRecipes = useMemo(() => sortRecipes(recipes), [recipes]);

  function handleQuotaExhausted(error: unknown): boolean {
    const detail = getAIQuotaExhaustedDetail(error);
    if (!detail) {
      return false;
    }

    void refreshUsage({ silent: true });
    showQuotaExhaustedAlert(
      detail,
      t,
      i18n.resolvedLanguage ?? i18n.language ?? "vi",
      () => router.push("/paywall"),
    );
    return true;
  }

  async function handleGenerateFromUrl() {
    const nextUrl = url.trim();
    if (!nextUrl) {
      setUrlError(t("recipes:errors.missingUrl"));
      return;
    }

    setIsGeneratingUrl(true);
    setUrlError(null);
    try {
      const generated = await generateRecipeFromUrl(nextUrl);
      void refreshUsage({ silent: true });
      setReview({ mode: "create", data: toDraftFromGenerated(generated, "url", language) });
    } catch (generateError) {
      if (handleQuotaExhausted(generateError)) {
        return;
      }
      setUrlError(getApiErrorMessage(generateError));
    } finally {
      setIsGeneratingUrl(false);
    }
  }

  async function captureAsset(asset: ImagePickerAsset | null) {
    setSelectedImage(asset);
    if (!asset) {
      setSelectedImageDataUrl(null);
      return;
    }
    const dataUrl = await readAssetAsDataUrl(asset);
    setSelectedImageDataUrl(dataUrl ?? asset.uri);
  }

  async function pickImage() {
    setImageError(null);
    const result = await ImagePicker.launchImageLibraryAsync({
      mediaTypes: ImagePicker.MediaTypeOptions.Images,
      quality: 0.85,
    });
    if (!result.canceled) {
      await captureAsset(result.assets[0] ?? null);
    }
  }

  async function takePhoto() {
    setImageError(null);
    const permission = await ImagePicker.requestCameraPermissionsAsync();
    if (!permission.granted) {
      setImageError(t("recipes:errors.cameraPermission"));
      return;
    }

    const result = await ImagePicker.launchCameraAsync({
      mediaTypes: ImagePicker.MediaTypeOptions.Images,
      quality: 0.85,
    });
    if (!result.canceled) {
      await captureAsset(result.assets[0] ?? null);
    }
  }

  async function handleGenerateFromImage() {
    if (!selectedImage) {
      return;
    }

    setImageStatus("identifying");
    setImageError(null);
    setNameConfirmation(null);
    setIngredientSuggestion(null);
    try {
      const identified = await identifyDishFromImage(selectedImage);
      void refreshUsage({ silent: true });
      const coverImageUrl = selectedImageDataUrl ?? identified.image_data_url ?? selectedImage.uri;
      setNameConfirmation({
        dishName: identified.dish_name,
        originalDishName: identified.dish_name,
        dishNameVi: identified.dish_name_vi,
        dishNameEn: identified.dish_name_en,
        cuisine: identified.cuisine,
        alternatives: identified.alternatives ?? [],
        imageUrl: coverImageUrl,
        nutritionReference: identified.nutrition_reference ?? null,
      });
      setImageStatus("confirming");
    } catch (generateError) {
      if (handleQuotaExhausted(generateError)) {
        return;
      }
      const ingredient = getIngredientSuggestion(generateError, t("recipes:ingredientSuggestion.detailFallback"));
      if (ingredient) {
        setIngredientSuggestion(ingredient);
      } else {
        setImageError(getApiErrorMessage(generateError));
      }
    } finally {
      setImageStatus((current) => (current === "confirming" ? current : "idle"));
    }
  }

  async function handleGenerateFromName(
    dishName: string,
    coverImageUrl?: string | null,
    cuisine?: string | null,
    nutritionReference?: RecipeNutritionReference | null,
    localizedNames?: { vi?: string | null; en?: string | null },
  ) {
    const cleanDishName = dishName.trim();
    if (!cleanDishName) {
      return;
    }

    setImageStatus("generating");
    setImageError(null);
    try {
      const generated = await generateRecipeFromName(
        cleanDishName,
        cuisine,
        nutritionReference,
        localizedNames,
      );
      void refreshUsage({ silent: true });
      const imageRecipe = coverImageUrl ? { ...generated, image_url: coverImageUrl } : generated;
      setNameConfirmation(null);
      setIngredientSuggestion(null);
      setReview({ mode: "create", data: toDraftFromGenerated(imageRecipe, "image", language) });
    } catch (generateError) {
      if (handleQuotaExhausted(generateError)) {
        return;
      }
      setImageError(getApiErrorMessage(generateError));
    } finally {
      setImageStatus("idle");
    }
  }

  function handleConfirmDishNameChange(dishName: string) {
    setNameConfirmation((current) => (current ? { ...current, dishName } : current));
  }

  function handleOpenEdit(recipe: Recipe) {
    const locale = language === "en" ? "en" : "vi";
    setReview({
      mode: "edit",
      recipeId: recipe.id,
      data: toDraftFromRecipe(recipe, locale),
    });
  }

  const handleLocalizedContent = useCallback((recipeId: string, locale: string, recipeText: string) => {
    setRecipes((current) => current.map((recipe) => recipe.id === recipeId
      ? {
          ...recipe,
          localized_recipe_texts: {
            ...(recipe.localized_recipe_texts ?? {}),
            [locale]: recipeText,
          },
        }
      : recipe));
  }, []);

  async function handleTogglePin(recipe: Recipe) {
    const nextPinned = !recipe.pinned;
    const previous = recipes;
    setRecipes((current) =>
      sortRecipes(current.map((item) => (item.id === recipe.id ? { ...item, pinned: nextPinned } : item)))
    );
    setScreenError(null);
    try {
      const updated = await pinRecipe(recipe.id, nextPinned);
      setRecipes((current) => sortRecipes(current.map((item) => (item.id === recipe.id ? updated : item))));
    } catch (pinError) {
      setRecipes(previous);
      setScreenError(getApiErrorMessage(pinError));
    }
  }

  function handleSaved(saved: Recipe, mode: ReviewMode) {
    setRecipes((current) => {
      if (mode === "create") {
        return sortRecipes([saved, ...current]);
      }
      return sortRecipes(current.map((recipe) => (recipe.id === saved.id ? saved : recipe)));
    });
    setReview(null);
    setNameConfirmation(null);
    setIngredientSuggestion(null);
    setImageStatus("idle");
    setIsCreateOpen(false);
    setUrl("");
    setImageError(null);
    setSelectedImage(null);
    setSelectedImageDataUrl(null);
  }

  return (
    <>
      <ScrollView
        contentContainerStyle={styles.content}
        keyboardShouldPersistTaps="handled"
        refreshControl={<RefreshControl refreshing={isLoading} onRefresh={load} />}
      >
        {isCreateOpen ? (
          <>
            <View style={styles.createHeader}>
              <Pressable accessibilityRole="button" onPress={() => setIsCreateOpen(false)} style={styles.backButton}>
                <ArrowLeft color={colors.text} size={26} />
              </Pressable>
              <Text style={styles.createTitle}>{t("recipes:actions.create")}</Text>
              <View style={styles.headerSpacer} />
            </View>
            <View style={styles.createPanel}>
            <View style={styles.tabs}>
              <Pressable
                accessibilityRole="button"
                onPress={() => setActiveTab("url")}
                style={[styles.tab, activeTab === "url" ? styles.tabActive : null]}
              >
                <Link color={activeTab === "url" ? colors.primaryCTA : colors.text} size={16} />
                <Text style={[styles.tabText, activeTab === "url" ? styles.tabTextActive : null]}>
                  {t("recipes:create.tabs.url")}
                </Text>
              </Pressable>
              <Pressable
                accessibilityRole="button"
                onPress={() => setActiveTab("image")}
                style={[styles.tab, activeTab === "image" ? styles.tabActive : null]}
              >
                <ImagePlus color={activeTab === "image" ? colors.primaryCTA : colors.text} size={16} />
                <Text style={[styles.tabText, activeTab === "image" ? styles.tabTextActive : null]}>
                  {t("recipes:create.tabs.image")}
                </Text>
              </Pressable>
            </View>

            {activeTab === "url" ? (
              <View style={styles.panelBody}>
                <Text style={styles.createSectionTitle}>{t("recipes:create.urlLabel")}</Text>
                <View style={[styles.urlInputWrap, urlError ? styles.inputError : null]}>
                  <Link color={colors.textMuted} size={20} />
                  <TextInput autoCapitalize="none" keyboardType="url" onChangeText={setUrl} placeholder={t("recipes:create.urlPlaceholder")} placeholderTextColor={colors.textMuted} style={styles.urlInput} value={url} />
                </View>
                {urlError ? <Text style={styles.error}>{urlError}</Text> : null}
                <Pressable
                  accessibilityRole="button"
                  disabled={isGeneratingUrl}
                  onPress={handleGenerateFromUrl}
                  style={[styles.fullAction, isGeneratingUrl ? styles.disabled : null]}
                >
                  {isGeneratingUrl ? (
                    <>
                      <ActivityIndicator color={colors.ctaText} />
                      <Text style={styles.fullActionText}>{t("recipes:create.generating")}</Text>
                    </>
                  ) : (
                    <><Sparkles color={colors.ctaText} size={18} /><Text style={styles.fullActionText}>{t("recipes:create.generate")}</Text></>
                  )}
                </Pressable>
                <View style={styles.aiInfoBox}>
                  <Sparkles color={colors.accentLavender} size={22} />
                  <Text style={styles.aiInfoText}>{i18n.resolvedLanguage?.startsWith("en") ? "AI analyzes the source and extracts ingredients, steps and calories for you." : "AI sẽ tự động phân tích đường dẫn và trích xuất nguyên liệu, các bước cùng lượng calo cho bạn."}</Text>
                </View>
              </View>
            ) : (
              <View style={styles.panelBody}>
                <Text style={styles.inputLabel}>{t("recipes:create.imageLabel")}</Text>
                <Pressable
                  accessibilityRole="button"
                  onPress={pickImage}
                  style={styles.uploadBox}
                >
                  {selectedImage ? (
                    <>
                      <Image source={{ uri: selectedImage.uri }} style={styles.uploadPreview} />
                      <View style={styles.uploadOverlay}>
                        <Text style={styles.uploadOverlayText}>{t("recipes:create.changeImage")}</Text>
                      </View>
                    </>
                  ) : (
                    <>
                      <Upload color={colors.primary} size={24} />
                      <Text style={styles.uploadText}>{t("recipes:create.uploadHint")}</Text>
                    </>
                  )}
                </Pressable>
                <View style={styles.imageActions}>
                  <Button icon={<Camera color={colors.text} size={16} />} onPress={takePhoto} title={t("recipes:create.takePhoto")} variant="secondary" />
                  <Button icon={<Upload color={colors.text} size={16} />} onPress={pickImage} title={t("recipes:create.uploadImage")} variant="secondary" />
                </View>
                {imageError ? <Text style={styles.error}>{imageError}</Text> : null}
                <Pressable
                  accessibilityRole="button"
                  disabled={!selectedImage || imageStatus === "identifying" || imageStatus === "generating"}
                  onPress={handleGenerateFromImage}
                  style={[
                    styles.fullAction,
                    (!selectedImage || imageStatus === "identifying" || imageStatus === "generating") ? styles.disabled : null,
                  ]}
                >
                  {imageStatus === "identifying" || imageStatus === "generating" ? (
                    <>
                      <ActivityIndicator color={colors.ctaText} />
                      <Text style={styles.fullActionText}>
                        {imageStatus === "generating"
                          ? t("recipes:create.generatingFromDb")
                          : t("recipes:create.identifying")}
                      </Text>
                    </>
                  ) : (
                    <Text style={styles.fullActionText}>{t("recipes:create.scanNow")}</Text>
                  )}
                </Pressable>
              </View>
            )}
            </View>
            <View style={styles.currentListDivider}>
              <View style={styles.dividerLine} /><Text style={styles.dividerText}>{i18n.resolvedLanguage?.startsWith("en") ? "CURRENT LIST" : "DANH SÁCH HIỆN TẠI"}</Text><View style={styles.dividerLine} />
            </View>
            {!displayedRecipes.length ? (
              <View style={styles.createEmptyState}>
                <View style={styles.emptyIllustration}><Sparkles color={colors.accentLavender} size={52} /></View>
                <Text style={styles.emptyTitle}>{t("recipes:saved.emptyTitle")}</Text>
                <Text style={styles.emptyText}>{t("recipes:saved.emptyText")}</Text>
              </View>
            ) : null}
          </>
        ) : (
          <>
            <Text style={styles.pageTitle}>{t("recipes:title")}</Text>
            <View style={styles.searchBox}>
              <Search color={colors.textMuted} size={22} />
              <TextInput autoCapitalize="none" onChangeText={setQuery} onSubmitEditing={load} placeholder={t("recipes:searchPlaceholder")} placeholderTextColor={colors.textMuted} style={styles.searchInput} value={query} />
            </View>
            {screenError || storeError ? <Text style={styles.error}>{screenError || storeError}</Text> : null}
            <View style={styles.sectionHeader}>
              <Text style={styles.sectionTitle}>{t("recipes:saved.title")}</Text>
              {isLoading ? <ActivityIndicator color={colors.primary} /> : null}
            </View>
            <View style={styles.grid}>
              {displayedRecipes.length ? displayedRecipes.map((recipe) => (
                <View key={recipe.id} style={styles.recipeCard}>
                  <Pressable accessibilityRole="button" accessibilityLabel={t("recipes:accessibility.openRecipe", { name: getRecipeDisplayName(recipe, language) })} onPress={() => handleOpenEdit(recipe)} style={styles.cardTapTarget}>
                    {recipe.image_url ? <Image source={{ uri: recipe.image_url }} style={styles.cardImage} /> : <View style={styles.cardImageFallback}><ImagePlus color={colors.primary} size={42} /></View>}
                    <View style={styles.cardText}>
                      <Text numberOfLines={2} style={styles.cardTitle}>{getRecipeDisplayName(recipe, language)}</Text>
                      <View style={styles.cardMetaRow}>
                        <View style={styles.cardMetaItem}><Clock color={colors.textMuted} size={15} /><Text style={styles.cardMeta}>{recipe.cook_time_minutes ?? 0} {t("recipes:review.minutes")}</Text></View>
                        <View style={styles.cardMetaItem}><Users color={colors.textMuted} size={15} /><Text style={styles.cardMeta}>{recipe.servings}</Text></View>
                        <View style={[styles.cardMetaItem, styles.cardCaloriesItem]}><Flame color={colors.primaryCTA} size={15} /><Text style={styles.cardCalories}>{Math.round(recipe.kcal)} kcal</Text></View>
                      </View>
                    </View>
                  </Pressable>
                  <Pressable accessibilityRole="button" accessibilityLabel={recipe.pinned ? t("recipes:accessibility.unpin") : t("recipes:accessibility.pin")} onPress={() => handleTogglePin(recipe)} style={styles.pinButton}>
                    <Bookmark color={colors.primaryCTA} fill={recipe.pinned ? colors.primaryCTA : "transparent"} size={22} />
                  </Pressable>
                </View>
              )) : !isLoading ? (
                <View style={styles.emptyState}><Text style={styles.emptyTitle}>{t("recipes:saved.emptyTitle")}</Text><Text style={styles.emptyText}>{t("recipes:saved.emptyText")}</Text></View>
              ) : null}
            </View>
            <Pressable accessibilityRole="button" onPress={() => setIsCreateOpen(true)} style={styles.fab}><Plus color={colors.ctaText} size={30} /></Pressable>
          </>
        )}
      </ScrollView>

      {nameConfirmation ? (
        <DishNameConfirmModal
          data={nameConfirmation}
          error={imageError}
          isLoading={imageStatus === "generating"}
          onChangeDishName={handleConfirmDishNameChange}
          onClose={() => {
            if (imageStatus !== "generating") {
              setNameConfirmation(null);
              setImageStatus("idle");
            }
          }}
          onConfirm={() => {
            const nutritionReference = nameConfirmation.nutritionReference
              && recipeReferenceMatchesDish(nameConfirmation.dishName, nameConfirmation.originalDishName)
              ? nameConfirmation.nutritionReference
              : null;
            void handleGenerateFromName(
              nameConfirmation.dishName,
              nameConfirmation.imageUrl,
              nameConfirmation.cuisine,
              nutritionReference,
              nameConfirmation.dishName === nameConfirmation.originalDishName
                ? { vi: nameConfirmation.dishNameVi, en: nameConfirmation.dishNameEn }
                : language === "en"
                ? { en: nameConfirmation.dishName }
                : { vi: nameConfirmation.dishName },
            );
          }}
        />
      ) : null}

      {ingredientSuggestion ? (
        <IngredientSuggestionModal
          data={ingredientSuggestion}
          isLoading={imageStatus === "generating"}
          onClose={() => {
            if (imageStatus !== "generating") {
              setIngredientSuggestion(null);
            }
          }}
          onConfirm={() =>
            handleGenerateFromName(
              ingredientSuggestion.dishName,
              selectedImageDataUrl ?? selectedImage?.uri ?? null,
            )
          }
        />
      ) : null}

      {review ? (
        <RecipeReviewModal
          data={review.data}
          mode={review.mode}
          onClose={() => setReview(null)}
          onLocalized={handleLocalizedContent}
          onSaved={handleSaved}
          recipeId={review.recipeId}
        />
      ) : null}
    </>
  );
}

function DishNameConfirmModal({
  data,
  error,
  isLoading,
  onChangeDishName,
  onClose,
  onConfirm,
}: {
  data: DishNameConfirmationState;
  error: string | null;
  isLoading: boolean;
  onChangeDishName: (dishName: string) => void;
  onClose: () => void;
  onConfirm: () => void;
}) {
  const { t } = useTranslation(["common", "recipes"]);

  return (
    <Modal animationType="fade" onRequestClose={onClose} transparent visible>
      <View style={styles.modalRoot}>
        <Pressable disabled={isLoading} onPress={onClose} style={StyleSheet.absoluteFillObject} />
        <View style={styles.modalSheet}>
          <View style={styles.modalHeader}>
            <Text style={styles.modalTitle}>{t("recipes:confirmDish.title")}</Text>
            <Pressable accessibilityRole="button" disabled={isLoading} onPress={onClose} style={styles.closeButton}>
              <X color={colors.text} size={18} />
            </Pressable>
          </View>

          <ScrollView contentContainerStyle={styles.modalContent} keyboardShouldPersistTaps="handled">
            {data.imageUrl ? (
              <View style={styles.confirmHero}>
                <Image source={{ uri: data.imageUrl }} style={styles.confirmImage} />
                <View style={styles.confirmAiBadge}><Sparkles color={colors.lavenderText} size={14} /><Text style={styles.confirmAiBadgeText}>AI {t("recipes:create.identifying")}</Text></View>
              </View>
            ) : null}
            <View style={styles.confirmBox}>
              <Text style={styles.confirmMainPrompt}>{t("recipes:confirmDish.prompt")}</Text>
              <Text style={styles.confirmPrompt}>{t("recipes:confirmDish.placeholder")}</Text>
            </View>
            <View style={styles.confirmInputWrap}>
              <TextInput
                autoFocus
                onChangeText={onChangeDishName}
                onSubmitEditing={onConfirm}
                placeholder={t("recipes:confirmDish.placeholder")}
                placeholderTextColor={colors.textMuted}
                style={[styles.textInput, styles.confirmNameInput]}
                value={data.dishName}
              />
              <Pencil color={colors.textMuted} size={20} />
            </View>

            {data.alternatives.length ? (
              <View style={styles.alternativeBlock}>
                <Text style={styles.alternativeLabel}>{t("recipes:confirmDish.alternatives")}</Text>
                <View style={styles.alternativeList}>
                  {data.alternatives.map((alternative) => (
                    <Pressable
                      accessibilityRole="button"
                      disabled={isLoading}
                      key={alternative}
                      onPress={() => onChangeDishName(alternative)}
                      style={styles.alternativeChip}
                    >
                      <Text style={styles.alternativeText}>{alternative}</Text>
                    </Pressable>
                  ))}
                </View>
              </View>
            ) : null}

            <Button
              loading={isLoading}
              onPress={onConfirm}
              title={`\u2728 ${t("recipes:create.generate")}`}
            />

            {error ? <Text style={styles.error}>{error}</Text> : null}
          </ScrollView>
        </View>
      </View>
    </Modal>
  );
}

function IngredientSuggestionModal({
  data,
  isLoading,
  onClose,
  onConfirm,
}: {
  data: IngredientSuggestionState;
  isLoading: boolean;
  onClose: () => void;
  onConfirm: () => void;
}) {
  const { t } = useTranslation(["common", "recipes"]);

  return (
    <Modal animationType="fade" onRequestClose={onClose} transparent visible>
      <View style={styles.modalRoot}>
        <Pressable disabled={isLoading} onPress={onClose} style={StyleSheet.absoluteFillObject} />
        <View style={styles.modalSheet}>
          <View style={styles.modalHeader}>
            <Text style={styles.modalTitle}>{t("recipes:ingredientSuggestion.title")}</Text>
            <Pressable accessibilityRole="button" disabled={isLoading} onPress={onClose} style={styles.closeButton}>
              <X color={colors.text} size={18} />
            </Pressable>
          </View>

          <View style={styles.modalContent}>
            <View style={styles.confirmBox}>
              <Text style={styles.confirmPrompt}>{data.detail}</Text>
              <Text style={styles.confirmDishName}>{data.suggestion}</Text>
            </View>
            <Button
              icon={<Check color={colors.ctaText} size={18} />}
              loading={isLoading}
              onPress={onConfirm}
              title={t("recipes:ingredientSuggestion.findRecipe")}
            />
            <Button disabled={isLoading} onPress={onClose} title={t("common:actions.cancel")} variant="secondary" />
          </View>
        </View>
      </View>
    </Modal>
  );
}

function RecipeReviewModal({
  data,
  mode,
  recipeId,
  onClose,
  onLocalized,
  onSaved,
}: {
  data: RecipeDraft;
  mode: ReviewMode;
  recipeId?: string;
  onClose: () => void;
  onLocalized: (recipeId: string, locale: string, recipeText: string) => void;
  onSaved: (recipe: Recipe, mode: ReviewMode) => void;
}) {
  const { i18n, t } = useTranslation(["common", "recipes"]);
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const refreshUsage = useUsageStore((state) => state.refreshUsage);
  const isPremium = useSubscriptionStore((state) => state.isPremium || state.backendEntitled);
  const [label, setLabel] = useState(data.label);
  const [imageUrl, setImageUrl] = useState(data.image_url ?? "");
  const [cookTime, setCookTime] = useState(data.cook_time_minutes ? String(data.cook_time_minutes) : "");
  const [servings, setServings] = useState(String(data.servings));
  const [kcal, setKcal] = useState(String(Math.round(data.kcal)));
  const [recipeText, setRecipeText] = useState(data.recipe_text);
  const [reviewIngredients, setReviewIngredients] = useState<RecipeIngredient[]>(data.ingredients);
  const [ingredientBaseServings, setIngredientBaseServings] = useState(data.servings);
  const [note, setNote] = useState(data.note ?? "");
  const [changes, setChanges] = useState<string[]>([]);
  const [error, setError] = useState<string | null>(null);
  const [optimizeError, setOptimizeError] = useState<string | null>(null);
  const [isSaving, setIsSaving] = useState(false);
  const [isOptimizing, setIsOptimizing] = useState(false);
  const [expandedStepId, setExpandedStepId] = useState<string | null>(null);
  const isOptimizingRef = useRef(false);
  const [sourceInfo, setSourceInfo] = useState<string | null>(null);
  const [micronutrients, setMicronutrients] = useState<MicronutrientPanel | null>(null);
  const [isLocalizing, setIsLocalizing] = useState(false);
  const [localizationError, setLocalizationError] = useState(false);
  const sourceBadge = getSourceBadge(data, t);
  const currentServingsValue = parseServingsValue(servings, data.servings);

  useEffect(() => {
    if (!isPremium || !recipeId) {
      setMicronutrients(null);
      return;
    }
    void getRecipeMicronutrients(recipeId).then(setMicronutrients).catch(() => setMicronutrients(null));
  }, [isPremium, recipeId]);

  useEffect(() => {
    if (mode !== "edit") {
      return;
    }
    setLabel(data.label);
    setRecipeText(data.recipe_text);
    setReviewIngredients(data.ingredients);
    setIngredientBaseServings(data.servings);
  }, [data, mode]);

  useEffect(() => {
    if (mode !== "edit" || !recipeId) {
      return;
    }
    const locale = (i18n.resolvedLanguage ?? i18n.language).startsWith("en") ? "en" : "vi";
    const cachedText = data.localized_recipe_texts[locale]?.trim();
    if (cachedText) {
      setRecipeText(cachedText);
      setReviewIngredients(parseIngredientsFromRecipeText(cachedText));
      return;
    }

    let active = true;
    setIsLocalizing(true);
    setLocalizationError(false);
    void localizeRecipeContent(recipeId, locale)
      .then((localized) => {
        if (!active) {
          return;
        }
        setRecipeText(localized.recipe_text);
        setReviewIngredients(parseIngredientsFromRecipeText(localized.recipe_text));
        setIngredientBaseServings(data.servings);
        setIsLocalizing(false);
        onLocalized(recipeId, locale, localized.recipe_text);
      })
      .catch(() => {
        if (active) {
          setIsLocalizing(false);
          setLocalizationError(true);
        }
      });

    return () => {
      active = false;
    };
  }, [data.localized_recipe_texts, data.servings, i18n.language, i18n.resolvedLanguage, mode, onLocalized, recipeId]);

  const currentMeta = formatMeta(
    {
      cook_time_minutes: Number.isFinite(parseNumber(cookTime)) ? Math.max(0, Math.round(parseNumber(cookTime))) : 0,
      servings: Math.max(1, Math.round(currentServingsValue)),
      kcal: Number.isFinite(parseNumber(kcal)) ? Math.max(0, parseNumber(kcal)) : 0,
    },
    t,
  );
  const groupedIngredients = useMemo(() => groupRecipeIngredients(reviewIngredients), [reviewIngredients]);
  const hasStructuredIngredients = groupedIngredients.required.length > 0 || groupedIngredients.optional.length > 0;
  const parsedSteps = useMemo(() => parseRecipeSteps(recipeText), [recipeText]);
  const recipeSteps = parsedSteps.length
    ? parsedSteps
    : [{ id: "step-fallback", instruction: recipeText.trim() }];

  function buildPayload(): RecipeCreatePayload | null {
    const cleanLabel = label.trim();
    const cleanRecipeText = recipeText.trim();
    const cookTimeValue = cookTime.trim() ? parseNumber(cookTime) : null;
    const servingsValue = parseNumber(servings);
    const kcalValue = parseNumber(kcal);

    if (!cleanLabel) {
      setError(t("recipes:review.errors.missingName"));
      return null;
    }
    if (!cleanRecipeText) {
      setError(t("recipes:review.errors.emptyRecipe"));
      return null;
    }
    if (!Number.isFinite(servingsValue) || servingsValue <= 0) {
      setError(t("recipes:review.errors.invalidServings"));
      return null;
    }
    if (!Number.isFinite(kcalValue) || kcalValue < 0) {
      setError(t("recipes:review.errors.invalidKcal"));
      return null;
    }
    if (cookTimeValue !== null && (!Number.isFinite(cookTimeValue) || cookTimeValue < 0)) {
      setError(t("recipes:review.errors.invalidCookTime"));
      return null;
    }

    setError(null);
    const userRenamedRecipe = mode === "create" && cleanLabel !== data.label.trim();
    return {
      label: mode === "edit" ? data.stored_label : cleanLabel,
      original_name: userRenamedRecipe ? cleanLabel : data.original_name,
      localized_names: userRenamedRecipe ? {} : data.localized_names,
      localized_recipe_texts: {
        ...data.localized_recipe_texts,
        [(i18n.resolvedLanguage ?? i18n.language).slice(0, 2)]: cleanRecipeText,
      },
      name_source: userRenamedRecipe ? "USER" : data.name_source,
      image_url: imageUrl.trim() || null,
      cook_time_minutes: cookTimeValue === null ? null : Math.round(cookTimeValue),
      servings: Math.round(servingsValue),
      kcal: kcalValue,
      recipe_text: cleanRecipeText,
      note: note.trim() || null,
      source: data.source,
      pinned: data.pinned,
    };
  }

  async function handleOptimize() {
    if (isOptimizingRef.current) {
      return;
    }
    if (!isPremium) {
      setOptimizeError(t("recipes:review.errors.premiumRequired"));
      router.push("/paywall");
      return;
    }

    const kcalValue = parseNumber(kcal);
    if (!recipeText.trim() || !Number.isFinite(kcalValue)) {
      setOptimizeError(t("recipes:review.errors.optimizeFailed"));
      return;
    }

    const currentServings = Math.max(1, Math.round(currentServingsValue));
    const parsedIngredients = reviewIngredients.length ? [] : parseIngredientsFromRecipeText(recipeText);
    const sourceIngredients = reviewIngredients.length ? reviewIngredients : parsedIngredients;
    const sourceBaseServings = reviewIngredients.length ? ingredientBaseServings : currentServingsValue;
    const ingredientsForCurrentServings = sourceIngredients.map((ingredient) =>
      scaleIngredientForServings(ingredient, sourceBaseServings, currentServings)
    );

    isOptimizingRef.current = true;
    setIsOptimizing(true);
    setOptimizeError(null);
    try {
      const optimized = await optimizeRecipe({
        recipe_text: recipeText,
        kcal: Math.max(0, kcalValue),
        servings: currentServings,
        ingredients: ingredientsForCurrentServings,
      });
      const optimizedIngredients = optimized.ingredients?.length
        ? optimized.ingredients
        : parseIngredientsFromRecipeText(optimized.recipe_text);
      const nextIngredients = optimizedIngredients.length ? optimizedIngredients : ingredientsForCurrentServings;
      setRecipeText(formatRecipeTextWithStructuredIngredients(optimized.recipe_text, nextIngredients));
      setReviewIngredients(nextIngredients);
      setIngredientBaseServings(currentServings);
      setKcal(String(Math.round(normalizeOptimizedKcal(optimized.kcal, currentServings))));
      setChanges(optimized.changes);
      void refreshUsage({ silent: true });
    } catch (optimizeRequestError) {
      const quotaDetail = getAIQuotaExhaustedDetail(optimizeRequestError);
      if (quotaDetail) {
        void refreshUsage({ silent: true });
        showQuotaExhaustedAlert(
          quotaDetail,
          t,
          i18n.resolvedLanguage ?? i18n.language ?? "vi",
          () => router.push("/paywall"),
        );
        return;
      }
      setOptimizeError(t("recipes:review.errors.optimizeFailed"));
    } finally {
      isOptimizingRef.current = false;
      setIsOptimizing(false);
    }
  }

  function handleRecipeTextChange(nextRecipeText: string) {
    setRecipeText(nextRecipeText);
    setReviewIngredients([]);
  }

  async function handleSave() {
    const payload = buildPayload();
    if (!payload) {
      return;
    }

    setIsSaving(true);
    try {
      const saved = mode === "edit" && recipeId
        ? await updateRecipe(recipeId, payload)
        : await createRecipe(payload);
      onSaved(saved, mode);
    } catch (saveError) {
      setError(getApiErrorMessage(saveError));
    } finally {
      setIsSaving(false);
    }
  }

  function renderIngredientSection(title: string, ingredients: RecipeIngredient[], isOptional = false) {
    if (!ingredients.length) {
      return null;
    }

    return (
      <View style={[styles.ingredientSection, isOptional ? styles.ingredientSectionOptional : null]}>
        <Text style={styles.ingredientSectionTitle}>{title}</Text>
        {ingredients.map((ingredient, index) => {
          const name = ingredientName(ingredient, t("recipes:review.ingredientFallback"));
          const amount = formatIngredientAmount(ingredient, ingredientBaseServings, currentServingsValue);
          return (
            <View
              key={`${isOptional ? "optional" : "required"}-${index}-${name}`}
              style={styles.ingredientRow}
            >
              <Text style={styles.ingredientBullet}>•</Text>
              <Text numberOfLines={2} style={styles.ingredientName}>{name}</Text>
              {amount ? <Text style={styles.ingredientAmount}>{amount}</Text> : null}
            </View>
          );
        })}
      </View>
    );
  }

  if (mode === "edit") {
    const language = (i18n.resolvedLanguage ?? i18n.language).slice(0, 2);

    return (
      <Modal animationType="slide" onRequestClose={onClose} transparent visible>
        <View style={[styles.modalRoot, styles.detailModalRoot]}>
          <View style={[styles.modalSheet, styles.detailSheet]}>
            <ScrollView contentContainerStyle={styles.detailContent}>
              <View style={styles.detailHero}>
                {imageUrl ? <Image source={{ uri: imageUrl }} style={styles.detailImage} /> : <View style={styles.reviewImageFallback} />}
              </View>
              <View style={styles.detailSummary}>
                <View style={styles.detailBadges}>
                  <View style={styles.aiRecipeBadge}><Sparkles color={colors.lavenderText} size={14} /><Text style={styles.aiRecipeBadgeText}>{language === "en" ? "AI recipe" : "Công thức từ AI"}</Text></View>
                  <View style={styles.healthBadge}><Text style={styles.healthBadgeText}>High Protein</Text></View>
                </View>
                <Text style={styles.detailTitle}>{label}</Text>
                <Text style={styles.detailSubtitle}>{Math.round(parseNumber(kcal))} kcal / serving</Text>
                {isLocalizing ? (
                  <View style={styles.localizationStatus}>
                    <ActivityIndicator color={colors.primaryCTA} size="small" />
                    <Text style={styles.detailSubtitle}>{t("recipes:review.localizing")}</Text>
                  </View>
                ) : null}
                {localizationError ? (
                  <Text style={styles.error}>{t("recipes:review.localizationFailed")}</Text>
                ) : null}
                <View style={styles.detailMetaRow}>
                  <View style={styles.detailMetaItem}><Clock color={colors.primaryCTA} size={21} /><Text style={styles.detailMetaValue}>{cookTime || 0} {language === "en" ? "min" : "phút"}</Text></View>
                  <View style={styles.detailMetaItem}><Users color={colors.primaryCTA} size={21} /><Text style={styles.detailMetaValue}>{servings} {language === "en" ? "people" : "người"}</Text></View>
                  <View style={styles.detailMetaItem}><Flame color={colors.primaryCTA} size={21} /><Text style={styles.detailMetaValue}>{Math.round(parseNumber(kcal))} kcal</Text></View>
                </View>
              </View>

              <Pressable accessibilityRole="button" disabled={isOptimizing} onPress={handleOptimize} style={styles.detailOptimizeButton}>
                {isOptimizing ? <ActivityIndicator color={colors.primaryCTA} /> : <SlidersHorizontal color={colors.primaryCTA} size={20} />}
                <Text style={styles.detailOptimizeText}>{language === "en" ? "Optimize for my profile" : "Tối ưu theo hồ sơ của tôi"}</Text>
              </Pressable>
              <View style={styles.recipeMicronutrientPanel}>
                <Text style={styles.detailSectionTitle}>{language === "en" ? "Vitamins & minerals" : "Vitamin & khoáng chất"}</Text>
                {!isPremium ? (
                  <Button onPress={() => router.push("/paywall")} title={language === "en" ? "Unlock Premium" : "Mở khóa Premium"} />
                ) : micronutrients?.nutrients.length ? (
                  <>
                    {micronutrients.nutrients.map((item) => <Text key={`${item.key}-${item.unit}`} style={styles.detailSubtitle}>{item.key}: {item.amount} {item.unit}</Text>)}
                    <Text style={styles.detailSubtitle}>{micronutrients.disclaimer}</Text>
                  </>
                ) : <Text style={styles.detailSubtitle}>{language === "en" ? "No verified micronutrient data for this recipe." : "Chưa có dữ liệu vi chất đã xác minh cho công thức này."}</Text>}
              </View>

              {hasStructuredIngredients ? (
                <View style={styles.detailSection}>
                  <View style={styles.detailSectionHeading}><CheckCircle2 color={colors.primaryCTA} size={23} /><Text style={styles.detailSectionTitle}>{language === "en" ? "Ingredients" : "Nguyên liệu"}</Text></View>
                  <View style={styles.detailWhiteCard}>
                    {renderIngredientSection(language === "en" ? "Main ingredients" : "Nguyên liệu chính", groupedIngredients.required)}
                    {renderIngredientSection(language === "en" ? "Optional ingredients" : "Nguyên liệu tùy chọn", groupedIngredients.optional, true)}
                  </View>
                </View>
              ) : null}

              <View style={styles.detailSection}>
                <View style={styles.detailSectionHeading}><BookOpen color={colors.primaryCTA} size={23} /><Text style={styles.detailSectionTitle}>{language === "en" ? "Method" : "Công thức"}</Text></View>
                {recipeSteps.slice(0, 20).map((step, index) => {
                  const expanded = expandedStepId === step.id;
                  return (
                    <View key={step.id} style={styles.stepCard}>
                      <Pressable
                        accessibilityRole="button"
                        accessibilityState={{ expanded }}
                        onPress={() => setExpandedStepId((current) => toggleExpandedRecipeStep(current, step.id))}
                        style={styles.stepHeader}
                      >
                        <View style={styles.stepNumber}><Text style={styles.stepNumberText}>{index + 1}</Text></View>
                        <Text style={styles.stepTitle}>{language === "en" ? `Step ${index + 1}` : `Bước ${index + 1}`}</Text>
                        {expanded
                          ? <ChevronUp color={colors.primaryCTA} size={21} />
                          : <ChevronDown color={colors.primaryCTA} size={21} />}
                      </Pressable>
                      {expanded ? (
                        <View style={styles.stepCopy}>
                          <Text style={styles.stepInstructionLabel}>
                            {language === "en" ? "INSTRUCTIONS" : "HƯỚNG DẪN"}
                          </Text>
                          <Text style={styles.stepText}>{step.instruction}</Text>
                        </View>
                      ) : null}
                    </View>
                  );
                })}
              </View>
              {optimizeError ? <Text style={styles.error}>{optimizeError}</Text> : null}
              {error ? <Text style={styles.error}>{error}</Text> : null}
              <Button icon={<Bookmark color={colors.ctaText} size={18} />} loading={isSaving} onPress={handleSave} title={language === "en" ? "Save recipe" : "Lưu recipe"} />
            </ScrollView>
            <Pressable
              accessibilityLabel={t("common:actions.back")}
              accessibilityRole="button"
              hitSlop={12}
              onPress={onClose}
              style={[
                styles.detailCircleButton,
                styles.detailBack,
                { top: Math.max(insets.top, spacing.lg) },
              ]}
            >
              <ArrowLeft color={colors.text} size={24} />
            </Pressable>
          </View>
        </View>
      </Modal>
    );
  }

  return (
    <Modal animationType="fade" onRequestClose={onClose} transparent visible>
      <View style={styles.modalRoot}>
        <Pressable disabled={isSaving} onPress={onClose} style={StyleSheet.absoluteFillObject} />
        <View style={styles.modalSheet}>
          <View style={styles.modalHeader}>
            <Text style={styles.modalTitle}>{t("recipes:review.title")}</Text>
            <Pressable accessibilityRole="button" onPress={onClose} style={styles.closeButton}>
              <X color={colors.text} size={18} />
            </Pressable>
          </View>

          <ScrollView contentContainerStyle={styles.modalContent} keyboardShouldPersistTaps="handled">
            <View style={styles.reviewHero}>
              {imageUrl ? (
                <Image source={{ uri: imageUrl }} style={styles.reviewImage} />
              ) : (
                <View style={styles.reviewImageFallback} />
              )}
              <View style={styles.titleOverlay}>
                <Pencil color={colors.surface} size={16} />
                <TextInput
                  onChangeText={setLabel}
                  placeholder={t("recipes:review.namePlaceholder")}
                  placeholderTextColor="rgba(255,255,255,0.78)"
                  style={styles.titleInput}
                  value={label}
                />
              </View>
            </View>

            <Text style={styles.reviewMeta}>{currentMeta}</Text>
            <Pressable
              accessibilityRole="button"
              onPress={() => setSourceInfo((current) => (current ? null : sourceBadge.message))}
              style={[styles.sourceBadge, sourceBadge.style]}
            >
              <Text style={styles.sourceBadgeText}>{sourceBadge.label}</Text>
            </Pressable>
            {sourceInfo ? <Text style={styles.sourceInfo}>{sourceInfo}</Text> : null}

            <View style={styles.inlineInputs}>
              <View style={styles.compactInput}>
                <Text style={styles.inputLabel}>{t("recipes:review.minutes")}</Text>
                <TextInput
                  keyboardType="number-pad"
                  onChangeText={setCookTime}
                  placeholder={t("recipes:review.placeholders.minutes")}
                  placeholderTextColor={colors.textMuted}
                  style={styles.textInput}
                  value={cookTime}
                />
              </View>
              <View style={styles.compactInput}>
                <Text style={styles.inputLabel}>{t("recipes:review.servings")}</Text>
                <TextInput
                  keyboardType="number-pad"
                  onChangeText={setServings}
                  placeholder={t("recipes:review.placeholders.servings")}
                  placeholderTextColor={colors.textMuted}
                  style={styles.textInput}
                  value={servings}
                />
              </View>
              <View style={styles.compactInput}>
                <Text style={styles.inputLabel}>{t("recipes:review.kcal")}</Text>
                <TextInput
                  keyboardType="decimal-pad"
                  onChangeText={setKcal}
                  placeholder={t("recipes:review.placeholders.kcal")}
                  placeholderTextColor={colors.textMuted}
                  style={styles.textInput}
                  value={kcal}
                />
              </View>
            </View>

            {hasStructuredIngredients ? (
              <View style={styles.ingredientPanel}>
                {renderIngredientSection(t("recipes:review.requiredIngredients"), groupedIngredients.required)}
                {renderIngredientSection(t("recipes:review.optionalIngredients"), groupedIngredients.optional, true)}
              </View>
            ) : null}

            <View style={styles.inputGroup}>
              <Text style={styles.inputLabel}>{t("recipes:review.recipe")}</Text>
              <TextInput
                multiline
                onChangeText={handleRecipeTextChange}
                placeholder={t("recipes:review.recipePlaceholder")}
                placeholderTextColor={colors.textMuted}
                style={[styles.textInput, styles.recipeTextArea]}
                textAlignVertical="top"
                value={recipeText}
              />
            </View>

            <Pressable
              accessibilityRole="button"
              disabled={isOptimizing}
              onPress={handleOptimize}
              style={[styles.optimizeButton, isOptimizing ? styles.disabled : null]}
            >
              {isOptimizing ? (
                <>
                  <ActivityIndicator color={colors.primary} />
                  <Text style={styles.optimizeText}>{t("recipes:review.optimizing")}</Text>
                </>
              ) : (
                <Text style={styles.optimizeText}>✨ {t("recipes:review.optimize")}</Text>
              )}
            </Pressable>
            {optimizeError ? <Text style={styles.error}>{optimizeError}</Text> : null}
            {changes.length ? (
              <View style={styles.changesBox}>
                <Text style={styles.changesTitle}>{t("recipes:review.aiChanged")}</Text>
                {changes.map((change, index) => (
                  <Text key={`${index}-${change}`} style={styles.changeItem}>
                    <Text style={styles.ingredientBullet}>•</Text> {change}
                  </Text>
                ))}
              </View>
            ) : null}

            <View style={styles.inputGroup}>
              <Text style={styles.inputLabel}>{t("recipes:review.note")}</Text>
              <TextInput
                multiline
                onChangeText={setNote}
                placeholder={t("recipes:review.notePlaceholder")}
                placeholderTextColor={colors.textMuted}
                style={[styles.textInput, styles.noteInput]}
                textAlignVertical="top"
                value={note}
              />
            </View>

            {error ? <Text style={styles.error}>{error}</Text> : null}
            <Button
              loading={isSaving}
              onPress={handleSave}
              title={`✓ ${t("recipes:review.saveRecipe")}`}
            />
          </ScrollView>
        </View>
      </View>
    </Modal>
  );
}

const styles = StyleSheet.create({
  content: {
    width: "100%",
    maxWidth: 560,
    alignSelf: "center",
    padding: spacing.xl,
    paddingBottom: 128,
    gap: spacing.lg,
    backgroundColor: colors.surface,
  },
  pageTitle: {
    color: colors.primaryCTA,
    fontSize: typography.title,
    fontWeight: "900",
    paddingTop: spacing.lg,
    textAlign: "center",
  },
  header: {
    flexDirection: "row",
    flexWrap: "wrap",
    alignItems: "center",
    gap: spacing.sm,
  },
  searchBox: {
    minHeight: 48,
    flex: 1,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    paddingHorizontal: spacing.lg,
  },
  searchInput: {
    flex: 1,
    color: colors.text,
    fontSize: typography.body,
    minWidth: 0,
  },
  createPanel: {
    gap: spacing.lg,
  },
  tabs: {
    flexDirection: "row",
    borderRadius: radius.lg,
    backgroundColor: colors.background,
    padding: spacing.xs,
  },
  tab: {
    minHeight: 52,
    flex: 1,
    borderRadius: radius.md,
    backgroundColor: "transparent",
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.sm,
  },
  tabActive: {
    backgroundColor: colors.surface,
  },
  tabText: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "800",
  },
  tabTextActive: {
    color: colors.primaryCTA,
  },
  panelBody: {
    borderRadius: radius.lg,
    backgroundColor: colors.surface,
    padding: spacing.lg,
    gap: spacing.md,
  },
  inputLabel: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  textInput: {
    minHeight: 48,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    color: colors.text,
    fontSize: typography.body,
    paddingHorizontal: spacing.md,
  },
  inputError: {
    borderColor: colors.danger,
  },
  fullAction: {
    minHeight: 48,
    borderRadius: radius.md,
    backgroundColor: colors.primaryCTA,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.sm,
    paddingHorizontal: spacing.lg,
  },
  fullActionText: {
    color: colors.ctaText,
    fontSize: typography.body,
    fontWeight: "900",
  },
  disabled: {
    opacity: 0.55,
  },
  uploadBox: {
    minHeight: 154,
    borderRadius: radius.md,
    borderWidth: 1,
    borderStyle: "dashed",
    borderColor: colors.primary,
    backgroundColor: colors.background,
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.md,
    overflow: "hidden",
  },
  uploadText: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "800",
    textAlign: "center",
  },
  uploadPreview: {
    width: "100%",
    height: 154,
  },
  uploadOverlay: {
    ...StyleSheet.absoluteFillObject,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: "rgba(0,0,0,0.28)",
  },
  uploadOverlayText: {
    color: colors.surface,
    fontSize: typography.body,
    fontWeight: "900",
  },
  imageActions: {
    flexDirection: "row",
    gap: spacing.sm,
  },
  sectionHeader: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
  },
  sectionTitle: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
  },
  grid: {
    gap: spacing.lg,
  },
  recipeCard: {
    width: "100%",
    borderRadius: radius.lg,
    overflow: "hidden",
    backgroundColor: colors.surface,
  },
  cardTapTarget: {
    width: "100%",
  },
  cardImage: {
    width: "100%",
    height: 230,
  },
  cardImageFallback: {
    width: "100%",
    height: 230,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.background,
  },
  pinButton: {
    position: "absolute",
    top: spacing.sm,
    right: spacing.sm,
    width: 48,
    height: 48,
    borderRadius: radius.pill,
    backgroundColor: colors.surface,
    alignItems: "center",
    justifyContent: "center",
  },
  cardText: {
    minHeight: 96,
    gap: spacing.xs,
    padding: spacing.lg,
  },
  cardTitle: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
    lineHeight: 20,
  },
  cardMeta: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  cardMetaRow: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.sm,
  },
  cardMetaItem: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.xs,
  },
  cardCaloriesItem: {
    marginLeft: "auto",
  },
  cardCalories: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  createHeader: {
    minHeight: 64,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    paddingTop: spacing.sm,
  },
  backButton: {
    width: 48,
    height: 48,
    borderRadius: radius.pill,
    alignItems: "center",
    justifyContent: "center",
  },
  createTitle: {
    color: colors.text,
    fontSize: typography.title,
    fontWeight: "900",
  },
  headerSpacer: {
    width: 48,
  },
  createSectionTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  urlInputWrap: {
    minHeight: 58,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.md,
    borderWidth: 1,
    borderColor: colors.border,
    borderRadius: radius.md,
    paddingHorizontal: spacing.md,
  },
  urlInput: {
    flex: 1,
    minWidth: 0,
    color: colors.text,
    fontSize: typography.body,
  },
  aiInfoBox: {
    flexDirection: "row",
    alignItems: "flex-start",
    gap: spacing.md,
    padding: spacing.md,
    borderWidth: 1,
    borderColor: colors.border,
    borderRadius: radius.md,
    backgroundColor: colors.surfaceMuted,
  },
  aiInfoText: {
    flex: 1,
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 20,
  },
  currentListDivider: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.md,
    marginTop: spacing.xl,
  },
  dividerLine: {
    flex: 1,
    height: 1,
    backgroundColor: colors.border,
  },
  dividerText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  createEmptyState: {
    minHeight: 380,
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.md,
  },
  emptyIllustration: {
    width: 170,
    height: 170,
    borderRadius: 85,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.background,
  },
  fab: {
    position: "absolute",
    right: spacing.xl,
    bottom: 100,
    width: 64,
    height: 64,
    borderRadius: 32,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.primaryCTA,
  },
  emptyState: {
    width: "100%",
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    padding: spacing.xl,
    gap: spacing.sm,
  },
  emptyTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
    textAlign: "center",
  },
  emptyText: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
    textAlign: "center",
  },
  error: {
    color: colors.danger,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  modalRoot: {
    flex: 1,
    justifyContent: "center",
    backgroundColor: "rgba(20, 35, 24, 0.48)",
    padding: spacing.md,
  },
  modalSheet: {
    width: "100%",
    maxWidth: 560,
    maxHeight: "92%",
    alignSelf: "center",
    borderRadius: radius.lg,
    backgroundColor: colors.surface,
    overflow: "hidden",
  },
  modalHeader: {
    minHeight: 72,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
    paddingHorizontal: spacing.lg,
    borderBottomWidth: 1,
    borderBottomColor: colors.border,
  },
  modalTitle: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
  },
  closeButton: {
    width: 38,
    height: 38,
    borderRadius: radius.pill,
    backgroundColor: colors.surfaceMuted,
    alignItems: "center",
    justifyContent: "center",
  },
  modalContent: {
    padding: spacing.lg,
    gap: spacing.md,
  },
  reviewHero: {
    height: 150,
    borderRadius: radius.md,
    overflow: "hidden",
    backgroundColor: colors.surfaceMuted,
  },
  reviewImage: {
    width: "100%",
    height: "100%",
  },
  reviewImageFallback: {
    width: "100%",
    height: "100%",
    backgroundColor: colors.primaryDark,
  },
  titleOverlay: {
    position: "absolute",
    left: 0,
    right: 0,
    bottom: 0,
    minHeight: 54,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
    backgroundColor: "rgba(0,0,0,0.48)",
    paddingHorizontal: spacing.md,
  },
  titleInput: {
    flex: 1,
    minWidth: 0,
    color: colors.surface,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  reviewMeta: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  sourceBadge: {
    alignSelf: "flex-start",
    minHeight: 24,
    borderRadius: 12,
    paddingHorizontal: spacing.sm,
    paddingVertical: 2,
    justifyContent: "center",
  },
  sourceBadgeHigh: {
    backgroundColor: colors.surfaceMuted,
    borderWidth: 1,
    borderColor: colors.primary,
  },
  sourceBadgeMedium: {
    backgroundColor: colors.surfaceMuted,
    borderWidth: 1,
    borderColor: colors.protein,
  },
  sourceBadgeWarning: {
    backgroundColor: colors.warningBackground,
    borderWidth: 1,
    borderColor: colors.warningText,
  },
  sourceBadgeText: {
    color: colors.text,
    fontSize: 12,
    fontWeight: "800",
  },
  sourceInfo: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  inlineInputs: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.sm,
  },
  compactInput: {
    minWidth: 96,
    flex: 1,
    gap: spacing.xs,
  },
  inputGroup: {
    gap: spacing.xs,
  },
  ingredientPanel: {
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surfaceMuted,
    padding: spacing.md,
    gap: spacing.md,
  },
  ingredientSection: {
    gap: spacing.sm,
  },
  ingredientSectionOptional: {
    opacity: 0.72,
  },
  ingredientSectionTitle: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  ingredientRow: {
    minHeight: 30,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
  },
  ingredientBullet: {
    width: 18,
    color: colors.text,
    fontSize: 24,
    fontWeight: "900",
    lineHeight: 24,
    textAlign: "center",
  },
  ingredientName: {
    flex: 1,
    minWidth: 0,
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "700",
  },
  ingredientAmount: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  confirmBox: {
    alignItems: "center",
    gap: spacing.sm,
  },
  confirmHero: {
    width: "100%",
    aspectRatio: 1.4,
    borderRadius: radius.lg,
    overflow: "hidden",
    backgroundColor: colors.surfaceMuted,
  },
  confirmImage: {
    width: "100%",
    height: "100%",
    backgroundColor: colors.border,
  },
  confirmAiBadge: {
    position: "absolute",
    left: spacing.md,
    top: spacing.md,
    minHeight: 34,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.xs,
    paddingHorizontal: spacing.md,
    borderRadius: radius.pill,
    backgroundColor: colors.accentLavender,
  },
  confirmAiBadgeText: {
    color: colors.lavenderText,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  confirmMainPrompt: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
    textAlign: "center",
  },
  confirmPrompt: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
    textAlign: "center",
  },
  confirmInputWrap: {
    minHeight: 58,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
    borderWidth: 1,
    borderColor: colors.border,
    borderRadius: radius.md,
    paddingRight: spacing.md,
  },
  confirmNameInput: {
    flex: 1,
    minWidth: 0,
    borderWidth: 0,
  },
  confirmDishName: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
    lineHeight: 28,
  },
  alternativeBlock: {
    gap: spacing.sm,
  },
  alternativeLabel: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  alternativeList: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.sm,
  },
  alternativeChip: {
    minHeight: 36,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surfaceMuted,
    justifyContent: "center",
    paddingHorizontal: spacing.md,
  },
  alternativeText: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  recipeTextArea: {
    minHeight: 210,
    paddingTop: spacing.md,
    paddingBottom: spacing.md,
    lineHeight: 22,
  },
  optimizeButton: {
    minHeight: 42,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.primary,
    backgroundColor: colors.surface,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.sm,
    paddingHorizontal: spacing.md,
  },
  optimizeText: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  changesBox: {
    gap: spacing.xs,
  },
  changesTitle: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  changeItem: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  noteInput: {
    minHeight: 76,
    paddingTop: spacing.md,
    paddingBottom: spacing.md,
  },
  detailModalRoot: {
    padding: 0,
    backgroundColor: colors.background,
  },
  detailSheet: {
    flex: 1,
    maxWidth: 560,
    maxHeight: "100%",
    borderRadius: 0,
    backgroundColor: colors.background,
  },
  detailContent: {
    paddingBottom: spacing.xl,
    gap: spacing.xl,
  },
  detailHero: {
    width: "100%",
    aspectRatio: 1.35,
    backgroundColor: colors.surfaceMuted,
  },
  detailImage: {
    width: "100%",
    height: "100%",
  },
  detailCircleButton: {
    position: "absolute",
    width: 48,
    height: 48,
    borderRadius: 24,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surface,
  },
  detailBack: {
    left: spacing.lg,
    top: spacing.lg,
  },
  detailSummary: {
    marginTop: -52,
    marginHorizontal: spacing.lg,
    padding: spacing.lg,
    borderRadius: radius.lg,
    backgroundColor: colors.surface,
    gap: spacing.sm,
  },
  detailBadges: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.sm,
  },
  aiRecipeBadge: {
    minHeight: 30,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.xs,
    paddingHorizontal: spacing.sm,
    borderRadius: radius.pill,
    backgroundColor: colors.accentLavender,
  },
  aiRecipeBadgeText: {
    color: colors.lavenderText,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  healthBadge: {
    minHeight: 30,
    justifyContent: "center",
    paddingHorizontal: spacing.sm,
    borderRadius: radius.pill,
    backgroundColor: colors.surfaceMuted,
  },
  healthBadgeText: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  detailTitle: {
    color: colors.text,
    fontSize: 30,
    fontWeight: "900",
  },
  detailSubtitle: {
    color: colors.textMuted,
    fontSize: typography.body,
  },
  detailMetaRow: {
    minHeight: 68,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-around",
    borderTopWidth: 1,
    borderTopColor: colors.border,
    marginTop: spacing.sm,
    paddingTop: spacing.md,
  },
  detailMetaItem: {
    flex: 1,
    alignItems: "center",
    gap: spacing.xs,
  },
  detailMetaValue: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  detailOptimizeButton: {
    minHeight: 52,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.sm,
    marginHorizontal: spacing.lg,
    borderWidth: 1,
    borderColor: colors.primaryCTA,
    borderRadius: radius.md,
    backgroundColor: colors.surfaceMuted,
  },
  detailOptimizeText: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  detailSection: {
    gap: spacing.md,
    paddingHorizontal: spacing.lg,
  },
  detailSectionHeading: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
  },
  detailSectionTitle: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
  },
  detailWhiteCard: {
    gap: spacing.lg,
    padding: spacing.lg,
    borderRadius: radius.lg,
    backgroundColor: colors.surface,
  },
  stepCard: {
    borderRadius: radius.lg,
    backgroundColor: colors.surface,
    overflow: "hidden",
  },
  localizationStatus: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
  },
  recipeMicronutrientPanel: {
    gap: spacing.sm,
    padding: spacing.md,
    borderWidth: 1,
    borderColor: colors.accentLavender,
    borderRadius: radius.md,
    backgroundColor: colors.surface,
    elevation: 6,
    zIndex: 10,
  },
  stepHeader: {
    minHeight: 56,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.md,
    paddingHorizontal: spacing.lg,
    paddingVertical: spacing.md,
  },
  stepNumber: {
    width: 34,
    height: 34,
    borderRadius: 17,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surfaceMuted,
  },
  stepNumberText: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  stepCopy: {
    gap: spacing.sm,
    borderTopWidth: 1,
    borderTopColor: colors.border,
    paddingHorizontal: spacing.lg,
    paddingBottom: spacing.lg,
    paddingTop: spacing.md,
  },
  stepTitle: {
    flex: 1,
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  stepInstructionLabel: {
    color: colors.primaryCTA,
    fontSize: 11,
    fontWeight: "900",
    letterSpacing: 0.7,
  },
  stepText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 20,
  },
});
