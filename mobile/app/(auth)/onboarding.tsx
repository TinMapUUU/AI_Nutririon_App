import { useMemo, useState } from "react";
import {
  Alert,
  KeyboardAvoidingView,
  Platform,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from "react-native";
import { useRouter } from "expo-router";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";
import type { Gender } from "@/types/api";

const goals = [
  { label: "Giam can", value: "lose_weight" },
  { label: "Duy tri", value: "maintain" },
  { label: "Tang co", value: "gain_muscle" },
];

const activityLevels = [
  { label: "It van dong", value: "sedentary" },
  { label: "Nhe", value: "light" },
  { label: "Vua", value: "moderate" },
  { label: "Nhieu", value: "active" },
];

const genders: Array<{ label: string; value: Gender }> = [
  { label: "Nam", value: "male" },
  { label: "Nu", value: "female" },
  { label: "Khac", value: "other" },
];

export default function OnboardingScreen() {
  const router = useRouter();
  const { backendUser, completeOnboarding, isLoading, error } = useAuthStore();
  const [name, setName] = useState(backendUser?.name ?? "");
  const [gender, setGender] = useState<Gender>("male");
  const [height, setHeight] = useState("");
  const [weight, setWeight] = useState("");
  const [goal, setGoal] = useState("lose_weight");
  const [activityLevel, setActivityLevel] = useState("moderate");

  const canSubmit = useMemo(() => {
    return name.trim().length >= 2 && Number(height) > 80 && Number(weight) > 25;
  }, [height, name, weight]);

  async function handleSubmit() {
    try {
      await completeOnboarding({
        name: name.trim(),
        gender,
        height_cm: Number(height),
        weight_kg: Number(weight),
        goal,
        activity_level: activityLevel,
      });
      router.replace("/(tabs)");
    } catch {
      Alert.alert("Onboarding that bai", "Kiem tra thong tin va thu lai.");
    }
  }

  return (
    <KeyboardAvoidingView
      behavior={Platform.select({ ios: "padding", android: undefined })}
      style={styles.container}
    >
      <ScrollView contentContainerStyle={styles.content} keyboardShouldPersistTaps="handled">
        <View>
          <Text style={styles.title}>Thiet lap muc tieu</Text>
          <Text style={styles.subtitle}>AI Nutrition se tinh muc calo ngay dua tren thong tin nay.</Text>
        </View>

        <Card style={styles.form}>
          <Input label="Ho ten" onChangeText={setName} value={name} />
          <Text style={styles.label}>Gioi tinh</Text>
          <SegmentedControl items={genders} value={gender} onChange={setGender} />
          <View style={styles.inline}>
            <Input
              containerStyle={styles.inlineInput}
              keyboardType="decimal-pad"
              label="Chieu cao"
              onChangeText={setHeight}
              placeholder="cm"
              value={height}
            />
            <Input
              containerStyle={styles.inlineInput}
              keyboardType="decimal-pad"
              label="Can nang"
              onChangeText={setWeight}
              placeholder="kg"
              value={weight}
            />
          </View>
          <Text style={styles.label}>Muc tieu</Text>
          <SegmentedControl items={goals} value={goal} onChange={setGoal} />
          <Text style={styles.label}>Muc van dong</Text>
          <SegmentedControl items={activityLevels} value={activityLevel} onChange={setActivityLevel} />
          {error ? <Text style={styles.error}>{error}</Text> : null}
          <Button disabled={!canSubmit} loading={isLoading} onPress={handleSubmit} title="Hoan tat" />
        </Card>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}

function SegmentedControl<T extends string>({
  items,
  value,
  onChange,
}: {
  items: Array<{ label: string; value: T }>;
  value: T;
  onChange: (value: T) => void;
}) {
  return (
    <View style={styles.segmented}>
      {items.map((item) => (
        <Pressable
          accessibilityRole="button"
          key={item.value}
          onPress={() => onChange(item.value)}
          style={[styles.segment, value === item.value ? styles.segmentActive : null]}
        >
          <Text style={[styles.segmentText, value === item.value ? styles.segmentTextActive : null]}>
            {item.label}
          </Text>
        </Pressable>
      ))}
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.background,
  },
  content: {
    padding: spacing.xl,
    gap: spacing.lg,
  },
  title: {
    color: colors.text,
    fontSize: typography.title,
    fontWeight: "900",
  },
  subtitle: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
    marginTop: spacing.sm,
  },
  form: {
    gap: spacing.md,
  },
  inline: {
    flexDirection: "row",
    gap: spacing.md,
  },
  inlineInput: {
    flex: 1,
  },
  label: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  segmented: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.sm,
  },
  segment: {
    minHeight: 40,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
    paddingHorizontal: spacing.md,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surface,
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
