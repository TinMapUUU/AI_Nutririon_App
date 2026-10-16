import { useState } from "react";
import {
  Alert,
  KeyboardAvoidingView,
  Platform,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from "react-native";
import { ArrowLeft } from "lucide-react-native";
import { useLocalSearchParams, useRouter } from "expo-router";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, spacing, typography } from "@/constants/theme";
import { isCurrentPasswordRequiredError, isReauthenticationNeededError } from "@/lib/auth-methods";
import { getNewPasswordIssue } from "@/lib/password-validation";
import { supabase } from "@/lib/supabase";
import { useAuthStore } from "@/stores/authStore";

export default function ChangePasswordScreen() {
  const router = useRouter();
  const { mode } = useLocalSearchParams<{ mode?: string }>();
  const isCreateMode = mode === "create";
  const insets = useSafeAreaInsets();
  const { t } = useTranslation(["settings", "common"]);
  const { changePassword, createPassword, isLoading, supabaseUser, session } = useAuthStore();

  const [currentPassword, setCurrentPassword] = useState("");
  const [password, setPassword] = useState("");
  const [confirmation, setConfirmation] = useState("");
  const [feedback, setFeedback] = useState<string | null>(null);
  const [needsReauth, setNeedsReauth] = useState(false);
  const [otpCode, setOtpCode] = useState("");
  const [isVerifyingOtp, setIsVerifyingOtp] = useState(false);

  const passwordIssue = getNewPasswordIssue(password, confirmation);

  async function handleSubmit() {
    if (!isCreateMode && !currentPassword.trim()) {
      setFeedback(t("settings:changePassword.currentPasswordRequired"));
      return;
    }

    if (passwordIssue) {
      setFeedback(t(`settings:changePassword.${passwordIssue}`));
      return;
    }

    setFeedback(null);

    try {
      if (isCreateMode) {
        await createPassword(password);
      } else {
        await changePassword(currentPassword, password);
      }

      Alert.alert(
        t(isCreateMode ? "settings:changePassword.createSuccessTitle" : "settings:changePassword.successTitle"),
        t(isCreateMode ? "settings:changePassword.createSuccessMessage" : "settings:changePassword.successMessage"),
        [
          {
            text: t("common:actions.close"),
            onPress: () => router.back(),
          },
        ],
      );
    } catch (error) {
      if (isReauthenticationNeededError(error)) {
        try {
          await supabase.auth.reauthenticate();
          setNeedsReauth(true);
          setFeedback(null);
          return;
        } catch {
          // If sending reauth fails, fall through to display error
        }
      }

      setFeedback(
        isCreateMode && isCurrentPasswordRequiredError(error)
          ? t("settings:changePassword.alreadySet")
          : t("settings:changePassword.failed"),
      );
    }
  }

  async function handleVerifyOtp() {
    if (!otpCode.trim()) {
      return;
    }

    setIsVerifyingOtp(true);
    setFeedback(null);

    try {
      const currentUserEmail = supabaseUser?.email ?? session?.user?.email;
      if (currentUserEmail) {
        try {
          await supabase.auth.verifyOtp({
            email: currentUserEmail,
            token: otpCode.trim(),
            type: "reauthentication" as any,
          });
        } catch {
          // Continue to updateUser with nonce
        }
      }

      if (isCreateMode) {
        await createPassword(password, otpCode.trim());
      } else {
        await changePassword(currentPassword, password, otpCode.trim());
      }

      Alert.alert(
        t(isCreateMode ? "settings:changePassword.createSuccessTitle" : "settings:changePassword.successTitle"),
        t(isCreateMode ? "settings:changePassword.createSuccessMessage" : "settings:changePassword.successMessage"),
        [
          {
            text: t("common:actions.close"),
            onPress: () => router.back(),
          },
        ],
      );
    } catch {
      setFeedback(t("settings:changePassword.invalidOtp"));
    } finally {
      setIsVerifyingOtp(false);
    }
  }

  async function handleResendOtp() {
    try {
      await supabase.auth.reauthenticate();
      Alert.alert(
        t("settings:changePassword.reauthTitle"),
        t("settings:changePassword.resendOtpSuccess"),
      );
    } catch {
      setFeedback(t("settings:changePassword.failed"));
    }
  }

  return (
    <KeyboardAvoidingView
      behavior={Platform.select({
        ios: "padding",
        android: undefined,
      })}
      style={styles.container}
    >
      <ScrollView
        contentContainerStyle={[
          styles.content,
          {
            paddingBottom: Math.max(insets.bottom, spacing.xl),
            paddingTop: Math.max(insets.top, spacing.lg),
          },
        ]}
        keyboardShouldPersistTaps="handled"
      >
        <View style={styles.header}>
          <Button
            icon={<ArrowLeft color={colors.text} size={18} />}
            onPress={() => router.back()}
            title={t("common:actions.back")}
            variant="ghost"
            style={styles.backButton}
          />

          <Text style={styles.title}>
            {t(
              needsReauth
                ? "settings:changePassword.reauthTitle"
                : isCreateMode
                  ? "settings:changePassword.createTitle"
                  : "settings:changePassword.title",
            )}
          </Text>

          <Text style={styles.subtitle}>
            {t(
              needsReauth
                ? "settings:changePassword.reauthSubtitle"
                : isCreateMode
                  ? "settings:changePassword.createSubtitle"
                  : "settings:changePassword.subtitle",
            )}
          </Text>
          {isCreateMode && !needsReauth ? (
            <Text style={styles.hintText}>{t("settings:changePassword.googleBackupHint")}</Text>
          ) : null}
        </View>

        {needsReauth ? (
          <Card style={styles.form}>
            <Input
              autoCapitalize="none"
              autoComplete="one-time-code"
              keyboardType="number-pad"
              label={t("settings:changePassword.reauthTitle")}
              maxLength={6}
              placeholder={t("settings:changePassword.otpPlaceholder")}
              value={otpCode}
              onChangeText={setOtpCode}
            />

            {feedback ? (
              <Text style={styles.error}>{feedback}</Text>
            ) : null}

            <Button
              disabled={otpCode.trim().length < 6 || isVerifyingOtp}
              loading={isVerifyingOtp}
              onPress={() => void handleVerifyOtp()}
              title={t("settings:changePassword.verifyOtpSubmit")}
            />
            <Button
              disabled={isVerifyingOtp}
              onPress={() => void handleResendOtp()}
              title={t("settings:changePassword.resendOtp")}
              variant="ghost"
            />
            <Button
              disabled={isVerifyingOtp}
              onPress={() => {
                setNeedsReauth(false);
                setFeedback(null);
              }}
              title={t("common:actions.cancel")}
              variant="ghost"
            />
          </Card>
        ) : (
          <Card style={styles.form}>
            {!isCreateMode ? (
              <>
                <Input
                  autoCapitalize="none"
                  autoComplete="current-password"
                  label={t("settings:changePassword.currentPassword")}
                  onChangeText={setCurrentPassword}
                  passwordToggle
                  placeholder={t("settings:changePassword.currentPasswordPlaceholder")}
                  secureTextEntry
                  value={currentPassword}
                />
                <Button
                  onPress={() => router.replace("/(auth)/forgot-password")}
                  title={t("settings:changePassword.forgotCurrentPassword")}
                  variant="ghost"
                />
              </>
            ) : null}

            <Input
              autoCapitalize="none"
              autoComplete="new-password"
              label={t("settings:changePassword.newPassword")}
              onChangeText={setPassword}
              passwordToggle
              placeholder={t("settings:changePassword.placeholder")}
              secureTextEntry
              value={password}
            />

            <Input
              autoCapitalize="none"
              autoComplete="new-password"
              label={t("settings:changePassword.confirmPassword")}
              onChangeText={setConfirmation}
              passwordToggle
              placeholder={t("settings:changePassword.placeholder")}
              secureTextEntry
              value={confirmation}
            />

            {feedback ? (
              <Text style={styles.error}>{feedback}</Text>
            ) : null}

            <Button
              disabled={(!isCreateMode && !currentPassword.trim()) || passwordIssue !== null}
              loading={isLoading}
              onPress={() => void handleSubmit()}
              title={t(isCreateMode ? "settings:changePassword.createSubmit" : "settings:changePassword.submit")}
            />
          </Card>
        )}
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
    paddingHorizontal: spacing.xl,
    gap: spacing.lg,
  },
  header: {
    gap: spacing.sm,
  },
  backButton: {
    alignSelf: "flex-start",
    paddingHorizontal: 0,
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
  hintText: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    lineHeight: 18,
    marginTop: spacing.xs,
  },
});
