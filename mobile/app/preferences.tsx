import { useEffect, useState, type ReactNode } from "react";
import { Alert, Pressable, ScrollView, StyleSheet, Text, TextInput, View } from "react-native";
import { useRouter } from "expo-router";
import { ArrowLeft, Check, HeartPulse, Plus, ShieldCheck, Sparkles, X } from "lucide-react-native";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";
import type { HealthCondition } from "@/types/api";

const ALLERGIES = ["peanut", "shellfish", "milk", "egg", "gluten", "soy"] as const;
const DIETS = ["vegetarian", "vegan", "pescatarian", "halal", "gluten_free", "lowCarb", "unrestricted"] as const;
const HEALTH = ["hypertension", "diabetes", "kidney_disease"] as const;
const FOOD_PRESETS = ["vietnamese", "asian", "mediterranean", "international"] as const;

function toggleValue(values: string[], value: string): string[] {
  if (values.includes(value)) return values.filter((item) => item !== value);
  if (value === "unrestricted") return [value];
  return [...values.filter((item) => item !== "unrestricted"), value];
}

function replaceAt(values: string[], index: number, value: string): string[] {
  return values.map((item, itemIndex) => itemIndex === index ? value : item);
}

export default function PreferencesScreen() {
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { t } = useTranslation(["common", "settings"]);
  const { backendUser, isLoading, updateProfileMeasurement } = useAuthStore();
  const profile = backendUser?.profile;
  const [allergies, setAllergies] = useState<string[]>([]);
  const [dietary, setDietary] = useState<string[]>([]);
  const [health, setHealth] = useState<HealthCondition[]>([]);
  const [foods, setFoods] = useState<string[]>([]);
  const [allergyInput, setAllergyInput] = useState("");
  const [dietInput, setDietInput] = useState("");
  const [healthInput, setHealthInput] = useState("");
  const [foodInput, setFoodInput] = useState("");

  useEffect(() => {
    setAllergies(profile?.allergies ?? []);
    setDietary(profile?.dietary_preferences ?? []);
    setHealth(profile?.health_conditions ?? []);
    setFoods(profile?.food_preferences?.map((item) => item.original_text) ?? profile?.cuisine_preferences ?? []);
  }, [profile]);

  function addString(value: string, setValue: (value: string) => void, values: string[], setValues: (values: string[]) => void) {
    const clean = value.trim();
    if (!clean || values.some((item) => item.toLowerCase() === clean.toLowerCase())) return;
    setValues([...values, clean]);
    setValue("");
  }

  function addHealth(condition: string) {
    const clean = condition.trim();
    if (!clean || health.some((item) => item.condition.toLowerCase() === clean.toLowerCase())) return;
    setHealth([...health, { condition: clean, notes: null }]);
    setHealthInput("");
  }

  async function save() {
    try {
      await updateProfileMeasurement({
        allergies: allergies.filter(Boolean),
        dietary_preferences: dietary.filter(Boolean),
        health_conditions: health.filter((item) => item.condition.trim()).map((item) => ({ condition: item.condition.trim(), notes: item.notes?.trim() || null })),
        food_preferences: foods.filter(Boolean).map((item) => ({ original_text: item.trim(), normalized_tags: [] })),
        cuisine_preferences: foods.filter(Boolean),
      });
      router.back();
    } catch {
      Alert.alert(t("settings:preferences.saveFailed"));
    }
  }

  const customAllergies = allergies.filter((item) => !ALLERGIES.includes(item as typeof ALLERGIES[number]));
  const customDiets = dietary.filter((item) => !DIETS.includes(item as typeof DIETS[number]));
  const customFoods = foods.filter((item) => !FOOD_PRESETS.includes(item as typeof FOOD_PRESETS[number]));

  return (
    <ScrollView contentContainerStyle={[styles.page, { paddingTop: Math.max(insets.top, spacing.lg), paddingBottom: Math.max(insets.bottom, spacing.xl) + spacing.xl }]} keyboardShouldPersistTaps="handled">
      <View style={styles.content}>
        <Button icon={<ArrowLeft color={colors.text} size={18} />} onPress={() => router.back()} title={t("common:actions.back")} variant="ghost" style={styles.back} />
        <View style={styles.heading}><Text style={styles.title}>{t("settings:preferences.title")}</Text><Text style={styles.subtitle}>{t("settings:preferences.priorityNote")}</Text></View>

        <PreferenceSection badge={t("settings:preferences.required")} icon={<ShieldCheck color={colors.primaryCTA} size={22} />} title={`1. ${t("settings:preferences.allergies")}`}>
          <ChipPicker items={ALLERGIES} namespace="allergyOptions" onChange={setAllergies} selected={allergies} />
          <EditableRows onChange={(index, value) => setAllergies((current) => replaceAt(current, current.indexOf(customAllergies[index] ?? ""), value))} onDelete={(index) => setAllergies((current) => current.filter((item) => item !== customAllergies[index]))} values={customAllergies} />
          <AddRow accessibilityLabel={t("settings:preferences.addAllergy")} onAdd={() => addString(allergyInput, setAllergyInput, allergies, setAllergies)} onChange={setAllergyInput} placeholder={t("settings:preferences.allergiesHint")} value={allergyInput} />
        </PreferenceSection>

        <PreferenceSection badge={t("settings:preferences.required")} icon={<ShieldCheck color={colors.primaryCTA} size={22} />} title={`2. ${t("settings:preferences.dietary")}`}>
          <ChipPicker items={DIETS} namespace="dietOptions" onChange={setDietary} selected={dietary} />
          <EditableRows onChange={(index, value) => setDietary((current) => replaceAt(current, current.indexOf(customDiets[index] ?? ""), value))} onDelete={(index) => setDietary((current) => current.filter((item) => item !== customDiets[index]))} values={customDiets} />
          <AddRow accessibilityLabel={t("settings:preferences.addDiet")} onAdd={() => addString(dietInput, setDietInput, dietary, setDietary)} onChange={setDietInput} placeholder={t("settings:preferences.dietaryHint")} value={dietInput} />
        </PreferenceSection>

        <PreferenceSection badge={t("settings:preferences.healthContext")} icon={<HeartPulse color={colors.accent} size={22} />} title={`3. ${t("settings:preferences.health")}`}>
          <View style={styles.chips}>{HEALTH.map((item) => <PreferenceChip key={item} label={t(`settings:preferences.healthOptions.${item}`)} onPress={() => health.some((value) => value.condition === item) ? setHealth((current) => current.filter((value) => value.condition !== item)) : addHealth(item)} selected={health.some((value) => value.condition === item)} />)}</View>
          {health.map((item, index) => <View key={`${item.condition}-${index}`} style={styles.healthRow}><TextInput accessibilityLabel={t("settings:preferences.health")} onChangeText={(condition) => setHealth((current) => current.map((value, itemIndex) => itemIndex === index ? { ...value, condition } : value))} style={styles.rowInput} value={item.condition} /><TextInput accessibilityLabel={t("settings:preferences.healthNotes")} onChangeText={(notes) => setHealth((current) => current.map((value, itemIndex) => itemIndex === index ? { ...value, notes } : value))} placeholder={t("settings:preferences.healthNotes")} placeholderTextColor={colors.textMuted} style={styles.notesInput} value={item.notes ?? ""} /><Pressable accessibilityLabel={t("common:actions.delete")} accessibilityRole="button" onPress={() => setHealth((current) => current.filter((_, itemIndex) => itemIndex !== index))} style={styles.removeButton}><X color={colors.accent} size={18} /></Pressable></View>)}
          <AddRow accessibilityLabel={t("settings:preferences.addHealth")} onAdd={() => addHealth(healthInput)} onChange={setHealthInput} placeholder={t("settings:preferences.healthHint")} value={healthInput} />
        </PreferenceSection>

        <PreferenceSection badge={t("settings:preferences.personalized")} icon={<Sparkles color={colors.lavenderText} size={22} />} premium title={`4. ${t("settings:preferences.cuisine")}`}>
          <View style={styles.chips}>{FOOD_PRESETS.map((item) => <PreferenceChip key={item} label={t(`settings:preferences.cuisines.${item}`)} onPress={() => setFoods((current) => toggleValue(current, item))} selected={foods.includes(item)} />)}</View>
          <EditableRows onChange={(index, value) => setFoods((current) => replaceAt(current, current.indexOf(customFoods[index] ?? ""), value))} onDelete={(index) => setFoods((current) => current.filter((item) => item !== customFoods[index]))} values={customFoods} />
          <AddRow accessibilityLabel={t("settings:preferences.addCuisine")} onAdd={() => addString(foodInput, setFoodInput, foods, setFoods)} onChange={setFoodInput} placeholder={t("settings:preferences.cuisineHint")} value={foodInput} />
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

function PreferenceChip({ label, onPress, selected }: { label: string; onPress: () => void; selected: boolean }) {
  return <Pressable accessibilityRole="button" accessibilityState={{ selected }} onPress={onPress} style={[styles.chip, selected ? styles.chipSelected : null]}>{selected ? <Check color={colors.ctaText} size={15} /> : null}<Text style={[styles.chipText, selected ? styles.chipTextSelected : null]}>{label}</Text></Pressable>;
}

function EditableRows({ onChange, onDelete, values }: { onChange: (index: number, value: string) => void; onDelete: (index: number) => void; values: string[] }) {
  const { t } = useTranslation("common");
  return <>{values.map((value, index) => <View key={`${value}-${index}`} style={styles.editRow}><TextInput onChangeText={(text) => onChange(index, text)} style={styles.rowInput} value={value} /><Pressable accessibilityLabel={t("actions.delete")} accessibilityRole="button" onPress={() => onDelete(index)} style={styles.removeButton}><X color={colors.accent} size={18} /></Pressable></View>)}</>;
}

function AddRow({ accessibilityLabel, onAdd, onChange, placeholder, value }: { accessibilityLabel: string; onAdd: () => void; onChange: (value: string) => void; placeholder: string; value: string }) {
  return <View style={styles.addRow}><TextInput onChangeText={onChange} onSubmitEditing={onAdd} placeholder={placeholder} placeholderTextColor={colors.textMuted} returnKeyType="done" style={styles.addInput} value={value} /><Pressable accessibilityLabel={accessibilityLabel} accessibilityRole="button" disabled={!value.trim()} onPress={onAdd} style={[styles.addButton, !value.trim() ? styles.disabled : null]}><Plus color={colors.ctaText} size={20} /></Pressable></View>;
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
  editRow: { minHeight: 52, flexDirection: "row", alignItems: "center", borderWidth: 1, borderColor: colors.border, borderRadius: radius.md, backgroundColor: colors.surface, paddingLeft: spacing.md },
  healthRow: { gap: spacing.sm, borderWidth: 1, borderColor: colors.border, borderRadius: radius.md, backgroundColor: colors.surface, padding: spacing.sm },
  rowInput: { flex: 1, minHeight: 48, color: colors.text, fontSize: typography.body },
  notesInput: { minHeight: 48, color: colors.text, fontSize: typography.body, borderTopWidth: 1, borderTopColor: colors.border },
  removeButton: { width: 48, height: 48, alignItems: "center", justifyContent: "center", alignSelf: "flex-end" },
  addRow: { minHeight: 52, flexDirection: "row", alignItems: "center", borderWidth: 1, borderColor: colors.border, borderRadius: radius.md, backgroundColor: colors.surface, paddingLeft: spacing.md },
  addInput: { flex: 1, minHeight: 50, color: colors.text, fontSize: typography.body },
  addButton: { width: 52, height: 52, alignItems: "center", justifyContent: "center", borderRadius: radius.md, backgroundColor: colors.primaryCTA },
  disabled: { opacity: 0.45 },
  disclaimer: { color: colors.textMuted, fontSize: typography.caption, lineHeight: 18 },
});
