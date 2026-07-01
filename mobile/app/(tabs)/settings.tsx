import { Alert, ScrollView, StyleSheet, Text, View } from "react-native";
import { useRouter } from "expo-router";
import { ArrowLeft, LogOut, ShieldCheck, SlidersHorizontal } from "lucide-react-native";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { colors, spacing, typography } from "@/constants/theme";
import { useAuthStore } from "@/stores/authStore";

export default function SettingsScreen() {
  const router = useRouter();
  const { backendUser, signOut, isLoading } = useAuthStore();

  async function handleSignOut() {
    try {
      await signOut();
    } catch {
      Alert.alert("Dang xuat that bai", "Thu lai sau vai giay.");
    }
  }

  return (
    <ScrollView contentContainerStyle={styles.page}>
      <View style={styles.content}>
        <View style={styles.header}>
          <Button
            icon={<ArrowLeft color={colors.text} size={18} />}
            onPress={() => router.back()}
            title="Quay lai"
            variant="ghost"
            style={styles.backButton}
          />
          <View>
            <Text style={styles.eyebrow}>Account</Text>
            <Text style={styles.title}>Settings</Text>
            <Text style={styles.subtitle}>{backendUser?.email}</Text>
          </View>
        </View>

        <Card style={styles.panel}>
          <View style={styles.iconTitleRow}>
            <SlidersHorizontal color={colors.primary} size={20} />
            <Text style={styles.sectionTitle}>Tuy chon ung dung</Text>
          </View>
          <SettingRow label="Language" value="Vietnamese UI" />
          <SettingRow label="Units" value="Metric" />
          <SettingRow label="Web demo" value="localhost:3000" />
        </Card>

        <Card style={styles.panel}>
          <View style={styles.iconTitleRow}>
            <ShieldCheck color={colors.primary} size={20} />
            <Text style={styles.sectionTitle}>Bao mat tai khoan</Text>
          </View>
          <SettingRow label="Auth provider" value="Supabase Auth" />
          <SettingRow label="User ID" value={backendUser?.id ?? "--"} />
          <Text style={styles.meta}>
            Mat khau va email duoc quan ly trong Supabase Auth.
          </Text>
        </Card>

        <Card style={styles.panel}>
          <Text style={styles.sectionTitle}>Danger zone</Text>
          <Text style={styles.meta}>
            Dang xuat se xoa session tren thiet bi hien tai.
          </Text>
          <Button
            icon={<LogOut color={colors.surface} size={18} />}
            loading={isLoading}
            onPress={handleSignOut}
            title="Dang xuat"
            variant="danger"
          />
        </Card>
      </View>
    </ScrollView>
  );
}

function SettingRow({ label, value }: { label: string; value: string }) {
  return (
    <View style={styles.row}>
      <Text style={styles.rowLabel}>{label}</Text>
      <Text style={styles.rowValue}>{value}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  page: {
    backgroundColor: colors.background,
    padding: spacing.xl,
    paddingBottom: 96,
  },
  content: {
    width: "100%",
    maxWidth: 960,
    alignSelf: "center",
    gap: spacing.lg,
  },
  header: {
    gap: spacing.md,
    paddingTop: spacing.lg,
  },
  backButton: {
    alignSelf: "flex-start",
    paddingHorizontal: 0,
  },
  eyebrow: {
    color: colors.primary,
    fontSize: typography.caption,
    fontWeight: "900",
    textTransform: "uppercase",
  },
  title: {
    color: colors.text,
    fontSize: typography.title,
    fontWeight: "900",
    marginTop: spacing.xs,
  },
  subtitle: {
    color: colors.textMuted,
    fontSize: typography.body,
    marginTop: spacing.xs,
  },
  panel: {
    gap: spacing.md,
  },
  iconTitleRow: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
  },
  sectionTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  row: {
    minHeight: 40,
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    gap: spacing.md,
    borderTopWidth: 1,
    borderTopColor: colors.border,
    paddingTop: spacing.sm,
  },
  rowLabel: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  rowValue: {
    flex: 1,
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "900",
    textAlign: "right",
  },
  meta: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
  },
});
