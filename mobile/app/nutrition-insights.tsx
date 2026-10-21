import { useCallback, useEffect, useState } from "react";
import { ActivityIndicator, Pressable, StyleSheet, Text, TextInput, View } from "react-native";
import { KeyboardAwareScrollView } from "react-native-keyboard-controller";
import { useRouter } from "expo-router";
import { ArrowLeft, Lock, MessageCircle, RefreshCw, Send, Sparkles } from "lucide-react-native";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { askNutritionCoach, getNextMealRecommendations, getWeeklyNutritionReport } from "@/lib/api";
import { formatCoachConstraintLabel } from "@/lib/coach-labels";
import { useSubscriptionStore } from "@/stores/subscriptionStore";
import type { CoachAppliedConstraint, CoachSessionContext, RecommendationResult, WeeklyNutritionReport } from "@/types/api";

type CoachExchange = {
  id: number;
  question: string;
  answer: string;
  appliedConstraints: CoachAppliedConstraint[];
  disclaimerRequired: boolean;
  quickReplies: string[];
};
const EMPTY_SESSION: CoachSessionContext = { include_tags: [], exclude_tags: [], last_recommendation_ids: [] };

function today(): string {
  const date = new Date();
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, "0")}-${String(date.getDate()).padStart(2, "0")}`;
}

export default function NutritionInsightsScreen() {
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { t } = useTranslation(["common", "settings"]);
  const isPremium = useSubscriptionStore((state) => state.isPremium || state.backendEntitled);
  const constraintLabels = t("settings:insights.constraintLabels", { returnObjects: true }) as Record<string, string>;
  const [recommendation, setRecommendation] = useState<RecommendationResult | null>(null);
  const [report, setReport] = useState<WeeklyNutritionReport | null>(null);
  const [session, setSession] = useState<CoachSessionContext>(EMPTY_SESSION);
  const [question, setQuestion] = useState("");
  const [exchanges, setExchanges] = useState<CoachExchange[]>([]);
  const [loading, setLoading] = useState(false);
  const [loadFailed, setLoadFailed] = useState(false);

  const load = useCallback(async () => {
    if (!isPremium) return;
    setLoading(true);
    setLoadFailed(false);
    try {
      const [nextRecommendation, nextReport] = await Promise.all([getNextMealRecommendations(today()), getWeeklyNutritionReport()]);
      setRecommendation(nextRecommendation);
      setReport(nextReport);
    } catch {
      setLoadFailed(true);
    } finally {
      setLoading(false);
    }
  }, [isPremium]);

  useEffect(() => { void load(); }, [load]);

  async function askCoach(value = question) {
    const cleanQuestion = value.trim();
    if (!cleanQuestion || !recommendation || loading) return;
    setQuestion("");
    setLoading(true);
    try {
      const requestId = `coach-${Date.now()}-${Math.random().toString(36).slice(2, 12)}`;
      const response = await askNutritionCoach(cleanQuestion, today(), session, requestId);
      setSession(response.session);
      setRecommendation(response.result);
      setExchanges((current) => [...current, {
        id: Date.now(),
        question: cleanQuestion,
        answer: response.answer,
        appliedConstraints: response.applied_constraints,
        disclaimerRequired: response.disclaimer_required,
        quickReplies: response.quick_replies,
      }].slice(-5));
    } catch {
      setExchanges((current) => [...current, {
        id: Date.now(),
        question: cleanQuestion,
        answer: t("settings:insights.loadFailed"),
        appliedConstraints: [],
        disclaimerRequired: false,
        quickReplies: [],
      }].slice(-5));
    } finally {
      setLoading(false);
    }
  }

  const defaultPrompts = ["lowerCalories", "moreProtein", "spicy", "different"].map((key) => t(`settings:insights.prompts.${key}`));
  const prompts = exchanges.at(-1)?.quickReplies.length ? exchanges.at(-1)!.quickReplies : defaultPrompts;

  return (
    <KeyboardAwareScrollView
      bottomOffset={spacing.xl + insets.bottom}
      contentContainerStyle={[
        styles.page,
        {
          paddingTop: Math.max(insets.top, spacing.lg),
          paddingBottom: Math.max(insets.bottom, spacing.xl) + spacing.xl,
        },
      ]}
      keyboardShouldPersistTaps="handled"
    >
      <View style={styles.content}>
        <Button icon={<ArrowLeft color={colors.text} size={18} />} onPress={() => router.back()} title={t("common:actions.back")} variant="ghost" style={styles.back} />
        <View style={styles.heading}><Text style={styles.title}>{t("settings:insights.coach")}</Text><Text style={styles.subtitle}>{t("settings:insights.subtitle")}</Text></View>

        {!isPremium ? (
          <Card style={styles.premiumCard}><Lock color={colors.text} size={24} /><Text style={styles.cardTitle}>{t("settings:insights.locked")}</Text><Text style={styles.body}>{t("settings:insights.lockedDescription")}</Text><Button onPress={() => router.push("/paywall")} title={t("settings:insights.upgrade")} /></Card>
        ) : loadFailed ? (
          <Card style={styles.card}><Text style={styles.cardTitle}>{t("settings:insights.loadFailed")}</Text><Button icon={<RefreshCw color={colors.primaryCTA} size={18} />} onPress={() => void load()} title={t("settings:insights.retry")} variant="secondary" /></Card>
        ) : (
          <>
            <Card style={styles.coachCard}>
              <View style={styles.aiBadge}><Sparkles color={colors.lavenderText} size={14} /><Text style={styles.aiBadgeText}>AI COACH</Text></View>
              <Text style={styles.cardTitle}>{t("settings:insights.nextMealPriority", { nutrients: recommendation?.target.priority_nutrients.join(", ") ?? "--" })}</Text>
              {recommendation?.recommendations.slice(0, 1).map((item) => <Text key={item.id} style={styles.body}>{item.name}: {item.reasons.slice(0, 2).join(". ")}</Text>)}
              <View style={styles.actionPills}>{recommendation?.applied_personalization.hard_constraints.slice(0, 3).map((item) => <Text key={item} style={styles.actionPill}>{formatCoachConstraintLabel(item, constraintLabels)}</Text>)}</View>
              {recommendation?.safety_notices.map((item) => <Text key={item} style={styles.disclaimer}>{item}</Text>)}
            </Card>

            <Card style={styles.chatCard}>
              <View style={styles.headingRow}><MessageCircle color={colors.primaryCTA} size={21} /><Text style={styles.cardTitle}>{t("settings:insights.askCoach")}</Text></View>
              <View style={styles.promptList}>{prompts.map((prompt) => <Pressable accessibilityRole="button" key={prompt} onPress={() => void askCoach(prompt)} style={styles.promptChip}><Text style={styles.promptText}>{prompt}</Text></Pressable>)}</View>
              {exchanges.map((exchange) => <View key={exchange.id} style={styles.exchange}><Text style={styles.question}>{exchange.question}</Text><Text style={styles.answer}>{exchange.answer}</Text>{exchange.appliedConstraints.length ? <View style={styles.actionPills}>{exchange.appliedConstraints.slice(0, 4).map((item) => <Text key={`${item.type}-${item.label}`} style={styles.actionPill}>{formatCoachConstraintLabel(item.label, constraintLabels)}</Text>)}</View> : null}{exchange.disclaimerRequired ? <Text style={styles.disclaimer}>{t("settings:insights.medicalDisclaimer")}</Text> : null}</View>)}
              <View style={styles.inputRow}><TextInput onChangeText={setQuestion} onSubmitEditing={() => void askCoach()} placeholder={t("settings:insights.askPlaceholder")} placeholderTextColor={colors.textMuted} returnKeyType="send" style={styles.input} value={question} /><Pressable accessibilityLabel={t("settings:insights.send")} accessibilityRole="button" disabled={!question.trim() || !recommendation || loading} onPress={() => void askCoach()} style={[styles.sendButton, !question.trim() || !recommendation || loading ? styles.disabled : null]}>{loading ? <ActivityIndicator color={colors.ctaText} /> : <Send color={colors.ctaText} size={19} />}</Pressable></View>
              {exchanges.at(-1)?.disclaimerRequired ? <Text style={styles.snapshotNote}>{t("settings:insights.snapshotNote")}</Text> : null}
            </Card>

            <Card style={styles.card}>
              <Text style={styles.cardTitle}>{t("settings:insights.meals")}</Text>
              {recommendation?.recommendations.slice(0, 3).map((item) => <View key={item.id} style={styles.mealRow}><Text style={styles.action}>{item.name}</Text><Text style={styles.body}>{item.serving_label} · {Math.round(item.nutrition.calories)} kcal · P {Math.round(item.nutrition.protein_g)}g</Text><Text style={styles.disclaimer}>{item.reasons.slice(0, 2).join(" · ")}</Text></View>)}
            </Card>

            <Card style={styles.card}><Text style={styles.cardTitle}>{t("settings:insights.weekly")}</Text><View style={styles.metrics}><Metric label={t("settings:insights.daysLogged")} value={String(report?.days_logged ?? 0)} /><Metric label="kcal" value={String(Math.round(report?.average_calories ?? 0))} /><Metric label="Protein" value={`${Math.round(report?.average_protein_g ?? 0)}g`} /><Metric label={t("settings:insights.fiber")} value={`${Math.round(report?.average_fiber_g ?? 0)}g`} /></View><Text style={styles.body}>{report?.note}</Text></Card>
          </>
        )}
      </View>
    </KeyboardAwareScrollView>
  );
}

function Metric({ label, value }: { label: string; value: string }) {
  return <View style={styles.metric}><Text style={styles.metricValue}>{value}</Text><Text style={styles.metricLabel}>{label}</Text></View>;
}

const styles = StyleSheet.create({
  page: { flexGrow: 1, backgroundColor: colors.background, padding: spacing.xl },
  content: { width: "100%", maxWidth: 560, alignSelf: "center", gap: spacing.lg },
  back: { alignSelf: "flex-start", paddingHorizontal: 0 },
  heading: { gap: spacing.xs },
  title: { color: colors.text, fontSize: typography.title, fontWeight: "900" },
  subtitle: { color: colors.textMuted, fontSize: typography.body, lineHeight: 22 },
  card: { gap: spacing.md },
  premiumCard: { gap: spacing.md, borderWidth: 1, borderColor: colors.accentLavender },
  coachCard: { gap: spacing.md, borderWidth: 1.5, borderColor: colors.accentLavender },
  chatCard: { gap: spacing.md },
  headingRow: { flexDirection: "row", alignItems: "center", gap: spacing.sm },
  aiBadge: { alignSelf: "flex-start", flexDirection: "row", alignItems: "center", gap: spacing.xs, borderRadius: radius.pill, backgroundColor: colors.accentLavender, paddingHorizontal: spacing.md, paddingVertical: spacing.sm },
  aiBadgeText: { color: colors.lavenderText, fontSize: typography.caption, fontWeight: "900" },
  cardTitle: { color: colors.text, fontSize: typography.subheading, fontWeight: "900" },
  body: { color: colors.textMuted, fontSize: typography.body, lineHeight: 22 },
  action: { color: colors.text, fontSize: typography.body, lineHeight: 22, fontWeight: "700" },
  actionPills: { flexDirection: "row", flexWrap: "wrap", gap: spacing.sm },
  actionPill: { color: colors.primaryCTA, fontSize: typography.caption, fontWeight: "800", borderWidth: 1, borderColor: colors.accentLavender, borderRadius: radius.pill, paddingHorizontal: spacing.md, paddingVertical: spacing.sm },
  promptList: { flexDirection: "row", flexWrap: "wrap", gap: spacing.sm },
  promptChip: { minHeight: 48, justifyContent: "center", borderWidth: 1, borderColor: colors.border, borderRadius: radius.pill, backgroundColor: colors.primarySoft, paddingHorizontal: spacing.md },
  promptText: { color: colors.primaryCTA, fontSize: typography.caption, fontWeight: "800" },
  exchange: { gap: spacing.sm, borderTopWidth: 1, borderTopColor: colors.border, paddingTop: spacing.md },
  question: { alignSelf: "flex-end", maxWidth: "88%", color: colors.ctaText, fontSize: typography.body, lineHeight: 21, borderRadius: radius.md, backgroundColor: colors.primaryCTA, padding: spacing.md },
  answer: { color: colors.text, fontSize: typography.body, lineHeight: 22, borderRadius: radius.md, backgroundColor: colors.primarySoft, padding: spacing.md },
  inputRow: { minHeight: 52, flexDirection: "row", alignItems: "center", borderWidth: 1, borderColor: colors.border, borderRadius: radius.md, paddingLeft: spacing.md },
  input: { flex: 1, minHeight: 50, color: colors.text, fontSize: typography.body },
  sendButton: { width: 52, height: 52, alignItems: "center", justifyContent: "center", borderRadius: radius.md, backgroundColor: colors.primaryCTA },
  disabled: { opacity: 0.45 },
  snapshotNote: { color: colors.textMuted, fontSize: typography.caption, lineHeight: 18 },
  metrics: { flexDirection: "row", flexWrap: "wrap", gap: spacing.sm },
  metric: { minWidth: 110, flex: 1, padding: spacing.md, borderRadius: radius.md, backgroundColor: colors.surfaceMuted },
  metricValue: { color: colors.text, fontSize: typography.heading, fontWeight: "900" },
  metricLabel: { color: colors.textMuted, fontSize: typography.caption, marginTop: spacing.xs },
  mealRow: { gap: spacing.xs, paddingVertical: spacing.sm, borderBottomWidth: 1, borderBottomColor: colors.border },
  disclaimer: { color: colors.textMuted, fontSize: typography.caption, lineHeight: 18 },
});
