import { useEffect, useState } from "react";
import { Pressable, StyleSheet, Text, View } from "react-native";
import { useRouter } from "expo-router";
import { KeyRound, X } from "lucide-react-native";
import { useTranslation } from "react-i18next";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { shouldShowPasswordReminder } from "@/lib/password-reminder";
import {
  dismissPasswordReminder,
  loadPasswordReminderStats,
} from "@/lib/password-reminder-storage";
import { useAuthStore } from "@/stores/authStore";

export function PasswordReminderBanner() {
  const router = useRouter();
  const { t } = useTranslation("settings");
  const { supabaseUser } = useAuthStore();
  const [visible, setVisible] = useState(false);

  useEffect(() => {
    let mounted = true;
    async function checkVisibility() {
      const stats = await loadPasswordReminderStats();
      if (mounted) {
        setVisible(shouldShowPasswordReminder(supabaseUser, stats));
      }
    }
    void checkVisibility();
    return () => {
      mounted = false;
    };
  }, [supabaseUser]);

  if (!visible) {
    return null;
  }

  async function handleDismiss() {
    setVisible(false);
    await dismissPasswordReminder();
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
          title={t("passwordReminder.cta")}
        />
      </View>
    </Card>
  );
}

const styles = StyleSheet.create({
  card: {
    backgroundColor: colors.surface,
    borderColor: colors.primaryCTA + "40",
    borderWidth: 1,
    borderRadius: radius.md,
    padding: spacing.md,
    gap: spacing.sm,
    marginVertical: spacing.sm,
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
    backgroundColor: colors.primaryCTA + "15",
    padding: spacing.xs,
    borderRadius: radius.sm,
  },
  title: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "700",
  },
  closeBtn: {
    padding: 0,
    width: 28,
    height: 28,
    alignItems: "center",
    justifyContent: "center",
  },
  description: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  actions: {
    flexDirection: "row",
    justifyContent: "flex-end",
    gap: spacing.sm,
    marginTop: spacing.xs,
  },
  actionBtn: {
    minHeight: 38,
    paddingHorizontal: spacing.md,
  },
});
