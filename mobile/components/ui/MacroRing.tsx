import { StyleSheet, Text, View } from "react-native";
import { useTranslation } from "react-i18next";
import Svg, { Circle } from "react-native-svg";

import { colors, typography } from "@/constants/theme";

type MacroRingProps = {
  calories: number;
  goal: number;
  size?: number;
};

export function MacroRing({ calories, goal, size = 184 }: MacroRingProps) {
  const { t } = useTranslation("common");
  const strokeWidth = 14;
  const radius = (size - strokeWidth) / 2;
  const circumference = 2 * Math.PI * radius;
  const progress = goal > 0 ? Math.min(calories / goal, 1) : 0;
  const offset = circumference * (1 - progress);

  return (
    <View style={[styles.container, { width: size, height: size }]}>
      <Svg width={size} height={size}>
        <Circle
          cx={size / 2}
          cy={size / 2}
          r={radius}
          stroke={colors.surfaceMuted}
          strokeWidth={strokeWidth}
          fill="transparent"
        />
        <Circle
          cx={size / 2}
          cy={size / 2}
          r={radius}
          stroke={colors.primary}
          strokeWidth={strokeWidth}
          fill="transparent"
          strokeDasharray={`${circumference} ${circumference}`}
          strokeDashoffset={offset}
          strokeLinecap="round"
          rotation="-90"
          origin={`${size / 2}, ${size / 2}`}
        />
      </Svg>
      <View style={styles.center}>
        <Text style={styles.calories}>{Math.round(calories)}</Text>
        <Text style={styles.caption}>
          / {Math.round(goal)} {t("units.kcal")}
        </Text>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    alignItems: "center",
    justifyContent: "center",
  },
  center: {
    position: "absolute",
    alignItems: "center",
  },
  calories: {
    color: colors.text,
    fontSize: 34,
    fontWeight: "800",
  },
  caption: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "600",
  },
});
