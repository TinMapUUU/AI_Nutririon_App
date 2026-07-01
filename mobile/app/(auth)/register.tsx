import { useState } from "react";
import {
  Alert,
  KeyboardAvoidingView,
  Platform,
  ScrollView,
  StyleSheet,
  Text,
} from "react-native";
import { Link, useRouter } from "expo-router";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";

export default function RegisterScreen() {
  const router = useRouter();
  const { signUp, isLoading, error } = useAuthStore();
  const [name, setName] = useState("");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");

  const canSubmit = name.trim().length >= 2 && email.includes("@") && password.length >= 6;

  async function handleRegister() {
    try {
      const hasSession = await signUp(email, password, name);
      if (hasSession) {
        router.replace("/(auth)/onboarding");
        return;
      }
      Alert.alert("Kiem tra email", "Mo email xac nhan Supabase roi dang nhap lai.");
    } catch {
      Alert.alert("Dang ky that bai", "Kiem tra thong tin va cau hinh Supabase.");
    }
  }

  return (
    <KeyboardAvoidingView
      behavior={Platform.select({ ios: "padding", android: undefined })}
      style={styles.container}
    >
      <ScrollView contentContainerStyle={styles.content} keyboardShouldPersistTaps="handled">
        <Text style={styles.title}>Tao tai khoan</Text>
        <Text style={styles.subtitle}>Bat dau voi muc tieu calo va scan bua an bang AI.</Text>

        <Card style={styles.form}>
          <Input label="Ho ten" onChangeText={setName} placeholder="Nguyen Van A" value={name} />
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
          <Button disabled={!canSubmit} loading={isLoading} onPress={handleRegister} title="Dang ky" />
        </Card>

        <Text style={styles.footer}>
          Da co tai khoan?{" "}
          <Link href="/(auth)/login" style={styles.link}>
            Dang nhap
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
    gap: spacing.lg,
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
