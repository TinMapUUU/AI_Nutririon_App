import { useEffect, useState } from "react";
import { Modal, StyleSheet, Text, View } from "react-native";
import { useTranslation } from "react-i18next";
import { Sparkles } from "lucide-react-native";

import { Button } from "@/components/ui/Button";
import { colors, radius, spacing, typography } from "@/constants/theme";
import {
  checkForAppUpdate,
  openAppUpdateStore,
  snoozeSoftUpdate,
  type AppUpdateResult,
} from "@/lib/app-update";

export function AppUpdateModal() {
  const { t } = useTranslation(["common"]);
  const [updateResult, setUpdateResult] = useState<AppUpdateResult | null>(null);
  const [visible, setVisible] = useState(false);

  useEffect(() => {
    let mounted = true;
    void checkForAppUpdate().then((result) => {
      if (!mounted) return;
      if (result.status === "force_update" || result.status === "soft_update") {
        setUpdateResult(result);
        setVisible(true);
      }
    });
    return () => {
      mounted = false;
    };
  }, []);

  if (!visible || !updateResult || updateResult.status === "up_to_date") {
    return null;
  }

  const isForceUpdate = updateResult.status === "force_update";

  const handleLater = async () => {
    await snoozeSoftUpdate();
    setVisible(false);
  };

  const handleUpdateNow = () => {
    void openAppUpdateStore(updateResult.updateUrl);
  };

  return (
    <Modal
      animationType="fade"
      onRequestClose={() => {
        if (!isForceUpdate) {
          void handleLater();
        }
      }}
      transparent
      visible={visible}
    >
      <View style={styles.backdrop}>
        <View accessibilityViewIsModal style={styles.card}>
          <View style={styles.iconContainer}>
            <Sparkles color={colors.primaryCTA} size={28} />
          </View>
          <Text style={styles.title}>
            {isForceUpdate
              ? t("common:appUpdate.forceTitle")
              : t("common:appUpdate.softTitle")}
          </Text>
          <Text style={styles.message}>
            {isForceUpdate
              ? t("common:appUpdate.forceMessage")
              : t("common:appUpdate.softMessage")}
          </Text>
          <View style={styles.actions}>
            {!isForceUpdate && (
              <Button
                onPress={() => void handleLater()}
                style={styles.actionButton}
                title={t("common:appUpdate.later")}
                variant="secondary"
              />
            )}
            <Button
              onPress={handleUpdateNow}
              style={styles.actionButton}
              title={t("common:appUpdate.updateNow")}
              variant="primary"
            />
          </View>
        </View>
      </View>
    </Modal>
  );
}

const styles = StyleSheet.create({
  backdrop: {
    flex: 1,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: "rgba(0,0,0,0.5)",
    padding: spacing.xl,
  },
  card: {
    width: "100%",
    maxWidth: 420,
    alignItems: "center",
    borderRadius: radius.xl,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    padding: spacing.xl,
    gap: spacing.md,
  },
  iconContainer: {
    width: 56,
    height: 56,
    borderRadius: radius.pill,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surfaceMuted,
  },
  title: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
    textAlign: "center",
  },
  message: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
    textAlign: "center",
  },
  actions: {
    width: "100%",
    flexDirection: "row",
    gap: spacing.sm,
    marginTop: spacing.sm,
  },
  actionButton: {
    flex: 1,
  },
});
