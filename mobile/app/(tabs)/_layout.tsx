import { useState } from "react";
import { Redirect, Tabs } from "expo-router";
import { ActivityIndicator, StyleSheet, Text, View } from "react-native";
import { useTranslation } from "react-i18next";
import { BookOpen, CalendarDays, Camera, Home, UserRound } from "lucide-react-native";
import { SafeAreaView, useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { AppUpdateModal } from "@/components/system/AppUpdateModal";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";

export default function TabsLayout() {
  const { t } = useTranslation(["common", "errors"]);
  const { backendUser, initialized, isOnboarded, session, syncBackend } = useAuthStore();
  const [syncing, setSyncing] = useState(false);
  const insets = useSafeAreaInsets();
  const bottomInset = Math.max(insets.bottom, 0);
  const tabPaddingBottom = bottomInset > 0 ? bottomInset + 6 : 8;
  const tabHeight = 68 + tabPaddingBottom;

  if (!initialized) {
    return (
      <View style={styles.loading}>
        <ActivityIndicator color={colors.primary} size="large" />
      </View>
    );
  }

  if (session && !backendUser) {
    const currentSession = session;
    async function retrySync() {
      setSyncing(true);
      try {
        await syncBackend(currentSession);
      } catch {
        // Keep the recovery state visible without exposing a raw backend error.
      } finally {
        setSyncing(false);
      }
    }

    return (
      <View style={styles.syncError}>
        <Text style={styles.syncTitle}>{t("common:appName")}</Text>
        <Text style={styles.syncMessage}>{t("errors:default")}</Text>
        <Button
          loading={syncing}
          onPress={() => void retrySync()}
          title={t("common:actions.retry")}
        />
      </View>
    );
  }

  if (!session) {
    return <Redirect href="/(auth)/login" />;
  }

  if (!isOnboarded) {
    return <Redirect href="/(auth)/onboarding" />;
  }

  return (
    <SafeAreaView edges={["top"]} style={styles.safeArea}>
      <Tabs
      screenOptions={{
        animation: "fade",
        headerShown: false,
        lazy: true,
        tabBarActiveBackgroundColor: colors.surfaceMuted,
        tabBarActiveTintColor: colors.primaryCTA,
        tabBarInactiveTintColor: colors.textMuted,
        tabBarItemStyle: {
          borderRadius: radius.lg,
          marginHorizontal: 2,
          marginVertical: 5,
          minHeight: 52,
        },
        tabBarStyle: {
          backgroundColor: colors.surface,
          borderTopColor: colors.border,
          height: tabHeight,
          minHeight: tabHeight,
          paddingBottom: tabPaddingBottom,
          paddingHorizontal: 4,
          paddingTop: 4,
        },
        tabBarLabelStyle: {
          fontSize: 11,
          fontWeight: "700",
        },
      }}
    >
      <Tabs.Screen
        name="index"
        options={{
          title: t("tabs.home"),
          tabBarIcon: ({ color, size }) => <Home color={color} size={size} />,
        }}
      />
      <Tabs.Screen
        name="diary"
        options={{
          title: t("tabs.diary"),
          tabBarIcon: ({ color, size }) => <CalendarDays color={color} size={size} />,
        }}
      />
      <Tabs.Screen
        name="scan"
        options={{
          title: t("tabs.scan"),
          tabBarIcon: ({ color, size }) => <Camera color={color} size={size} />,
        }}
      />
      <Tabs.Screen
        name="recipes"
        options={{
          title: t("tabs.recipes"),
          tabBarIcon: ({ color, size }) => <BookOpen color={color} size={size} />,
        }}
      />
      <Tabs.Screen
        name="profile"
        options={{
          title: t("tabs.profile"),
          tabBarIcon: ({ color, size }) => <UserRound color={color} size={size} />,
        }}
      />
      </Tabs>
      <AppUpdateModal />
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  safeArea: {
    flex: 1,
    backgroundColor: colors.background,
  },
  loading: {
    flex: 1,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.background,
  },
  syncError: {
    flex: 1,
    alignItems: "center",
    justifyContent: "center",
    gap: spacing.md,
    backgroundColor: colors.background,
    padding: spacing.xl,
  },
  syncTitle: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
    textAlign: "center",
  },
  syncMessage: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
    textAlign: "center",
  },
});
