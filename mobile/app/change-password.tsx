import { useState } from "react";
import {
  Alert,
  KeyboardAvoidingView,
  Platform,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from "react-native";
import { ArrowLeft } from "lucide-react-native";
import { useLocalSearchParams, useRouter } from "expo-router";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, spacing, typography } from "@/constants/theme";
import { isCurrentPasswordRequiredError } from "@/lib/auth-methods";
import { getNewPasswordIssue } from "@/lib/password-validation";
import { useAuthStore } from "@/stores/authStore";

export default function ChangePasswordScreen() {
  const router = useRouter();
  const { mode } = useLocalSearchParams<{ mode?: string }>();
  const isCreateMode = mode === "create";
  const insets = useSafeAreaInsets();
  const { t } = useTranslation(["settings", "common"]);
  const { changePassword, createPassword, isLoading } = useAuthStore();

  const [currentPassword, setCurrentPassword] = useState("");
  const [password, setPassword] = useState("");
  const [confirmation, setConfirmation] = useState("");
  const [feedback, setFeedback] = useState<string | null>(null);

  const passwordIssue = getNewPasswordIssue(password, confirmation);

  async function handleSubmit() {
    if (!isCreateMode && !currentPassword.trim()) {
      setFeedback(t("settings:changePassword.currentPasswordRequired"));
      return;
    }

    if (passwordIssue) {
      setFeedback(t(`settings:changePassword.${passwordIssue}`));
      return;
    }

    setFeedback(null);

    try {
      if (isCreateMode) {
        await createPassword(password);
      } else {
        await changePassword(currentPassword, password);
      }

      Alert.alert(
        t(isCreateMode ? "settings:changePassword.createSuccessTitle" : "settings:changePassword.successTitle"),
        t(isCreateMode ? "settings:changePassword.createSuccessMessage" : "settings:changePassword.successMessage"),
        [
          {
            text: t("common:actions.close"),
            onPress: () => router.back(),
          },
        ],
      );
    } catch (error) {
      setFeedback(
        isCreateMode && isCurrentPasswordRequiredError(error)
          ? t("settings:changePassword.alreadySet")
          : t("settings:changePassword.failed"),
      );
    }
  }

  return (
    <KeyboardAvoidingView
      behavior={Platform.select({
        ios: "padding",
        android: undefined,
      })}
      style={styles.container}
    >
      <ScrollView
        contentContainerStyle={[
          styles.content,
          {
            paddingBottom: Math.max(insets.bottom, spacing.xl),
            paddingTop: Math.max(insets.top, spacing.lg),
          },
        ]}
        keyboardShouldPersistTaps="handled"
      >
        <View style={styles.header}>
          <Button
            icon={<ArrowLeft color={colors.text} size={18} />}
            onPress={() => router.back()}
            title={t("common:actions.back")}
            variant="ghost"
            style={styles.backButton}
          />

          <Text style={styles.title}>
            {t(isCreateMode ? "settings:changePassword.createTitle" : "settings:changePassword.title")}
          </Text>

          <Text style={styles.subtitle}>
            {t(isCreateMode ? "settings:changePassword.createSubtitle" : "settings:changePassword.subtitle")}
          </Text>
          {isCreateMode ? (
            <Text style={styles.hintText}>{t("settings:changePassword.googleBackupHint")}</Text>
          ) : null}
        </View>

        <Card style={styles.form}>
          {!isCreateMode ? (
            <>
              <Input
                autoCapitalize="none"
                autoComplete="current-password"
                label={t("settings:changePassword.currentPassword")}
                onChangeText={setCurrentPassword}
                passwordToggle
                placeholder={t("settings:changePassword.currentPasswordPlaceholder")}
                secureTextEntry
                value={currentPassword}
              />
              <Button
                onPress={() => router.replace("/(auth)/forgot-password")}
                title={t("settings:changePassword.forgotCurrentPassword")}
                variant="ghost"
              />
            </>
          ) : null}

          <Input
            autoCapitalize="none"
            autoComplete="new-password"
            label={t("settings:changePassword.newPassword")}
            onChangeText={setPassword}
            passwordToggle
            placeholder={t("settings:changePassword.placeholder")}
            secureTextEntry
            value={password}
          />

          <Input
            autoCapitalize="none"
            autoComplete="new-password"
            label={t("settings:changePassword.confirmPassword")}
            onChangeText={setConfirmation}
            passwordToggle
            placeholder={t("settings:changePassword.placeholder")}
            secureTextEntry
            value={confirmation}
          />

          {feedback ? (
            <Text style={styles.error}>{feedback}</Text>
          ) : null}

          <Button
            disabled={(!isCreateMode && !currentPassword.trim()) || passwordIssue !== null}
            loading={isLoading}
            onPress={() => void handleSubmit()}
            title={t(isCreateMode ? "settings:changePassword.createSubmit" : "settings:changePassword.submit")}
          />
        </Card>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.background,
  },
  content: {
    flexGrow: 1,
    paddingHorizontal: spacing.xl,
    gap: spacing.lg,
  },
  header: {
    gap: spacing.sm,
  },
  backButton: {
    alignSelf: "flex-start",
    paddingHorizontal: 0,
  },
  title: {
    color: colors.text,
    fontSize: typography.title,
    fontWeight: "900",
  },
  subtitle: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
  },
  form: {
    gap: spacing.md,
  },
  error: {
    color: colors.danger,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  hintText: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    lineHeight: 18,
    marginTop: spacing.xs,
  },
});
