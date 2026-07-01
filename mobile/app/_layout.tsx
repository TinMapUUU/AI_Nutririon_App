import { useEffect } from "react";
import { ActivityIndicator, StyleSheet, View } from "react-native";
import { Stack, useRouter, useSegments } from "expo-router";
import { StatusBar } from "expo-status-bar";
import { SafeAreaProvider } from "react-native-safe-area-context";

import { colors } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";

export default function RootLayout() {
  const router = useRouter();
  const segments = useSegments();
  const { session, backendUser, initialized, isLoading, isOnboarded, initialize } =
    useAuthStore();

  useEffect(() => {
    void initialize();
  }, [initialize]);

  useEffect(() => {
    if (!initialized || isLoading) {
      return;
    }

    const group = segments[0];
    const route = segments[1];
    const isAuthRoute = group === "(auth)";

    if (!session) {
      if (!isAuthRoute) {
        router.replace("/(auth)/login");
      }
      return;
    }

    if (!backendUser) {
      return;
    }

    if (!isOnboarded) {
      if (route !== "onboarding") {
        router.replace("/(auth)/onboarding");
      }
      return;
    }

    if (isAuthRoute) {
      router.replace("/(tabs)");
    }
  }, [backendUser, initialized, isLoading, isOnboarded, router, segments, session]);

  if (!initialized) {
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
      <StatusBar style="dark" />
      <Stack screenOptions={{ headerShown: false }}>
        <Stack.Screen name="(auth)" />
        <Stack.Screen name="(tabs)" />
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
