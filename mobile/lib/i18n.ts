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

export type AppLanguage = string;

export const LANGUAGE_STORAGE_KEY = "ai_nutrition.language";

export const supportedLanguages: Array<{ code: AppLanguage; flag: string; label: string; bundled: boolean }> = [
  { code: "vi", flag: "\uD83C\uDDFB\uD83C\uDDF3", label: "Ti\u1ebfng Vi\u1ec7t", bundled: true },
  { code: "en", flag: "\uD83C\uDDFA\uD83C\uDDF8", label: "English", bundled: true },
];

const namespaces = ["auth", "common", "diary", "errors", "payments", "profile", "recipes", "settings"];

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

const criticalPaywallPaths = [
  "paywall.featureSection.title",
  "paywall.featureSection.features.adFree.title",
  "paywall.featureSection.features.foodScan.title",
  "paywall.featureSection.features.recipeAi.title",
  "paywall.featureSection.features.advancedDiary.title",
  "paywall.monthlyAiAllowance",
  "paywall.foodScansPerMonth",
  "paywall.recipeUsesPerMonth",
  "paywall.currentPlanBadge",
  "paywall.currentPlan",
  "paywall.activePlanMessage",
  "paywall.manageSubscriptionHint",
  "paywall.managePlan",
  "paywall.verifyingPlanMessage",
  "paywall.retryVerification",
  "paywall.syncingPlan",
] as const;

export function validatePaywallResources(language: AppLanguage): boolean {
  const missing = criticalPaywallPaths.filter((key) => {
    const value = i18n.getResource(language, "payments", key);
    return typeof value !== "string" || value.trim() === "";
  });
  if (missing.length > 0 && __DEV__) {
    console.error(`[i18n] Missing paywall resources for ${language}: ${missing.join(", ")}`);
  }
  return missing.length === 0;
}

export function normalizeLanguage(value: string | null | undefined): AppLanguage | null {
  if (!value) {
    return null;
  }

  const normalized = value.toLowerCase().trim().split(",")[0]?.split(";")[0]?.split("-")[0];
  return normalized && /^[a-z]{2}$/.test(normalized) ? normalized : null;
}

function getDeviceLanguageHint(): AppLanguage | null {
  const locale = Localization.getLocales()[0]?.languageCode;
  return normalizeLanguage(locale);
}

export async function loadSavedLanguage(): Promise<AppLanguage | null> {
  return normalizeLanguage(await secureStorage.getItem(LANGUAGE_STORAGE_KEY));
}

export async function setAppLanguage(language: AppLanguage): Promise<void> {
  await i18n.changeLanguage(language);
  await secureStorage.setItem(LANGUAGE_STORAGE_KEY, language);
}

export function applyRemoteTranslations(locale: string, translations: Record<string, unknown>): void {
  const normalized = normalizeLanguage(locale);
  if (!normalized) {
    return;
  }

  for (const namespace of namespaces) {
    const bundle = translations[namespace];
    if (bundle && typeof bundle === "object" && !Array.isArray(bundle)) {
      i18n.addResourceBundle(normalized, namespace, bundle, true, true);
    }
  }
}

export function getCurrentAppLanguage(): AppLanguage {
  return normalizeLanguage(i18n.resolvedLanguage ?? i18n.language) ?? "vi";
}

let languageReadyPromise: Promise<AppLanguage> = Promise.resolve("vi");

if (!i18n.isInitialized) {
  void i18n.use(initReactI18next).init({
    compatibilityJSON: "v4",
    defaultNS: "common",
    fallbackLng: "en",
    initAsync: false,
    interpolation: {
      escapeValue: false,
    },
    missingKeyHandler: (_languages, namespace, key) => {
      if (__DEV__) {
        console.warn(`[i18n] Missing translation: ${namespace}:${key}`);
      }
    },
    parseMissingKeyHandler: () => "—",
    returnEmptyString: false,
    returnNull: false,
    saveMissing: __DEV__,
    lng: "vi",
    ns: namespaces,
    react: {
      useSuspense: false,
    },
    resources,
    supportedLngs: false,
  });

  if (__DEV__) {
    validatePaywallResources("vi");
    validatePaywallResources("en");
  }

  languageReadyPromise = loadSavedLanguage()
    .then(async (language) => {
      const nextLanguage = language ?? getDeviceLanguageHint() ?? "vi";
      if (i18n.language !== nextLanguage) {
        await i18n.changeLanguage(nextLanguage);
      }
      return nextLanguage;
    })
    .catch(() => {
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
