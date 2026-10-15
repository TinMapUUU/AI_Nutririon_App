import React from "react";
import {
  KeyboardAvoidingView,
  Platform,
  ScrollView,
  StyleProp,
  StyleSheet,
  View,
  ViewStyle,
} from "react-native";
import { KeyboardAwareScrollView } from "react-native-keyboard-controller";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { colors, spacing } from "@/constants/theme";

/**
 * Cờ cấu hình phương thức xử lý bàn phím cho màn hình Auth:
 * - "keyboard_controller": Sử dụng react-native-keyboard-controller (KeyboardAwareScrollView),
 *   hỗ trợ hoàn hảo Android Edge-to-Edge và iOS.
 * - "keyboard_avoiding_view": Phương án dự phòng dùng KeyboardAvoidingView chuẩn behavior theo OS.
 */
export const AUTH_KEYBOARD_MODE: "keyboard_controller" | "keyboard_avoiding_view" =
  "keyboard_controller";

export interface AuthScreenWrapperProps {
  children: React.ReactNode;
  contentContainerStyle?: StyleProp<ViewStyle>;
  style?: StyleProp<ViewStyle>;
  bottomOffset?: number;
  testID?: string;
}

export function AuthScreenWrapper({
  children,
  contentContainerStyle,
  style,
  bottomOffset = spacing.xl,
  testID,
}: AuthScreenWrapperProps) {
  const insets = useSafeAreaInsets();

  const dynamicPaddingTop = Math.max(insets.top, spacing.lg);
  const dynamicPaddingBottom = insets.bottom + spacing.xl;

  const baseContentContainerStyle: ViewStyle = {
    paddingHorizontal: spacing.xl,
    paddingTop: dynamicPaddingTop,
    paddingBottom: dynamicPaddingBottom,
    gap: spacing.lg,
  };

  if (AUTH_KEYBOARD_MODE === "keyboard_controller") {
    return (
      <View style={[styles.container, style]} testID={testID}>
        <KeyboardAwareScrollView
          bottomOffset={bottomOffset}
          contentContainerStyle={[baseContentContainerStyle, contentContainerStyle]}
          keyboardShouldPersistTaps="handled"
          showsVerticalScrollIndicator={false}
          style={styles.scroll}
        >
          {children}
        </KeyboardAwareScrollView>
      </View>
    );
  }

  // Fallback an toàn: KeyboardAvoidingView với behavior chuẩn thay vì undefined
  return (
    <KeyboardAvoidingView
      behavior={Platform.OS === "ios" ? "padding" : "height"}
      style={[styles.container, style]}
      testID={testID}
    >
      <ScrollView
        contentContainerStyle={[baseContentContainerStyle, contentContainerStyle]}
        keyboardShouldPersistTaps="handled"
        showsVerticalScrollIndicator={false}
        style={styles.scroll}
      >
        {children}
      </ScrollView>
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.background,
  },
  scroll: {
    flex: 1,
  },
});
