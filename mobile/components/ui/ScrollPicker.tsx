import { useEffect, useState } from "react";
import { Platform, Pressable, ScrollView, StyleSheet, Text, TextInput, View } from "react-native";

import { colors, radius, spacing, typography } from "@/constants/theme";

type ScrollPickerProps = {
  label: string;
  value: number;
  min: number;
  max: number;
  step?: number;
  suffix?: string;
  onChange: (value: number) => void;
};

export function ScrollPicker({
  label,
  value,
  min,
  max,
  step = 1,
  suffix,
  onChange,
}: ScrollPickerProps) {
  const [draftValue, setDraftValue] = useState(String(value));

  useEffect(() => {
    setDraftValue(String(value));
  }, [value]);

  const values = [];
  for (let next = min; next <= max; next += step) {
    values.push(next);
  }

  function commitValue() {
    const parsed = Number(draftValue.replace(",", "."));
    if (!Number.isFinite(parsed)) {
      setDraftValue(String(value));
      return;
    }
    const nextValue = clamp(Math.round(parsed), min, max);
    setDraftValue(String(nextValue));
    onChange(nextValue);
  }

  return (
    <View style={styles.container}>
      <Text style={styles.label}>{label}</Text>
      {Platform.OS === "web" ? (
        <TextInput
          keyboardType="numeric"
          onBlur={commitValue}
          onChangeText={setDraftValue}
          onSubmitEditing={commitValue}
          value={draftValue}
          style={styles.input}
        />
      ) : (
        <ScrollView
          contentContainerStyle={styles.scrollContent}
          nestedScrollEnabled
          showsVerticalScrollIndicator={false}
          style={styles.scroll}
        >
          {values.map((item) => {
            const isSelected = item === value;
            return (
              <Pressable
                accessibilityRole="button"
                key={item}
                onPress={() => onChange(item)}
                style={[styles.option, isSelected ? styles.optionActive : null]}
              >
                <Text style={[styles.optionText, isSelected ? styles.optionTextActive : null]}>
                  {item}
                  {suffix ? ` ${suffix}` : ""}
                </Text>
              </Pressable>
            );
          })}
        </ScrollView>
      )}
    </View>
  );
}

function clamp(value: number, min: number, max: number): number {
  return Math.min(Math.max(value, min), max);
}

const styles = StyleSheet.create({
  container: {
    gap: spacing.xs,
  },
  label: {
    color: colors.text,
    fontSize: typography.caption,
    fontWeight: "700",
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
  scroll: {
    maxHeight: 144,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
  },
  scrollContent: {
    padding: spacing.xs,
    gap: spacing.xs,
  },
  option: {
    minHeight: 40,
    borderRadius: radius.sm,
    alignItems: "center",
    justifyContent: "center",
  },
  optionActive: {
    backgroundColor: colors.primaryCTA,
  },
  optionText: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "800",
  },
  optionTextActive: {
    color: colors.ctaText,
  },
});
