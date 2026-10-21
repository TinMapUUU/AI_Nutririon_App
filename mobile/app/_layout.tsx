import { useEffect, useState } from "react";
import { ActivityIndicator, StyleSheet, View } from "react-native";
import * as Linking from "expo-linking";
import { Stack, useRouter, useSegments } from "expo-router";
import { StatusBar } from "expo-status-bar";
import { initialWindowMetrics, SafeAreaProvider } from "react-native-safe-area-context";
import { KeyboardProvider } from "react-native-keyboard-controller";

import {
  isDeviceTransferCallbackUrl,
  isEmailVerificationCallbackUrl,
  isGoogleOAuthCallbackUrl,
  rememberPendingDeviceTransferCallback,
  rememberPendingEmailVerificationCallback,
  rememberPendingGoogleOAuthCallback,
  rememberPendingPasswordRecoveryCallback,
  getPasswordRecoveryHandoffMetadata,
  isPasswordRecoveryCallbackUrl,
  logPasswordRecoveryDiagnostic,
} from "@/lib/auth-flow";
import { waitForI18nReady } from "@/lib/i18n";
import { colors } from "@/constants/theme";
import { initializeAdsSDK } from "@/lib/ads-service";
import { useAuthStore } from "@/stores/authStore";
import { useSubscriptionStore } from "@/stores/subscriptionStore";
import { useThemeStore } from "@/stores/themeStore";

export default function RootLayout() {
  const router = useRouter();
  const [i18nReady, setI18nReady] = useState(false);
  const themeInitialized = useThemeStore((state) => state.initialized);
  const themeMode = useThemeStore((state) => state.mode);
  const initializeTheme = useThemeStore((state) => state.initializeTheme);

  // Chỉ gọi useSegments một lần ở cấp cao nhất của component.
  const segments = useSegments() as readonly string[];

  const group = segments[0] ?? "";
  const route = segments[1] ?? "";

  const {
    session,
    backendUser,
    backendSyncErrorCode,
    initialized,
    isLoading,
    isOnboarded,
    initialize,
  } = useAuthStore();
  const initializeSubscription = useSubscriptionStore((state) => state.initializeSubscription);
  const resetSubscription = useSubscriptionStore((state) => state.resetSubscription);

  useEffect(() => {
    const subscription = Linking.addEventListener("url", ({ url }) => {
      logPasswordRecoveryDiagnostic("RECOVERY_NATIVE_HANDOFF", {
        source: "rootLinking",
        ...getPasswordRecoveryHandoffMetadata(url),
      });
      if (isPasswordRecoveryCallbackUrl(url)) {
        rememberPendingPasswordRecoveryCallback(url);
      }
      if (isDeviceTransferCallbackUrl(url)) {
        rememberPendingDeviceTransferCallback(url);
      }
      if (isEmailVerificationCallbackUrl(url)) {
        rememberPendingEmailVerificationCallback(url);
      }
      if (isGoogleOAuthCallbackUrl(url)) {
        rememberPendingGoogleOAuthCallback(url);
      }
    });
    return () => {
      subscription.remove();
    };
  }, []);

  useEffect(() => {
    let mounted = true;
    void waitForI18nReady().finally(() => {
      if (mounted) {
        setI18nReady(true);
      }
    });

    return () => {
      mounted = false;
    };
  }, []);

  useEffect(() => {
    void initializeTheme();
  }, [initializeTheme]);

  useEffect(() => {
    void initialize();
  }, [initialize]);

  useEffect(() => {
    if (!initialized) {
      return;
    }

    if (session && backendUser?.id) {
      void initializeSubscription(backendUser.id);
      return;
    }

    if (!session) {
      void resetSubscription();
    }
  }, [backendUser?.id, initializeSubscription, initialized, resetSubscription, session]);

  useEffect(() => {
    if (!initialized || isLoading || !session) {
      return;
    }
    void initializeAdsSDK();
  }, [initialized, isLoading, session]);

  useEffect(() => {
    if (!initialized || isLoading) {
      return;
    }

    const isAuthRoute = group === "(auth)";
    const isGoogleOAuthCallbackRoute =
      (isAuthRoute && route === "auth" && segments[2] === "callback") ||
      (group === "auth" && route === "callback") ||
      (segments[0] === "auth" && segments[1] === "callback");
    const isPublicAuthRoute =
      isGoogleOAuthCallbackRoute ||
      (isAuthRoute &&
        (route === "login" ||
          route === "register" ||
          route === "verify-email" ||
          route === "transfer-device" ||
          route === "forgot-password" ||
          route === "reset-password"));
    const isPasswordRecoveryRoute = isAuthRoute && route === "reset-password";
    if (isPasswordRecoveryRoute) {
      logPasswordRecoveryDiagnostic("RECOVERY_GUARD_STATE", {
        route: "reset-password",
        hasSession: Boolean(session),
        redirectBlocked: !session,
      });
    }

    // Chưa đăng nhập: chỉ cho phép login/register.
    // Onboarding yêu cầu phải có session.
    if (!session) {
      if (!isPublicAuthRoute) {
        router.replace("/(auth)/login");
      }

      return;
    }

    if (isPasswordRecoveryRoute) {
      return;
    }

    if (
      !backendUser &&
      backendSyncErrorCode === "device_transfer_required" &&
      !isPublicAuthRoute
    ) {
      const authenticatedEmail = session.user.email?.trim();
      if (authenticatedEmail) {
        router.replace({
          pathname: "/(auth)/transfer-device",
          params: { email: authenticatedEmail },
        });
      }
      return;
    }

    // Đã có session nhưng backend chưa tải xong user.
    if (!backendUser) {
      return;
    }

    // Đã đăng nhập nhưng chưa onboarding.
    if (!isOnboarded) {
      if (!isAuthRoute || route !== "onboarding") {
        router.replace("/(auth)/onboarding");
      }

      return;
    }

    // Đã đăng nhập và onboarding xong nhưng vẫn đang ở auth.
    if (isAuthRoute) {
      router.replace("/(tabs)");
    }
  }, [
    backendUser,
    backendSyncErrorCode,
    group,
    initialized,
    isLoading,
    isOnboarded,
    route,
    router,
    session,
  ]);

  if (!initialized || !i18nReady || !themeInitialized) {
    return (
      <SafeAreaProvider initialMetrics={initialWindowMetrics}>
        <View style={styles.loading}>
          <ActivityIndicator color={colors.primary} size="large" />
        </View>
      </SafeAreaProvider>
    );
  }

  return (
    <SafeAreaProvider initialMetrics={initialWindowMetrics}>
      <KeyboardProvider navigationBarTranslucent statusBarTranslucent>
        <StatusBar style={themeMode === "dark" ? "light" : "dark"} />

        <Stack screenOptions={{ headerShown: false }}>
          <Stack.Screen name="(auth)" />
          <Stack.Screen name="(tabs)" />
          <Stack.Screen
            name="settings"
            options={{
              animation: "slide_from_right",
              gestureEnabled: true,
            }}
          />
          <Stack.Screen
            name="change-password"
            options={{ animation: "slide_from_right", gestureEnabled: true }}
          />
          <Stack.Screen
            name="preferences"
            options={{ animation: "slide_from_right", gestureEnabled: true }}
          />
          <Stack.Screen
            name="nutrition-insights"
            options={{ animation: "slide_from_right", gestureEnabled: true }}
          />
          <Stack.Screen
            name="paywall"
            options={{
              animation: "slide_from_bottom",
              presentation: "modal",
            }}
          />
        </Stack>
      </KeyboardProvider>
    </SafeAreaProvider>
  );
}

const styles = StyleSheet.create({
  loading: {
    flex: 1,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.background,
  },
});
