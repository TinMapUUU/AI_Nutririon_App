import { useEffect, useState } from "react";
import { ActivityIndicator, ScrollView, StyleSheet, Text, View } from "react-native";
import { useRouter } from "expo-router";
import { ArrowLeft, Lock, Sparkles } from "lucide-react-native";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { getCoachInsight, getPersonalizedMealSuggestions, getWeeklyNutritionReport } from "@/lib/api";
import { useSubscriptionStore } from "@/stores/subscriptionStore";
import type { CoachInsight, PersonalizedMealSuggestions, WeeklyNutritionReport } from "@/types/api";

function today(): string {
  const date = new Date();
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, "0")}-${String(date.getDate()).padStart(2, "0")}`;
}

export default function NutritionInsightsScreen() {
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { t } = useTranslation(["common", "settings"]);
  const isPremium = useSubscriptionStore((state) => state.isPremium || state.backendEntitled);
  const [coach, setCoach] = useState<CoachInsight | null>(null);
  const [report, setReport] = useState<WeeklyNutritionReport | null>(null);
  const [meals, setMeals] = useState<PersonalizedMealSuggestions | null>(null);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    if (!isPremium) return;
    setLoading(true);
    void Promise.all([getCoachInsight(today()), getWeeklyNutritionReport(), getPersonalizedMealSuggestions(today())])
      .then(([nextCoach, nextReport, nextMeals]) => { setCoach(nextCoach); setReport(nextReport); setMeals(nextMeals); })
      .finally(() => setLoading(false));
  }, [isPremium]);

  return (
    <ScrollView contentContainerStyle={[styles.page, { paddingTop: Math.max(insets.top, spacing.lg), paddingBottom: Math.max(insets.bottom, spacing.xl) }]}>
      <View style={styles.content}>
        <Button icon={<ArrowLeft color={colors.text} size={18} />} onPress={() => router.back()} title={t("common:actions.back")} variant="ghost" style={styles.back} />
        <View>
          <Text style={styles.title}>{t("settings:insights.title")}</Text>
          <Text style={styles.subtitle}>{t("settings:insights.subtitle")}</Text>
        </View>
        {!isPremium ? (
          <Card style={styles.premiumCard}>
            <Lock color={colors.text} size={24} />
            <Text style={styles.cardTitle}>{t("settings:insights.locked")}</Text>
            <Text style={styles.body}>{t("settings:insights.lockedDescription")}</Text>
            <Button onPress={() => router.push("/paywall")} title={t("settings:insights.upgrade")} />
          </Card>
        ) : loading ? <ActivityIndicator color={colors.primary} size="large" /> : (
          <>
            <Card style={styles.card}>
              <View style={styles.headingRow}><Sparkles color={colors.accentLavender} size={20} /><Text style={styles.cardTitle}>{coach?.headline ?? t("settings:insights.coach")}</Text></View>
              {coach?.observations.map((item) => <Text key={item} style={styles.body}>• {item}</Text>)}
              {coach?.next_actions.map((item) => <Text key={item} style={styles.action}>• {item}</Text>)}
            </Card>
            <Card style={styles.card}>
              <Text style={styles.cardTitle}>{t("settings:insights.meals")}</Text>
              {meals?.suggestions.map((item) => (
                <View key={item.food_id} style={styles.mealRow}>
                  <Text style={styles.action}>{item.name}</Text>
                  <Text style={styles.body}>{Math.round(item.quantity_g)}g · {Math.round(item.calories)} kcal · P {Math.round(item.protein_g)}g</Text>
                </View>
              ))}
              <Text style={styles.body}>{meals?.disclaimer}</Text>
            </Card>
            <Card style={styles.card}>
              <Text style={styles.cardTitle}>{t("settings:insights.weekly")}</Text>
              <View style={styles.metrics}>
                <Metric label={t("settings:insights.daysLogged")} value={String(report?.days_logged ?? 0)} />
                <Metric label="kcal" value={String(Math.round(report?.average_calories ?? 0))} />
                <Metric label="Protein" value={`${Math.round(report?.average_protein_g ?? 0)}g`} />
                <Metric label={t("settings:insights.fiber")} value={`${Math.round(report?.average_fiber_g ?? 0)}g`} />
              </View>
              <Text style={styles.body}>{report?.note}</Text>
            </Card>
          </>
        )}
      </View>
    </ScrollView>
  );
}

function Metric({ label, value }: { label: string; value: string }) {
  return <View style={styles.metric}><Text style={styles.metricValue}>{value}</Text><Text style={styles.metricLabel}>{label}</Text></View>;
}

const styles = StyleSheet.create({
  page: { flexGrow: 1, backgroundColor: colors.background, padding: spacing.xl },
  content: { width: "100%", maxWidth: 560, alignSelf: "center", gap: spacing.lg },
  back: { alignSelf: "flex-start", paddingHorizontal: 0 },
  title: { color: colors.text, fontSize: typography.title, fontWeight: "900" },
  subtitle: { color: colors.textMuted, fontSize: typography.body, lineHeight: 22, marginTop: spacing.xs },
  card: { gap: spacing.md },
  premiumCard: { gap: spacing.md, borderWidth: 1, borderColor: colors.accentLavender },
  headingRow: { flexDirection: "row", alignItems: "center", gap: spacing.sm },
  cardTitle: { color: colors.text, fontSize: typography.subheading, fontWeight: "900" },
  body: { color: colors.textMuted, fontSize: typography.body, lineHeight: 22 },
  action: { color: colors.text, fontSize: typography.body, lineHeight: 22, fontWeight: "700" },
  metrics: { flexDirection: "row", flexWrap: "wrap", gap: spacing.sm },
  metric: { minWidth: 110, flex: 1, padding: spacing.md, borderRadius: radius.md, backgroundColor: colors.surfaceMuted },
  metricValue: { color: colors.text, fontSize: typography.heading, fontWeight: "900" },
  metricLabel: { color: colors.textMuted, fontSize: typography.caption, marginTop: spacing.xs },
  mealRow: { gap: spacing.xs, paddingVertical: spacing.sm, borderBottomWidth: 1, borderBottomColor: colors.border },
});
