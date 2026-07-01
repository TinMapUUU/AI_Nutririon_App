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
import { Link } from "expo-router";
import { Chrome } from "lucide-react-native";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";

export default function LoginScreen() {
  const { signIn, signInWithGoogle, isLoading, error } = useAuthStore();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");

  const canSubmit = email.trim().length > 3 && password.length >= 6;

  async function handleEmailLogin() {
    try {
      await signIn(email, password);
    } catch {
      Alert.alert("Dang nhap that bai", "Kiem tra email, mat khau va cau hinh backend.");
    }
  }

  async function handleGoogleLogin() {
    try {
      await signInWithGoogle();
    } catch {
      Alert.alert("Google sign-in that bai", "Kiem tra Supabase OAuth redirect URL.");
    }
  }

  return (
    <KeyboardAvoidingView
      behavior={Platform.select({ ios: "padding", android: undefined })}
      style={styles.container}
    >
      <ScrollView contentContainerStyle={styles.content} keyboardShouldPersistTaps="handled">
        <View style={styles.header}>
          <Text style={styles.eyebrow}>AI Nutrition</Text>
          <Text style={styles.title}>Theo doi bua an thong minh</Text>
          <Text style={styles.subtitle}>Dang nhap de scan mon an va quan ly macro moi ngay.</Text>
        </View>

        <Card style={styles.form}>
          <Input
            autoCapitalize="none"
            autoComplete="email"
            keyboardType="email-address"
            label="Email"
            onChangeText={setEmail}
            placeholder="you@example.com"
            value={email}
          />
          <Input
            autoCapitalize="none"
            label="Mat khau"
            onChangeText={setPassword}
            placeholder="Toi thieu 6 ky tu"
            secureTextEntry
            value={password}
          />
          {error ? <Text style={styles.error}>{error}</Text> : null}
          <Button disabled={!canSubmit} loading={isLoading} onPress={handleEmailLogin} title="Dang nhap" />
          <Button
            icon={<Chrome color={colors.text} size={18} />}
            loading={isLoading}
            onPress={handleGoogleLogin}
            title="Tiep tuc voi Google"
            variant="secondary"
          />
        </Card>

        <Text style={styles.footer}>
          Chua co tai khoan?{" "}
          <Link href="/(auth)/register" style={styles.link}>
            Dang ky
          </Link>
        </Text>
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
    justifyContent: "center",
    padding: spacing.xl,
    gap: spacing.xl,
  },
  header: {
    gap: spacing.sm,
  },
  eyebrow: {
    color: colors.primary,
    fontSize: typography.caption,
    fontWeight: "800",
    textTransform: "uppercase",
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
    fontWeight: "700",
  },
  footer: {
    color: colors.textMuted,
    textAlign: "center",
    fontSize: typography.body,
  },
  link: {
    color: colors.primary,
    fontWeight: "800",
  },
});
