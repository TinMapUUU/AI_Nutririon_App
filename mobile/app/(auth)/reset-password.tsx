import { useCallback, useEffect, useRef, useState } from "react";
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
import {
  useGlobalSearchParams,
  useLocalSearchParams,
  useRouter,
} from "expo-router";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, spacing, typography } from "@/constants/theme";
import {
  buildPasswordRecoveryCallbackUrlFromRouteParams,
  consumePendingPasswordRecoveryCallback,
  getPasswordRecoveryHandoffMetadata,
  getUrlScheme,
  isPasswordRecoveryCallbackRouteUrl,
  isPasswordRecoveryCallbackUrl,
  logPasswordRecoveryDiagnostic,
  parseAuthCallbackParams,
  type PasswordRecoveryCallbackRouteParams,
  type PasswordRecoveryHandoffSource,
} from "@/lib/auth-flow";
import { getNewPasswordIssue } from "@/lib/password-validation";
import { supabase } from "@/lib/supabase";
import { useAuthStore } from "@/stores/authStore";

type RecoveryState =
  | "waitingForCallback"
  | "processingCallback"
  | "readyForNewPassword"
  | "submitting"
  | "success"
  | "error";

type RecoveryProcessSource =
  | "initialUrl"
  | "routeParams"
  | "rootLinking"
  | "urlEvent"
  | "authEvent"
  | "existingSession";

const RECOVERY_FAILSAFE_MS = 10_000;

function hasSearchParam(value: string | string[] | undefined): boolean {
  if (Array.isArray(value)) {
    return value.some((item) => item.length > 0);
  }
  return typeof value === "string" && value.length > 0;
}

function logRecoveryCallbackMetadata(url: string | null): void {
  const params = url ? parseAuthCallbackParams(url) : new Map<string, string>();
  logPasswordRecoveryDiagnostic("RECOVERY_CALLBACK_SHAPE", {
    hasUrl: Boolean(url),
    hasCode: Boolean(params.get("code")),
    hasTokenHash: Boolean(params.get("token_hash")),
    hasAccessToken: Boolean(params.get("access_token")),
    hasRefreshToken: Boolean(params.get("refresh_token")),
    hasType: Boolean(params.get("type")),
  });
  logPasswordRecoveryDiagnostic("RECOVERY_CALLBACK_PATH", {
    path: isPasswordRecoveryCallbackRouteUrl(url) ? "reset-password" : "other",
  });
  logPasswordRecoveryDiagnostic("RECOVERY_CALLBACK_SCHEME", {
    scheme: url && getUrlScheme(url) === "ainutrition" ? "ainutrition" : "other",
  });
}

function logRecoverySource(
  source:
    | "initialUrl"
    | "linkingEvent"
    | "routeParams"
    | "rootLinking"
    | "authEvent"
    | "none",
  url: string | null,
): void {
  logPasswordRecoveryDiagnostic("RECOVERY_SOURCE", { source });
  logRecoveryCallbackMetadata(url);
}

function logRecoveryNativeHandoff(
  source: PasswordRecoveryHandoffSource,
  url: string | null,
): void {
  logPasswordRecoveryDiagnostic("RECOVERY_NATIVE_HANDOFF", {
    source,
    ...getPasswordRecoveryHandoffMetadata(url),
  });
}

export default function ResetPasswordScreen() {
  const router = useRouter();
  const { t } = useTranslation("auth");
  const insets = useSafeAreaInsets();
  const currentUrl = Linking.useURL();
  const localSearchParams = useLocalSearchParams<PasswordRecoveryCallbackRouteParams>();
  const globalSearchParams = useGlobalSearchParams<PasswordRecoveryCallbackRouteParams>();
  const routeParamUrl = buildPasswordRecoveryCallbackUrlFromRouteParams(
    localSearchParams,
    globalSearchParams,
  );
  const routeHasCode =
    hasSearchParam(localSearchParams.code) || hasSearchParam(globalSearchParams.code);
  const routeHasTokenHash =
    hasSearchParam(localSearchParams.token_hash) ||
    hasSearchParam(globalSearchParams.token_hash);
  const routeHasType =
    hasSearchParam(localSearchParams.type) || hasSearchParam(globalSearchParams.type);
  const {
    isLoading,
    preparePasswordRecovery,
    session,
    updatePassword,
  } = useAuthStore();
  const processedUrlsRef = useRef(new Set<string>());
  const recoveryReadyRef = useRef(false);
  const successRef = useRef(false);
  const mountedRef = useRef(true);
  const initialUrlPresenceRef = useRef<boolean | null>(null);
  const existingSessionPresenceRef = useRef<boolean | null>(null);
  const processSourcesRef = useRef(new Set<RecoveryProcessSource>());
  const readyLoggedRef = useRef(false);
  const recoveryEnteredAtRef = useRef<number | null>(null);
  const previousHandoffRef = useRef<ReturnType<typeof getPasswordRecoveryHandoffMetadata> | null>(null);
  const pendingRecoveryUrlRef = useRef<string | null | undefined>(undefined);
  const [recoveryState, setRecoveryState] = useState<RecoveryState>("waitingForCallback");
  const [feedback, setFeedback] = useState<string | null>(null);
  const [password, setPassword] = useState("");
  const [confirmPassword, setConfirmPassword] = useState("");

  const logProcessStart = useCallback((source: RecoveryProcessSource) => {
    if (processSourcesRef.current.has(source)) {
      return;
    }
    processSourcesRef.current.add(source);
    logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_PROCESS_START", { source });
  }, []);

  const logExistingSession = useCallback((hasSession: boolean) => {
    if (existingSessionPresenceRef.current === hasSession) {
      return;
    }
    existingSessionPresenceRef.current = hasSession;
    logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_EXISTING_SESSION", { hasSession });
  }, []);

  const markReady = useCallback(() => {
    if (!mountedRef.current || successRef.current) {
      return;
    }
    if (!readyLoggedRef.current) {
      readyLoggedRef.current = true;
      logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_READY");
    }
    recoveryReadyRef.current = true;
    setFeedback(null);
    setRecoveryState("readyForNewPassword");
  }, []);

  const observeNativeHandoff = useCallback(
    (source: PasswordRecoveryHandoffSource, url: string | null) => {
      const next = getPasswordRecoveryHandoffMetadata(url);
      const previous = previousHandoffRef.current;
      if (
        previous &&
        (previous.scheme !== next.scheme || previous.path !== next.path)
      ) {
        logPasswordRecoveryDiagnostic("RECOVERY_URL_REPLACED", {
          previousScheme: previous.scheme,
          previousPath: previous.path,
          nextScheme: next.scheme,
          nextPath: next.path,
        });
      }
      previousHandoffRef.current = next;
      logRecoveryNativeHandoff(source, url);
    },
    [],
  );

  useEffect(() => {
    const enteredAt = Date.now();
    recoveryEnteredAtRef.current = enteredAt;
    logPasswordRecoveryDiagnostic("RECOVERY_ROUTE_ENTERED");
    logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_SCREEN_MOUNT");
    mountedRef.current = true;
    return () => {
      logPasswordRecoveryDiagnostic("RECOVERY_ROUTE_UNMOUNTED", {
        elapsedMs: Math.max(0, Date.now() - (recoveryEnteredAtRef.current ?? enteredAt)),
      });
      mountedRef.current = false;
    };
  }, []);

  useEffect(() => {
    logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_ROUTE_PARAMS", {
      hasCode: routeHasCode,
      hasTokenHash: routeHasTokenHash,
      hasType: routeHasType,
    });
    logPasswordRecoveryDiagnostic("RECOVERY_ROUTER_STATE", {
      pathname: "reset-password",
      hasCode: routeHasCode,
      hasTokenHash: routeHasTokenHash,
      hasType: routeHasType,
    });
    if (routeParamUrl) {
      observeNativeHandoff("router", routeParamUrl);
    }
    logRecoverySource(routeParamUrl ? "routeParams" : "none", routeParamUrl);
  }, [
    observeNativeHandoff,
    routeHasCode,
    routeHasTokenHash,
    routeHasType,
    routeParamUrl,
  ]);

  useEffect(() => {
    if (recoveryState === "waitingForCallback") {
      logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_WAITING");
      logPasswordRecoveryDiagnostic("RECOVERY_DECISION", { decision: "wait" });
    }
  }, [recoveryState]);

  useEffect(() => {
    const subscription = Linking.addEventListener("url", ({ url }) => {
      logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_URL_EVENT", {
        hasUrl: Boolean(url),
      });
      observeNativeHandoff("urlEvent", url);
      logRecoverySource("linkingEvent", url);
    });
    return () => {
      subscription.remove();
    };
  }, [observeNativeHandoff]);

  useEffect(() => {
    const { data } = supabase.auth.onAuthStateChange((event, nextSession) => {
      logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_AUTH_EVENT", { event });
      logPasswordRecoveryDiagnostic("RECOVERY_AUTH_EVENT", { event });
      logPasswordRecoveryDiagnostic("RECOVERY_SESSION_STATE", {
        hasSession: Boolean(nextSession),
      });
      logExistingSession(Boolean(nextSession));
      if (event === "PASSWORD_RECOVERY") {
        logRecoverySource("authEvent", null);
        logProcessStart("authEvent");
      }
      if (event === "PASSWORD_RECOVERY" && nextSession) {
        markReady();
      }
    });
    return () => {
      data.subscription.unsubscribe();
    };
  }, [logExistingSession, logProcessStart, markReady]);

  useEffect(() => {
    logPasswordRecoveryDiagnostic("RECOVERY_SESSION_STATE", {
      hasSession: Boolean(session),
    });
    logExistingSession(Boolean(session));
    if (session && !successRef.current && recoveryState !== "submitting" && recoveryState !== "success") {
      logProcessStart("existingSession");
      logPasswordRecoveryDiagnostic("RECOVERY_DECISION", {
        decision: "use_existing_session",
      });
      markReady();
    }
  }, [logExistingSession, logProcessStart, markReady, recoveryState, session]);

  useEffect(() => {
    let active = true;

    async function prepare() {
      if (pendingRecoveryUrlRef.current === undefined) {
        pendingRecoveryUrlRef.current = consumePendingPasswordRecoveryCallback();
        if (pendingRecoveryUrlRef.current) {
          observeNativeHandoff("rootLinking", pendingRecoveryUrlRef.current);
        }
      }
      const initialUrl = currentUrl ?? (await Linking.getInitialURL());
      if (
        pendingRecoveryUrlRef.current === null &&
        recoveryState === "waitingForCallback"
      ) {
        pendingRecoveryUrlRef.current = consumePendingPasswordRecoveryCallback();
        if (pendingRecoveryUrlRef.current) {
          observeNativeHandoff("rootLinking", pendingRecoveryUrlRef.current);
        }
      }
      observeNativeHandoff("initialUrl", initialUrl);
      logRecoverySource(currentUrl ? "linkingEvent" : initialUrl ? "initialUrl" : "none", initialUrl);
      const hasInitialUrl = Boolean(initialUrl);
      if (initialUrlPresenceRef.current !== hasInitialUrl) {
        initialUrlPresenceRef.current = hasInitialUrl;
        logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_INITIAL_URL", {
          hasUrl: hasInitialUrl,
        });
      }
      if (!active || !mountedRef.current || successRef.current) {
        return;
      }

      if (
        session ||
        recoveryReadyRef.current ||
        recoveryState === "processingCallback" ||
        recoveryState === "submitting" ||
        recoveryState === "success"
      ) {
        if (session) {
          logProcessStart("existingSession");
          logPasswordRecoveryDiagnostic("RECOVERY_DECISION", {
            decision: "use_existing_session",
          });
          markReady();
        }
        return;
      }

      const useRouteParams = Boolean(routeParamUrl);
      const callbackUrl =
        pendingRecoveryUrlRef.current ?? (useRouteParams ? routeParamUrl : initialUrl);

      // Runtime restore can legitimately report no URL before the deep-link
      // event or PASSWORD_RECOVERY session arrives. Keep waiting; do not show
      // an invalid-link error for an absent/unrelated URL.
      if (!callbackUrl || !isPasswordRecoveryCallbackRouteUrl(callbackUrl)) {
        logRecoveryCallbackMetadata(callbackUrl);
        setFeedback(null);
        setRecoveryState("waitingForCallback");
        return;
      }

      if (!isPasswordRecoveryCallbackUrl(callbackUrl)) {
        logRecoveryCallbackMetadata(callbackUrl);
        setFeedback(null);
        setRecoveryState("waitingForCallback");
        return;
      }

      if (processedUrlsRef.current.has(callbackUrl)) {
        return;
      }
      processedUrlsRef.current.add(callbackUrl);
      logProcessStart(
        pendingRecoveryUrlRef.current
          ? "rootLinking"
          : useRouteParams
            ? "routeParams"
            : currentUrl
              ? "urlEvent"
              : "initialUrl",
      );
      const callbackParams = parseAuthCallbackParams(callbackUrl);
      logRecoverySource(
        pendingRecoveryUrlRef.current
          ? "rootLinking"
          : useRouteParams
            ? "routeParams"
            : currentUrl
              ? "linkingEvent"
              : "initialUrl",
        callbackUrl,
      );
      logPasswordRecoveryDiagnostic("RECOVERY_DECISION", {
        decision: callbackParams.get("code") ? "process_pkce" : "process_token_hash",
      });
      setRecoveryState("processingCallback");
      setFeedback(null);

      try {
        await preparePasswordRecovery(callbackUrl);
        markReady();
      } catch {
        // A callback can be consumed by Supabase while this task is still
        // unwinding. Session truth is authoritative before rendering error.
        let hasSession = false;
        try {
          const { data, error } = await supabase.auth.getSession();
          hasSession = !error && Boolean(data.session);
        } catch {
          hasSession = false;
        }

        if (!active || !mountedRef.current || successRef.current) {
          return;
        }
        if (hasSession) {
          logExistingSession(true);
          logProcessStart("existingSession");
          logPasswordRecoveryDiagnostic("RECOVERY_DECISION", {
            decision: "use_existing_session",
          });
          markReady();
          return;
        }
        if (!recoveryReadyRef.current) {
          logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_ERROR", {
            reason: "callback_completion_failed",
          });
          logPasswordRecoveryDiagnostic("RECOVERY_DECISION", { decision: "invalid" });
          setRecoveryState("error");
          setFeedback(t("resetPassword.invalidLink"));
        }
      }
    }

    void prepare();
    return () => {
      active = false;
    };
  }, [
    currentUrl,
    logExistingSession,
    logProcessStart,
    markReady,
    observeNativeHandoff,
    preparePasswordRecovery,
    recoveryState,
    routeParamUrl,
    session,
    t,
  ]);

  useEffect(() => {
    if (recoveryState !== "waitingForCallback") {
      return;
    }

    const timeoutId = setTimeout(() => {
      void supabase.auth.getSession().then(({ data, error }) => {
        if (
          !mountedRef.current ||
          successRef.current ||
          recoveryReadyRef.current
        ) {
          return;
        }
        if (!error && data.session) {
          logExistingSession(true);
          logProcessStart("existingSession");
          logPasswordRecoveryDiagnostic("RECOVERY_DECISION", {
            decision: "use_existing_session",
          });
          markReady();
          return;
        }

        logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_ERROR", {
          reason: "callback_timeout",
        });
        logPasswordRecoveryDiagnostic("RECOVERY_DECISION", { decision: "timeout" });
        setRecoveryState("error");
        setFeedback(t("resetPassword.invalidLink"));
      }).catch(() => {
        if (
          !mountedRef.current ||
          successRef.current ||
          recoveryReadyRef.current
        ) {
          return;
        }
        logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_ERROR", {
          reason: "callback_timeout",
        });
        logPasswordRecoveryDiagnostic("RECOVERY_DECISION", { decision: "timeout" });
        setRecoveryState("error");
        setFeedback(t("resetPassword.invalidLink"));
      });
    }, RECOVERY_FAILSAFE_MS);

    return () => {
      clearTimeout(timeoutId);
    };
  }, [logExistingSession, logProcessStart, markReady, recoveryState, t]);

  async function handleUpdatePassword() {
    if (!recoveryReadyRef.current || successRef.current) {
      return;
    }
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

    setRecoveryState("submitting");
    try {
      await updatePassword(password);
      successRef.current = true;
      setRecoveryState("success");
      Alert.alert(t("resetPassword.successTitle"), t("resetPassword.successMessage"), [
        {
          onPress: () => router.replace("/(auth)/login"),
          text: t("resetPassword.backToLogin"),
        },
      ]);
    } catch {
      if (successRef.current) {
        return;
      }
      setRecoveryState("readyForNewPassword");
      setFeedback(t("resetPassword.failedMessage"));
    }
  }

  const canSubmit = recoveryState === "readyForNewPassword" && getNewPasswordIssue(password, confirmPassword) === null;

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
        <Text style={styles.title}>{t("resetPassword.title")}</Text>
        <Text style={styles.subtitle}>{t("resetPassword.subtitle")}</Text>

        <Card style={styles.form}>
          {recoveryState === "waitingForCallback" || recoveryState === "processingCallback" ? (
            <ActivityIndicator color={colors.primary} size="large" />
          ) : recoveryState === "readyForNewPassword" || recoveryState === "submitting" ? (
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
          {feedback && recoveryState !== "success" ? <Text style={styles.error}>{feedback}</Text> : null}
          {recoveryState === "readyForNewPassword" || recoveryState === "submitting" ? (
            <Button
              disabled={!canSubmit}
              loading={isLoading || recoveryState === "submitting"}
              onPress={() => void handleUpdatePassword()}
              title={t("resetPassword.submit")}
            />
          ) : recoveryState === "success" ? (
            <>
              <Text style={styles.success}>{t("resetPassword.successMessage")}</Text>
              <Button
                onPress={() => router.replace("/(auth)/login")}
                title={t("resetPassword.backToLogin")}
              />
            </>
          ) : recoveryState === "error" ? (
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
  success: {
    color: colors.success,
    fontSize: typography.body,
    fontWeight: "800",
  },
});
