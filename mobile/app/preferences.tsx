import { useEffect, useState } from "react";
import { Alert, Pressable, ScrollView, StyleSheet, Text, View } from "react-native";
import { useRouter } from "expo-router";
import { ArrowLeft, Check } from "lucide-react-native";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";

const CUISINES = ["vietnamese", "asian", "mediterranean", "international"] as const;

function parseList(value: string): string[] {
  return [...new Set(value.split(",").map((item) => item.trim().toLowerCase()).filter(Boolean))];
}

export default function PreferencesScreen() {
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { t } = useTranslation(["common", "settings"]);
  const { backendUser, isLoading, updateProfileMeasurement } = useAuthStore();
  const profile = backendUser?.profile;
  const [cuisines, setCuisines] = useState<string[]>([]);
  const [dietary, setDietary] = useState("");
  const [allergies, setAllergies] = useState("");

  useEffect(() => {
    setCuisines(profile?.cuisine_preferences ?? []);
    setDietary((profile?.dietary_preferences ?? []).join(", "));
    setAllergies((profile?.allergies ?? []).join(", "));
  }, [profile]);

  async function save() {
    try {
      await updateProfileMeasurement({
        cuisine_preferences: cuisines,
        dietary_preferences: parseList(dietary),
        allergies: parseList(allergies),
      });
      router.back();
    } catch {
      Alert.alert(t("settings:preferences.saveFailed"));
    }
  }

  return (
    <ScrollView contentContainerStyle={[styles.page, { paddingTop: Math.max(insets.top, spacing.lg), paddingBottom: Math.max(insets.bottom, spacing.xl) }]} keyboardShouldPersistTaps="handled">
      <View style={styles.content}>
        <Button icon={<ArrowLeft color={colors.text} size={18} />} onPress={() => router.back()} title={t("common:actions.back")} variant="ghost" style={styles.back} />
        <View>
          <Text style={styles.title}>{t("settings:preferences.title")}</Text>
          <Text style={styles.subtitle}>{t("settings:preferences.subtitle")}</Text>
        </View>
        <Card style={styles.card}>
          <Text style={styles.label}>{t("settings:preferences.cuisine")}</Text>
          <View style={styles.chips}>
            {CUISINES.map((item) => {
              const selected = cuisines.includes(item);
              return (
                <Pressable key={item} accessibilityRole="button" accessibilityState={{ selected }} onPress={() => setCuisines((current) => selected ? current.filter((value) => value !== item) : [...current, item])} style={[styles.chip, selected ? styles.chipSelected : null]}>
                  {selected ? <Check color={colors.ctaText} size={16} /> : null}
                  <Text style={[styles.chipText, selected ? styles.chipTextSelected : null]}>{t(`settings:preferences.cuisines.${item}`)}</Text>
                </Pressable>
              );
            })}
          </View>
          <Input label={t("settings:preferences.dietary")} onChangeText={setDietary} placeholder={t("settings:preferences.dietaryHint")} value={dietary} />
          <Input label={t("settings:preferences.allergies")} onChangeText={setAllergies} placeholder={t("settings:preferences.allergiesHint")} value={allergies} />
          <Text style={styles.note}>{t("settings:preferences.languageSeparate")}</Text>
          <Button loading={isLoading} onPress={save} title={t("common:actions.save")} />
        </Card>
      </View>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  page: { flexGrow: 1, backgroundColor: colors.background, padding: spacing.xl },
  content: { width: "100%", maxWidth: 560, alignSelf: "center", gap: spacing.lg },
  back: { alignSelf: "flex-start", paddingHorizontal: 0 },
  title: { color: colors.text, fontSize: typography.title, fontWeight: "900" },
  subtitle: { color: colors.textMuted, fontSize: typography.body, lineHeight: 22, marginTop: spacing.xs },
  card: { gap: spacing.lg },
  label: { color: colors.text, fontSize: typography.body, fontWeight: "900" },
  chips: { flexDirection: "row", flexWrap: "wrap", gap: spacing.sm },
  chip: { minHeight: 48, flexDirection: "row", alignItems: "center", gap: spacing.xs, borderRadius: radius.pill, borderWidth: 1, borderColor: colors.border, paddingHorizontal: spacing.md },
  chipSelected: { backgroundColor: colors.primaryCTA, borderColor: colors.primaryCTA },
  chipText: { color: colors.text, fontSize: typography.caption, fontWeight: "800" },
  chipTextSelected: { color: colors.ctaText },
  note: { color: colors.textMuted, fontSize: typography.caption, lineHeight: 18 },
});
