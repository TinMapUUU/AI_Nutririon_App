import { useState } from "react";
import {
  StyleSheet,
  Text,
} from "react-native";
import { Link } from "expo-router";
import { useTranslation } from "react-i18next";

import { AuthScreenWrapper } from "@/components/auth/AuthScreenWrapper";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";

export default function ForgotPasswordScreen() {
  const { t } = useTranslation("auth");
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
    <AuthScreenWrapper>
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
    </AuthScreenWrapper>
  );
}

const styles = StyleSheet.create({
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
