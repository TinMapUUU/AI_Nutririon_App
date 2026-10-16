import { useEffect, useState } from "react";
import { Pressable, StyleSheet, Text, View } from "react-native";
import { useRouter } from "expo-router";
import { KeyRound, X } from "lucide-react-native";
import { useTranslation } from "react-i18next";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { updateProfile } from "@/lib/api";
import { getPasswordReminderStorageKey, shouldShowPasswordReminder } from "@/lib/password-reminder";
import { dismissPasswordReminder, loadPasswordReminderStats } from "@/lib/password-reminder-storage";
import { useAuthStore } from "@/stores/authStore";

export function PasswordReminderBanner() {
  const router = useRouter();
  const { t } = useTranslation("settings");
  const { backendUser, supabaseUser, updateBackendUserProfile } = useAuthStore();
  const [sessionDismissed, setSessionDismissed] = useState(false);
  const [visible, setVisible] = useState(false);

  useEffect(() => {
    if (sessionDismissed) {
      setVisible(false);
      return;
    }
    const userId = supabaseUser?.id;
    const profile = backendUser?.profile;

    // Scoped storage check ensuring per-user isolation
    if (userId) {
      const storageKey = getPasswordReminderStorageKey(userId);
      void loadPasswordReminderStats(userId);
    }

    setVisible(shouldShowPasswordReminder(supabaseUser, profile));
  }, [backendUser?.profile, supabaseUser, sessionDismissed]);

  if (!visible || sessionDismissed) {
    return null;
  }

  async function handleDismiss() {
    setSessionDismissed(true);
    setVisible(false);

    const userId = supabaseUser?.id;
    if (userId) {
      await dismissPasswordReminder(userId);
    }

    const profile = backendUser?.profile;
    const currentCount = profile?.password_prompt_count ?? 0;
    const nextCount = Math.min(currentCount + 1, 10);
    const nowIso = new Date().toISOString();
    try {
      const updated = await updateProfile({
        password_prompt_count: nextCount,
        password_prompt_last_at: nowIso,
      });
      updateBackendUserProfile(updated);
    } catch (error: any) {
      const errCode = error?.response?.status || error?.code || "unknown";
      console.warn("PASSWORD_REMINDER_DISMISS_ERROR", { code: errCode });
      // Keep sessionDismissed=true so banner does not flicker or repeatedly prompt user on network failure
    }
  }

  function handleSetPassword() {
    router.push("/change-password?mode=create");
  }

  return (
    <Card style={styles.card}>
      <View style={styles.header}>
        <View style={styles.iconTitleRow}>
          <View style={styles.iconWrapper}>
            <KeyRound color={colors.primary} size={18} />
          </View>
          <Text style={styles.title}>{t("passwordReminder.title")}</Text>
        </View>
        <Pressable
          accessibilityLabel={t("passwordReminder.dismiss")}
          accessibilityRole="button"
          hitSlop={8}
          onPress={handleDismiss}
          style={styles.closeBtn}
        >
          <X color={colors.textMuted} size={18} />
        </Pressable>
      </View>
      <Text style={styles.description}>{t("passwordReminder.desc")}</Text>
      <View style={styles.actions}>
        <Button
          onPress={handleDismiss}
          style={styles.actionBtn}
          title={t("passwordReminder.dismiss")}
          variant="secondary"
        />
        <Button
          onPress={handleSetPassword}
          style={styles.actionBtn}
          title={t("passwordReminder.setup")}
        />
      </View>
    </Card>
  );
}

const styles = StyleSheet.create({
  card: {
    marginHorizontal: spacing.lg,
    marginVertical: spacing.sm,
    padding: spacing.md,
    borderRadius: radius.lg,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    gap: spacing.sm,
  },
  header: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
  },
  iconTitleRow: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
    flex: 1,
  },
  iconWrapper: {
    width: 32,
    height: 32,
    borderRadius: radius.pill,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surfaceMuted,
  },
  title: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "700",
  },
  closeBtn: {
    padding: spacing.xs,
  },
  description: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  actions: {
    flexDirection: "row",
    gap: spacing.sm,
    marginTop: spacing.xs,
  },
  actionBtn: {
    flex: 1,
  },
});
