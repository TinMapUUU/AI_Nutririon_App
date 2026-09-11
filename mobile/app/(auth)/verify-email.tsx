import { useEffect, useRef, useState } from "react";
import {
  ActivityIndicator,
  KeyboardAvoidingView,
  Platform,
  ScrollView,
  StyleSheet,
  Text,
} from "react-native";
import * as Linking from "expo-linking";
import { Link, useLocalSearchParams } from "expo-router";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, spacing, typography } from "@/constants/theme";
import { hasAuthCallbackCredentials } from "@/lib/auth-flow";
import { isBackendSyncFailure } from "@/lib/backend-sync";
import { useAuthStore } from "@/stores/authStore";

export default function VerifyEmailScreen() {
  const { t } = useTranslation("auth");
  const insets = useSafeAreaInsets();
  const params = useLocalSearchParams<{ email?: string | string[]; reason?: string | string[] }>();
  const currentUrl = Linking.useURL();
  const initialEmail = getFirstParam(params.email);
  const reason = getFirstParam(params.reason);
  const { completeEmailVerification, isLoading, resendSignUpConfirmation, syncBackend } = useAuthStore();
  const processedUrl = useRef<string | null>(null);
  const [email, setEmail] = useState(initialEmail);
  const [feedback, setFeedback] = useState<string | null>(null);
  const [hasError, setHasError] = useState(false);
  const [isCallbackMode, setIsCallbackMode] = useState(false);
  const [isVerifying, setIsVerifying] = useState(false);
  const [canRetryBackend, setCanRetryBackend] = useState(false);

  useEffect(() => {
    if (initialEmail) {
      setEmail(initialEmail);
    }
  }, [initialEmail]);

  useEffect(() => {
    let mounted = true;

    async function handleCallback() {
      const callbackUrl = currentUrl ?? (await Linking.getInitialURL());
      if (!hasAuthCallbackCredentials(callbackUrl) || processedUrl.current === callbackUrl) {
        return;
      }

      processedUrl.current = callbackUrl;
      setIsCallbackMode(true);
      setIsVerifying(true);
      setHasError(false);
      setCanRetryBackend(false);
      setFeedback(null);
      try {
        await completeEmailVerification(callbackUrl);
        if (mounted) setFeedback(t("emailVerification.verifiedSuccess"));
      } catch (error) {
        if (!mounted) return;
        if (isBackendSyncFailure(error)) {
          setCanRetryBackend(true);
          setFeedback(t("emailVerification.backendPending"));
        } else {
          setHasError(true);
          setFeedback(t("emailVerification.invalidLink"));
        }
      } finally {
        if (mounted) setIsVerifying(false);
      }
    }

    void handleCallback();
    return () => {
      mounted = false;
    };
  }, [completeEmailVerification, currentUrl, t]);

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

  async function handleBackendRetry() {
    const session = useAuthStore.getState().session;
    if (!session) {
      setHasError(true);
      setCanRetryBackend(false);
      setFeedback(t("emailVerification.invalidLink"));
      return;
    }

    setIsVerifying(true);
    setHasError(false);
    try {
      await syncBackend(session);
      setCanRetryBackend(false);
      setFeedback(t("emailVerification.verifiedSuccess"));
    } catch (error) {
      setCanRetryBackend(isBackendSyncFailure(error));
      setHasError(!isBackendSyncFailure(error));
      setFeedback(
        isBackendSyncFailure(error)
          ? t("emailVerification.backendPending")
          : t("emailVerification.invalidLink"),
      );
    } finally {
      setIsVerifying(false);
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
        <Text style={styles.title}>{t("emailVerification.title")}</Text>
        <Text style={styles.subtitle}>
          {reason === "login"
            ? t("emailVerification.loginMessage")
            : t("emailVerification.signupMessage")}
        </Text>

        <Card style={styles.form}>
          {isCallbackMode ? (
            <>
              {isVerifying ? <ActivityIndicator color={colors.primary} size="large" /> : null}
              {feedback ? (
                <Text style={hasError ? styles.error : styles.success}>{feedback}</Text>
              ) : null}
              {canRetryBackend ? (
                <Button
                  loading={isVerifying}
                  onPress={handleBackendRetry}
                  title={t("emailVerification.retryBackend")}
                />
              ) : null}
            </>
          ) : (
            <>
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
            </>
          )}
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
