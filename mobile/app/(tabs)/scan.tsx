import { useState } from "react";
import {
  Alert,
  Image,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from "react-native";
import * as ImagePicker from "expo-image-picker";
import { Camera, ImagePlus } from "lucide-react-native";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { formatDateInput, useFoodStore } from "@/stores/foodStore";
import type { MealType } from "@/types/api";

const mealOptions: Array<{ label: string; value: MealType }> = [
  { label: "Sang", value: "breakfast" },
  { label: "Trua", value: "lunch" },
  { label: "Toi", value: "dinner" },
  { label: "Phu", value: "snack" },
];

const FALLBACK_ERROR_MESSAGE = "Đã xảy ra lỗi, vui lòng thử lại";

function getErrorMessage(error: unknown): string {
  if (!error) {
    return FALLBACK_ERROR_MESSAGE;
  }

  if (typeof error === "string") {
    return error || FALLBACK_ERROR_MESSAGE;
  }

  if (Array.isArray(error)) {
    return getErrorMessage(error[0]);
  }

  if (typeof error === "object") {
    const record = error as Record<string, unknown>;
    const response = record.response as { data?: unknown } | undefined;

    if (response?.data) {
      return getErrorMessage(response.data);
    }

    if (record.detail) {
      return getErrorMessage(record.detail);
    }

    if (record.message) {
      return getErrorMessage(record.message);
    }

    if (record.msg) {
      return getErrorMessage(record.msg);
    }
  }

  const text = String(error);
  return text && text !== "[object Object]" ? text : FALLBACK_ERROR_MESSAGE;
}

function getTodayLoggedAt(): string {
  return `${formatDateInput(new Date())}T12:00:00.000Z`;
}

export default function ScanScreen() {
  const { scanImage, scanResult, confirmScan, resetScan, isLoading, error } = useFoodStore();
  const [imageUri, setImageUri] = useState<string | null>(null);
  const [quantity, setQuantity] = useState("250");
  const [mealType, setMealType] = useState<MealType>("lunch");
  const errorMessage = error ? getErrorMessage(error) : null;

  async function pickImage(source: "camera" | "library") {
    try {
      const permission =
        source === "camera"
          ? await ImagePicker.requestCameraPermissionsAsync()
          : await ImagePicker.requestMediaLibraryPermissionsAsync();

      if (!permission.granted) {
        Alert.alert("Can quyen truy cap", "Hay cap quyen camera hoac thu vien anh.");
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

      setImageUri(result.assets[0].uri);
      const response = await scanImage(result.assets[0]);
      if (response.result?.estimated_quantity_g) {
        setQuantity(String(Math.round(response.result.estimated_quantity_g)));
      }
    } catch {
      Alert.alert("Scan that bai", "Khong the phan tich anh nay.");
    }
  }

  async function handleConfirm() {
    if (!scanResult) {
      return;
    }

    const quantityValue = Number(quantity);
    if (!Number.isFinite(quantityValue) || quantityValue <= 0) {
      Alert.alert("So luong khong hop le", "Nhap gram lon hon 0.");
      return;
    }

    try {
      await confirmScan({
        scan_id: scanResult.scan_id,
        quantity_g: quantityValue,
        meal_type: mealType,
        logged_at: getTodayLoggedAt(),
      });
      setImageUri(null);
      setQuantity("250");
      Alert.alert("Da luu", "Bua an da duoc them vao diary.");
    } catch {
      Alert.alert("Luu that bai", "Kiem tra ket noi backend va thu lai.");
    }
  }

  return (
    <ScrollView contentContainerStyle={styles.content}>
      <View>
        <Text style={styles.title}>AI Scan</Text>
        <Text style={styles.subtitle}>Chup anh mon an de uoc tinh calories va macro.</Text>
      </View>

      <Card style={styles.previewCard}>
        {imageUri ? (
          <Image source={{ uri: imageUri }} style={styles.preview} />
        ) : (
          <View style={styles.placeholder}>
            <Camera color={colors.primary} size={42} />
            <Text style={styles.placeholderText}>Chua co anh bua an</Text>
          </View>
        )}
        <View style={styles.buttonRow}>
          <Button
            icon={<Camera color={colors.surface} size={18} />}
            loading={isLoading}
            onPress={() => pickImage("camera")}
            title="Camera"
            style={styles.rowButton}
          />
          <Button
            icon={<ImagePlus color={colors.text} size={18} />}
            loading={isLoading}
            onPress={() => pickImage("library")}
            title="Thu vien"
            variant="secondary"
            style={styles.rowButton}
          />
        </View>
      </Card>

      {scanResult?.result ? (
        <Card style={styles.resultCard}>
          <Text style={styles.resultTitle}>
            {scanResult.result.food_name_vi || scanResult.result.food_name}
          </Text>
          <Text style={styles.confidence}>
            Do tin cay {Math.round(scanResult.result.confidence * 100)}% - Con{" "}
            {Math.max(scanResult.daily_scans_limit - scanResult.daily_scans_used, 0)} scan
          </Text>
          <View style={styles.macroRow}>
            <Macro label="Kcal/100g" value={scanResult.result.calories_per_100g.toFixed(0)} />
            <Macro label="Protein" value={`${scanResult.result.protein_g.toFixed(1)}g`} />
            <Macro label="Carbs" value={`${scanResult.result.carbs_g.toFixed(1)}g`} />
            <Macro label="Fat" value={`${scanResult.result.fat_g.toFixed(1)}g`} />
          </View>

          <Input
            keyboardType="decimal-pad"
            label="So luong (gram)"
            onChangeText={setQuantity}
            value={quantity}
          />
          <Text style={styles.label}>Bua an</Text>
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
          <Button loading={isLoading} onPress={handleConfirm} title="Xac nhan va luu" />
          <Button onPress={resetScan} title="Bo ket qua" variant="ghost" />
        </Card>
      ) : null}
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
  buttonRow: {
    flexDirection: "row",
    gap: spacing.md,
  },
  rowButton: {
    flex: 1,
  },
  resultCard: {
    gap: spacing.md,
  },
  resultTitle: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
  },
  confidence: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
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
