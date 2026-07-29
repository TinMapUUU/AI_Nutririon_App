import { Modal, Pressable, StyleSheet, Text, View } from "react-native";
import { Zap } from "lucide-react-native";
import { useTranslation } from "react-i18next";

import { Button } from "@/components/ui/Button";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { formatResetDate, isPremiumQuotaPlan } from "@/lib/quota";
import type { AIQuotaExhaustedDetail } from "@/types/api";

type PaywallModalProps = {
  visible: boolean;
  quota: AIQuotaExhaustedDetail | null;
  onClose: () => void;
  onUpgrade: () => void;
};

export function PaywallModal({
  visible,
  quota,
  onClose,
  onUpgrade,
}: PaywallModalProps) {
  const { i18n, t } = useTranslation("payments");
  if (!quota) {
    return null;
  }

  const isPremium = isPremiumQuotaPlan(quota.plan);
  const resetDate = formatResetDate(
    quota.reset_at,
    i18n.resolvedLanguage ?? i18n.language ?? "vi",
  );
  const featureName = t(`paywall.quotaExhausted.features.${quota.feature}`);

  return (
    <Modal animationType="fade" transparent visible={visible} onRequestClose={onClose}>
      <Pressable accessibilityRole="button" style={styles.backdrop} onPress={onClose}>
        <Pressable style={styles.modal} onPress={(event) => event.stopPropagation()}>
          <View style={styles.iconWrap}>
            <Zap color={colors.primary} size={32} />
          </View>
          <Text style={styles.title}>{t("paywall.quotaExhausted.title")}</Text>
          <Text style={styles.description}>
            {t(
              isPremium
                ? "paywall.quotaExhausted.premiumDescription"
                : "paywall.quotaExhausted.freeDescription",
              { feature: featureName },
            )}
          </Text>
          <View style={styles.counterBox}>
            <Text style={styles.counterText}>
              {t("paywall.quotaExhausted.remaining", {
                limit: quota.limit,
                remaining: quota.remaining,
              })}
            </Text>
          </View>
          {resetDate ? (
            <Text style={styles.note}>
              {t("paywall.quotaExhausted.resetsOn", { date: resetDate })}
            </Text>
          ) : null}
          <Text style={styles.note}>{t("paywall.quotaExhausted.manualHint")}</Text>
          <View style={styles.actions}>
            {!isPremium ? (
              <Button onPress={onUpgrade} title={t("paywall.quotaExhausted.viewPremium")} />
            ) : null}
            <Button onPress={onClose} title={t("actions.later", { ns: "common" })} variant="secondary" />
          </View>
        </Pressable>
      </Pressable>
    </Modal>
  );
}

const styles = StyleSheet.create({
  backdrop: {
    flex: 1,
    backgroundColor: "rgba(20, 35, 24, 0.45)",
    alignItems: "center",
    justifyContent: "center",
    padding: spacing.xl,
  },
  modal: {
    width: "100%",
    maxWidth: 420,
    borderRadius: radius.lg,
    backgroundColor: colors.surface,
    padding: spacing.xl,
    gap: spacing.md,
    borderWidth: 1,
    borderColor: colors.border,
  },
  iconWrap: {
    width: 56,
    height: 56,
    borderRadius: radius.pill,
    backgroundColor: colors.surfaceMuted,
    alignItems: "center",
    justifyContent: "center",
  },
  title: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
  },
  description: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
  },
  counterBox: {
    borderRadius: radius.md,
    backgroundColor: colors.surfaceMuted,
    padding: spacing.md,
  },
  counterText: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  note: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  actions: {
    gap: spacing.sm,
  },
});
