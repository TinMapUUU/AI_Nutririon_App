import { useState } from "react";
import {
  Alert,
  StyleSheet,
  Text,
  View,
} from "react-native";
import { Link, useRouter } from "expo-router";
import { useTranslation } from "react-i18next";
import { Chrome } from "lucide-react-native";

import { AuthScreenWrapper } from "@/components/auth/AuthScreenWrapper";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";
import { getApiErrorCode } from "@/lib/api";
import { isBackendSyncFailure } from "@/lib/backend-sync";
import {
  GOOGLE_SIGNIN_MODE,
  isGoogleDeveloperError,
  isGooglePlayServicesError,
  isNetworkError,
} from "@/lib/google-signin";

export default function LoginScreen() {
  const router = useRouter();
  const { t } = useTranslation(["auth", "common"]);
  const { clearError, signIn, signInWithGoogle, isLoading } = useAuthStore();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");

  const canSubmit = email.trim().length > 3 && password.length >= 6;

  async function handleEmailLogin() {
    try {
      await signIn(email, password);
    } catch (caughtError) {
      if (getApiErrorCode(caughtError) === "device_transfer_required") {
        clearError();
        router.replace({ pathname: "/(auth)/transfer-device", params: { email: email.trim() } });
        return;
      }
      if (isEmailNotConfirmedError(caughtError)) {
        clearError();
        router.replace({
          pathname: "/(auth)/verify-email",
          params: { email: email.trim(), reason: "login" },
        });
        return;
      }
      if (isBackendSyncFailure(caughtError)) {
        Alert.alert(
          t("auth:login.alerts.backendUnavailableTitle"),
          t("auth:login.alerts.backendUnavailableMessage"),
        );
        return;
      }
      Alert.alert(t("auth:login.alerts.emailFailedTitle"), t("auth:login.alerts.emailFailedMessage"));
    }
  }

  async function handleGoogleLogin() {
    try {
      const outcome = await signInWithGoogle();
      if (outcome === "cancelled") {
        // Native Google Sign-In handles cancellation silently without jarring alerts.
        if (GOOGLE_SIGNIN_MODE === "native" || useAuthStore.getState().session) {
          return;
        }
        Alert.alert(
          t("auth:login.alerts.googleCancelledTitle"),
          t("auth:login.alerts.googleCancelledMessage"),
        );
        return;
      }
    } catch (caughtError) {
      if (getApiErrorCode(caughtError) === "device_transfer_required") {
        const authenticatedEmail = useAuthStore.getState().session?.user.email?.trim();
        if (authenticatedEmail) {
          clearError();
          router.replace({
            pathname: "/(auth)/transfer-device",
            params: { email: authenticatedEmail },
          });
          return;
        }
      }
      if (isBackendSyncFailure(caughtError)) {
        Alert.alert(
          t("auth:login.alerts.backendUnavailableTitle"),
          t("auth:login.alerts.backendUnavailableMessage"),
        );
        return;
      }
      if (isGooglePlayServicesError(caughtError)) {
        Alert.alert(
          t("auth:login.alerts.googleFailedTitle"),
          t("auth:login.alerts.googlePlayServicesUnavailable"),
        );
        return;
      }
      if (isGoogleDeveloperError(caughtError)) {
        Alert.alert(
          t("auth:login.alerts.googleFailedTitle"),
          t("auth:login.alerts.googleDeveloperError"),
        );
        return;
      }
      if (isNetworkError(caughtError)) {
        Alert.alert(
          t("auth:login.alerts.googleFailedTitle"),
          t("auth:login.alerts.networkError"),
        );
        return;
      }
      Alert.alert(t("auth:login.alerts.googleFailedTitle"), t("auth:login.alerts.googleFailedMessage"));
    }
  }

  return (
    <AuthScreenWrapper contentContainerStyle={styles.content}>
      <View style={styles.header}>
        <Text style={styles.eyebrow}>{t("common:appName")}</Text>
        <Text style={styles.title}>{t("auth:login.heroTitle")}</Text>
        <Text style={styles.subtitle}>{t("auth:login.heroSubtitle")}</Text>
      </View>

      <Card style={styles.form}>
        <Input
          autoCapitalize="none"
          autoComplete="email"
          keyboardType="email-address"
          label={t("auth:login.email")}
          onChangeText={setEmail}
          placeholder="you@example.com"
          value={email}
        />
        <Input
          autoCapitalize="none"
          label={t("auth:login.password")}
          onChangeText={setPassword}
          passwordToggle
          placeholder={t("auth:login.passwordPlaceholder")}
          secureTextEntry
          value={password}
        />
        <Link href="/(auth)/forgot-password" style={styles.forgotPasswordLink}>
          {t("auth:login.forgotPassword")}
        </Link>
        <Button disabled={!canSubmit} loading={isLoading} onPress={handleEmailLogin} title={t("auth:login.submit")} />
        <Button
          icon={<Chrome color={colors.text} size={18} />}
          loading={isLoading}
          onPress={handleGoogleLogin}
          title={t("auth:login.google")}
          variant="secondary"
        />
      </Card>

      <Text style={styles.footer}>
        {t("auth:login.noAccount")}{" "}
        <Link href="/(auth)/register" style={styles.link}>
          {t("auth:login.registerLink")}
        </Link>
      </Text>
    </AuthScreenWrapper>
  );
}

const styles = StyleSheet.create({
  content: {
    gap: spacing.xl,
  },
  header: {
    gap: spacing.sm,
  },
  eyebrow: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "800",
    textTransform: "uppercase",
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
  footer: {
    color: colors.textMuted,
    textAlign: "center",
    fontSize: typography.body,
  },
  link: {
    color: colors.primaryCTA,
    fontWeight: "800",
  },
  forgotPasswordLink: {
    alignSelf: "flex-end",
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "800",
  },
});

function isEmailNotConfirmedError(error: unknown): boolean {
  if (!error || typeof error !== "object") {
    return false;
  }

  const authError = error as { code?: unknown; message?: unknown };
  return (
    authError.code === "email_not_confirmed" ||
    (typeof authError.message === "string" &&
      authError.message.toLowerCase().includes("email not confirmed"))
  );
}
