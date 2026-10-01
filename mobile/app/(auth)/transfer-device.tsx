import { useEffect, useMemo, useRef, useState } from "react";
import { KeyboardAvoidingView, Platform, ScrollView, StyleSheet, Text } from "react-native";
import * as Linking from "expo-linking";
import { useLocalSearchParams, useRouter } from "expo-router";
import { useTranslation } from "react-i18next";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { colors, spacing, typography } from "@/constants/theme";
import {
  buildDeviceTransferCallbackUrlFromRouteParams,
  consumePendingDeviceTransferCallback,
  DEVICE_TRANSFER_REDIRECT_URL,
  isDeviceTransferCallbackUrl,
  validateAuthRedirectUrl,
  type AuthCallbackRouteParams,
} from "@/lib/auth-flow";
import { establishDeviceTransferSession, supabase } from "@/lib/supabase";
import { useAuthStore } from "@/stores/authStore";

function first(value: string | string[] | undefined): string {
  return Array.isArray(value) ? value[0] ?? "" : value ?? "";
}

export default function TransferDeviceScreen() {
  const router = useRouter();
  const { t } = useTranslation("auth");
  const params = useLocalSearchParams<AuthCallbackRouteParams & { email?: string | string[] }>();
  const currentUrl = Linking.useURL();
  const email = first(params.email);
  const callbackFromParams = useMemo(
    () => buildDeviceTransferCallbackUrlFromRouteParams(params),
    [params],
  );
  const syncBackend = useAuthStore((state) => state.syncBackend);
  const processedUrl = useRef<string | null>(null);
  const [loading, setLoading] = useState(false);
  const [sent, setSent] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let mounted = true;

    async function completeTransfer(): Promise<void> {
      const callbackUrl =
        consumePendingDeviceTransferCallback() ??
        callbackFromParams ??
        currentUrl ??
        (await Linking.getInitialURL());
      if (!isDeviceTransferCallbackUrl(callbackUrl) || processedUrl.current === callbackUrl) {
        return;
      }

      processedUrl.current = callbackUrl;
      setLoading(true);
      setError(null);
      try {
        const verifiedSession = await establishDeviceTransferSession(callbackUrl);
        await syncBackend(verifiedSession);
        if (mounted) router.replace("/(tabs)");
      } catch {
        if (mounted) setError(t("deviceTransfer.failed"));
      } finally {
        if (mounted) setLoading(false);
      }
    }

    void completeTransfer();
    return () => {
      mounted = false;
    };
  }, [callbackFromParams, currentUrl, router, syncBackend, t]);

  async function sendVerification() {
    setLoading(true);
    setError(null);
    try {
      const redirectTo = validateAuthRedirectUrl(
        DEVICE_TRANSFER_REDIRECT_URL,
        __DEV__,
      );
      const { error: otpError } = await supabase.auth.signInWithOtp({
        email,
        options: { emailRedirectTo: redirectTo, shouldCreateUser: false },
      });
      if (otpError) throw otpError;
      setSent(true);
    } catch {
      setError(t("deviceTransfer.failed"));
    } finally {
      setLoading(false);
    }
  }

  return (
    <KeyboardAvoidingView behavior={Platform.select({ ios: "padding", android: undefined })} style={styles.root}>
      <ScrollView
        contentContainerStyle={styles.content}
      >
        <Text style={styles.title}>{t("deviceTransfer.title")}</Text>
        <Text style={styles.subtitle}>{t("deviceTransfer.description")}</Text>
        <Card style={styles.card}>
          <Text style={styles.email}>{email}</Text>
          {sent ? <Text style={styles.success}>{t("deviceTransfer.sent")}</Text> : null}
          {error ? <Text style={styles.error}>{error}</Text> : null}
          <Button disabled={!email.includes("@")} loading={loading} onPress={sendVerification} title={t("deviceTransfer.send")} />
          <Button onPress={() => router.replace("/(auth)/login")} title={t("deviceTransfer.cancel")} variant="ghost" />
        </Card>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  root: { flex: 1, backgroundColor: colors.background },
  content: { flexGrow: 1, justifyContent: "center", padding: spacing.xl, gap: spacing.lg },
  title: { color: colors.text, fontSize: typography.title, fontWeight: "900" },
  subtitle: { color: colors.textMuted, fontSize: typography.body, lineHeight: 22 },
  card: { gap: spacing.md },
  email: { color: colors.text, fontSize: typography.body, fontWeight: "900" },
  success: { color: colors.success, fontSize: typography.body },
  error: { color: colors.danger, fontSize: typography.body },
});
