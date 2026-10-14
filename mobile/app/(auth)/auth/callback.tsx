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
import { useGlobalSearchParams, useLocalSearchParams, useRouter } from "expo-router";
import { useTranslation } from "react-i18next";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { colors, spacing, typography } from "@/constants/theme";
import { getApiErrorCode } from "@/lib/api";
import {
  buildGoogleOAuthCallbackUrlFromRouteParams,
  consumePendingGoogleOAuthCallback,
  isGoogleOAuthCallbackRouteUrl,
  isGoogleOAuthCallbackUrl,
  type AuthCallbackRouteParams,
} from "@/lib/auth-flow";
import { isBackendSyncFailure } from "@/lib/backend-sync";
import { supabase } from "@/lib/supabase";
import {
  reportGoogleOAuthDiagnostic,
  useAuthStore,
} from "@/stores/authStore";

type CallbackStatus = "processing" | "success" | "error";

async function getCurrentSupabaseSession(): Promise<boolean> {
  try {
    const { data, error } = await supabase.auth.getSession();
    return !error && Boolean(data.session);
  } catch {
    return false;
  }
}

export default function GoogleOAuthCallbackScreen() {
  const router = useRouter();
  const { t } = useTranslation("auth");
  const localSearchParams = useLocalSearchParams<AuthCallbackRouteParams>();
  const globalSearchParams = useGlobalSearchParams<AuthCallbackRouteParams>();
  const routeParamUrl = buildGoogleOAuthCallbackUrlFromRouteParams(
    localSearchParams,
    globalSearchParams,
  );
  const currentUrl = Linking.useURL();
  const completeGoogleOAuth = useAuthStore((state) => state.completeGoogleOAuth);
  const clearAuthError = useAuthStore((state) => state.clearError);
  const session = useAuthStore((state) => state.session);
  const mountedRef = useRef(true);
  const completedRef = useRef(false);
  const navigatingRef = useRef(false);
  const processedUrlsRef = useRef(new Set<string>());
  const [callbackUrl, setCallbackUrl] = useState<string | null>(null);
  const [status, setStatus] = useState<CallbackStatus>("processing");
  const [feedback, setFeedback] = useState<string | null>(null);
  const [canRetryBackend, setCanRetryBackend] = useState(false);

  function markSuccess(): void {
    if (!mountedRef.current || completedRef.current) return;

    completedRef.current = true;
    navigatingRef.current = true;
    clearAuthError();
    reportGoogleOAuthDiagnostic("GOOGLE_AUTH_NAVIGATION_START");
    setStatus("success");
    setCanRetryBackend(false);
    setFeedback(t("googleOAuth.success"));
  }

  async function commitCallbackError(error: unknown): Promise<void> {
    if (!mountedRef.current || completedRef.current || navigatingRef.current) {
      reportGoogleOAuthDiagnostic("GOOGLE_AUTH_STALE_ERROR_IGNORED");
      return;
    }

    if (getApiErrorCode(error) === "device_transfer_required") {
      const authenticatedEmail = useAuthStore.getState().session?.user.email?.trim();
      if (authenticatedEmail) {
        completedRef.current = true;
        navigatingRef.current = true;
        clearAuthError();
        router.replace({
          pathname: "/(auth)/transfer-device",
          params: { email: authenticatedEmail },
        });
        return;
      }
    }

    // Session truth wins over any duplicate/already-consumed callback error.
    const hasSession = await getCurrentSupabaseSession();
    if (!mountedRef.current || completedRef.current || navigatingRef.current) {
      reportGoogleOAuthDiagnostic("GOOGLE_AUTH_STALE_ERROR_IGNORED");
      return;
    }
    if (hasSession) {
      markSuccess();
      return;
    }

    const backendFailure = isBackendSyncFailure(error);
    setStatus("error");
    setCanRetryBackend(backendFailure);
    setFeedback(
      backendFailure ? t("googleOAuth.backendPending") : t("googleOAuth.invalidLink"),
    );
  }

  useEffect(() => {
    mountedRef.current = true;
    return () => {
      mountedRef.current = false;
    };
  }, []);

  useEffect(() => {
    // If the auth listener publishes a session just after a stale callback
    // error was queued, promote the screen back to terminal success. Keep the
    // explicit backend retry state visible when sync itself is unavailable.
    if (session && status === "error" && !canRetryBackend) {
      markSuccess();
    }
  }, [canRetryBackend, session, status]);

  useEffect(() => {
    let active = true;

    function acceptUrl(url: string | null): void {
      if (active && mountedRef.current && (isGoogleOAuthCallbackRouteUrl(url) || isGoogleOAuthCallbackUrl(url))) {
        setCallbackUrl((previousUrl) => (previousUrl === url ? previousUrl : url));
      }
    }

    const pendingUrl = consumePendingGoogleOAuthCallback();
    if (pendingUrl) {
      acceptUrl(pendingUrl);
    } else if (routeParamUrl) {
      acceptUrl(routeParamUrl);
    } else if (currentUrl) {
      acceptUrl(currentUrl);
    }

    const subscription = Linking.addEventListener("url", ({ url }) => acceptUrl(url));

    void Linking.getInitialURL().then((initialUrl) => {
      if (active) acceptUrl(initialUrl);
    });

    return () => {
      active = false;
      subscription.remove();
    };
  }, [currentUrl, routeParamUrl]);

  useEffect(() => {
    if (
      !callbackUrl ||
      completedRef.current ||
      processedUrlsRef.current.has(callbackUrl)
    ) {
      return;
    }

    processedUrlsRef.current.add(callbackUrl);
    let active = true;
    setStatus("processing");
    setFeedback(null);
    setCanRetryBackend(false);

    void completeGoogleOAuth(callbackUrl)
      .then(() => {
        if (active && mountedRef.current) {
          markSuccess();
        }
      })
      .catch((error) => {
        if (active && mountedRef.current) {
          void commitCallbackError(error);
        }
      });

    return () => {
      active = false;
    };
  }, [callbackUrl, clearAuthError, completeGoogleOAuth, t]);

  async function retryBackendSync(): Promise<void> {
    if (!callbackUrl) return;
    setStatus("processing");
    setFeedback(null);
    setCanRetryBackend(false);
    try {
      await completeGoogleOAuth(callbackUrl);
      markSuccess();
    } catch (error) {
      await commitCallbackError(error);
    }
  }

  return (
    <KeyboardAvoidingView
      behavior={Platform.select({ ios: "padding", android: undefined })}
      style={styles.container}
    >
      <ScrollView contentContainerStyle={styles.content}>
        <Text style={styles.title}>{t("googleOAuth.title")}</Text>
        <Card style={styles.card}>
          {status === "processing" ? (
            <ActivityIndicator color={colors.primary} size="large" />
          ) : null}
          {feedback ? (
            <Text style={status === "error" ? styles.error : styles.success}>
              {feedback}
            </Text>
          ) : null}
          {canRetryBackend ? (
            <Button
              loading={status === "processing"}
              onPress={() => void retryBackendSync()}
              title={t("googleOAuth.retryBackend")}
            />
          ) : null}
          {status === "error" ? (
            <Button
              onPress={() => {
                navigatingRef.current = true;
                reportGoogleOAuthDiagnostic("GOOGLE_AUTH_NAVIGATION_START");
                router.replace("/(auth)/login");
              }}
              title={t("googleOAuth.backToLogin")}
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
  },
  title: {
    color: colors.text,
    fontSize: typography.title,
    fontWeight: "900",
    marginBottom: spacing.lg,
  },
  card: {
    gap: spacing.md,
  },
  success: {
    color: colors.success,
    fontSize: typography.body,
    fontWeight: "800",
  },
  error: {
    color: colors.danger,
    fontSize: typography.body,
    fontWeight: "800",
  },
});
