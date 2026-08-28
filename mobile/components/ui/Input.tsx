import { useState } from "react";
import {
  Pressable,
  StyleSheet,
  Text,
  TextInput,
  type TextInputProps,
  type StyleProp,
  View,
  type ViewStyle,
} from "react-native";
import { Eye, EyeOff } from "lucide-react-native";
import { useTranslation } from "react-i18next";

import { colors, radius, spacing, typography } from "@/constants/theme";

type InputProps = TextInputProps & {
  label: string;
  error?: string | null;
  containerStyle?: StyleProp<ViewStyle>;
  passwordToggle?: boolean;
};

export function Input({
  label,
  error,
  containerStyle,
  style,
  passwordToggle = false,
  secureTextEntry,
  editable,
  ...props
}: InputProps) {
  const { t } = useTranslation("common");
  const [isPasswordVisible, setIsPasswordVisible] = useState(false);
  const hasPasswordToggle = passwordToggle && secureTextEntry === true;
  const passwordToggleLabel = isPasswordVisible
    ? t("actions.hidePassword")
    : t("actions.showPassword");

  return (
    <View style={[styles.wrapper, containerStyle]}>
      <Text style={styles.label}>{label}</Text>
      <View style={styles.inputContainer}>
        <TextInput
          editable={editable}
          placeholderTextColor={colors.textMuted}
          secureTextEntry={hasPasswordToggle ? !isPasswordVisible : secureTextEntry}
          style={[
            styles.input,
            error ? styles.inputError : null,
            style,
            hasPasswordToggle ? styles.inputWithPasswordToggle : null,
          ]}
          {...props}
        />
        {hasPasswordToggle ? (
          <Pressable
            accessibilityLabel={passwordToggleLabel}
            accessibilityRole="button"
            accessibilityState={{ disabled: editable === false }}
            disabled={editable === false}
            onPress={() => setIsPasswordVisible((visible) => !visible)}
            style={({ pressed }) => [
              styles.passwordToggle,
              pressed ? styles.passwordTogglePressed : null,
            ]}
          >
            {isPasswordVisible ? (
              <EyeOff color={colors.textMuted} size={20} />
            ) : (
              <Eye color={colors.textMuted} size={20} />
            )}
          </Pressable>
        ) : null}
      </View>
      {error ? <Text style={styles.error}>{error}</Text> : null}
    </View>
  );
}

const styles = StyleSheet.create({
  wrapper: {
    gap: spacing.xs,
  },
  label: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  inputContainer: {
    position: "relative",
  },
  input: {
    minHeight: 48,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    color: colors.text,
    fontSize: typography.body,
    paddingHorizontal: spacing.md,
  },
  inputWithPasswordToggle: {
    paddingRight: spacing.xxl + spacing.lg,
  },
  inputError: {
    borderColor: colors.danger,
  },
  passwordToggle: {
    alignItems: "center",
    bottom: 0,
    justifyContent: "center",
    minHeight: 48,
    position: "absolute",
    right: 0,
    top: 0,
    width: 48,
  },
  passwordTogglePressed: {
    opacity: 0.6,
  },
  error: {
    color: colors.danger,
    fontSize: typography.caption,
  },
});
