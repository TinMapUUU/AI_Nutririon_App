import { Modal, Pressable, StyleSheet, Text, View } from "react-native";
import { Zap } from "lucide-react-native";
import { useTranslation } from "react-i18next";

import { Button } from "@/components/ui/Button";
import { colors, radius, spacing, typography } from "@/constants/theme";

type PaywallModalProps = {
  visible: boolean;
  scansUsed: number;
  scansLimit: number;
  onClose: () => void;
  onUpgrade: () => void;
};

export function PaywallModal({
  visible,
  scansUsed,
  scansLimit,
  onClose,
  onUpgrade,
}: PaywallModalProps) {
  const { t } = useTranslation(["common", "payments"]);

  return (
    <Modal animationType="fade" transparent visible={visible} onRequestClose={onClose}>
      <Pressable accessibilityRole="button" style={styles.backdrop} onPress={onClose}>
        <Pressable style={styles.modal} onPress={(event) => event.stopPropagation()}>
          <View style={styles.iconWrap}>
            <Zap color={colors.primary} size={32} />
          </View>
          <Text style={styles.title}>{t("payments:paywall.title")}</Text>
          <Text style={styles.description}>{t("payments:paywall.description")}</Text>
          <View style={styles.counterBox}>
            <Text style={styles.counterText}>
              {t("payments:paywall.usedToday", { used: scansUsed, limit: scansLimit })}
            </Text>
          </View>
          <Text style={styles.note}>{t("payments:paywall.resetNote")}</Text>
          <View style={styles.actions}>
            <Button onPress={onUpgrade} title={t("payments:paywall.upgrade")} />
            <Button onPress={onClose} title={t("common:actions.later")} variant="secondary" />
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
