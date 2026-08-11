import { useEffect, useState } from "react";
import {
  KeyboardAvoidingView,
  Platform,
  ScrollView,
  StyleSheet,
  Text,
} from "react-native";
import { Link, useLocalSearchParams } from "expo-router";
import { useTranslation } from "react-i18next";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";

export default function VerifyEmailScreen() {
  const { t } = useTranslation("auth");
  const params = useLocalSearchParams<{ email?: string | string[]; reason?: string | string[] }>();
  const initialEmail = getFirstParam(params.email);
  const reason = getFirstParam(params.reason);
  const { isLoading, resendSignUpConfirmation } = useAuthStore();
  const [email, setEmail] = useState(initialEmail);
  const [feedback, setFeedback] = useState<string | null>(null);
  const [hasError, setHasError] = useState(false);

  useEffect(() => {
    if (initialEmail) {
      setEmail(initialEmail);
    }
  }, [initialEmail]);

  async function handleResend() {
    setFeedback(null);
    setHasError(false);
    try {
      await resendSignUpConfirmation(email);
      setFeedback(t("emailVerification.resendSuccess"));
    } catch {
      setHasError(true);
      setFeedback(t("emailVerification.resendFailed"));
    }
  }

  return (
    <KeyboardAvoidingView
      behavior={Platform.select({ ios: "padding", android: undefined })}
      style={styles.container}
    >
      <ScrollView contentContainerStyle={styles.content} keyboardShouldPersistTaps="handled">
        <Text style={styles.title}>{t("emailVerification.title")}</Text>
        <Text style={styles.subtitle}>
          {reason === "login"
            ? t("emailVerification.loginMessage")
            : t("emailVerification.signupMessage")}
        </Text>

        <Card style={styles.form}>
          <Input
            autoCapitalize="none"
            autoComplete="email"
            keyboardType="email-address"
            label={t("emailVerification.email")}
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
            onPress={handleResend}
            title={t("emailVerification.resend")}
          />
        </Card>

        <Link href="/(auth)/login" style={styles.link}>
          {t("emailVerification.backToLogin")}
        </Link>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}

function getFirstParam(value: string | string[] | undefined): string {
  return Array.isArray(value) ? value[0] ?? "" : value ?? "";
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
