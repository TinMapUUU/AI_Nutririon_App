import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import {
  ActivityIndicator,
  Alert,
  FlatList,
  Image,
  Platform,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  View,
  type NativeScrollEvent,
  type NativeSyntheticEvent,
} from "react-native";
import * as ImagePicker from "expo-image-picker";
import type { ImagePickerAsset } from "expo-image-picker";
import { useFocusEffect, useRouter } from "expo-router";
import { ArrowLeft, Camera, Check, Droplets, Flame, ImagePlus, Lock, Sparkles, Trash2, Utensils, Wheat, X, Zap } from "lucide-react-native";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { useInterstitialAd } from "@/hooks/useInterstitialAd";
import { getApiFailureKind, getApiErrorMessage } from "@/lib/api";
import { getAIQuotaExhaustedDetail } from "@/lib/quota";
import { formatDateInput, useFoodStore } from "@/stores/foodStore";
import { useSubscriptionStore } from "@/stores/subscriptionStore";
import { useUsageStore } from "@/stores/usageStore";
import type { AIScanModelUsed, AIScanResult, BatchScanItemStatus, MealType } from "@/types/api";

const MAX_BATCH_SIZE = 5;
type ResultStatus = BatchScanItemStatus | "network_error" | "quota_exceeded";

type BatchResult = {
  key: string;
  asset: ImagePickerAsset;
  imageIndex: number;
  status: ResultStatus;
  scanId: string | null;
  modelUsed: AIScanModelUsed | null;
  result: AIScanResult | null;
  error: string | null;
  saved: boolean;
  deleted: boolean;
  quantityG: number;
  mealType: MealType;
};

function textFor(language: string, vi: string, en: string): string {
  return language === "en" ? en : vi;
}

function getServingSize(result: AIScanResult): number {
  const value = result.serving_size_g ?? result.estimated_quantity_g;
  return typeof value === "number" && Number.isFinite(value) && value > 0 ? value : 100;
}

function hasValidNutrition(result: AIScanResult | null): result is AIScanResult {
  return Boolean(
    result &&
      Number.isFinite(result.calories_per_100g) &&
      result.calories_per_100g > 0 &&
      [result.protein_g, result.carbs_g, result.fat_g].every((value) => Number.isFinite(value) && value >= 0),
  );
}

function foodName(result: AIScanResult, language: string): string {
  return language === "en"
    ? result.food_name || result.food_name_vi || "Food"
    : result.food_name_vi || result.food_name || "Món ăn";
}

function statusMessage(status: ResultStatus, language: string, backendMessage?: string | null): string {
  if (backendMessage && language !== "en") return backendMessage;
  const messages: Record<ResultStatus, [string, string]> = {
    success: ["Đã nhận diện", "Recognized"],
    not_recognized: ["Không nhận diện được món ăn trong ảnh.", "No food was recognized in this image."],
    upload_error: ["Ảnh không hợp lệ hoặc không được hỗ trợ.", "The image is invalid or unsupported."],
    network_error: ["Không thể kết nối đến máy chủ. Vui lòng thử lại.", "Could not connect to the server. Please try again."],
    backend_error: ["Máy chủ từ chối yêu cầu. Vui lòng thử lại.", "The server rejected the request. Please try again."],
    ai_error: ["AI không thể xử lý ảnh hoặc dữ liệu dinh dưỡng chưa đầy đủ.", "AI could not process the image or nutrition data is incomplete."],
    timeout: ["Phân tích ảnh quá thời gian. Vui lòng thử lại.", "Image analysis timed out. Please try again."],
    quota_exceeded: ["Bạn không đủ lượt quét để xử lý số ảnh đã chọn.", "You do not have enough scans for the selected images."],
  };
  return language === "en" ? messages[status][1] : messages[status][0];
}

function requestFailureStatus(error: unknown): ResultStatus {
  const kind = getApiFailureKind(error);
  if (kind === "network_error") return "network_error";
  if (kind === "timeout") return "timeout";
  if (kind === "quota_exceeded") return "quota_exceeded";
  return "backend_error";
}

function buildResult(asset: ImagePickerAsset, imageIndex: number, item?: {
  status: BatchScanItemStatus;
  scan_id: string | null;
  model_used: AIScanModelUsed | null;
  result: AIScanResult | null;
  error: { message: string } | null;
}): BatchResult {
  const validResult = item?.status === "success" && hasValidNutrition(item.result) ? item.result : null;
  const status: ResultStatus = item?.status === "success" && !validResult ? "ai_error" : item?.status ?? "backend_error";
  return {
    key: `${imageIndex}:${asset.assetId ?? asset.uri}`,
    asset,
    imageIndex,
    status,
    scanId: validResult ? item?.scan_id ?? null : null,
    modelUsed: validResult ? item?.model_used ?? null : null,
    result: validResult,
    error: item?.status === "success" && !validResult ? "Dữ liệu dinh dưỡng chưa đầy đủ." : item?.error?.message ?? null,
    saved: false,
    deleted: false,
    quantityG: validResult ? getServingSize(validResult) : 100,
    mealType: "lunch",
  };
}

function Macro({ icon, label, value }: { icon: React.ReactNode; label: string; value: string }) {
  return (
    <View style={styles.macro}>
      {icon}
      <Text style={styles.macroValue}>{value}</Text>
      <Text style={styles.macroLabel}>{label}</Text>
    </View>
  );
}

export default function ScanScreen() {
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { i18n, t } = useTranslation(["common", "diary"]);
  const language = (i18n.resolvedLanguage ?? i18n.language).slice(0, 2);
  const { scanImages, confirmScans, isLoading, clearError } = useFoodStore();
  const { summary, refreshUsage } = useUsageStore();
  const { showAdIfReady, registerSuccessfulScan } = useInterstitialAd();
  const [queue, setQueue] = useState<ImagePickerAsset[]>([]);
  const [results, setResults] = useState<BatchResult[]>([]);
  const [activeIndex, setActiveIndex] = useState(0);
  const [pageWidth, setPageWidth] = useState(1);
  const [scanBusy, setScanBusy] = useState(false);
  const [saveBusy, setSaveBusy] = useState(false);
  const [screenError, setScreenError] = useState<string | null>(null);
  const listRef = useRef<FlatList<BatchResult>>(null);

  const visibleResults = useMemo(() => results.filter((item) => !item.deleted), [results]);
  const pendingSave = visibleResults.filter(
    (item) => item.status === "success" && !item.saved && item.scanId && hasValidNutrition(item.result),
  );
  const remaining = summary?.quotas.nutrition_scan.remaining;

  useFocusEffect(useCallback(() => {
    void refreshUsage({ silent: true });
  }, [refreshUsage]));

  useEffect(() => {
    if (!visibleResults.length) {
      setActiveIndex(0);
      return;
    }
    if (activeIndex >= visibleResults.length) {
      const nextIndex = visibleResults.length - 1;
      setActiveIndex(nextIndex);
      requestAnimationFrame(() => listRef.current?.scrollToIndex({ animated: true, index: nextIndex }));
    }
  }, [activeIndex, visibleResults.length]);

  async function requestPermission(source: "camera" | "library"): Promise<boolean> {
    if (source === "camera") {
      // Trên Android 9 trở xuống (API < 29, như BlueStacks P64), expo-image-picker cần quyền lưu trữ để lưu ảnh tạm
      const androidApi = Platform.OS === "android" ? Number(Platform.Version) : 0;
      if (Platform.OS === "android" && !Number.isNaN(androidApi) && androidApi < 29) {
        try {
          const mediaStatus = await ImagePicker.getMediaLibraryPermissionsAsync();
          if (!mediaStatus.granted) {
            await ImagePicker.requestMediaLibraryPermissionsAsync();
          }
        } catch {}
      }

      try {
        const current = await ImagePicker.getCameraPermissionsAsync();
        if (current.granted) {
          return true;
        }
      } catch {}

      try {
        const requested = await ImagePicker.requestCameraPermissionsAsync();
        if (requested.granted) {
          return true;
        }
      } catch {}

      try {
        const recheck = await ImagePicker.getCameraPermissionsAsync();
        if (recheck.granted) {
          return true;
        }
      } catch {}

      Alert.alert(
        t("diary:scan.alerts.permissionTitle"),
        textFor(
          language,
          "Hãy cấp quyền Camera cho Mupy trong Cài đặt ứng dụng để chụp ảnh bữa ăn.",
          "Please allow Camera permission for Mupy in app settings to take food photos."
        )
      );
      return false;
    }

    if (source === "library") {
      // Photo picker trên Android không cần quyền storage runtime
      if (Platform.OS === "android") {
        return true;
      }
      try {
        const current = await ImagePicker.getMediaLibraryPermissionsAsync();
        if (current.granted) {
          return true;
        }
        const requested = await ImagePicker.requestMediaLibraryPermissionsAsync();
        if (requested.granted) {
          return true;
        }
      } catch {
        return true;
      }

      Alert.alert(
        t("diary:scan.alerts.permissionTitle"),
        textFor(
          language,
          "Hãy cấp quyền Thư viện ảnh cho Mupy trong Cài đặt để chọn ảnh bữa ăn.",
          "Please allow photo access for Mupy in app settings to pick food photos."
        )
      );
      return false;
    }

    return true;
  }

  async function pickImages(source: "camera" | "library") {
    if (queue.length >= MAX_BATCH_SIZE) {
      Alert.alert(textFor(language, "Tối đa 5 ảnh", "Maximum 5 images"));
      return;
    }
    try {
      if (!(await requestPermission(source))) return;
      let picked: ImagePicker.ImagePickerResult;
      if (source === "camera") {
        try {
          picked = await ImagePicker.launchCameraAsync({ allowsEditing: true, aspect: [4, 3], quality: 0.85 });
        } catch {
          // Fallback mở camera không qua crop activity nếu thiết bị không hỗ trợ
          picked = await ImagePicker.launchCameraAsync({ quality: 0.85 });
        }
      } else {
        picked = await ImagePicker.launchImageLibraryAsync({
          allowsMultipleSelection: true,
          selectionLimit: MAX_BATCH_SIZE - queue.length,
          mediaTypes: ImagePicker.MediaTypeOptions.Images,
          quality: 0.85,
        });
      }
      if (picked.canceled) return;
      setScreenError(null);
      setQueue((current) => {
        const knownUris = new Set(current.map((asset) => asset.uri));
        const additions = picked.assets.filter((asset) => !knownUris.has(asset.uri));
        return [...current, ...additions].slice(0, MAX_BATCH_SIZE);
      });
    } catch (error) {
      const errorMsg = getApiErrorMessage(error);
      const lower = errorMsg.toLowerCase();
      if (
        lower.includes("rejected permissions") ||
        lower.includes("user rejected") ||
        lower.includes("permission") ||
        lower.includes("denied")
      ) {
        Alert.alert(
          t("diary:scan.alerts.permissionTitle"),
          source === "camera"
            ? textFor(
                language,
                "Hãy cấp quyền Camera cho Mupy trong Cài đặt ứng dụng để chụp ảnh bữa ăn.",
                "Please allow Camera permission for Mupy in app settings to take food photos."
              )
            : textFor(
                language,
                "Hãy cấp quyền Thư viện ảnh cho Mupy trong Cài đặt để chọn ảnh bữa ăn.",
                "Please allow photo access for Mupy in app settings to pick food photos."
              )
        );
      } else {
        setScreenError(errorMsg);
      }
    }
  }

  async function handleScan() {
    if (!queue.length || scanBusy) return;
    setScanBusy(true);
    setScreenError(null);
    clearError();
    try {
      const latestUsage = await refreshUsage({ silent: true });
      const latestRemaining = latestUsage?.quotas.nutrition_scan.remaining;
      if (typeof latestRemaining === "number" && latestRemaining < queue.length) {
        setScreenError(statusMessage("quota_exceeded", language));
        return;
      }
      const response = await scanImages(queue);
      setResults(queue.map((asset, index) => buildResult(
        asset,
        index,
        response.items.find((candidate) => candidate.image_index === index),
      )));
      setActiveIndex(0);
      void refreshUsage({ silent: true });
    } catch (error) {
      const failureStatus = getAIQuotaExhaustedDetail(error) ? "quota_exceeded" : requestFailureStatus(error);
      setScreenError(statusMessage(failureStatus, language));
      void refreshUsage({ silent: true });
    } finally {
      setScanBusy(false);
    }
  }

  async function retryItem(target: BatchResult) {
    if (scanBusy) return;
    setScanBusy(true);
    try {
      const latestUsage = await refreshUsage({ silent: true });
      if (latestUsage && latestUsage.quotas.nutrition_scan.remaining < 1) {
        setScreenError(statusMessage("quota_exceeded", language));
        return;
      }
      const response = await scanImages([target.asset]);
      const replacement = buildResult(target.asset, target.imageIndex, response.items[0]);
      setResults((current) => current.map((item) => item.key === target.key ? { ...replacement, key: target.key } : item));
      setScreenError(null);
      void refreshUsage({ silent: true });
    } catch (error) {
      const status = getAIQuotaExhaustedDetail(error) ? "quota_exceeded" : requestFailureStatus(error);
      setResults((current) => current.map((item) => item.key === target.key
        ? { ...item, status, error: statusMessage(status, language) }
        : item));
      void refreshUsage({ silent: true });
    } finally {
      setScanBusy(false);
    }
  }

  function deleteCurrent() {
    const target = visibleResults[activeIndex];
    if (!target) return;
    Alert.alert(
      textFor(language, "Xóa kết quả này?", "Delete this result?"),
      textFor(language, "Bạn có chắc muốn xóa kết quả này khỏi danh sách? Lượt quét sẽ không được hoàn lại.", "Remove this result from the list? The scan usage will not be refunded."),
      [
        { text: textFor(language, "Hủy", "Cancel"), style: "cancel" },
        {
          text: textFor(language, "Xóa", "Delete"),
          style: "destructive",
          onPress: () => setResults((current) => current.map((item) => item.key === target.key ? { ...item, deleted: true } : item)),
        },
      ],
    );
  }

  function updateResult(key: string, patch: Partial<BatchResult>) {
    setResults((current) => current.map((item) => item.key === key ? { ...item, ...patch } : item));
  }

  async function handleSaveAll() {
    if (!pendingSave.length || saveBusy) return;
    setSaveBusy(true);
    setScreenError(null);
    const loggedAt = `${formatDateInput(new Date())}T12:00:00.000Z`;
    try {
      const outcomes = await confirmScans(pendingSave.map((item) => ({
        scan_id: item.scanId!,
        quantity_g: item.quantityG,
        meal_type: item.mealType,
        logged_at: loggedAt,
      })));
      const savedIds = new Set(outcomes.filter((item) => item.response).map((item) => item.payload.scan_id));
      const saveErrors = new Map(outcomes.filter((item) => item.error).map((item) => [item.payload.scan_id, item.error!]));
      setResults((current) => current.map((item) => {
        if (!item.scanId) return item;
        if (savedIds.has(item.scanId)) return { ...item, saved: true, error: null };
        if (saveErrors.has(item.scanId)) return { ...item, saved: false, error: saveErrors.get(item.scanId)! };
        return item;
      }));
      const failures = outcomes.filter((item) => item.error);
      if (failures.length) {
        setScreenError(textFor(language, `Đã lưu ${savedIds.size} món; ${failures.length} món lỗi và chưa được đánh dấu đã lưu.`, `Saved ${savedIds.size}; ${failures.length} failed and remain unsaved.`));
      } else {
        // Ghi nhận lượt lưu thành công (cho Grace Period counting)
        await registerSuccessfulScan();
        
        Alert.alert(
          textFor(language, "Lưu thành công", "Saved successfully"),
          textFor(language, `${savedIds.size} món đã được thêm vào nhật ký.`, `${savedIds.size} items were added to your diary.`),
          [
            { text: textFor(language, "Ở lại", "Stay"), style: "cancel" },
            {
              text: textFor(language, "Về nhật ký", "Go to diary"),
              onPress: async () => {
                // Điểm chuyển tiếp tự nhiên: user đã xem kết quả, đã xác nhận lưu,
                // giờ mới hiện Interstitial (nếu đủ điều kiện cap)
                await showAdIfReady();
                router.push("/(tabs)/diary");
              },
            },
          ],
        );
      }
    } catch (error) {
      setScreenError(getApiErrorMessage(error));
    } finally {
      setSaveBusy(false);
    }
  }

  function resetAll() {
    setQueue([]);
    setResults([]);
    setActiveIndex(0);
    setScreenError(null);
    clearError();
  }

  function onCarouselEnd(event: NativeSyntheticEvent<NativeScrollEvent>) {
    if (pageWidth <= 0) return;
    setActiveIndex(Math.max(0, Math.min(visibleResults.length - 1, Math.round(event.nativeEvent.contentOffset.x / pageWidth))));
  }

  if (results.length) {
    if (!visibleResults.length) {
      return (
        <View style={[styles.emptyResult, { paddingBottom: Math.max(insets.bottom, spacing.xl) }]}>
          <Utensils color={colors.primaryCTA} size={56} />
          <Text style={styles.emptyTitle}>{textFor(language, "Không còn kết quả", "No results left")}</Text>
          <Text style={styles.mutedText}>{textFor(language, "Các lượt quét đã dùng không được hoàn lại.", "Used scan quota is not refunded.")}</Text>
          <Button onPress={resetAll} title={textFor(language, "Chọn ảnh mới", "Choose new images")} />
        </View>
      );
    }

    return (
      <View onLayout={(event) => setPageWidth(Math.max(1, event.nativeEvent.layout.width))} style={styles.resultScreen}>
        <View style={styles.resultHeader}>
          <Pressable accessibilityRole="button" onPress={resetAll} style={styles.iconButton}>
            <ArrowLeft color={colors.text} size={25} />
          </Pressable>
          <Text style={styles.headerTitle}>{textFor(language, "Kết quả AI", "AI results")}</Text>
          <Pressable accessibilityRole="button" onPress={deleteCurrent} style={styles.iconButton}>
            <Trash2 color={colors.danger} size={22} />
          </Pressable>
        </View>

        <FlatList
          data={visibleResults}
          decelerationRate="fast"
          getItemLayout={(_, index) => ({ index, length: pageWidth, offset: pageWidth * index })}
          horizontal
          keyExtractor={(item) => item.key}
          onMomentumScrollEnd={onCarouselEnd}
          pagingEnabled
          ref={listRef}
          renderItem={({ item }) => (
            <ScrollView contentContainerStyle={styles.slide} showsVerticalScrollIndicator={false} style={{ width: pageWidth }}>
              <Image source={{ uri: item.asset.uri }} style={styles.heroImage} />
              {item.status === "success" && item.result ? (
                <SuccessResult item={item} language={language} onUpdate={(patch) => updateResult(item.key, patch)} />
              ) : (
                <View style={styles.errorPanel}>
                  <Text style={styles.errorTitle}>{textFor(language, "Không thể xử lý ảnh", "Could not process image")}</Text>
                  <Text style={styles.errorText}>{statusMessage(item.status, language, item.error)}</Text>
                  <Button loading={scanBusy && isLoading} onPress={() => void retryItem(item)} title={textFor(language, "Thử lại ảnh này", "Retry this image")} variant="secondary" />
                </View>
              )}
            </ScrollView>
          )}
          showsHorizontalScrollIndicator={false}
        />

        <View style={styles.dots}>
          {visibleResults.map((item, index) => <View key={item.key} style={[styles.dot, index === activeIndex ? styles.dotActive : null]} />)}
        </View>
        {screenError ? <Text style={styles.screenError}>{screenError}</Text> : null}
        <View style={[styles.stickyAction, { paddingBottom: Math.max(insets.bottom, spacing.md) }]}>
          <Button
            disabled={!pendingSave.length}
            loading={saveBusy}
            onPress={() => void handleSaveAll()}
            title={pendingSave.length
              ? textFor(language, `Lưu tất cả (${pendingSave.length})`, `Save all (${pendingSave.length})`)
              : textFor(language, "Không còn kết quả cần lưu", "No unsaved results")}
          />
        </View>
      </View>
    );
  }

  return (
    <ScrollView contentContainerStyle={[styles.queueScreen, { paddingBottom: Math.max(insets.bottom + 96, 120) }]}>
      <Text style={styles.title}>{t("diary:scan.title")}</Text>
      <Text style={styles.subtitle}>{textFor(language, "Chọn từ 1–5 ảnh, kiểm tra hàng chờ rồi xác nhận quét.", "Choose 1–5 images, review the queue, then confirm scan.")}</Text>
      {typeof remaining === "number" ? <View style={styles.quotaPill}><Text style={styles.quotaText}>{textFor(language, `Còn ${remaining} lượt quét`, `${remaining} scans remaining`)}</Text></View> : null}

      {!queue.length ? (
        <View style={styles.placeholder}>
          <ImagePlus color={colors.primaryCTA} size={54} />
          <Text style={styles.emptyTitle}>{t("diary:scan.noImage")}</Text>
          <Text style={styles.mutedText}>{textFor(language, "Mỗi ảnh tương ứng một kết quả trong carousel ngang.", "Each image becomes one page in the horizontal carousel.")}</Text>
        </View>
      ) : (
        <View style={styles.queueGrid}>
          {queue.map((asset, index) => (
            <View key={`${asset.assetId ?? asset.uri}:${index}`} style={styles.queueItem}>
              <Image source={{ uri: asset.uri }} style={styles.queueImage} />
              <View style={styles.queueNumber}><Text style={styles.queueNumberText}>{index + 1}</Text></View>
              <Pressable accessibilityRole="button" onPress={() => setQueue((current) => current.filter((_, itemIndex) => itemIndex !== index))} style={styles.removeButton}>
                <X color={colors.ctaText} size={17} />
              </Pressable>
            </View>
          ))}
        </View>
      )}

      {screenError ? <Text style={styles.screenError}>{screenError}</Text> : null}
      {scanBusy ? <View accessibilityLiveRegion="polite" style={styles.loadingPanel}><ActivityIndicator color={colors.primaryCTA} size="large" /><Text style={styles.loadingText}>{textFor(language, `Đang phân tích ${queue.length} ảnh...`, `Analyzing ${queue.length} images...`)}</Text></View> : null}
      <View style={styles.queueActions}>
        <Button disabled={queue.length >= MAX_BATCH_SIZE} icon={<ImagePlus color={colors.primaryCTA} size={20} />} onPress={() => void pickImages("library")} title={t("diary:scan.library")} variant="secondary" />
        <Button disabled={queue.length >= MAX_BATCH_SIZE} icon={<Camera color={colors.primaryCTA} size={20} />} onPress={() => void pickImages("camera")} title={t("diary:scan.camera")} variant="secondary" />
        <Button disabled={!queue.length || queue.length > MAX_BATCH_SIZE} loading={scanBusy} onPress={() => void handleScan()} title={textFor(language, `Quét ${queue.length} ảnh`, `Scan ${queue.length} image${queue.length === 1 ? "" : "s"}`)} />
      </View>
    </ScrollView>
  );
}

function SuccessResult({ item, language, onUpdate }: { item: BatchResult; language: string; onUpdate: (patch: Partial<BatchResult>) => void }) {
  const { t } = useTranslation(["common", "diary"]);
  const router = useRouter();
  const isPremium = useSubscriptionStore((state) => state.isPremium || state.backendEntitled);
  const result = item.result!;
  const multiplier = item.quantityG / 100;
  const mealOptions: Array<[MealType, string]> = [
    ["breakfast", t("diary:mealTypes.breakfast")],
    ["lunch", t("diary:mealTypes.lunch")],
    ["dinner", t("diary:mealTypes.dinner")],
    ["snack", t("diary:mealTypes.snack")],
  ];
  const serving = getServingSize(result);
  const micronutrients = [
    [t("diary:scan.nutrientLabels.vitaminA"), result.vitamins?.vitamin_a_mcg, "mcg"],
    [t("diary:scan.nutrientLabels.vitaminC"), result.vitamins?.vitamin_c_mg, "mg"],
    [t("diary:scan.nutrientLabels.vitaminD"), result.vitamins?.vitamin_d_mcg, "mcg"],
    [t("diary:scan.nutrientLabels.vitaminE"), result.vitamins?.vitamin_e_mg, "mg"],
    [t("diary:scan.nutrientLabels.vitaminB12"), result.vitamins?.vitamin_b12_mcg, "mcg"],
    [t("diary:scan.nutrientLabels.calcium"), result.minerals?.calcium_mg, "mg"],
    [t("diary:scan.nutrientLabels.iron"), result.minerals?.iron_mg, "mg"],
    [t("diary:scan.nutrientLabels.magnesium"), result.minerals?.magnesium_mg, "mg"],
    [t("diary:scan.nutrientLabels.potassium"), result.minerals?.potassium_mg, "mg"],
    [t("diary:scan.nutrientLabels.zinc"), result.minerals?.zinc_mg, "mg"],
    [t("diary:scan.nutrientLabels.phosphorus"), result.minerals?.phosphorus_mg, "mg"],
  ].filter((row): row is [string, number, string] => typeof row[1] === "number" && Number.isFinite(row[1]) && row[1] >= 0);

  return (
    <View style={styles.resultCard}>
      <View style={styles.resultTitleRow}>
        <View style={styles.resultTitleGroup}>
          <Text style={styles.resultTitle}>{foodName(result, language)}</Text>
          <Text style={styles.resultSubtitle}>{Math.round(item.quantityG)}g</Text>
        </View>
        {item.saved ? (
          <View style={styles.savedBadge}><Check color={colors.primaryCTA} size={16} /><Text style={styles.savedText}>{textFor(language, "Đã lưu", "Saved")}</Text></View>
        ) : (
          <View style={styles.modelBadge}><Sparkles color={colors.primaryCTA} size={15} /><Text style={styles.modelText}>{item.modelUsed === "local_pth" ? t("diary:scan.localModel") : t("diary:scan.aiModel")}</Text></View>
        )}
      </View>
      {item.error ? <Text style={styles.saveError}>{item.error}</Text> : null}
      <View style={styles.macroRow}>
        <Macro icon={<Flame color={colors.primaryCTA} size={18} />} label="kcal" value={`${Math.round(result.calories_per_100g * multiplier)}`} />
        <Macro icon={<Zap color={colors.accent} size={18} />} label={t("common:nutrition.protein")} value={`${Math.round(result.protein_g * multiplier)}g`} />
        <Macro icon={<Wheat color={colors.carbs} size={18} />} label={t("common:nutrition.carbs")} value={`${Math.round(result.carbs_g * multiplier)}g`} />
        <Macro icon={<Droplets color={colors.fat} size={18} />} label={t("common:nutrition.fat")} value={`${Math.round(result.fat_g * multiplier)}g`} />
      </View>
      <View style={styles.micronutrientPanel}>
        <View style={styles.micronutrientHeading}>
          {!isPremium ? <Lock color={colors.text} size={17} /> : null}
          <Text style={styles.sectionLabel}>{t(isPremium ? "diary:scan.micronutrients" : "diary:scan.micronutrientsPremium")}</Text>
        </View>
        {!isPremium ? (
          <>
            <Text style={styles.mutedText}>{t("diary:scan.micronutrientsLocked")}</Text>
            <Button onPress={() => router.push("/paywall")} title={t("diary:scan.upgradePremium")} />
          </>
        ) : micronutrients.length ? (
          micronutrients.map(([label, value, unit]) => (
            <View key={label} style={styles.micronutrientRow}>
              <Text style={styles.micronutrientLabel}>{label}</Text>
              <Text style={styles.micronutrientValue}>{Math.round(value * multiplier * 10) / 10} {unit}</Text>
            </View>
          ))
        ) : (
          <Text style={styles.mutedText}>{t("diary:scan.noMicronutrientsAvailable")}</Text>
        )}
      </View>
      <Text style={styles.sectionLabel}>{t("diary:scan.serving")}</Text>
      <View style={styles.optionRow}>
        {[0.5, 1, 1.5, 2].map((value) => {
          const selected = Math.abs(item.quantityG - serving * value) < 0.01;
          return <Pressable key={value} onPress={() => onUpdate({ quantityG: serving * value })} style={[styles.option, selected ? styles.optionActive : null]}><Text style={[styles.optionText, selected ? styles.optionTextActive : null]}>{value}×</Text></Pressable>;
        })}
      </View>
      <Text style={styles.sectionLabel}>{t("diary:scan.meal")}</Text>
      <View style={styles.optionRow}>
        {mealOptions.map(([value, label]) => <Pressable key={value} onPress={() => onUpdate({ mealType: value })} style={[styles.option, item.mealType === value ? styles.optionActive : null]}><Text numberOfLines={1} style={[styles.optionText, item.mealType === value ? styles.optionTextActive : null]}>{label}</Text></Pressable>)}
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  queueScreen: { width: "100%", maxWidth: 560, alignSelf: "center", padding: spacing.xl, gap: spacing.lg },
  title: { color: colors.primaryCTA, fontSize: 30, fontWeight: "900", textAlign: "center", paddingTop: spacing.lg },
  subtitle: { color: colors.textMuted, fontSize: typography.body, lineHeight: 23, textAlign: "center" },
  quotaPill: { alignSelf: "center", paddingHorizontal: spacing.md, paddingVertical: spacing.sm, borderRadius: radius.pill, backgroundColor: colors.surfaceMuted },
  quotaText: { color: colors.primaryCTA, fontSize: typography.caption, fontWeight: "900" },
  placeholder: { minHeight: 360, borderRadius: radius.lg, borderWidth: 1, borderColor: colors.border, backgroundColor: colors.surface, alignItems: "center", justifyContent: "center", gap: spacing.md, padding: spacing.xl },
  emptyTitle: { color: colors.text, fontSize: typography.heading, fontWeight: "900", textAlign: "center" },
  mutedText: { color: colors.textMuted, fontSize: typography.body, lineHeight: 23, textAlign: "center" },
  queueGrid: { flexDirection: "row", flexWrap: "wrap", gap: spacing.md },
  queueItem: { width: "47%", aspectRatio: 1, borderRadius: radius.lg, overflow: "hidden", backgroundColor: colors.surface },
  queueImage: { width: "100%", height: "100%" },
  queueNumber: { position: "absolute", left: spacing.sm, bottom: spacing.sm, width: 28, height: 28, borderRadius: 14, backgroundColor: colors.primaryCTA, alignItems: "center", justifyContent: "center" },
  queueNumberText: { color: colors.ctaText, fontWeight: "900" },
  removeButton: { position: "absolute", right: spacing.sm, top: spacing.sm, width: 34, height: 34, borderRadius: 17, backgroundColor: colors.danger, alignItems: "center", justifyContent: "center" },
  queueActions: { gap: spacing.md },
  loadingPanel: { flexDirection: "row", alignItems: "center", justifyContent: "center", gap: spacing.md, padding: spacing.md },
  loadingText: { color: colors.text, fontWeight: "800" },
  screenError: { color: colors.danger, fontSize: typography.caption, fontWeight: "800", textAlign: "center", paddingHorizontal: spacing.lg },
  saveError: { color: colors.danger, fontSize: typography.caption, fontWeight: "800" },
  resultScreen: { flex: 1, backgroundColor: colors.background },
  resultHeader: { minHeight: 70, flexDirection: "row", alignItems: "center", justifyContent: "space-between", paddingHorizontal: spacing.md, backgroundColor: colors.surface, borderBottomWidth: 1, borderBottomColor: colors.border },
  headerTitle: { color: colors.primaryCTA, fontSize: typography.heading, fontWeight: "900" },
  iconButton: { width: 48, height: 48, borderRadius: 24, alignItems: "center", justifyContent: "center" },
  slide: { paddingBottom: spacing.xl },
  heroImage: { width: "100%", aspectRatio: 4 / 3, backgroundColor: colors.surfaceMuted },
  resultCard: { marginTop: -28, marginHorizontal: spacing.md, padding: spacing.xl, gap: spacing.lg, borderRadius: radius.xl, backgroundColor: colors.surface },
  resultTitleRow: { flexDirection: "row", alignItems: "flex-start", justifyContent: "space-between", gap: spacing.md },
  resultTitleGroup: { flex: 1, gap: spacing.xs },
  resultTitle: { color: colors.text, fontSize: typography.heading, fontWeight: "900" },
  resultSubtitle: { color: colors.textMuted, fontSize: typography.body, fontWeight: "800" },
  modelBadge: { flexDirection: "row", alignItems: "center", gap: spacing.xs, borderRadius: radius.pill, backgroundColor: colors.surfaceMuted, paddingHorizontal: spacing.sm, paddingVertical: spacing.sm },
  modelText: { color: colors.primaryCTA, fontSize: 11, fontWeight: "900" },
  savedBadge: { flexDirection: "row", alignItems: "center", gap: spacing.xs, borderRadius: radius.pill, backgroundColor: colors.surfaceMuted, paddingHorizontal: spacing.md, paddingVertical: spacing.sm },
  savedText: { color: colors.primaryCTA, fontSize: typography.caption, fontWeight: "900" },
  macroRow: { flexDirection: "row", borderWidth: 1, borderColor: colors.border, borderRadius: radius.lg, overflow: "hidden" },
  macro: { flex: 1, minHeight: 92, alignItems: "center", justifyContent: "center", gap: 3, padding: spacing.sm, borderRightWidth: 1, borderRightColor: colors.border },
  macroValue: { color: colors.text, fontSize: typography.body, fontWeight: "900" },
  macroLabel: { color: colors.textMuted, fontSize: 10, fontWeight: "700" },
  sectionLabel: { color: colors.text, fontSize: typography.caption, fontWeight: "900", textTransform: "uppercase" },
  micronutrientPanel: { gap: spacing.sm, padding: spacing.md, borderWidth: 1, borderColor: colors.border, borderRadius: radius.md, backgroundColor: colors.background },
  micronutrientHeading: { flexDirection: "row", alignItems: "center", gap: spacing.sm },
  micronutrientRow: { minHeight: 38, flexDirection: "row", alignItems: "center", justifyContent: "space-between", gap: spacing.md, borderTopWidth: 1, borderTopColor: colors.border },
  micronutrientLabel: { flex: 1, color: colors.text, fontSize: typography.caption, fontWeight: "700" },
  micronutrientValue: { color: colors.primaryCTA, fontSize: typography.caption, fontWeight: "900" },
  optionRow: { flexDirection: "row", gap: spacing.sm },
  option: { flex: 1, minHeight: 42, borderRadius: radius.pill, borderWidth: 1, borderColor: colors.border, alignItems: "center", justifyContent: "center", paddingHorizontal: 3 },
  optionActive: { backgroundColor: colors.primaryCTA, borderColor: colors.primaryCTA },
  optionText: { color: colors.text, fontSize: 11, fontWeight: "800" },
  optionTextActive: { color: colors.ctaText },
  errorPanel: { margin: spacing.xl, padding: spacing.xl, gap: spacing.lg, borderRadius: radius.lg, backgroundColor: colors.surface, borderWidth: 1, borderColor: colors.border },
  errorTitle: { color: colors.danger, fontSize: typography.heading, fontWeight: "900", textAlign: "center" },
  errorText: { color: colors.textMuted, fontSize: typography.body, lineHeight: 23, textAlign: "center" },
  dots: { minHeight: 28, flexDirection: "row", alignItems: "center", justifyContent: "center", gap: spacing.sm },
  dot: { width: 8, height: 8, borderRadius: 4, backgroundColor: colors.border },
  dotActive: { width: 11, height: 11, borderRadius: 6, backgroundColor: colors.primaryCTA },
  stickyAction: { paddingHorizontal: spacing.xl, paddingTop: spacing.md, backgroundColor: colors.surface, borderTopWidth: 1, borderTopColor: colors.border },
  emptyResult: { flex: 1, alignItems: "center", justifyContent: "center", gap: spacing.lg, padding: spacing.xl, backgroundColor: colors.background },
});
