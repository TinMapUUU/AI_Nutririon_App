import { useCallback, useEffect, useState } from "react";
import {
  ActivityIndicator,
  Alert,
  Image,
  Platform,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  View,
  type ColorValue,
} from "react-native";
import * as ImagePicker from "expo-image-picker";
import type { ImagePickerAsset } from "expo-image-picker";
import { useFocusEffect, useRouter } from "expo-router";
import { ArrowLeft, Camera, Check, ChevronDown, ChevronUp, Droplets, Flame, ImagePlus, Lock, Moon, Sparkles, Sun, UtensilsCrossed, Utensils, Wheat, Zap } from "lucide-react-native";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { PaywallModal } from "@/components/ui/PaywallModal";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { getAIQuotaExhaustedDetail } from "@/lib/quota";
import { formatDateInput, useFoodStore } from "@/stores/foodStore";
import { useSubscriptionStore } from "@/stores/subscriptionStore";
import { useUsageStore } from "@/stores/usageStore";
import type {
  AIQuotaExhaustedDetail,
  AIScanAlternative,
  AIScanModelUsed,
  AIScanResult,
  MealType,
} from "@/types/api";

const CONFIDENCE_WARNING_COLOR = colors.warningText;

type ScanLimitPayload = {
  scansUsed: number;
  scansLimit: number;
};

type SavedScanSummary = {
  calories: number;
  imageUri: string | null;
  mealLabel: string;
  name: string;
};

type MicronutrientCandidate = {
  key: string;
  label: string;
  unit: "mcg" | "mg";
  value: number | null | undefined;
};

type MicronutrientRow = Omit<MicronutrientCandidate, "value"> & {
  value: number;
};

function getErrorMessage(error: unknown, fallbackMessage: string): string {
  if (!error) {
    return fallbackMessage;
  }

  if (typeof error === "string") {
    return error || fallbackMessage;
  }

  if (Array.isArray(error)) {
    return getErrorMessage(error[0], fallbackMessage);
  }

  if (typeof error === "object") {
    const record = error as Record<string, unknown>;
    const response = record.response as { data?: unknown } | undefined;

    if (response?.data) {
      return getErrorMessage(response.data, fallbackMessage);
    }

    if (record.detail) {
      return getErrorMessage(record.detail, fallbackMessage);
    }

    if (record.message) {
      return getErrorMessage(record.message, fallbackMessage);
    }

    if (record.msg) {
      return getErrorMessage(record.msg, fallbackMessage);
    }

    if (record.error) {
      return getErrorMessage(record.error, fallbackMessage);
    }
  }

  const text = String(error);
  return text && text !== "[object Object]" ? text : fallbackMessage;
}

function getTodayLoggedAt(): string {
  return `${formatDateInput(new Date())}T12:00:00.000Z`;
}

function clampRatio(value: number): number {
  if (!Number.isFinite(value)) {
    return 0;
  }
  return Math.min(Math.max(value, 0), 1);
}

function getFoodDisplayName(result: AIScanResult, locale: string): string {
  return locale === "en" ? result.food_name || result.food_name_vi || "" : result.food_name_vi || result.food_name;
}

function getConfidenceColor(confidence: number): ColorValue {
  if (confidence >= 0.7) {
    return colors.primary;
  }

  if (confidence >= 0.5) {
    return CONFIDENCE_WARNING_COLOR;
  }

  return colors.danger;
}

function getAlternativeName(alternative: AIScanAlternative, locale: string, fallbackLabel: string): string {
  if (locale === "en") {
    return alternative.food_name || alternative.class_name || alternative.food_name_vi || fallbackLabel;
  }
  return alternative.food_name_vi || alternative.food_name || alternative.class_name || fallbackLabel;
}

function getAlternativeConfidence(alternative: AIScanAlternative): number {
  return typeof alternative.confidence === "number" ? clampRatio(alternative.confidence) : 0;
}

function mergeAlternativeResult(base: AIScanResult, alternative: AIScanAlternative): AIScanResult {
  return {
    ...base,
    food_name: alternative.food_name || alternative.class_name || base.food_name,
    food_name_vi: alternative.food_name_vi ?? alternative.food_name ?? alternative.class_name ?? base.food_name_vi,
    confidence: getAlternativeConfidence(alternative) || base.confidence,
    estimated_quantity_g: alternative.estimated_quantity_g ?? base.estimated_quantity_g,
    serving_size_g: alternative.serving_size_g ?? base.serving_size_g,
    calories_per_100g: alternative.calories_per_100g ?? base.calories_per_100g,
    protein_g: alternative.protein_g ?? base.protein_g,
    carbs_g: alternative.carbs_g ?? base.carbs_g,
    fat_g: alternative.fat_g ?? base.fat_g,
    vitamins: null,
    minerals: null,
  };
}

function getServingSizeG(result: AIScanResult, modelUsed: AIScanModelUsed): number {
  const servingSize = modelUsed === "local_pth" ? result.serving_size_g : result.estimated_quantity_g;
  return typeof servingSize === "number" && Number.isFinite(servingSize) && servingSize > 0 ? servingSize : 100;
}

function parseQuantityInput(value: string): number {
  return Number(value.replace(",", "."));
}

function formatGramValue(value: number): string {
  if (!Number.isFinite(value)) {
    return "0";
  }

  const rounded = Math.round(value * 10) / 10;
  return Number.isInteger(rounded) ? String(rounded) : rounded.toFixed(1);
}

function getScaledNutrition(result: AIScanResult, quantityG: number) {
  const multiplier = quantityG / 100;
  return {
    calories: result.calories_per_100g * multiplier,
    protein: result.protein_g * multiplier,
    carbs: result.carbs_g * multiplier,
    fat: result.fat_g * multiplier,
  };
}

function getMicronutrientRows(candidates: MicronutrientCandidate[], quantityG: number): MicronutrientRow[] {
  const multiplier = quantityG / 100;
  return candidates.flatMap((candidate) => {
    if (typeof candidate.value !== "number" || !Number.isFinite(candidate.value) || candidate.value < 0) {
      return [];
    }
    return [{ ...candidate, value: candidate.value * multiplier }];
  });
}

function formatMicronutrientValue(value: number): string {
  if (value !== 0 && Math.abs(value) < 0.1) {
    return value.toFixed(2);
  }
  const rounded = Math.round(value * 10) / 10;
  return Number.isInteger(rounded) ? String(rounded) : rounded.toFixed(1);
}

export default function ScanScreen() {
  const router = useRouter();
  const { i18n, t } = useTranslation(["common", "diary"]);
  const insets = useSafeAreaInsets();
  const { scanImage, scanResult, confirmScan, resetScan, clearError, isLoading, error } = useFoodStore();
  const isPremium = useSubscriptionStore((state) => state.isPremium);
  const refreshUsage = useUsageStore((state) => state.refreshUsage);
  const [imageUri, setImageUri] = useState<string | null>(null);
  const [selectedAsset, setSelectedAsset] = useState<ImagePickerAsset | null>(null);
  const [selectedResult, setSelectedResult] = useState<AIScanResult | null>(null);
  const [servingMultiplier, setServingMultiplier] = useState<number | null>(1);
  const [manualQuantity, setManualQuantity] = useState("");
  const [isAdvancedOpen, setIsAdvancedOpen] = useState(false);
  const [mealType, setMealType] = useState<MealType>("lunch");
  const [savedSummary, setSavedSummary] = useState<SavedScanSummary | null>(null);
  const [scanCounter, setScanCounter] = useState<ScanLimitPayload | null>(null);

  // Clear success screen when user navigates away from Scan tab
  useFocusEffect(
    useCallback(() => {
      return () => {
        setSavedSummary(null);
      };
    }, [])
  );
  const [quotaExhausted, setQuotaExhausted] = useState<AIQuotaExhaustedDetail | null>(null);
  const errorMessage =
    error && !quotaExhausted
      ? getErrorMessage(error, t("diary:scan.errors.fallback"))
      : null;
  const showScanLoading = isLoading && imageUri !== null && !scanResult;
  const remainingScans = scanCounter ? Math.max(scanCounter.scansLimit - scanCounter.scansUsed, 0) : null;
  const showScanCounter = !isPremium && scanCounter !== null && scanCounter.scansLimit < 999;
  const servingSizeG = selectedResult ? getServingSizeG(selectedResult, scanResult?.model_used ?? "gpt4o") : 100;
  const manualQuantityValue = parseQuantityInput(manualQuantity);
  const quantityValue = servingMultiplier !== null ? servingSizeG * servingMultiplier : manualQuantityValue;
  const quantityIsValid = Number.isFinite(quantityValue) && quantityValue > 0;
  const canConfirm = Boolean(
    scanResult &&
      selectedResult &&
      mealType &&
      quantityIsValid,
  );
  const confidenceRatio = selectedResult ? clampRatio(selectedResult.confidence) : 0;
  const confidencePercent = Math.round(confidenceRatio * 100);
  const confidenceColor = getConfidenceColor(confidenceRatio);
  const nutritionPreview =
    selectedResult && quantityIsValid
      ? getScaledNutrition(selectedResult, quantityValue)
      : null;
  const micronutrientRows = selectedResult && quantityIsValid
    ? getMicronutrientRows([
        { key: "vitamin_a_mcg", label: t("diary:scan.nutrientLabels.vitaminA"), unit: "mcg", value: selectedResult.vitamins?.vitamin_a_mcg },
        { key: "vitamin_c_mg", label: t("diary:scan.nutrientLabels.vitaminC"), unit: "mg", value: selectedResult.vitamins?.vitamin_c_mg },
        { key: "vitamin_d_mcg", label: t("diary:scan.nutrientLabels.vitaminD"), unit: "mcg", value: selectedResult.vitamins?.vitamin_d_mcg },
        { key: "vitamin_e_mg", label: t("diary:scan.nutrientLabels.vitaminE"), unit: "mg", value: selectedResult.vitamins?.vitamin_e_mg },
        { key: "vitamin_b12_mcg", label: t("diary:scan.nutrientLabels.vitaminB12"), unit: "mcg", value: selectedResult.vitamins?.vitamin_b12_mcg },
        { key: "calcium_mg", label: t("diary:scan.nutrientLabels.calcium"), unit: "mg", value: selectedResult.minerals?.calcium_mg },
        { key: "iron_mg", label: t("diary:scan.nutrientLabels.iron"), unit: "mg", value: selectedResult.minerals?.iron_mg },
        { key: "magnesium_mg", label: t("diary:scan.nutrientLabels.magnesium"), unit: "mg", value: selectedResult.minerals?.magnesium_mg },
        { key: "potassium_mg", label: t("diary:scan.nutrientLabels.potassium"), unit: "mg", value: selectedResult.minerals?.potassium_mg },
        { key: "zinc_mg", label: t("diary:scan.nutrientLabels.zinc"), unit: "mg", value: selectedResult.minerals?.zinc_mg },
        { key: "phosphorus_mg", label: t("diary:scan.nutrientLabels.phosphorus"), unit: "mg", value: selectedResult.minerals?.phosphorus_mg },
      ], quantityValue)
    : [];
  const alternatives = scanResult?.result?.alternatives?.slice(0, 2) ?? [];
  const activeLanguage = (i18n.resolvedLanguage ?? i18n.language).slice(0, 2);
  const mealOptions: Array<{ label: string; value: MealType; icon: React.ReactNode }> = [
    { label: t("diary:mealTypes.breakfast"), value: "breakfast", icon: <Sun size={14} color={mealType === "breakfast" ? colors.ctaText : colors.textMuted} /> },
    { label: t("diary:mealTypes.lunch"), value: "lunch", icon: <Sun size={14} color={mealType === "lunch" ? colors.ctaText : colors.primaryCTA} /> },
    { label: t("diary:mealTypes.dinner"), value: "dinner", icon: <Moon size={14} color={mealType === "dinner" ? colors.ctaText : colors.textMuted} /> },
    { label: t("diary:mealTypes.snack"), value: "snack", icon: <UtensilsCrossed size={14} color={mealType === "snack" ? colors.ctaText : colors.textMuted} /> },
  ];
  const servingOptions: Array<{ label: string; value: number }> = [
    { label: t("diary:scan.servings.half"), value: 0.5 },
    { label: t("diary:scan.servings.one"), value: 1 },
    { label: t("diary:scan.servings.oneHalf"), value: 1.5 },
    { label: t("diary:scan.servings.two"), value: 2 },
  ];

  useEffect(() => {
    setSelectedResult(scanResult?.result ?? null);
    setServingMultiplier(1);
    setManualQuantity("");
    setIsAdvancedOpen(false);
  }, [scanResult?.scan_id, scanResult?.result]);

  useEffect(() => {
    if (__DEV__ && scanResult?.result) {
      console.debug("[ScanResult] isPremium", isPremium);
    }
  }, [isPremium, scanResult?.scan_id, scanResult?.result]);

  async function scanSelectedAsset(asset: ImagePickerAsset) {
    try {
      const response = await scanImage(asset);
      if (!useSubscriptionStore.getState().isPremium) {
        const scansUsed = Number(response.daily_scans_used);
        const scansLimit = Number(response.daily_scans_limit);
        if (Number.isFinite(scansUsed) && Number.isFinite(scansLimit)) {
          setScanCounter({
            scansUsed: Math.max(0, scansUsed),
            scansLimit: Math.max(0, scansLimit),
          });
        } else {
          setScanCounter(null);
        }
      } else {
        setScanCounter(null);
      }
      setQuotaExhausted(null);
      void refreshUsage({ silent: true });
      setSelectedResult(response.result ?? null);
    } catch (error) {
      const quotaDetail = getAIQuotaExhaustedDetail(error);
      if (quotaDetail) {
        setQuotaExhausted(quotaDetail);
        void refreshUsage({ silent: true });
      }
    }
  }

  async function pickImage(source: "camera" | "library") {
    try {
      setSavedSummary(null);
      clearError();

      const permission =
        source === "camera"
          ? await ImagePicker.requestCameraPermissionsAsync()
          : await ImagePicker.requestMediaLibraryPermissionsAsync();

      if (!permission.granted) {
        Alert.alert(t("diary:scan.alerts.permissionTitle"), t("diary:scan.alerts.permissionMessage"));
        return;
      }

      const result =
        source === "camera"
          ? await ImagePicker.launchCameraAsync({
              allowsEditing: true,
              aspect: [4, 3],
              quality: 0.85,
            })
          : await ImagePicker.launchImageLibraryAsync({
              allowsEditing: true,
              aspect: [4, 3],
              mediaTypes: ImagePicker.MediaTypeOptions.Images,
              quality: 0.85,
            });

      if (result.canceled || !result.assets[0]) {
        return;
      }

      const asset = result.assets[0];
      setSelectedAsset(asset);
      setImageUri(asset.uri);
      await scanSelectedAsset(asset);
    } catch {
      // Picker/runtime errors are rendered from store state when available.
    }
  }

  async function handleRetry() {
    setSavedSummary(null);
    clearError();

    if (!selectedAsset) {
      await pickImage("library");
      return;
    }

    await scanSelectedAsset(selectedAsset);
  }

  function resetDraft() {
    resetScan();
    clearError();
    setImageUri(null);
    setSelectedAsset(null);
    setSelectedResult(null);
    setServingMultiplier(1);
    setManualQuantity("");
    setIsAdvancedOpen(false);
    setMealType("lunch");
  }

  function handleReset() {
    resetDraft();
    setSavedSummary(null);
  }

  function handleClosePaywall() {
    setQuotaExhausted(null);
    handleReset();
  }

  function handleUpgrade() {
    setQuotaExhausted(null);
    handleReset();
    router.push(Platform.OS === "web" ? "/(tabs)/profile" : "/paywall");
  }

  async function handleConfirm() {
    if (!scanResult) {
      return;
    }

    if (!quantityIsValid) {
      Alert.alert(t("diary:scan.alerts.invalidQuantityTitle"), t("diary:scan.alerts.invalidQuantityMessage"));
      return;
    }

    try {
      const summary: SavedScanSummary = {
        calories: Math.round(nutritionPreview?.calories ?? 0),
        imageUri,
        mealLabel: mealOptions.find((option) => option.value === mealType)?.label ?? "",
        name: selectedResult ? getFoodDisplayName(selectedResult, activeLanguage) : "",
      };
      await confirmScan({
        scan_id: scanResult.scan_id,
        quantity_g: quantityValue,
        meal_type: mealType,
        logged_at: getTodayLoggedAt(),
      });
      resetDraft();
      setSavedSummary(summary);
    } catch {
      // foodStore exposes confirm errors for inline rendering.
    }
  }

  if (savedSummary) {
    return (
      <ScrollView
        contentContainerStyle={[
          styles.content,
          styles.successContent,
          { paddingBottom: Math.max(insets.bottom, spacing.xl) }
        ]}
      >
        <View style={styles.successIcon}>
          <Check color={colors.primaryCTA} size={36} strokeWidth={3} />
        </View>
        <Text style={styles.successTitle}>{activeLanguage === "en" ? "Saved successfully!" : "Lưu thành công!"}</Text>
        <Text style={styles.successDescription}>
          {activeLanguage === "en" ? "The food was added to your diary." : "Món ăn đã được thêm vào nhật ký của bạn."}
        </Text>
        <View style={styles.savedFoodCard}>
          {savedSummary.imageUri ? <Image source={{ uri: savedSummary.imageUri }} style={styles.savedFoodImage} /> : null}
          <View style={styles.savedFoodCopy}>
            <Text style={styles.savedFoodName}>{savedSummary.name}</Text>
            <Text style={styles.savedFoodMeta}>{savedSummary.calories} kcal · {savedSummary.mealLabel}</Text>
          </View>
        </View>
        <View style={styles.successActions}>
          <Button onPress={() => router.push("/(tabs)/diary")} title={activeLanguage === "en" ? "Go to diary" : "Về nhật ký"} />
          <Button onPress={() => setSavedSummary(null)} title={activeLanguage === "en" ? "Scan again" : "Quét tiếp"} variant="secondary" />
        </View>
      </ScrollView>
    );
  }

  const hasResult = Boolean(scanResult?.result && selectedResult);

  return (
    <ScrollView
      contentContainerStyle={[
        styles.content,
        hasResult ? styles.resultContent : null,
        { paddingBottom: Math.max(insets.bottom, spacing.xl) }
      ]}
    >
      {hasResult && selectedResult && scanResult?.result ? (
        <>
          <View style={styles.resultTopBar}>
            <Pressable accessibilityRole="button" onPress={handleReset} style={styles.backButton}>
              <ArrowLeft color={colors.text} size={26} />
            </Pressable>
            <Text style={styles.resultScreenTitle}>{activeLanguage === "en" ? "AI Result" : "Kết quả AI"}</Text>
            <View style={styles.headerSpacer} />
          </View>
          <View style={styles.heroImageWrap}>
            {imageUri ? <Image source={{ uri: imageUri }} style={styles.heroImage} /> : null}
            <View style={[styles.modelBadge, styles.heroBadge, scanResult.model_used === "local_pth" ? styles.modelBadgeLocal : styles.modelBadgeAi]}>
              <Sparkles color={scanResult.model_used === "local_pth" ? colors.primaryCTA : colors.lavenderText} size={16} />
              <Text style={[styles.modelBadgeText, scanResult.model_used === "local_pth" ? styles.modelBadgeTextLocal : styles.modelBadgeTextAi]}>
                {scanResult.model_used === "local_pth" ? t("diary:scan.localModel") : t("diary:scan.aiModel")}
              </Text>
            </View>
          </View>
          <View style={styles.resultCard}>
            <View style={styles.resultTitleGroup}>
              <Text style={styles.resultTitle}>{getFoodDisplayName(selectedResult, activeLanguage)}</Text>
              <Text style={styles.resultSubtitle}>{t("diary:scan.servingSize", { grams: formatGramValue(servingSizeG) })}</Text>
            </View>
            <View style={styles.confidenceBlock}>
              <View style={styles.confidenceHeader}>
                <Text style={styles.confidenceLabel}>{t("diary:scan.confidence")}</Text>
                <Text style={[styles.confidenceValue, { color: confidenceColor }]}>{confidencePercent}%</Text>
              </View>
              <View style={styles.confidenceTrack}>
                <View style={[styles.confidenceFill, { width: `${confidencePercent}%` as `${number}%`, backgroundColor: confidenceColor }]} />
              </View>
            </View>
          </View>

          <View style={styles.resultBody}>
            {nutritionPreview ? (
              <View style={styles.per100Block}>
                <Text style={styles.sectionLabel}>{t("diary:scan.nutritionByServing")}</Text>
                <View style={styles.macroRow}>
                  <Macro label="kcal" value={`${Math.round(nutritionPreview.calories)}`} icon={<Flame color={colors.primaryCTA} size={18} />} />
                  <Macro label={t("common:nutrition.protein")} value={`${nutritionPreview.protein.toFixed(0)}g`} icon={<Zap color={colors.accent} size={18} />} />
                  <Macro label={t("common:nutrition.carbs")} value={`${nutritionPreview.carbs.toFixed(0)}g`} icon={<Wheat color={colors.carbs} size={18} />} />
                  <Macro label={t("common:nutrition.fat")} value={`${nutritionPreview.fat.toFixed(0)}g`} icon={<Droplets color={colors.fat} size={18} />} />
                </View>
                <View style={[styles.micronutrientPanel, !isPremium ? styles.micronutrientLockedPanel : null]}>
                  <View style={styles.micronutrientHeading}>
                    {!isPremium ? <Lock color={colors.text} size={18} /> : null}
                    <Text style={styles.sectionLabel}>
                      {t(isPremium ? "diary:scan.micronutrients" : "diary:scan.micronutrientsPremium")}
                    </Text>
                  </View>
                  {!isPremium ? (
                    <>
                      <Text style={styles.micronutrientNote}>{t("diary:scan.micronutrientsLocked")}</Text>
                      <Button onPress={() => router.push("/paywall")} title={t("diary:scan.upgradePremium")} />
                    </>
                  ) : micronutrientRows.length ? (
                    <View style={styles.micronutrientTable}>
                      {micronutrientRows.map((item, index) => (
                        <View
                          key={item.key}
                          style={[styles.micronutrientRow, index < micronutrientRows.length - 1 ? styles.micronutrientRowBorder : null]}
                        >
                          <Text style={styles.micronutrientName}>{item.label}</Text>
                          <Text style={styles.micronutrientValue}>{formatMicronutrientValue(item.value)} {item.unit}</Text>
                        </View>
                      ))}
                    </View>
                  ) : (
                    <Text style={styles.micronutrientNote}>{t("diary:scan.noMicronutrientsAvailable")}</Text>
                  )}
                </View>
              </View>
            ) : null}

            {alternatives.length ? (
              <View style={styles.alternativesBlock}>
                <Text style={styles.sectionLabel}>{t("diary:scan.alternatives")}</Text>
                <View style={styles.alternativeList}>
                  {alternatives.map((alternative, index) => (
                    <Pressable
                      accessibilityRole="button"
                      key={`${getAlternativeName(alternative, activeLanguage, t("diary:scan.alternativeFallback"))}-${index}`}
                      onPress={() => setSelectedResult(mergeAlternativeResult(scanResult.result!, alternative))}
                      style={styles.alternativeChip}
                    >
                      <Utensils color={colors.primaryCTA} size={14} />
                      <Text style={styles.alternativeName}>{getAlternativeName(alternative, activeLanguage, t("diary:scan.alternativeFallback"))}</Text>
                      <Text style={styles.alternativeConfidence}>{Math.round(getAlternativeConfidence(alternative) * 100)}%</Text>
                    </Pressable>
                  ))}
                </View>
              </View>
            ) : null}

            <View style={styles.selectionCard}>
              <View style={styles.quantityBlock}>
                <Text style={styles.label}>{t("diary:scan.serving")}</Text>
                <View style={styles.servingSelector}>
                  {servingOptions.map((option) => (
                    <Pressable
                      accessibilityRole="button"
                      key={option.value}
                      onPress={() => { setServingMultiplier(option.value); setManualQuantity(""); }}
                      style={[styles.servingOption, servingMultiplier === option.value ? styles.servingOptionActive : null]}
                    >
                      <Text style={[styles.servingOptionText, servingMultiplier === option.value ? styles.servingOptionTextActive : null]}>{option.label}</Text>
                    </Pressable>
                  ))}
                </View>
                <Text style={styles.servingConversion}>= {formatGramValue(quantityValue)}g</Text>
                <Pressable accessibilityRole="button" onPress={() => setIsAdvancedOpen((current) => !current)} style={styles.advancedToggle}>
                  <Text style={styles.advancedToggleText}>{t("diary:scan.advanced")}</Text>
                  {isAdvancedOpen ? <ChevronUp color={colors.textMuted} size={18} /> : <ChevronDown color={colors.textMuted} size={18} />}
                </Pressable>
                {isAdvancedOpen ? (
                  <Input keyboardType="decimal-pad" label={t("diary:scan.manualGram")} onChangeText={(value) => { setManualQuantity(value); setServingMultiplier(null); }} value={manualQuantity} />
                ) : null}
              </View>
              <Text style={styles.label}>{t("diary:scan.meal")}</Text>
              <View style={styles.segmented}>
                {mealOptions.map((item) => (
                  <Pressable accessibilityRole="button" key={item.value} onPress={() => setMealType(item.value)} style={[styles.segment, mealType === item.value ? styles.segmentActive : null]}>
                    {item.icon}
                    <Text style={[styles.segmentText, mealType === item.value ? styles.segmentTextActive : null]}>{item.label}</Text>
                  </Pressable>
                ))}
              </View>
            </View>
            {errorMessage ? <Text style={styles.error}>{errorMessage}</Text> : null}
            <Button disabled={!canConfirm} loading={isLoading} onPress={handleConfirm} title={t("diary:scan.confirmAndSave")} />
            <Button onPress={handleReset} title={t("diary:scan.clearResult")} variant="ghost" />
          </View>
        </>
      ) : (
        <View style={styles.emptyScreen}>
          <Text style={styles.title}>{t("diary:scan.title")}</Text>
          {showScanCounter ? (
            <View style={styles.scanCounter}><Text style={styles.scanCounterText}>⚡ {t("diary:scan.remainingScans", { count: remainingScans })}</Text></View>
          ) : null}
          <View style={styles.placeholder}>
            {imageUri ? (
              <Image source={{ uri: imageUri }} style={styles.preview} />
            ) : (
              <>
                <View style={styles.placeholderIcon}><Utensils color={colors.primaryCTA} size={42} /></View>
                <Text style={styles.placeholderTitle}>{t("diary:scan.noImage")}</Text>
                <Text style={styles.placeholderText}>{activeLanguage === "en" ? "Take or upload a meal photo for AI nutrition analysis." : "Chụp hoặc tải ảnh lên để AI phân tích dinh dưỡng."}</Text>
              </>
            )}
            {showScanLoading ? (
              <View
                accessibilityLabel={activeLanguage === "en" ? "AI is analyzing the meal" : "AI đang phân tích món ăn"}
                accessibilityLiveRegion="polite"
                accessibilityRole="progressbar"
                style={styles.scanLoading}
              >
                <View pointerEvents="none" style={styles.scanLoadingBackdrop} />
                <View style={styles.scanLoadingCard}>
                  <View style={styles.scanLoadingIcon}>
                    <Sparkles color={colors.primaryCTA} size={22} />
                  </View>
                  <ActivityIndicator color={colors.primaryCTA} size="large" />
                  <Text style={styles.scanLoadingTitle}>
                    {activeLanguage === "en" ? "AI is analyzing your meal" : "AI đang phân tích món ăn"}
                  </Text>
                  <Text style={styles.scanLoadingDescription}>
                    {activeLanguage === "en"
                      ? "Estimating calories and nutrition..."
                      : "Đang ước tính calo và dinh dưỡng..."}
                  </Text>
                </View>
              </View>
            ) : null}
          </View>
          {errorMessage ? <View style={styles.errorCard}><Text style={styles.error}>{errorMessage}</Text><Button loading={isLoading} onPress={handleRetry} title={t("common:actions.retry")} variant="secondary" /></View> : null}
          {!showScanLoading ? (
            <View style={styles.emptyActions}>
              <Button icon={<Camera color={colors.ctaText} size={22} />} loading={isLoading} onPress={() => pickImage("camera")} title={t("diary:scan.camera")} />
              <Button icon={<ImagePlus color={colors.primaryCTA} size={22} />} loading={isLoading} onPress={() => pickImage("library")} title={t("diary:scan.library")} variant="secondary" />
            </View>
          ) : null}
        </View>
      )}
      <PaywallModal visible={quotaExhausted !== null} quota={quotaExhausted} onClose={handleClosePaywall} onUpgrade={handleUpgrade} />
    </ScrollView>
  );
}

function Macro({ label, value, icon }: { label: string; value: string; icon?: React.ReactNode }) {
  return (
    <View style={styles.macro}>
      {icon ? <View style={styles.macroIcon}>{icon}</View> : null}
      <Text style={styles.macroValue}>{value}</Text>
      <Text style={styles.macroLabel}>{label}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  content: {
    width: "100%",
    maxWidth: 560,
    alignSelf: "center",
    padding: spacing.xl,
    paddingBottom: 120,
    gap: spacing.lg,
    backgroundColor: colors.background,
  },
  emptyScreen: {
    gap: spacing.xl,
  },
  title: {
    color: colors.primaryCTA,
    fontSize: 30,
    fontWeight: "900",
    paddingTop: spacing.lg,
    textAlign: "center",
  },
  subtitle: {
    color: colors.textMuted,
    fontSize: typography.body,
    marginTop: spacing.xs,
  },
  scanCounter: {
    alignSelf: "flex-start",
    borderRadius: radius.pill,
    backgroundColor: colors.surfaceMuted,
    paddingHorizontal: spacing.md,
    paddingVertical: spacing.sm,
    marginHorizontal: "auto",
  },
  scanCounterText: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  previewCard: {
    gap: spacing.md,
  },
  preview: {
  width: "100%",
  aspectRatio: 4 / 3,
  borderRadius: radius.lg,
  },
  placeholder: {
    width: "100%",
    minHeight: 460,
    borderRadius: radius.lg,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.md,
    overflow: "hidden",
    padding: spacing.xl,
  },
  placeholderIcon: {
    width: 92,
    height: 92,
    borderRadius: 46,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.background,
    borderWidth: 1,
    borderColor: colors.border,
  },
  placeholderTitle: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "800",
  },
  placeholderText: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 24,
    textAlign: "center",
    maxWidth: 330,
  },
  scanLoading: {
    ...StyleSheet.absoluteFillObject,
    alignItems: "center",
    justifyContent: "center",
    padding: spacing.xl,
  },
  scanLoadingBackdrop: {
    ...StyleSheet.absoluteFillObject,
    backgroundColor: colors.surface,
    opacity: 0.58,
  },
  scanLoadingCard: {
    width: "100%",
    maxWidth: 300,
    minHeight: 220,
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.md,
    paddingHorizontal: spacing.xl,
    paddingVertical: spacing.xl,
    borderRadius: radius.xl,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
  },
  scanLoadingIcon: {
    width: 48,
    height: 48,
    borderRadius: 24,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surfaceMuted,
  },
  scanLoadingTitle: {
    color: colors.textPrimary,
    fontSize: typography.subheading,
    fontWeight: "900",
    textAlign: "center",
  },
  scanLoadingDescription: {
    color: colors.textSecondary,
    fontSize: typography.body,
    lineHeight: 22,
    textAlign: "center",
  },
  buttonRow: {
    flexDirection: "row",
    gap: spacing.md,
  },
  rowButton: {
    flex: 1,
  },
  emptyActions: {
    gap: spacing.md,
  },
  successCard: {
    backgroundColor: colors.surfaceMuted,
    borderColor: colors.primary,
  },
  successText: {
    color: colors.primaryCTA,
    fontSize: typography.body,
    fontWeight: "900",
  },
  errorCard: {
    gap: spacing.md,
  },
  resultCard: {
    gap: spacing.md,
    marginTop: -36,
    marginHorizontal: spacing.md,
    padding: spacing.xl,
    borderTopLeftRadius: 30,
    borderTopRightRadius: 30,
    borderBottomLeftRadius: radius.lg,
    borderBottomRightRadius: radius.lg,
    backgroundColor: colors.surface,
    zIndex: 2,
  },
  resultHeader: {
    flexDirection: "row",
    alignItems: "flex-start",
    justifyContent: "space-between",
    gap: spacing.md,
  },
  resultTitleGroup: {
    flex: 1,
    gap: spacing.xs,
  },
  resultTitle: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
  },
  resultSubtitle: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  modelBadge: {
    minHeight: 32,
    borderRadius: radius.pill,
    flexDirection: "row",
    gap: spacing.xs,
    alignItems: "center",
    justifyContent: "center",
    paddingHorizontal: spacing.md,
  },
  modelBadgeLocal: {
    backgroundColor: colors.surface,
    borderWidth: 1,
    borderColor: colors.primary,
  },
  modelBadgeAi: {
    backgroundColor: colors.accentLavender,
    borderWidth: 1,
    borderColor: colors.accentLavender,
  },
  modelBadgeText: {
    fontSize: typography.caption,
    fontWeight: "900",
  },
  modelBadgeTextLocal: {
    color: colors.primaryCTA,
  },
  modelBadgeTextAi: {
    color: colors.lavenderText,
  },
  confidence: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  confidenceBlock: {
    gap: spacing.sm,
  },
  confidenceHeader: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
  },
  confidenceLabel: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  confidenceValue: {
    fontSize: typography.caption,
    fontWeight: "900",
  },
  confidenceTrack: {
    height: 10,
    borderRadius: radius.pill,
    backgroundColor: colors.border,
    overflow: "hidden",
  },
  confidenceFill: {
    height: "100%",
    borderRadius: radius.pill,
  },
  nutritionPreview: {
    borderRadius: radius.md,
    backgroundColor: colors.surfaceMuted,
    padding: spacing.md,
    gap: spacing.xs,
  },
  nutritionPreviewTitle: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "900",
    textTransform: "uppercase",
  },
  nutritionPreviewText: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  alternativesBlock: {
    gap: spacing.sm,
  },
  alternativeList: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.sm,
  },
  alternativeChip: {
    minHeight: 40,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
    paddingHorizontal: spacing.md,
  },
  alternativeName: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  alternativeConfidence: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  per100Block: {
    gap: spacing.sm,
  },
  micronutrientPanel: {
    gap: spacing.sm,
    padding: spacing.md,
    borderWidth: 1,
    borderColor: colors.border,
    borderRadius: radius.md,
    backgroundColor: colors.surface,
  },
  micronutrientLockedPanel: {
    borderColor: colors.accentLavender,
  },
  micronutrientHeading: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
  },
  micronutrientNote: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  micronutrientTable: {
    borderWidth: 1,
    borderColor: colors.border,
    borderRadius: radius.md,
    overflow: "hidden",
  },
  micronutrientRow: {
    minHeight: 44,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
    paddingHorizontal: spacing.md,
    paddingVertical: spacing.sm,
  },
  micronutrientRowBorder: {
    borderBottomWidth: 1,
    borderBottomColor: colors.border,
  },
  micronutrientName: {
    flex: 1,
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  micronutrientValue: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  macroRow: {
    flexDirection: "row",
    borderWidth: 1,
    borderColor: colors.border,
    borderRadius: radius.lg,
    backgroundColor: colors.surface,
    overflow: "hidden",
  },
  macroIcon: {
    marginBottom: 2,
  },
  macro: {
    flex: 1,
    minHeight: 92,
    padding: spacing.md,
    alignItems: "center",
    justifyContent: "center",
    borderRightWidth: 1,
    borderRightColor: colors.border,
  },
  macroValue: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  macroLabel: {
    color: colors.textMuted,
    fontSize: 10,
    fontWeight: "700",
  },
  label: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  quantityBlock: {
    gap: spacing.sm,
  },
  servingSelector: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.sm,
  },
  servingOption: {
    flex: 1,
    minWidth: 78,
    minHeight: 42,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    alignItems: "center",
    justifyContent: "center",
    paddingHorizontal: spacing.sm,
  },
  servingOptionActive: {
    backgroundColor: colors.primaryCTA,
    borderColor: colors.primaryCTA,
  },
  servingOptionText: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  servingOptionTextActive: {
    color: colors.ctaText,
  },
  servingConversion: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  advancedToggle: {
    minHeight: 40,
    borderRadius: radius.sm,
    backgroundColor: colors.background,
    borderWidth: 1,
    borderColor: colors.border,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    paddingHorizontal: spacing.md,
  },
  advancedToggleText: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  segmented: {
    flexDirection: "row",
    gap: spacing.sm,
  },
  segment: {
    flex: 1,
    minHeight: 48,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
    alignItems: "center",
    justifyContent: "center",
    gap: 4,
    paddingHorizontal: 4,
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
  error: {
    color: colors.danger,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  resultContent: {
    maxWidth: 560,
    padding: 0,
    gap: 0,
  },
  resultTopBar: {
    minHeight: 78,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    paddingHorizontal: spacing.lg,
    paddingTop: spacing.sm,
    backgroundColor: colors.background,
  },
  backButton: {
    width: 48,
    height: 48,
    borderRadius: 24,
    alignItems: "center",
    justifyContent: "center",
  },
  resultScreenTitle: {
    color: colors.primaryCTA,
    fontSize: typography.heading,
    fontWeight: "900",
  },
  headerSpacer: {
    width: 48,
  },
  heroImageWrap: {
    width: "100%",
    aspectRatio: 4 / 3,
    backgroundColor: colors.background,
  },
  heroImage: {
    width: "100%",
    height: "100%",
  },
  heroBadge: {
    position: "absolute",
    top: spacing.md,
    left: spacing.md,
  },
  resultBody: {
    gap: spacing.xl,
    padding: spacing.xl,
  },
  sectionLabel: {
    color: colors.textMuted,
    fontSize: typography.body,
    fontWeight: "800",
    textTransform: "uppercase",
  },
  selectionCard: {
    gap: spacing.lg,
    padding: spacing.lg,
    borderRadius: radius.lg,
    backgroundColor: colors.surface,
  },
  successContent: {
    minHeight: 760,
    justifyContent: "center",
    alignItems: "center",
    paddingHorizontal: spacing.xl,
  },
  successIcon: {
    width: 96,
    height: 96,
    borderRadius: 48,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surfaceMuted,
    marginBottom: spacing.lg,
  },
  successTitle: {
    color: colors.text,
    fontSize: 32,
    fontWeight: "900",
    textAlign: "center",
  },
  successDescription: {
    color: colors.textMuted,
    fontSize: typography.body,
    textAlign: "center",
    marginBottom: spacing.xl,
  },
  savedFoodCard: {
    width: "100%",
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.md,
    padding: spacing.md,
    borderRadius: radius.lg,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
  },
  savedFoodImage: {
    width: 72,
    height: 72,
    borderRadius: radius.md,
  },
  savedFoodCopy: {
    flex: 1,
    gap: spacing.xs,
  },
  savedFoodName: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  savedFoodMeta: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  successActions: {
    width: "100%",
    gap: spacing.md,
    marginTop: spacing.xl,
  },
});
