import { Modal, Pressable, StyleSheet, Text, View } from "react-native";
import { Zap } from "lucide-react-native";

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
  return (
    <Modal animationType="fade" transparent visible={visible} onRequestClose={onClose}>
      <Pressable accessibilityRole="button" style={styles.backdrop} onPress={onClose}>
        <Pressable style={styles.modal} onPress={(event) => event.stopPropagation()}>
          <View style={styles.iconWrap}>
            <Zap color={colors.primary} size={32} />
          </View>
          <Text style={styles.title}>Đã chạm giới hạn hôm nay</Text>
          <Text style={styles.description}>
            Bạn đang dùng khá tích cực. Nâng cấp Premium để có hạn mức cao hơn và dùng thoải mái hơn.
          </Text>
          <View style={styles.counterBox}>
            <Text style={styles.counterText}>
              Đã dùng: {scansUsed}/{scansLimit} lần hôm nay
            </Text>
          </View>
          <Text style={styles.note}>Hạn mức scan sẽ được tính lại khi sang ngày mới.</Text>
          <View style={styles.actions}>
            <Button onPress={onUpgrade} title="Nâng cấp Premium" />
            <Button onPress={onClose} title="Để sau" variant="secondary" />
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
