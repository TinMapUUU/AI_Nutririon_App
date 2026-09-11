import { useState } from "react";
import {
  KeyboardAvoidingView,
  Platform,
  ScrollView,
  StyleSheet,
  Text,
} from "react-native";
import { Link } from "expo-router";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";

export default function ForgotPasswordScreen() {
  const { t } = useTranslation("auth");
  const insets = useSafeAreaInsets();
  const { isLoading, requestPasswordReset } = useAuthStore();
  const [email, setEmail] = useState("");
  const [feedback, setFeedback] = useState<string | null>(null);
  const [hasError, setHasError] = useState(false);

  async function handleResetRequest() {
    setFeedback(null);
    setHasError(false);
    try {
      await requestPasswordReset(email);
      setFeedback(t("forgotPassword.successMessage"));
    } catch {
      setHasError(true);
      setFeedback(t("forgotPassword.failedMessage"));
    }
  }

  return (
    <KeyboardAvoidingView
      behavior={Platform.select({ ios: "padding", android: undefined })}
      style={styles.container}
    >
      <ScrollView
        contentContainerStyle={[
          styles.content,
          {
            paddingTop: Math.max(insets.top, spacing.xl),
            paddingBottom: Math.max(insets.bottom, spacing.xl),
          }
        ]}
        keyboardShouldPersistTaps="handled"
      >
        <Text style={styles.title}>{t("forgotPassword.title")}</Text>
        <Text style={styles.subtitle}>{t("forgotPassword.subtitle")}</Text>

        <Card style={styles.form}>
          <Input
            autoCapitalize="none"
            autoComplete="email"
            keyboardType="email-address"
            label={t("forgotPassword.email")}
            onChangeText={setEmail}
            placeholder="you@example.com"
            value={email}
          />
          {feedback ? (
            <Text style={hasError ? styles.error : styles.success}>{feedback}</Text>
          ) : null}
          <Button
            disabled={!email.includes("@")}
            loading={isLoading}
            onPress={handleResetRequest}
            title={t("forgotPassword.submit")}
          />
        </Card>

        <Link href="/(auth)/login" style={styles.link}>
          {t("forgotPassword.backToLogin")}
        </Link>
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
  success: {
    color: colors.success,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  error: {
    color: colors.danger,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  link: {
    color: colors.primaryCTA,
    fontSize: typography.body,
    fontWeight: "800",
    textAlign: "center",
  },
});
