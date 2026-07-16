import { Alert, Pressable, ScrollView, StyleSheet, Text, View } from "react-native";
import { useRouter } from "expo-router";
import { useTranslation } from "react-i18next";
import { ArrowLeft, LogOut, ShieldCheck, SlidersHorizontal } from "lucide-react-native";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { setAppLanguage, supportedLanguages, type AppLanguage } from "@/lib/i18n";
import { useAuthStore } from "@/stores/authStore";

export default function SettingsScreen() {
  const router = useRouter();
  const { i18n, t } = useTranslation(["common", "settings", "errors"]);
  const { backendUser, signOut, isLoading } = useAuthStore();
  const activeLanguage = (i18n.resolvedLanguage ?? i18n.language).slice(0, 2) as AppLanguage;

  async function handleSignOut() {
    try {
      await signOut();
    } catch {
      Alert.alert(t("settings:alerts.signOutFailedTitle"), t("settings:alerts.signOutFailedMessage"));
    }
  }

  async function handleLanguageChange(language: AppLanguage) {
    try {
      await setAppLanguage(language);
    } catch {
      Alert.alert(t("errors:default", { defaultValue: "Có lỗi xảy ra. Vui lòng thử lại." }));
    }
  }

  return (
    <ScrollView contentContainerStyle={styles.page}>
      <View style={styles.content}>
        <View style={styles.header}>
          <Button
            icon={<ArrowLeft color={colors.text} size={18} />}
            onPress={() => router.back()}
            title={t("common:actions.back")}
            variant="ghost"
            style={styles.backButton}
          />
          <View>
            <Text style={styles.eyebrow}>{t("settings:eyebrow")}</Text>
            <Text style={styles.title}>{t("settings:title")}</Text>
            <Text style={styles.subtitle}>{backendUser?.email}</Text>
          </View>
        </View>

        <Card style={styles.panel}>
          <View style={styles.iconTitleRow}>
            <SlidersHorizontal color={colors.primary} size={20} />
            <Text style={styles.sectionTitle}>{t("settings:appOptions")}</Text>
          </View>
          <Text style={styles.rowLabel}>{t("settings:language.label")}</Text>
          <View style={styles.languageSegment}>
            {supportedLanguages.map((language) => {
              const selected = activeLanguage === language.code;
              return (
                <Pressable
                  accessibilityRole="button"
                  accessibilityState={{ checked: selected }}
                  key={language.code}
                  onPress={() => void handleLanguageChange(language.code)}
                  style={[styles.languageSegmentOption, selected ? styles.languageSegmentOptionActive : null]}
                >
                  <Text style={styles.languageFlag}>{language.flag}</Text>
                  <Text style={[styles.languageSegmentLabel, selected ? styles.languageSegmentLabelActive : null]}>
                    {language.label}
                  </Text>
                </Pressable>
              );
            })}
          </View>
          <SettingRow label={t("settings:rows.units")} value={t("common:units.metric")} />
          <SettingRow label={t("settings:rows.webDemo")} value="localhost:3000" />
        </Card>

        <Card style={styles.panel}>
          <View style={styles.iconTitleRow}>
            <ShieldCheck color={colors.primary} size={20} />
            <Text style={styles.sectionTitle}>{t("settings:security")}</Text>
          </View>
          <SettingRow label={t("settings:rows.authProvider")} value="Supabase Auth" />
          <SettingRow label={t("settings:rows.userId")} value={backendUser?.id ?? "--"} />
          <Text style={styles.meta}>
            {t("settings:securityNote")}
          </Text>
        </Card>

        <Card style={styles.panel}>
          <Text style={styles.sectionTitle}>{t("settings:dangerZone")}</Text>
          <Text style={styles.meta}>
            {t("settings:signOutNote")}
          </Text>
          <Button
            icon={<LogOut color={colors.surface} size={18} />}
            loading={isLoading}
            onPress={handleSignOut}
            title={t("common:actions.signOut")}
            variant="danger"
          />
        </Card>
      </View>
    </ScrollView>
  );
}

function SettingRow({ label, value }: { label: string; value: string }) {
  return (
    <View style={styles.row}>
      <Text style={styles.rowLabel}>{label}</Text>
      <Text style={styles.rowValue}>{value}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  page: {
    backgroundColor: colors.background,
    padding: spacing.xl,
    paddingBottom: 96,
  },
  content: {
    width: "100%",
    maxWidth: 960,
    alignSelf: "center",
    gap: spacing.lg,
  },
  header: {
    gap: spacing.md,
    paddingTop: spacing.lg,
  },
  backButton: {
    alignSelf: "flex-start",
    paddingHorizontal: 0,
  },
  eyebrow: {
    color: colors.primary,
    fontSize: typography.caption,
    fontWeight: "900",
    textTransform: "uppercase",
  },
  title: {
    color: colors.text,
    fontSize: typography.title,
    fontWeight: "900",
    marginTop: spacing.xs,
  },
  subtitle: {
    color: colors.textMuted,
    fontSize: typography.body,
    marginTop: spacing.xs,
  },
  panel: {
    gap: spacing.md,
  },
  iconTitleRow: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
  },
  sectionTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  row: {
    minHeight: 40,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
    borderTopWidth: 1,
    borderTopColor: colors.border,
    paddingTop: spacing.sm,
  },
  rowLabel: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  rowValue: {
    flex: 1,
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
    textAlign: "right",
  },
  languageSegment: {
    minHeight: 48,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surfaceMuted,
    flexDirection: "row",
    padding: 3,
    gap: 3,
  },
  languageSegmentOption: {
    flex: 1,
    minHeight: 48,
    borderRadius: radius.pill,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.sm,
    paddingHorizontal: spacing.md,
  },
  languageSegmentOptionActive: {
    backgroundColor: colors.primary,
  },
  languageFlag: {
    fontSize: 22,
  },
  languageSegmentLabel: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  languageSegmentLabelActive: {
    color: colors.surface,
    fontWeight: "900",
  },
  meta: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
  },
});
