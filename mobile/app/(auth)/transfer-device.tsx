import { useEffect, useState } from "react";
import { KeyboardAvoidingView, Platform, ScrollView, StyleSheet, Text } from "react-native";
import * as Linking from "expo-linking";
import { useLocalSearchParams, useRouter } from "expo-router";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { colors, spacing, typography } from "@/constants/theme";
import { AUTH_REDIRECT_PATHS, validateAuthRedirectUrl } from "@/lib/auth-flow";
import { supabase } from "@/lib/supabase";
import { useAuthStore } from "@/stores/authStore";

function first(value: string | string[] | undefined): string {
  return Array.isArray(value) ? value[0] ?? "" : value ?? "";
}

export default function TransferDeviceScreen() {
  const router = useRouter();
  const { t } = useTranslation("auth");
  const insets = useSafeAreaInsets();
  const params = useLocalSearchParams<{ email?: string | string[]; code?: string | string[] }>();
  const email = first(params.email);
  const code = first(params.code);
  const syncBackend = useAuthStore((state) => state.syncBackend);
  const [loading, setLoading] = useState(false);
  const [sent, setSent] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!code) return;
    setLoading(true);
    void supabase.auth.exchangeCodeForSession(code)
      .then(async ({ data, error: exchangeError }) => {
        if (exchangeError) throw exchangeError;
        if (!data.session) throw new Error("Missing verified session");
        await syncBackend(data.session);
        router.replace("/(tabs)");
      })
      .catch(() => setError(t("deviceTransfer.failed")))
      .finally(() => setLoading(false));
  }, [code, router, syncBackend, t]);

  async function sendVerification() {
    setLoading(true);
    setError(null);
    try {
      const redirectTo = validateAuthRedirectUrl(
        Linking.createURL(AUTH_REDIRECT_PATHS.deviceTransfer, { queryParams: { email } }),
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
        contentContainerStyle={[
          styles.content,
          {
            paddingTop: Math.max(insets.top, spacing.xl),
            paddingBottom: Math.max(insets.bottom, spacing.xl),
          }
        ]}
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
