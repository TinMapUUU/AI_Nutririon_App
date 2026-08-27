import { useEffect, useState } from "react";
import { ActivityIndicator, StyleSheet, View } from "react-native";
import { Stack, useRouter, useSegments } from "expo-router";
import { StatusBar } from "expo-status-bar";
import { SafeAreaProvider } from "react-native-safe-area-context";

import { waitForI18nReady } from "@/lib/i18n";
import { colors } from "@/constants/theme";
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
    initialized,
    isLoading,
    isOnboarded,
    initialize,
  } = useAuthStore();
  const initializeSubscription = useSubscriptionStore((state) => state.initializeSubscription);
  const resetSubscription = useSubscriptionStore((state) => state.resetSubscription);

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
    if (!initialized || isLoading) {
      return;
    }

    const isAuthRoute = group === "(auth)";
    const isPublicAuthRoute =
      isAuthRoute &&
      (route === "login" ||
        route === "register" ||
        route === "verify-email" ||
        route === "transfer-device" ||
        route === "forgot-password" ||
        route === "reset-password");
    const isPasswordRecoveryRoute = isAuthRoute && route === "reset-password";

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
      <SafeAreaProvider>
        <View style={styles.loading}>
          <ActivityIndicator color={colors.primary} size="large" />
        </View>
      </SafeAreaProvider>
    );
  }

  return (
    <SafeAreaProvider>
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
