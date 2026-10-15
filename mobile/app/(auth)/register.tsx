import { useState } from "react";
import {
  Alert,
  StyleSheet,
  Text,
} from "react-native";
import { Link, useRouter } from "expo-router";
import { useTranslation } from "react-i18next";

import { AuthScreenWrapper } from "@/components/auth/AuthScreenWrapper";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, spacing, typography } from "@/constants/theme";
import { getNewPasswordIssue } from "@/lib/password-validation";
import { useAuthStore } from "@/stores/authStore";

export default function RegisterScreen() {
  const router = useRouter();
  const { t } = useTranslation("auth");
  const { signUp, isLoading } = useAuthStore();
  const [name, setName] = useState("");
  const [email, setEmail] = useState("");
  const [phone, setPhone] = useState("");
  const [password, setPassword] = useState("");

  const isPhoneFilled = phone.trim().length > 0;
  const phoneError = isPhoneFilled && !validatePhone(phone) ? t("register.phoneInvalid") : null;
  const passwordError =
    password.length === 0
      ? null
      : getNewPasswordIssue(password) === "too_short"
      ? t("register.passwordTooShort")
      : null;
  const canSubmit =
    name.trim().length >= 2 &&
    email.includes("@") &&
    (!isPhoneFilled || validatePhone(phone)) &&
    getNewPasswordIssue(password) === null;

  async function handleRegister() {
    if (name.trim().length < 2) {
      Alert.alert(t("register.alerts.registerFailedTitle"), t("register.nameRequired"));
      return;
    }
    if (!email.includes("@")) {
      Alert.alert(t("register.alerts.registerFailedTitle"), t("register.emailInvalid"));
      return;
    }
    if (isPhoneFilled && !validatePhone(phone)) {
      Alert.alert(t("register.phoneInvalid"), t("register.phonePlaceholder"));
      return;
    }
    if (getNewPasswordIssue(password) !== null) {
      Alert.alert(t("register.alerts.registerFailedTitle"), t("register.passwordTooShort"));
      return;
    }

    try {
      const normalizedPhone = isPhoneFilled ? normalizePhone(phone) : "";
      const hasSession = await signUp(email, password, name, normalizedPhone);
      if (hasSession) {
        router.replace("/(auth)/onboarding");
        return;
      }
      router.replace({
        pathname: "/(auth)/verify-email",
        params: { email: email.trim(), reason: "signup" },
      });
    } catch {
      Alert.alert(t("register.alerts.registerFailedTitle"), t("register.alerts.registerFailedMessage"));
    }
  }

  return (
    <AuthScreenWrapper>
      <Text style={styles.title}>{t("register.title")}</Text>
      <Text style={styles.subtitle}>{t("register.subtitle")}</Text>

      <Card style={styles.form}>
        <Input label={t("register.name")} onChangeText={setName} placeholder={t("register.namePlaceholder")} value={name} />
        <Input
          autoCapitalize="none"
          autoComplete="email"
          keyboardType="email-address"
          label={t("register.email")}
          onChangeText={setEmail}
          placeholder="you@example.com"
          value={email}
        />
        <Input
          autoComplete="tel"
          error={phoneError}
          keyboardType="phone-pad"
          label={t("register.phoneOptional")}
          onChangeText={setPhone}
          placeholder={t("register.phonePlaceholder")}
          value={phone}
        />
        <Input
          autoCapitalize="none"
          error={passwordError}
          label={t("register.password")}
          onChangeText={setPassword}
          passwordToggle
          placeholder={t("register.passwordPlaceholder")}
          secureTextEntry
          value={password}
        />
        <Button disabled={!canSubmit} loading={isLoading} onPress={handleRegister} title={t("register.submit")} />
      </Card>

      <Text style={styles.footer}>
        {t("register.hasAccount")}{" "}
        <Link href="/(auth)/login" style={styles.link}>
          {t("register.loginLink")}
        </Link>
      </Text>
    </AuthScreenWrapper>
  );
}

const styles = StyleSheet.create({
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
    color: colors.primaryCTA,
    fontWeight: "800",
  },
});

function normalizePhone(value: string): string {
  return value.trim().replace(/\s+/g, "").replace(/-/g, "");
}

function validatePhone(value: string): boolean {
  const normalized = normalizePhone(value);
  return /^(0\d{9,10}|\+84\d{9,10})$/.test(normalized);
}
