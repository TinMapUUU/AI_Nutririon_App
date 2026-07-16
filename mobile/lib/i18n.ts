import * as Localization from "expo-localization";
import i18n from "i18next";
import { initReactI18next } from "react-i18next";

import authEn from "@/locales/en/auth.json";
import commonEn from "@/locales/en/common.json";
import diaryEn from "@/locales/en/diary.json";
import errorsEn from "@/locales/en/errors.json";
import paymentsEn from "@/locales/en/payments.json";
import profileEn from "@/locales/en/profile.json";
import recipesEn from "@/locales/en/recipes.json";
import settingsEn from "@/locales/en/settings.json";
import authVi from "@/locales/vi/auth.json";
import commonVi from "@/locales/vi/common.json";
import diaryVi from "@/locales/vi/diary.json";
import errorsVi from "@/locales/vi/errors.json";
import paymentsVi from "@/locales/vi/payments.json";
import profileVi from "@/locales/vi/profile.json";
import recipesVi from "@/locales/vi/recipes.json";
import settingsVi from "@/locales/vi/settings.json";
import { secureStorage } from "@/lib/storage";

export type AppLanguage = "vi" | "en";

export const LANGUAGE_STORAGE_KEY = "ai_nutrition.language";

export const supportedLanguages: Array<{ code: AppLanguage; flag: string; label: string }> = [
  { code: "vi", flag: "🇻🇳", label: "Tiếng Việt" },
  { code: "en", flag: "🇺🇸", label: "English" },
];

const resources = {
  vi: {
    auth: authVi,
    common: commonVi,
    diary: diaryVi,
    errors: errorsVi,
    payments: paymentsVi,
    profile: profileVi,
    recipes: recipesVi,
    settings: settingsVi,
  },
  en: {
    auth: authEn,
    common: commonEn,
    diary: diaryEn,
    errors: errorsEn,
    payments: paymentsEn,
    profile: profileEn,
    recipes: recipesEn,
    settings: settingsEn,
  },
} as const;

export function normalizeLanguage(value: string | null | undefined): AppLanguage | null {
  if (!value) {
    return null;
  }
  const normalized = value.toLowerCase().slice(0, 2);
  return normalized === "vi" || normalized === "en" ? normalized : null;
}

function getDeviceLanguageHint(): AppLanguage | null {
  const locale = Localization.getLocales()[0]?.languageCode;
  return normalizeLanguage(locale);
}

export async function loadSavedLanguage(): Promise<AppLanguage> {
  const savedLanguage = normalizeLanguage(await secureStorage.getItem(LANGUAGE_STORAGE_KEY));
  return savedLanguage ?? "vi";
}

export async function setAppLanguage(language: AppLanguage): Promise<void> {
  await i18n.changeLanguage(language);
  await secureStorage.setItem(LANGUAGE_STORAGE_KEY, language);
}

export function getCurrentAppLanguage(): AppLanguage {
  return normalizeLanguage(i18n.resolvedLanguage ?? i18n.language) ?? "vi";
}

let languageReadyPromise: Promise<AppLanguage> = Promise.resolve("vi");

if (!i18n.isInitialized) {
  void i18n.use(initReactI18next).init({
    compatibilityJSON: "v4",
    defaultNS: "common",
    fallbackLng: "vi",
    initAsync: false,
    interpolation: {
      escapeValue: false,
    },
    lng: "vi",
    ns: ["auth", "common", "diary", "errors", "payments", "profile", "recipes", "settings"],
    react: {
      useSuspense: false,
    },
    resources,
    supportedLngs: ["vi", "en"],
  });

  languageReadyPromise = loadSavedLanguage().then(async (language) => {
    const nextLanguage = language ?? getDeviceLanguageHint() ?? "vi";
    if (i18n.language !== nextLanguage) {
      await i18n.changeLanguage(nextLanguage);
    }
    return nextLanguage;
  }).catch(() => {
    if (i18n.language !== "vi") {
      void i18n.changeLanguage("vi");
    }
    return "vi";
  });
}

export function waitForI18nReady(): Promise<AppLanguage> {
  return languageReadyPromise;
}

export default i18n;
