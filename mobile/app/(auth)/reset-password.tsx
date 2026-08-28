import { useEffect, useRef, useState } from "react";
import {
  Alert,
  ActivityIndicator,
  KeyboardAvoidingView,
  Platform,
  ScrollView,
  StyleSheet,
  Text,
} from "react-native";
import * as Linking from "expo-linking";
import { useRouter } from "expo-router";
import { useTranslation } from "react-i18next";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, spacing, typography } from "@/constants/theme";
import { getNewPasswordIssue } from "@/lib/password-validation";
import { useAuthStore } from "@/stores/authStore";

export default function ResetPasswordScreen() {
  const router = useRouter();
  const { t } = useTranslation("auth");
  const currentUrl = Linking.useURL();
  const { isLoading, preparePasswordRecovery, updatePassword } = useAuthStore();
  const processedUrl = useRef<string | null | undefined>(undefined);
  const [isPreparing, setIsPreparing] = useState(true);
  const [isRecoveryReady, setIsRecoveryReady] = useState(false);
  const [feedback, setFeedback] = useState<string | null>(null);
  const [password, setPassword] = useState("");
  const [confirmPassword, setConfirmPassword] = useState("");

  useEffect(() => {
    let mounted = true;

    async function prepare() {
      const callbackUrl = currentUrl ?? (await Linking.getInitialURL());
      if (processedUrl.current === callbackUrl) {
        return;
      }
      processedUrl.current = callbackUrl;
      setIsPreparing(true);
      setFeedback(null);

      try {
        await preparePasswordRecovery(callbackUrl);
        if (mounted) {
          setIsRecoveryReady(true);
        }
      } catch {
        if (mounted) {
          setIsRecoveryReady(false);
          setFeedback(t("resetPassword.invalidLink"));
        }
      } finally {
        if (mounted) {
          setIsPreparing(false);
        }
      }
    }

    void prepare();
    return () => {
      mounted = false;
    };
  }, [currentUrl, preparePasswordRecovery, t]);

  async function handleUpdatePassword() {
    setFeedback(null);
    const passwordIssue = getNewPasswordIssue(password, confirmPassword);
    if (passwordIssue === "too_short") {
      setFeedback(t("resetPassword.passwordTooShort"));
      return;
    }
    if (passwordIssue === "mismatch") {
      setFeedback(t("resetPassword.passwordMismatch"));
      return;
    }

    try {
      await updatePassword(password);
      Alert.alert(t("resetPassword.successTitle"), t("resetPassword.successMessage"), [
        {
          onPress: () => router.replace("/(auth)/login"),
          text: t("resetPassword.backToLogin"),
        },
      ]);
    } catch (error) {
  console.error("PASSWORD_UPDATE_FAILED", error);

  setFeedback(
    error instanceof Error
      ? error.message
      : t("resetPassword.failedMessage"),
  );
}
  }

  const canSubmit = isRecoveryReady && getNewPasswordIssue(password, confirmPassword) === null;

  return (
    <KeyboardAvoidingView
      behavior={Platform.select({ ios: "padding", android: undefined })}
      style={styles.container}
    >
      <ScrollView contentContainerStyle={styles.content} keyboardShouldPersistTaps="handled">
        <Text style={styles.title}>{t("resetPassword.title")}</Text>
        <Text style={styles.subtitle}>{t("resetPassword.subtitle")}</Text>

        <Card style={styles.form}>
          {isPreparing ? (
            <ActivityIndicator color={colors.primary} size="large" />
          ) : isRecoveryReady ? (
            <>
              <Input
                autoCapitalize="none"
                autoComplete="new-password"
                label={t("resetPassword.password")}
                onChangeText={setPassword}
                passwordToggle
                placeholder={t("resetPassword.passwordPlaceholder")}
                secureTextEntry
                value={password}
              />
              <Input
                autoCapitalize="none"
                autoComplete="new-password"
                label={t("resetPassword.confirmPassword")}
                onChangeText={setConfirmPassword}
                passwordToggle
                placeholder={t("resetPassword.passwordPlaceholder")}
                secureTextEntry
                value={confirmPassword}
              />
            </>
          ) : null}
          {feedback ? <Text style={styles.error}>{feedback}</Text> : null}
          {isRecoveryReady ? (
            <Button
              disabled={!canSubmit}
              loading={isLoading}
              onPress={handleUpdatePassword}
              title={t("resetPassword.submit")}
            />
          ) : !isPreparing ? (
            <Button
              onPress={() => router.replace("/(auth)/forgot-password")}
              title={t("resetPassword.requestNewLink")}
              variant="secondary"
            />
          ) : null}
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
    justifyContent: "center",
    padding: spacing.xl,
    gap: spacing.lg,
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
});
