import { useEffect, useState } from "react";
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
} from "react-native";
import * as ImagePicker from "expo-image-picker";
import type { ImagePickerAsset } from "expo-image-picker";
import { useRouter } from "expo-router";
import { Camera, ChevronDown, ChevronUp, ImagePlus } from "lucide-react-native";
import { useTranslation } from "react-i18next";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { PaywallModal } from "@/components/ui/PaywallModal";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { getSubscription } from "@/lib/api";
import { formatDateInput, useFoodStore } from "@/stores/foodStore";
import type { AIScanAlternative, AIScanModelUsed, AIScanResult, MealType, Subscription } from "@/types/api";

const CONFIDENCE_WARNING_COLOR = "#F59E0B";

type ScanLimitPayload = {
  scansUsed: number;
  scansLimit: number;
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

function formatScanErrorMessage(error: unknown, fallbackMessage: string, freeLimitMessage: string): string {
  const message = getErrorMessage(error, fallbackMessage);
  const normalized = message.toLowerCase();

  if (
    normalized.includes("429") ||
    normalized.includes("quota") ||
    normalized.includes("limit") ||
    normalized.includes("giới hạn") ||
    normalized.includes("gioi han")
  ) {
    return freeLimitMessage;
  }

  return message;
}

function getScanLimitPayload(error: unknown): ScanLimitPayload | null {
  if (!error || typeof error !== "object") {
    return null;
  }

  const response = (error as { response?: { status?: number; data?: unknown } }).response;
  if (response?.status !== 429 || !response.data || typeof response.data !== "object") {
    return null;
  }

  const data = response.data as Record<string, unknown>;
  const detail = typeof data.detail === "object" && data.detail !== null ? data.detail as Record<string, unknown> : data;
  if (detail.error === "soft_limit_reached") {
    return { scansUsed: 5, scansLimit: 5 };
  }
  const scansUsed = Number(data.scans_used);
  const scansLimit = Number(data.scans_limit);

  return {
    scansUsed: Number.isFinite(scansUsed) ? scansUsed : 5,
    scansLimit: Number.isFinite(scansLimit) ? scansLimit : 5,
  };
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

function getConfidenceColor(confidence: number): string {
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

export default function ScanScreen() {
  const router = useRouter();
  const { i18n, t } = useTranslation(["common", "diary"]);
  const { scanImage, scanResult, confirmScan, resetScan, clearError, isLoading, error } = useFoodStore();
  const [imageUri, setImageUri] = useState<string | null>(null);
  const [selectedAsset, setSelectedAsset] = useState<ImagePickerAsset | null>(null);
  const [selectedResult, setSelectedResult] = useState<AIScanResult | null>(null);
  const [servingMultiplier, setServingMultiplier] = useState<number | null>(1);
  const [manualQuantity, setManualQuantity] = useState("");
  const [isAdvancedOpen, setIsAdvancedOpen] = useState(false);
  const [mealType, setMealType] = useState<MealType>("lunch");
  const [successMessage, setSuccessMessage] = useState<string | null>(null);
  const [subscription, setSubscription] = useState<Subscription | null>(null);
  const [scanCounter, setScanCounter] = useState<ScanLimitPayload | null>(null);
  const [paywall, setPaywall] = useState<ScanLimitPayload | null>(null);
  const errorMessage = error
    ? formatScanErrorMessage(error, t("diary:scan.errors.fallback"), t("diary:scan.errors.freeLimit"))
    : null;
  const showScanLoading = isLoading && imageUri !== null && !scanResult;
  const isPremium =
    subscription?.status === "active" &&
    (subscription.plan === "premium" || subscription.plan === "family");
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
  const alternatives = scanResult?.result?.alternatives?.slice(0, 2) ?? [];
  const activeLanguage = (i18n.resolvedLanguage ?? i18n.language).slice(0, 2);
  const mealOptions: Array<{ label: string; value: MealType }> = [
    { label: t("diary:mealTypes.breakfast"), value: "breakfast" },
    { label: t("diary:mealTypes.lunch"), value: "lunch" },
    { label: t("diary:mealTypes.dinner"), value: "dinner" },
    { label: t("diary:mealTypes.snack"), value: "snack" },
  ];
  const servingOptions: Array<{ label: string; value: number }> = [
    { label: t("diary:scan.servings.half"), value: 0.5 },
    { label: t("diary:scan.servings.one"), value: 1 },
    { label: t("diary:scan.servings.oneHalf"), value: 1.5 },
    { label: t("diary:scan.servings.two"), value: 2 },
  ];

  useEffect(() => {
    let isMounted = true;

    getSubscription()
      .then((data) => {
        if (isMounted) {
          setSubscription(data);
        }
      })
      .catch(() => {
        if (isMounted) {
          setSubscription(null);
        }
      });

    return () => {
      isMounted = false;
    };
  }, []);

  useEffect(() => {
    setSelectedResult(scanResult?.result ?? null);
    setServingMultiplier(1);
    setManualQuantity("");
    setIsAdvancedOpen(false);
  }, [scanResult?.scan_id, scanResult?.result]);

  async function scanSelectedAsset(asset: ImagePickerAsset) {
    try {
      const response = await scanImage(asset);
      setScanCounter({
        scansUsed: response.daily_scans_used,
        scansLimit: response.daily_scans_limit,
      });
      setSelectedResult(response.result ?? null);
    } catch (error) {
      const limitPayload = getScanLimitPayload(error);
      if (limitPayload) {
        setScanCounter(limitPayload);
        if (Platform.OS !== "web") {
          router.push("/paywall");
          return;
        }
        setPaywall(limitPayload);
      }
    }
  }

  async function pickImage(source: "camera" | "library") {
    try {
      setSuccessMessage(null);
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
    setSuccessMessage(null);
    clearError();

    if (!selectedAsset) {
      await pickImage("library");
      return;
    }

    await scanSelectedAsset(selectedAsset);
  }

  function handleReset() {
    resetScan();
    clearError();
    setImageUri(null);
    setSelectedAsset(null);
    setSelectedResult(null);
    setServingMultiplier(1);
    setManualQuantity("");
    setIsAdvancedOpen(false);
    setMealType("lunch");
    setSuccessMessage(null);
  }

  function handleClosePaywall() {
    setPaywall(null);
    handleReset();
  }

  function handleUpgrade() {
    setPaywall(null);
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
      await confirmScan({
        scan_id: scanResult.scan_id,
        quantity_g: quantityValue,
        meal_type: mealType,
        logged_at: getTodayLoggedAt(),
      });
      handleReset();
      setSuccessMessage(t("diary:scan.saved"));
      setTimeout(() => setSuccessMessage(null), 2000);
    } catch {
      // foodStore exposes confirm errors for inline rendering.
    }
  }

  return (
    <ScrollView contentContainerStyle={styles.content}>
      <View>
        <Text style={styles.title}>{t("diary:scan.title")}</Text>
        <Text style={styles.subtitle}>{t("diary:scan.subtitle")}</Text>
        {showScanCounter ? (
          <Text style={styles.scanCounter}>{t("diary:scan.remainingScans", { count: remainingScans })}</Text>
        ) : null}
      </View>

      {successMessage ? (
        <Card style={styles.successCard}>
          <Text style={styles.successText}>{successMessage}</Text>
        </Card>
      ) : null}

      <Card style={styles.previewCard}>
        {imageUri ? (
          <Image source={{ uri: imageUri }} style={styles.preview} />
        ) : (
          <View style={styles.placeholder}>
            <Camera color={colors.primary} size={42} />
            <Text style={styles.placeholderText}>{t("diary:scan.noImage")}</Text>
          </View>
        )}

        {showScanLoading ? (
          <View style={styles.scanLoading}>
            <ActivityIndicator color={colors.primary} />
            <Text style={styles.scanLoadingText}>{t("diary:scan.identifying")}</Text>
          </View>
        ) : null}

        <View style={styles.buttonRow}>
          <Button
            icon={<Camera color={colors.surface} size={18} />}
            loading={isLoading}
            onPress={() => pickImage("camera")}
            title={t("diary:scan.camera")}
            style={styles.rowButton}
          />
          <Button
            icon={<ImagePlus color={colors.text} size={18} />}
            loading={isLoading}
            onPress={() => pickImage("library")}
            title={t("diary:scan.library")}
            variant="secondary"
            style={styles.rowButton}
          />
        </View>
      </Card>

      {errorMessage && !scanResult ? (
        <Card style={styles.errorCard}>
          <Text style={styles.error}>{errorMessage}</Text>
          <Button loading={isLoading} onPress={handleRetry} title={t("common:actions.retry")} variant="secondary" />
        </Card>
      ) : null}

      {scanResult?.result && selectedResult ? (
        <Card style={styles.resultCard}>
          <View style={styles.resultHeader}>
            <View style={styles.resultTitleGroup}>
              <Text style={styles.resultTitle}>{getFoodDisplayName(selectedResult, activeLanguage)}</Text>
              <Text style={styles.resultSubtitle}>
                {t("diary:scan.servingSize", { grams: formatGramValue(servingSizeG) })}
              </Text>
            </View>
            <View
              style={[
                styles.modelBadge,
                scanResult.model_used === "local_pth" ? styles.modelBadgeLocal : styles.modelBadgeAi,
              ]}
            >
              <Text
                style={[
                  styles.modelBadgeText,
                  scanResult.model_used === "local_pth" ? styles.modelBadgeTextLocal : styles.modelBadgeTextAi,
                ]}
              >
                {scanResult.model_used === "local_pth" ? t("diary:scan.localModel") : t("diary:scan.aiModel")}
              </Text>
            </View>
          </View>

          <View style={styles.confidenceBlock}>
            <View style={styles.confidenceHeader}>
              <Text style={styles.confidenceLabel}>{t("diary:scan.confidence")}</Text>
              <Text style={[styles.confidenceValue, { color: confidenceColor }]}>{confidencePercent}%</Text>
            </View>
            <View style={styles.confidenceTrack}>
              <View
                style={[
                  styles.confidenceFill,
                  { width: `${confidencePercent}%` as `${number}%`, backgroundColor: confidenceColor },
                ]}
              />
            </View>
          </View>

          {nutritionPreview ? (
            <View style={styles.nutritionPreview}>
              <Text style={styles.nutritionPreviewTitle}>{t("diary:scan.nutritionByServing")}</Text>
              <Text style={styles.nutritionPreviewText}>
                {Math.round(nutritionPreview.calories)} kcal | {nutritionPreview.protein.toFixed(1)}g protein |{" "}
                {nutritionPreview.carbs.toFixed(1)}g carbs | {nutritionPreview.fat.toFixed(1)}g fat
              </Text>
            </View>
          ) : null}

          {alternatives.length ? (
            <View style={styles.alternativesBlock}>
              <Text style={styles.label}>{t("diary:scan.alternatives")}</Text>
              <View style={styles.alternativeList}>
                {alternatives.map((alternative, index) => (
                  <Pressable
                    accessibilityRole="button"
                    key={`${getAlternativeName(alternative, activeLanguage, t("diary:scan.alternativeFallback"))}-${index}`}
                    onPress={() => setSelectedResult(mergeAlternativeResult(scanResult.result!, alternative))}
                    style={styles.alternativeChip}
                  >
                    <Text style={styles.alternativeName}>
                      {getAlternativeName(alternative, activeLanguage, t("diary:scan.alternativeFallback"))}
                    </Text>
                    <Text style={styles.alternativeConfidence}>
                      {Math.round(getAlternativeConfidence(alternative) * 100)}%
                    </Text>
                  </Pressable>
                ))}
              </View>
            </View>
          ) : null}

          <View style={styles.per100Block}>
            <Text style={styles.label}>{t("diary:scan.nutritionPer100g")}</Text>
            <View style={styles.macroRow}>
              <Macro label={t("common:nutrition.calories")} value={`${selectedResult.calories_per_100g.toFixed(0)} kcal`} />
              <Macro label={t("common:nutrition.protein")} value={`${selectedResult.protein_g.toFixed(1)}g`} />
              <Macro label={t("common:nutrition.carbs")} value={`${selectedResult.carbs_g.toFixed(1)}g`} />
              <Macro label={t("common:nutrition.fat")} value={`${selectedResult.fat_g.toFixed(1)}g`} />
            </View>
          </View>

          <View style={styles.quantityBlock}>
            <Text style={styles.label}>{t("diary:scan.serving")}</Text>
            <View style={styles.servingSelector}>
              {servingOptions.map((option) => (
                <Pressable
                  accessibilityRole="button"
                  key={option.value}
                  onPress={() => {
                    setServingMultiplier(option.value);
                    setManualQuantity("");
                  }}
                  style={[
                    styles.servingOption,
                    servingMultiplier === option.value ? styles.servingOptionActive : null,
                  ]}
                >
                  <Text
                    style={[
                      styles.servingOptionText,
                      servingMultiplier === option.value ? styles.servingOptionTextActive : null,
                    ]}
                  >
                    {option.label}
                  </Text>
                </Pressable>
              ))}
            </View>
            <Text style={styles.servingConversion}>
              {t("diary:scan.servingConversion", {
                quantity: formatGramValue(quantityValue),
                serving: formatGramValue(servingSizeG),
              })}
            </Text>
            <Pressable
              accessibilityRole="button"
              onPress={() => setIsAdvancedOpen((current) => !current)}
              style={styles.advancedToggle}
            >
              <Text style={styles.advancedToggleText}>{t("diary:scan.advanced")}</Text>
              {isAdvancedOpen ? (
                <ChevronUp color={colors.textMuted} size={18} />
              ) : (
                <ChevronDown color={colors.textMuted} size={18} />
              )}
            </Pressable>
            {isAdvancedOpen ? (
              <Input
                keyboardType="decimal-pad"
                label={t("diary:scan.manualGram")}
                onChangeText={(value) => {
                  setManualQuantity(value);
                  setServingMultiplier(null);
                }}
                value={manualQuantity}
              />
            ) : null}
          </View>
          <Text style={styles.label}>{t("diary:scan.meal")}</Text>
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
          {errorMessage ? <Text style={styles.error}>{errorMessage}</Text> : null}
          <Button disabled={!canConfirm} loading={isLoading} onPress={handleConfirm} title={t("diary:scan.confirmAndSave")} />
          <Button onPress={handleReset} title={t("diary:scan.clearResult")} variant="ghost" />
        </Card>
      ) : null}
      <PaywallModal
        visible={paywall !== null}
        scansUsed={paywall?.scansUsed ?? 0}
        scansLimit={paywall?.scansLimit ?? 5}
        onClose={handleClosePaywall}
        onUpgrade={handleUpgrade}
      />
    </ScrollView>
  );
}

function Macro({ label, value }: { label: string; value: string }) {
  return (
    <View style={styles.macro}>
      <Text style={styles.macroValue}>{value}</Text>
      <Text style={styles.macroLabel}>{label}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  content: {
    padding: spacing.xl,
    gap: spacing.lg,
    backgroundColor: colors.background,
  },
  title: {
    color: colors.text,
    fontSize: typography.title,
    fontWeight: "900",
    paddingTop: spacing.lg,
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
    color: colors.primaryDark,
    fontSize: typography.caption,
    fontWeight: "900",
    marginTop: spacing.sm,
    paddingHorizontal: spacing.md,
    paddingVertical: spacing.sm,
  },
  previewCard: {
    gap: spacing.md,
  },
  preview: {
    width: "100%",
    aspectRatio: 4 / 3,
    borderRadius: radius.md,
  },
  placeholder: {
    width: "100%",
    aspectRatio: 4 / 3,
    borderRadius: radius.md,
    backgroundColor: colors.surfaceMuted,
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.sm,
  },
  placeholderText: {
    color: colors.textMuted,
    fontWeight: "700",
  },
  scanLoading: {
    minHeight: 48,
    borderRadius: radius.sm,
    backgroundColor: colors.surfaceMuted,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.sm,
  },
  scanLoadingText: {
    color: colors.textMuted,
    fontSize: typography.body,
    fontWeight: "800",
  },
  buttonRow: {
    flexDirection: "row",
    gap: spacing.md,
  },
  rowButton: {
    flex: 1,
  },
  successCard: {
    backgroundColor: colors.surfaceMuted,
    borderColor: colors.primary,
  },
  successText: {
    color: colors.primary,
    fontSize: typography.body,
    fontWeight: "900",
  },
  errorCard: {
    gap: spacing.md,
  },
  resultCard: {
    gap: spacing.md,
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
    alignItems: "center",
    justifyContent: "center",
    paddingHorizontal: spacing.md,
  },
  modelBadgeLocal: {
    backgroundColor: colors.surfaceMuted,
    borderWidth: 1,
    borderColor: colors.primary,
  },
  modelBadgeAi: {
    backgroundColor: "#F3E8FF",
    borderWidth: 1,
    borderColor: "#A855F7",
  },
  modelBadgeText: {
    fontSize: typography.caption,
    fontWeight: "900",
  },
  modelBadgeTextLocal: {
    color: colors.primary,
  },
  modelBadgeTextAi: {
    color: "#7E22CE",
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
    backgroundColor: colors.surfaceMuted,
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
    backgroundColor: colors.surfaceMuted,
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
  macroRow: {
    flexDirection: "row",
    gap: spacing.sm,
  },
  macro: {
    flex: 1,
    backgroundColor: colors.surfaceMuted,
    borderRadius: radius.sm,
    padding: spacing.sm,
    alignItems: "center",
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
    backgroundColor: colors.surfaceMuted,
    alignItems: "center",
    justifyContent: "center",
    paddingHorizontal: spacing.sm,
  },
  servingOptionActive: {
    backgroundColor: colors.primary,
    borderColor: colors.primary,
  },
  servingOptionText: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  servingOptionTextActive: {
    color: colors.surface,
  },
  servingConversion: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  advancedToggle: {
    minHeight: 40,
    borderRadius: radius.sm,
    backgroundColor: colors.surfaceMuted,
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
    minHeight: 40,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
    alignItems: "center",
    justifyContent: "center",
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
  error: {
    color: colors.danger,
    fontSize: typography.caption,
    fontWeight: "700",
  },
});
