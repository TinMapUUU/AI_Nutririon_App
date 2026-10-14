import { useCallback, useEffect, useRef, useState } from "react";
import {
  ActivityIndicator,
  KeyboardAvoidingView,
  Platform,
  ScrollView,
  StyleSheet,
  Text,
} from "react-native";
import * as Linking from "expo-linking";
import { Link, useGlobalSearchParams, useLocalSearchParams } from "expo-router";
import { useTranslation } from "react-i18next";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, spacing, typography } from "@/constants/theme";
import {
  buildEmailVerificationCallbackUrlFromRouteParams,
  consumePendingEmailVerificationCallback,
  hasAuthCallbackCredentials,
  type AuthCallbackRouteParams,
} from "@/lib/auth-flow";
import { isBackendSyncFailure } from "@/lib/backend-sync";
import { useAuthStore } from "@/stores/authStore";

type VerifyEmailParams = AuthCallbackRouteParams & {
  email?: string | string[];
  reason?: string | string[];
};

export default function VerifyEmailScreen() {
  const { t } = useTranslation("auth");
  const localSearchParams = useLocalSearchParams<VerifyEmailParams>();
  const globalSearchParams = useGlobalSearchParams<VerifyEmailParams>();
  const routeParamUrl = buildEmailVerificationCallbackUrlFromRouteParams(
    localSearchParams,
    globalSearchParams,
  );
  const currentUrl = Linking.useURL();
  const initialEmail =
    getFirstParam(localSearchParams.email) || getFirstParam(globalSearchParams.email);
  const reason =
    getFirstParam(localSearchParams.reason) || getFirstParam(globalSearchParams.reason);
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

  const processCallback = useCallback(
    async (url: string) => {
      if (!hasAuthCallbackCredentials(url) || processedUrl.current === url) {
        return;
      }

      processedUrl.current = url;
      setIsCallbackMode(true);
      setIsVerifying(true);
      setHasError(false);
      setCanRetryBackend(false);
      setFeedback(null);
      try {
        await completeEmailVerification(url);
        setFeedback(t("emailVerification.verifiedSuccess"));
      } catch (error) {
        if (isBackendSyncFailure(error)) {
          setCanRetryBackend(true);
          setFeedback(t("emailVerification.backendPending"));
        } else {
          setHasError(true);
          setFeedback(t("emailVerification.invalidLink"));
        }
      } finally {
        setIsVerifying(false);
      }
    },
    [completeEmailVerification, t],
  );

  useEffect(() => {
    let mounted = true;

    async function checkCallback() {
      const pendingUrl = consumePendingEmailVerificationCallback();
      const candidateUrl =
        pendingUrl ??
        routeParamUrl ??
        currentUrl ??
        (await Linking.getInitialURL());

      if (mounted && candidateUrl && hasAuthCallbackCredentials(candidateUrl)) {
        await processCallback(candidateUrl);
      }
    }

    void checkCallback();

    const subscription = Linking.addEventListener("url", ({ url }) => {
      if (mounted && hasAuthCallbackCredentials(url)) {
        void processCallback(url);
      }
    });

    return () => {
      mounted = false;
      subscription.remove();
    };
  }, [currentUrl, processCallback, routeParamUrl]);

  function getResendErrorMessage(error: unknown): string {
    if (error && typeof error === "object") {
      const err = error as { message?: string; code?: string; status?: number };
      const code = String(err.code || "").toLowerCase();
      const message = String(err.message || "").toLowerCase();
      if (
        err.status === 429 ||
        code.includes("rate_limit") ||
        message.includes("security purposes") ||
        message.includes("rate limit") ||
        message.includes("60 seconds")
      ) {
        return t("emailVerification.resendRateLimit");
      }
      if (
        code.includes("already_confirmed") ||
        message.includes("already confirmed") ||
        message.includes("đã được xác nhận")
      ) {
        return t("emailVerification.alreadyConfirmed");
      }
      if (err.message && typeof err.message === "string") {
        return err.message;
      }
    }
    return t("emailVerification.resendFailed");
  }

  async function handleResend() {
    setFeedback(null);
    setHasError(false);
    try {
      await resendSignUpConfirmation(email);
      setFeedback(t("emailVerification.resendSuccess"));
    } catch (error) {
      setHasError(true);
      setFeedback(getResendErrorMessage(error));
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
        contentContainerStyle={styles.content}
        keyboardShouldPersistTaps="handled"
        showsVerticalScrollIndicator={false}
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
              {hasError && !canRetryBackend ? (
                <Button
                  onPress={() => {
                    setIsCallbackMode(false);
                  }}
                  title={t("emailVerification.resend")}
                  variant="secondary"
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
    paddingHorizontal: spacing.xl,
    paddingTop: spacing.xxl,
    paddingBottom: 140,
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
