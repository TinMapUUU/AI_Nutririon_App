/**
 * Pure locale normalization helper for authentication and email metadata.
 * Rule: any string starting with "vi" -> "vi", all other values (including empty, null, undefined) -> "en".
 */
export function normalizeAuthLocale(value?: string | null): "vi" | "en" {
  if (typeof value === "string" && value.trim().toLowerCase().startsWith("vi")) {
    return "vi";
  }
  return "en";
}

export function getDeviceLocale(): string {
  try {
    // Dynamic import/require so unit tests in Node environment without native bridge run cleanly
    const Localization = require("expo-localization");
    const locales = Localization.getLocales?.();
    if (Array.isArray(locales) && locales.length > 0) {
      return locales[0]?.languageTag || locales[0]?.languageCode || "";
    }
  } catch {
    // Fallback if native module is not present
  }
  return "";
}

export function getDeviceAuthLocale(fallbackAppLocale?: string): "vi" | "en" {
  const deviceLocale = getDeviceLocale();
  if (deviceLocale) {
    return normalizeAuthLocale(deviceLocale);
  }
  if (fallbackAppLocale) {
    return normalizeAuthLocale(fallbackAppLocale);
  }
  try {
    const { getCurrentAppLanguage } = require("./i18n.ts");
    return normalizeAuthLocale(getCurrentAppLanguage());
  } catch {
    return "vi";
  }
}
