import { useEffect, useState, type ReactNode } from "react";
import { Alert, Pressable, ScrollView, StyleSheet, Text, TextInput, View } from "react-native";
import { useRouter } from "expo-router";
import { ArrowLeft, Check, Plus, ShieldCheck, Sparkles, Target, X } from "lucide-react-native";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";

const CUISINES = ["vietnamese", "asian", "mediterranean", "international"] as const;
const ALLERGIES = ["peanut", "shellfish", "milk", "egg", "gluten", "soy"] as const;
const DIETS = ["vegetarian", "vegan", "halal", "lowCarb", "unrestricted"] as const;

function parseList(value: string): string[] {
  return [...new Set(value.split(",").map((item) => item.trim().toLowerCase()).filter(Boolean))];
}

function toggleValue(values: string[], value: string): string[] {
  return values.includes(value) ? values.filter((item) => item !== value) : [...values, value];
}

export default function PreferencesScreen() {
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { t } = useTranslation(["common", "settings"]);
  const { backendUser, isLoading, updateProfileMeasurement } = useAuthStore();
  const profile = backendUser?.profile;
  const [cuisines, setCuisines] = useState<string[]>([]);
  const [dietary, setDietary] = useState<string[]>([]);
  const [allergies, setAllergies] = useState<string[]>([]);
  const [otherAllergies, setOtherAllergies] = useState("");
  const [customCuisine, setCustomCuisine] = useState("");

  useEffect(() => {
    setCuisines(profile?.cuisine_preferences ?? []);
    setDietary(profile?.dietary_preferences ?? []);
    setAllergies(profile?.allergies ?? []);
  }, [profile]);

  function addCuisine() {
    const value = customCuisine.trim();
    if (!value || cuisines.some((item) => item.toLowerCase() === value.toLowerCase())) return;
    setCuisines((current) => [...current, value]);
    setCustomCuisine("");
  }

  async function save() {
    try {
      await updateProfileMeasurement({
        cuisine_preferences: cuisines,
        dietary_preferences: dietary,
        allergies: [...new Set([...allergies, ...parseList(otherAllergies)])],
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
        <View style={styles.heading}>
          <Text style={styles.title}>{t("settings:preferences.open")}</Text>
          <Text style={styles.subtitle}>{t("settings:preferences.priorityNote")}</Text>
        </View>

        <PreferenceSection badge={t("settings:preferences.required")} icon={<ShieldCheck color={colors.primaryCTA} size={22} />} title={`1. ${t("settings:preferences.allergies")}`}>
          <ChipPicker items={ALLERGIES} namespace="allergyOptions" onChange={setAllergies} selected={allergies} />
          <Input label={t("settings:preferences.otherAllergies")} onChangeText={setOtherAllergies} placeholder={t("settings:preferences.allergiesHint")} value={otherAllergies} />
        </PreferenceSection>

        <PreferenceSection badge={t("settings:preferences.required")} icon={<ShieldCheck color={colors.primaryCTA} size={22} />} title={`2. ${t("settings:preferences.dietary")}`}>
          <ChipPicker items={DIETS} namespace="dietOptions" onChange={setDietary} selected={dietary} />
        </PreferenceSection>

        <PreferenceSection badge={t("settings:preferences.fromProfile")} icon={<Target color={colors.primaryCTA} size={22} />} title={`3. ${t("settings:preferences.personalGoals")}`}>
          <Text style={styles.goalPreview}>
            {t("settings:preferences.goalPreview", {
              calories: Math.round(profile?.daily_calorie_goal ?? 0) || "--",
              protein: Math.round(profile?.daily_protein_goal_g ?? 0) || "--",
            })}
          </Text>
        </PreferenceSection>

        <PreferenceSection badge={t("settings:preferences.personalized")} icon={<Sparkles color={colors.lavenderText} size={22} />} premium title={`4. ${t("settings:preferences.cuisine")}`}>
          <View style={styles.chips}>
            {CUISINES.map((item) => {
              const selected = cuisines.includes(item);
              return <PreferenceChip key={item} label={t(`settings:preferences.cuisines.${item}`)} onPress={() => setCuisines((current) => toggleValue(current, item))} selected={selected} />;
            })}
            {cuisines.filter((item) => !CUISINES.includes(item as typeof CUISINES[number])).map((item) => (
              <PreferenceChip key={item} label={item} onPress={() => setCuisines((current) => current.filter((value) => value !== item))} removable selected />
            ))}
          </View>
          <View style={styles.tagInput}>
            <TextInput onChangeText={setCustomCuisine} onSubmitEditing={addCuisine} placeholder={t("settings:preferences.cuisineHint")} placeholderTextColor={colors.textMuted} returnKeyType="done" style={styles.tagTextInput} value={customCuisine} />
            <Pressable accessibilityLabel={t("settings:preferences.addCuisine")} accessibilityRole="button" disabled={!customCuisine.trim()} onPress={addCuisine} style={[styles.addTagButton, !customCuisine.trim() ? styles.disabled : null]}>
              <Plus color={colors.ctaText} size={20} />
            </Pressable>
          </View>
        </PreferenceSection>

        <Text style={styles.disclaimer}>{t("settings:preferences.medicalDisclaimer")}</Text>
        <Button loading={isLoading} onPress={save} title={t("common:actions.save")} />
      </View>
    </ScrollView>
  );
}

function PreferenceSection({ badge, children, icon, premium = false, title }: { badge: string; children: ReactNode; icon: ReactNode; premium?: boolean; title: string }) {
  return <Card style={styles.card}><View style={styles.sectionHeading}><View style={[styles.sectionIcon, premium ? styles.premiumIcon : null]}>{icon}</View><Text style={styles.sectionTitle}>{title}</Text><Text style={[styles.badge, premium ? styles.premiumBadge : null]}>{badge}</Text></View>{children}</Card>;
}

function ChipPicker({ items, namespace, onChange, selected }: { items: readonly string[]; namespace: string; onChange: (items: string[]) => void; selected: string[] }) {
  const { t } = useTranslation("settings");
  return <View style={styles.chips}>{items.map((item) => <PreferenceChip key={item} label={t(`preferences.${namespace}.${item}`)} onPress={() => onChange(toggleValue(selected, item))} selected={selected.includes(item)} />)}</View>;
}

function PreferenceChip({ label, onPress, removable = false, selected }: { label: string; onPress: () => void; removable?: boolean; selected: boolean }) {
  return <Pressable accessibilityRole="button" accessibilityState={{ selected }} onPress={onPress} style={[styles.chip, selected ? styles.chipSelected : null]}>{selected && !removable ? <Check color={colors.ctaText} size={15} /> : null}<Text style={[styles.chipText, selected ? styles.chipTextSelected : null]}>{label}</Text>{removable ? <X color={colors.ctaText} size={15} /> : null}</Pressable>;
}

const styles = StyleSheet.create({
  page: { flexGrow: 1, backgroundColor: colors.background, padding: spacing.xl },
  content: { width: "100%", maxWidth: 560, alignSelf: "center", gap: spacing.lg },
  back: { alignSelf: "flex-start", paddingHorizontal: 0 },
  heading: { gap: spacing.xs },
  title: { color: colors.text, fontSize: typography.title, fontWeight: "900" },
  subtitle: { color: colors.textMuted, fontSize: typography.body, lineHeight: 22 },
  card: { gap: spacing.lg },
  sectionHeading: { flexDirection: "row", alignItems: "center", gap: spacing.sm },
  sectionIcon: { width: 40, height: 40, alignItems: "center", justifyContent: "center", borderRadius: radius.sm, backgroundColor: colors.primarySoft },
  premiumIcon: { backgroundColor: colors.accentLavender },
  sectionTitle: { flex: 1, color: colors.text, fontSize: typography.body, fontWeight: "900" },
  badge: { color: colors.primaryCTA, fontSize: 10, fontWeight: "900", borderRadius: radius.pill, backgroundColor: colors.primarySoft, paddingHorizontal: spacing.sm, paddingVertical: spacing.xs },
  premiumBadge: { color: colors.lavenderText, backgroundColor: colors.accentLavender },
  chips: { flexDirection: "row", flexWrap: "wrap", gap: spacing.sm },
  chip: { minHeight: 48, flexDirection: "row", alignItems: "center", gap: spacing.xs, borderRadius: radius.pill, borderWidth: 1, borderColor: colors.border, backgroundColor: colors.surface, paddingHorizontal: spacing.md },
  chipSelected: { borderColor: colors.primaryCTA, backgroundColor: colors.primaryCTA },
  chipText: { color: colors.text, fontSize: typography.caption, fontWeight: "800" },
  chipTextSelected: { color: colors.ctaText },
  goalPreview: { color: colors.text, fontSize: typography.body, lineHeight: 22, fontWeight: "700" },
  tagInput: { minHeight: 52, flexDirection: "row", alignItems: "center", borderWidth: 1, borderColor: colors.border, borderRadius: radius.md, backgroundColor: colors.surface, paddingLeft: spacing.md },
  tagTextInput: { flex: 1, minHeight: 50, color: colors.text, fontSize: typography.body },
  addTagButton: { width: 52, height: 52, alignItems: "center", justifyContent: "center", borderRadius: radius.md, backgroundColor: colors.primaryCTA },
  disabled: { opacity: 0.45 },
  disclaimer: { color: colors.textMuted, fontSize: typography.caption, lineHeight: 18 },
});
