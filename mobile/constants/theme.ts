import {
  Appearance,
  DynamicColorIOS,
  Platform,
  PlatformColor,
} from "react-native";
import Constants from "expo-constants";

const THEME_RESOURCE_VERSION_CODE = 2;

export const hasBundledThemeResources =
  Platform.OS !== "android"
  || (Constants.platform?.android?.versionCode ?? 0) >= THEME_RESOURCE_VERSION_CODE;

const androidResourceFallbacks = {
  theme_background: "@color/splashscreen_background",
  theme_surface: "@android:color/white",
  theme_border: "@android:color/darker_gray",
  theme_text_primary: "@android:color/black",
  theme_text_secondary: "@android:color/darker_gray",
  theme_primary: "@color/colorPrimary",
  theme_primary_cta: "@color/colorPrimary",
  theme_primary_soft: "@android:color/white",
  theme_coral: "@android:color/holo_orange_dark",
  theme_lavender: "@android:color/darker_gray",
  theme_error: "@android:color/holo_red_dark",
  theme_success: "@color/colorPrimary",
  theme_warning_background: "@android:color/holo_orange_light",
  theme_warning_text: "@android:color/black",
  theme_protein: "@android:color/holo_blue_dark",
  theme_carbs: "@android:color/holo_orange_dark",
  theme_fat: "@android:color/holo_orange_dark",
  theme_cta_text: "@android:color/white",
  theme_lavender_text: "@android:color/black",
} as const;

function adaptiveColor(resource: string, light: string, dark: string): string {
  if (Platform.OS === "ios") {
    return DynamicColorIOS({ light, dark }) as unknown as string;
  }

  if (Platform.OS === "android") {
    if (!hasBundledThemeResources) {
      return Appearance.getColorScheme() === "dark" ? dark : light;
    }

    const fallback = androidResourceFallbacks[resource as keyof typeof androidResourceFallbacks];
    if (!fallback) {
      return light;
    }
    return PlatformColor(`@color/${resource}`, fallback) as unknown as string;
  }

  if (Platform.OS === "web") {
    return `light-dark(${light}, ${dark})`;
  }

  return light;
}

export const palette = {
  light: {
    background: "#FAF7F5",
    surface: "#FFFFFF",
    border: "#DCE8E5",
    textPrimary: "#152625",
    textSecondary: "#556663",
    primary: "#0E8A82",
    primaryCTA: "#08615C",
    primarySoft: "#D6F2EF",
    coral: "#FF6F59",
    lavender: "#B8A4D4",
    error: "#C4362B",
    success: "#2F9E6E",
    warningBackground: "#F0A63E",
    warningText: "#8F5C16",
    protein: "#5C7C99",
    carbs: "#FF6F59",
    fat: "#B98B3E",
    ctaText: "#FFFFFF",
  },
  dark: {
    background: "#0F1719",
    surface: "#161F21",
    border: "#223033",
    textPrimary: "#EBF1F2",
    textSecondary: "#9FAFB3",
    primary: "#3FB7BB",
    primaryCTA: "#3FB7BB",
    primarySoft: "#223033",
    coral: "#FF8A73",
    lavender: "#CBB8E8",
    error: "#E2685C",
    success: "#3FB7BB",
    warningBackground: "#4A3417",
    warningText: "#F4C572",
    protein: "#5C7C99",
    carbs: "#FF8A73",
    fat: "#B98B3E",
    ctaText: "#0F1719",
  },
} as const;

export const colors = {
  background: adaptiveColor("theme_background", palette.light.background, palette.dark.background),
  surface: adaptiveColor("theme_surface", palette.light.surface, palette.dark.surface),
  surfaceMuted: adaptiveColor("theme_primary_soft", palette.light.primarySoft, palette.dark.primarySoft),
  primarySoft: adaptiveColor("theme_primary_soft", palette.light.primarySoft, palette.dark.primarySoft),
  primary: adaptiveColor("theme_primary", palette.light.primary, palette.dark.primary),
  primaryCTA: adaptiveColor("theme_primary_cta", palette.light.primaryCTA, palette.dark.primaryCTA),
  primaryDark: adaptiveColor("theme_primary_cta", palette.light.primaryCTA, palette.dark.primaryCTA),
  accent: adaptiveColor("theme_coral", palette.light.coral, palette.dark.coral),
  accentLavender: adaptiveColor("theme_lavender", palette.light.lavender, palette.dark.lavender),
  danger: adaptiveColor("theme_error", palette.light.error, palette.dark.error),
  error: adaptiveColor("theme_error", palette.light.error, palette.dark.error),
  success: adaptiveColor("theme_success", palette.light.success, palette.dark.success),
  warningBackground: adaptiveColor(
    "theme_warning_background",
    palette.light.warningBackground,
    palette.dark.warningBackground,
  ),
  warningText: adaptiveColor("theme_warning_text", palette.light.warningText, palette.dark.warningText),
  text: adaptiveColor("theme_text_primary", palette.light.textPrimary, palette.dark.textPrimary),
  textPrimary: adaptiveColor("theme_text_primary", palette.light.textPrimary, palette.dark.textPrimary),
  textMuted: adaptiveColor("theme_text_secondary", palette.light.textSecondary, palette.dark.textSecondary),
  textSecondary: adaptiveColor("theme_text_secondary", palette.light.textSecondary, palette.dark.textSecondary),
  border: adaptiveColor("theme_border", palette.light.border, palette.dark.border),
  protein: adaptiveColor("theme_protein", palette.light.protein, palette.dark.protein),
  carbs: adaptiveColor("theme_carbs", palette.light.carbs, palette.dark.carbs),
  fat: adaptiveColor("theme_fat", palette.light.fat, palette.dark.fat),
  ctaText: adaptiveColor("theme_cta_text", palette.light.ctaText, palette.dark.ctaText),
  lavenderText: adaptiveColor("theme_lavender_text", palette.light.textPrimary, palette.dark.background),
} as const;

export const spacing = {
  xs: 4,
  sm: 8,
  md: 12,
  lg: 16,
  xl: 24,
  xxl: 32,
} as const;

export const radius = {
  sm: 10,
  md: 14,
  lg: 18,
  xl: 24,
  pill: 999,
} as const;

export const typography = {
  display: 30,
  title: 26,
  heading: 22,
  subheading: 18,
  body: 15,
  bodySmall: 13,
  label: 13,
  caption: 12,
  legal: 11,
} as const;

export const lineHeights = {
  display: 38,
  title: 34,
  heading: 28,
  subheading: 24,
  body: 22,
  bodySmall: 19,
  label: 18,
  caption: 18,
  legal: 16,
} as const;

export const textStyles = {
  display: { fontSize: typography.display, lineHeight: lineHeights.display },
  title: { fontSize: typography.title, lineHeight: lineHeights.title },
  heading: { fontSize: typography.heading, lineHeight: lineHeights.heading },
  subheading: { fontSize: typography.subheading, lineHeight: lineHeights.subheading },
  body: { fontSize: typography.body, lineHeight: lineHeights.body },
  bodySmall: { fontSize: typography.bodySmall, lineHeight: lineHeights.bodySmall },
  label: { fontSize: typography.label, lineHeight: lineHeights.label },
  caption: { fontSize: typography.caption, lineHeight: lineHeights.caption },
  legal: { fontSize: typography.legal, lineHeight: lineHeights.legal },
} as const;
