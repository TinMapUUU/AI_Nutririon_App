import { type ReactNode, useState } from "react";
import {
  Alert,
  Modal,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from "react-native";
import { useRouter } from "expo-router";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";
import {
  ArrowLeft,
  KeyRound,
  LogOut,
  Mail,
  Moon,
  Phone,
  ShieldCheck,
  SlidersHorizontal,
  Sun,
  Trash2,
} from "lucide-react-native";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { getSupabaseAuthProviders, hasPasswordAuthMethod } from "@/lib/auth-methods";
import { isAdsFeatureEnabled } from "@/lib/ads-policy";
import { showPrivacyOptions } from "@/lib/ads-service";
import { supportedLanguages } from "@/lib/i18n";
import { useAuthStore } from "@/stores/authStore";
import { type ThemeMode, useThemeStore } from "@/stores/themeStore";

export default function SettingsScreen() {
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { i18n, t } = useTranslation(["common", "settings", "errors"]);
  const {
    backendUser,
    deleteAccount,
    isLoading,
    passwordAuthEnabled,
    setLocale,
    signOut,
    supabaseUser,
  } = useAuthStore();
  const [deleteModalVisible, setDeleteModalVisible] = useState(false);
  const themeMode = useThemeStore((state) => state.mode);
  const setThemeMode = useThemeStore((state) => state.setThemeMode);
  const activeLanguage = (i18n.resolvedLanguage ?? i18n.language).slice(0, 2);
  const languageOptions = supportedLanguages.filter((language) => ["vi", "en"].includes(language.code));
  const providers = getSupabaseAuthProviders(supabaseUser);
  const hasPassword =
    passwordAuthEnabled ||
    hasPasswordAuthMethod(supabaseUser) ||
    Boolean(backendUser?.profile?.has_password);
  const phone = backendUser?.phone ?? supabaseUser?.phone ?? null;
  const providerLabel = providers
    .map((provider) => provider === "google" ? t("settings:account.google") : provider === "email" || provider === "password" ? t("settings:account.emailPassword") : t("settings:account.unknownProvider"))
    .join(", ") || t("settings:account.unknownProvider");

  function openPasswordSettings() {
    if (hasPassword) {
      router.push("/change-password");
      return;
    }
    router.push("/change-password?mode=create");
  }

  const adsFeatureEnabled = isAdsFeatureEnabled();

  async function handleOpenAdPrivacy() {
    const success = await showPrivacyOptions();
    if (!success) {
      Alert.alert(
        t("settings:adPrivacy.title"),
        t("settings:adPrivacy.notRequiredOrUnavailable"),
      );
    }
  }

  async function handleSignOut() {
    try {
      await signOut();
    } catch {
      Alert.alert(t("settings:alerts.signOutFailedTitle"), t("settings:alerts.signOutFailedMessage"));
    }
  }

  async function handleDeleteAccount() {
    try {
      await deleteAccount();
      setDeleteModalVisible(false);
      Alert.alert(
        t("settings:deleteAccount.successTitle"),
        t("settings:deleteAccount.successMessage"),
        [{ text: t("common:actions.close"), onPress: () => router.replace("/(auth)/login") }],
      );
    } catch {
      Alert.alert(
        t("settings:deleteAccount.failedTitle"),
        t("settings:deleteAccount.failedMessage"),
      );
    }
  }

  async function handleLanguageChange(locale: string) {
    if (locale === activeLanguage) {
      return;
    }

    try {
      await setLocale(locale);
    } catch {
      Alert.alert(t("errors:default", { defaultValue: "Something went wrong. Please try again." }));
    }
  }

  async function handleThemeChange(mode: ThemeMode) {
    if (mode === themeMode) {
      return;
    }

    try {
      await setThemeMode(mode);
    } catch {
      Alert.alert(t("settings:theme.saveFailed"));
    }
  }

  return (
    <ScrollView
      contentContainerStyle={[
        styles.page,
        {
          paddingBottom: Math.max(insets.bottom, spacing.xl) + spacing.xl,
          paddingTop: Math.max(insets.top, spacing.lg),
        },
      ]}
    >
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
            <Text style={styles.subtitle}>{maskEmail(backendUser?.email)}</Text>
          </View>
        </View>

        <Card style={styles.panel}>
          <View style={styles.iconTitleRow}>
            <SlidersHorizontal color={colors.primary} size={20} />
            <Text style={styles.sectionTitle}>{t("settings:appOptions")}</Text>
          </View>
          <Text style={styles.rowLabel}>{t("settings:language.label")}</Text>
          <View style={styles.languageSegment}>
            {languageOptions.map((language) => {
              const selected = activeLanguage === language.code;
              return (
                <Pressable
                  accessibilityRole="button"
                  accessibilityState={{ selected }}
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
          <Button
            onPress={() => router.push("/preferences")}
            title={t("settings:preferences.open")}
            variant="secondary"
          />
          <Button
            onPress={() => router.push("/nutrition-insights")}
            title={t("settings:insights.open")}
            variant="secondary"
          />
          {adsFeatureEnabled ? (
            <Button
              onPress={() => void handleOpenAdPrivacy()}
              title={t("settings:adPrivacy.button")}
              variant="secondary"
            />
          ) : null}
          <Text style={styles.rowLabel}>{t("settings:theme.label")}</Text>
          <View style={styles.languageSegment}>
            {(["light", "dark"] as const).map((mode) => {
              const selected = themeMode === mode;
              const Icon = mode === "light" ? Sun : Moon;

              return (
                <Pressable
                  accessibilityRole="button"
                  accessibilityState={{ selected }}
                  key={mode}
                  onPress={() => void handleThemeChange(mode)}
                  style={[styles.languageSegmentOption, selected ? styles.languageSegmentOptionActive : null]}
                >
                  <Icon color={selected ? colors.ctaText : colors.textMuted} size={18} />
                  <Text style={[styles.languageSegmentLabel, selected ? styles.languageSegmentLabelActive : null]}>
                    {t(`settings:theme.${mode}`)}
                  </Text>
                </Pressable>
              );
            })}
          </View>
          <SettingRow label={t("settings:rows.units")} value={t("common:units.metric")} />
        </Card>

        <Card style={styles.panel}>
          <View style={styles.iconTitleRow}>
            <ShieldCheck color={colors.primary} size={20} />
            <Text style={styles.sectionTitle}>{t("settings:security")}</Text>
          </View>
          <SecurityRow
            icon={<ShieldCheck color={colors.primary} size={18} />}
            label={t("settings:rows.authProvider")}
            showComingSoon={false}
            value={providerLabel}
          />
          <SecurityRow
            actionLabel={t("settings:account.changeEmail")}
            icon={<Mail color={colors.primary} size={18} />}
            label={t("settings:account.email")}
            value={maskEmail(backendUser?.email)}
            verified={Boolean(backendUser?.email_verified)}
          />
          <SecurityRow
            actionLabel={phone ? t("settings:account.changePhone") : t("settings:account.addPhone")}
            icon={<Phone color={colors.primary} size={18} />}
            label={t("settings:account.phone")}
            value={phone ? maskPhone(phone) : t("settings:account.notAdded")}
          />
          <SecurityRow
            actionLabel={hasPassword ? t("settings:account.changePassword") : t("settings:account.createPassword")}
            icon={<KeyRound color={colors.primary} size={18} />}
            label={t("settings:account.password")}
            onPress={openPasswordSettings}
            showComingSoon={false}
            value={hasPassword ? t("settings:account.set") : t("settings:account.notSet")}
          />
          <Text style={styles.meta}>{t("settings:securityNote")}</Text>
        </Card>

        <Card style={styles.panel}>
          <Text style={styles.sectionTitle}>{t("settings:dangerZone")}</Text>
          <Text style={styles.meta}>{t("settings:signOutNote")}</Text>
          <Button
            icon={<LogOut color={colors.ctaText} size={18} />}
            loading={isLoading}
            onPress={handleSignOut}
            title={t("common:actions.signOut")}
            variant="danger"
          />
          <View style={styles.dangerDivider} />
          <Text style={styles.meta}>{t("settings:deleteAccount.note")}</Text>
          <Button
            disabled={isLoading}
            icon={<Trash2 color={colors.ctaText} size={18} />}
            onPress={() => setDeleteModalVisible(true)}
            title={t("settings:deleteAccount.action")}
            variant="danger"
          />
        </Card>
      </View>

      <Modal
        animationType="fade"
        onRequestClose={() => {
          if (!isLoading) setDeleteModalVisible(false);
        }}
        transparent
        visible={deleteModalVisible}
      >
        <View style={styles.modalBackdrop}>
          <View accessibilityViewIsModal style={styles.modalCard}>
            <View style={styles.modalIcon}>
              <Trash2 color={colors.danger} size={24} />
            </View>
            <Text style={styles.modalTitle}>{t("settings:deleteAccount.confirmTitle")}</Text>
            <Text style={styles.meta}>{t("settings:deleteAccount.confirmMessage")}</Text>
            <Text style={styles.deleteWarning}>{t("settings:deleteAccount.subscriptionWarning")}</Text>
            <View style={styles.modalActions}>
              <Button
                disabled={isLoading}
                onPress={() => setDeleteModalVisible(false)}
                style={styles.modalButton}
                title={t("common:actions.cancel")}
                variant="secondary"
              />
              <Button
                loading={isLoading}
                onPress={() => void handleDeleteAccount()}
                style={styles.modalButton}
                title={t("settings:deleteAccount.confirmAction")}
                variant="danger"
              />
            </View>
          </View>
        </View>
      </Modal>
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

function SecurityRow({
  actionLabel,
  icon,
  label,
  onPress,
  showComingSoon = true,
  value,
  verified,
}: {
  actionLabel?: string;
  icon: ReactNode;
  label: string;
  onPress?: () => void;
  showComingSoon?: boolean;
  value: string;
  verified?: boolean;
}) {
  const { t } = useTranslation("settings");
  const hasVerification = typeof verified === "boolean";

  return (
    <View style={styles.securityRow}>
      <View style={styles.securityIcon}>{icon}</View>
      <View style={styles.securityBody}>
        <Text style={styles.securityLabel}>{label}</Text>
        <Text style={styles.securityValue}>{value}</Text>
        <View style={styles.badgeRow}>
          {hasVerification ? (
            <Text style={[styles.badge, verified ? styles.badgeVerified : styles.badgeUnverified]}>
              {verified ? t("account.verified") : t("account.unverified")}
            </Text>
          ) : null}
          {showComingSoon ? (
            <Text style={[styles.badge, styles.badgeMuted]}>{t("account.comingSoon")}</Text>
          ) : null}
        </View>
      </View>
      {actionLabel ? (
        <Pressable
          accessibilityRole="button"
          disabled={!onPress}
          onPress={onPress}
          style={[styles.disabledAction, onPress ? styles.enabledAction : null]}
        >
          <Text style={onPress ? styles.actionText : styles.disabledActionText}>{actionLabel}</Text>
        </Pressable>
      ) : null}
    </View>
  );
}

function maskEmail(email: string | null | undefined): string {
  if (!email) {
    return "--";
  }
  const [name, domain] = email.split("@");
  if (!name || !domain) {
    return email;
  }
  return `${name[0]}***@${domain}`;
}

function maskPhone(phone: string | null | undefined): string {
  if (!phone) {
    return "--";
  }
  if (phone.includes("*")) {
    return phone;
  }
  const normalized = phone.replace(/[^\d+]/g, "");
  if (normalized.length < 7) {
    return normalized;
  }
  return `${normalized.slice(0, 3)}****${normalized.slice(-3)}`;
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
    color: colors.primaryCTA,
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
    minHeight: 52,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surfaceMuted,
    flexDirection: "row",
    padding: 4,
    gap: 4,
  },
  languageSegmentOption: {
    flex: 1,
    minHeight: 44,
    borderRadius: radius.pill,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.sm,
    paddingHorizontal: spacing.md,
  },
  languageSegmentOptionActive: {
    backgroundColor: colors.primaryCTA,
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
    color: colors.ctaText,
    fontWeight: "900",
  },
  securityRow: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.md,
    borderTopWidth: 1,
    borderTopColor: colors.border,
    paddingTop: spacing.md,
  },
  securityIcon: {
    width: 38,
    height: 38,
    borderRadius: radius.pill,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surfaceMuted,
  },
  securityBody: {
    flex: 1,
    gap: spacing.xs,
  },
  securityLabel: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  securityValue: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  badgeRow: {
    flexDirection: "row",
    alignItems: "center",
    flexWrap: "wrap",
    gap: spacing.xs,
  },
  badge: {
    borderRadius: radius.pill,
    overflow: "hidden",
    paddingHorizontal: spacing.sm,
    paddingVertical: 3,
    fontSize: 11,
    fontWeight: "900",
  },
  badgeVerified: {
    backgroundColor: colors.surfaceMuted,
    color: colors.primaryCTA,
  },
  badgeUnverified: {
    backgroundColor: colors.warningBackground,
    color: colors.warningText,
  },
  badgeMuted: {
    backgroundColor: colors.surfaceMuted,
    color: colors.textMuted,
  },
  disabledAction: {
    minHeight: 48,
    borderRadius: radius.pill,
    justifyContent: "center",
    backgroundColor: colors.surfaceMuted,
    paddingHorizontal: spacing.md,
  },
  enabledAction: {
    backgroundColor: colors.surfaceMuted,
    borderWidth: 1,
    borderColor: colors.primaryCTA,
  },
  disabledActionText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  actionText: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  meta: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
  },
  dangerDivider: {
    height: 1,
    backgroundColor: colors.border,
  },
  modalBackdrop: {
    flex: 1,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: "rgba(0,0,0,0.48)",
    padding: spacing.xl,
  },
  modalCard: {
    width: "100%",
    maxWidth: 480,
    gap: spacing.md,
    borderRadius: radius.xl,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    padding: spacing.xl,
  },
  modalIcon: {
    width: 48,
    height: 48,
    alignItems: "center",
    justifyContent: "center",
    borderRadius: radius.pill,
    backgroundColor: colors.surfaceMuted,
  },
  modalTitle: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
  },
  deleteWarning: {
    color: colors.danger,
    fontSize: typography.caption,
    fontWeight: "800",
    lineHeight: 18,
  },
  modalActions: {
    flexDirection: "row",
    gap: spacing.sm,
  },
  modalButton: {
    flex: 1,
  },
});
