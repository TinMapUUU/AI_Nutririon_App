import { Redirect, Tabs } from "expo-router";
import { ActivityIndicator, StyleSheet, View } from "react-native";
import { useTranslation } from "react-i18next";
import { BookOpen, CalendarDays, Camera, Home, UserRound } from "lucide-react-native";

import { colors, radius } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";

export default function TabsLayout() {
  const { t } = useTranslation("common");
  const { backendUser, initialized, isOnboarded, session } = useAuthStore();

  if (!initialized || (session && !backendUser)) {
    return (
      <View style={styles.loading}>
        <ActivityIndicator color={colors.primary} size="large" />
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
          height: 76,
          paddingBottom: 8,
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
