import { useCallback, useEffect, useRef, useState } from "react";
import {
  ActivityIndicator,
  StyleSheet,
  Text,
} from "react-native";
import * as Linking from "expo-linking";
import { Link, useGlobalSearchParams, useLocalSearchParams } from "expo-router";
import { useTranslation } from "react-i18next";

import { AuthScreenWrapper } from "@/components/auth/AuthScreenWrapper";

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
import {
  classifyEmailResendError,
  getEmailResendErrorMessage,
  EMAIL_RESEND_COUNTDOWN_SECONDS,
} from "@/lib/email-verification";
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
  const [countdown, setCountdown] = useState(
    initialEmail && reason !== "login" ? EMAIL_RESEND_COUNTDOWN_SECONDS : 0,
  );
  const [feedback, setFeedback] = useState<string | null>(null);
  const [hasError, setHasError] = useState(false);
  const [isCallbackMode, setIsCallbackMode] = useState(false);
  const [isVerifying, setIsVerifying] = useState(false);
  const [canRetryBackend, setCanRetryBackend] = useState(false);

  useEffect(() => {
    if (initialEmail) {
      setEmail(initialEmail);
      if (reason !== "login") {
        setCountdown(EMAIL_RESEND_COUNTDOWN_SECONDS);
      }
    }
  }, [initialEmail, reason]);

  useEffect(() => {
    if (countdown <= 0) {
      return;
    }
    const timer = setInterval(() => {
      setCountdown((prev) => (prev > 0 ? prev - 1 : 0));
    }, 1000);
    return () => clearInterval(timer);
  }, [countdown]);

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

  async function handleResend() {
    if (countdown > 0) {
      return;
    }
    setFeedback(null);
    setHasError(false);
    try {
      await resendSignUpConfirmation(email);
      setFeedback(t("emailVerification.resendSuccess"));
      setCountdown(EMAIL_RESEND_COUNTDOWN_SECONDS);
    } catch (error) {
      setHasError(true);
      const errorKind = classifyEmailResendError(error);
      setFeedback(getEmailResendErrorMessage(error, t));
      if (errorKind === "rate_limit_user" || errorKind === "rate_limit_project") {
        setCountdown(EMAIL_RESEND_COUNTDOWN_SECONDS);
      }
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
    <AuthScreenWrapper>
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
              disabled={countdown > 0 || !email.includes("@")}
              loading={isLoading}
              onPress={handleResend}
              title={
                countdown > 0
                  ? t("emailVerification.resendCountdown", { seconds: countdown })
                  : t("emailVerification.resend")
              }
            />
          </>
        )}
      </Card>

      <Link href="/(auth)/login" style={styles.link}>
        {t("emailVerification.backToLogin")}
      </Link>
    </AuthScreenWrapper>
  );
}

function getFirstParam(value: string | string[] | undefined): string {
  return Array.isArray(value) ? value[0] ?? "" : value ?? "";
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
