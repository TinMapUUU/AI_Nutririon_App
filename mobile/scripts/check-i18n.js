const fs = require("fs");
const path = require("path");
const { TextDecoder } = require("util");

const rootDir = path.resolve(__dirname, "..");
const localeDir = path.join(rootDir, "locales");
const baseLanguage = "vi";
const targetLanguage = "en";
const strictUtf8Decoder = new TextDecoder("utf-8", { fatal: true });

function readTextStrict(filePath) {
  const buffer = fs.readFileSync(filePath);
  try {
    return strictUtf8Decoder.decode(buffer);
  } catch {
    throw new Error(`${path.relative(rootDir, filePath)} is not valid UTF-8`);
  }
}

function readJson(filePath) {
  return JSON.parse(readTextStrict(filePath));
}

function flattenKeys(value, prefix = "") {
  if (!value || typeof value !== "object" || Array.isArray(value)) {
    return prefix ? [prefix] : [];
  }

  return Object.entries(value).flatMap(([key, child]) => {
    const nextPrefix = prefix ? `${prefix}.${key}` : key;
    return flattenKeys(child, nextPrefix);
  });
}

function getNamespaces(language) {
  return fs
    .readdirSync(path.join(localeDir, language))
    .filter((fileName) => fileName.endsWith(".json"))
    .map((fileName) => path.basename(fileName, ".json"))
    .sort();
}

function getLanguages() {
  return fs
    .readdirSync(localeDir)
    .filter((entryName) => fs.statSync(path.join(localeDir, entryName)).isDirectory())
    .sort();
}

function hasSuspiciousQuestionMark(value) {
  return /\?{2,}/.test(value) || /\p{L}\?\p{L}/u.test(value) || /(^|\s)\?\s*\p{L}/u.test(value);
}

function findSuspiciousQuestionMarks(value, filePath, prefix = "") {
  if (typeof value === "string") {
    return hasSuspiciousQuestionMark(value)
      ? [`${path.relative(rootDir, filePath)} suspicious replacement "?": ${prefix}`]
      : [];
  }

  if (!value || typeof value !== "object") {
    return [];
  }

  if (Array.isArray(value)) {
    return value.flatMap((child, index) => findSuspiciousQuestionMarks(child, filePath, `${prefix}[${index}]`));
  }

  return Object.entries(value).flatMap(([key, child]) => {
    const nextPrefix = prefix ? `${prefix}.${key}` : key;
    return findSuspiciousQuestionMarks(child, filePath, nextPrefix);
  });
}

function validateLocaleFiles() {
  return getLanguages().flatMap((language) =>
    getNamespaces(language).flatMap((namespace) => {
      const filePath = path.join(localeDir, language, `${namespace}.json`);
      try {
        return findSuspiciousQuestionMarks(readJson(filePath), filePath);
      } catch (error) {
        return [error instanceof Error ? error.message : String(error)];
      }
    }),
  );
}

function compareKeySets(namespace) {
  const basePath = path.join(localeDir, baseLanguage, `${namespace}.json`);
  const targetPath = path.join(localeDir, targetLanguage, `${namespace}.json`);

  if (!fs.existsSync(targetPath)) {
    return [`${targetLanguage}/${namespace}.json is missing`];
  }

  const baseKeys = new Set(flattenKeys(readJson(basePath)));
  const targetKeys = new Set(flattenKeys(readJson(targetPath)));
  const missing = [...baseKeys].filter((key) => !targetKeys.has(key));
  const extra = [...targetKeys].filter((key) => !baseKeys.has(key));

  return [
    ...missing.map((key) => `${targetLanguage}/${namespace}.json missing key: ${key}`),
    ...extra.map((key) => `${targetLanguage}/${namespace}.json extra key: ${key}`),
  ];
}

const errors = [...validateLocaleFiles(), ...getNamespaces(baseLanguage).flatMap(compareKeySets)];

const paywallSource = readTextStrict(path.join(rootDir, "app", "paywall.tsx"));
const requiredPaywallKeys = [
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
  "paywall.lifetimeQuotaNote",
  "paywall.agreementPrefix",
  "paywall.agreementConnector",
  "paywall.terms",
  "paywall.privacy",
  "paywall.restore",
];
function getPath(value, dottedPath) {
  return dottedPath.split(".").reduce((current, segment) => current?.[segment], value);
}
const viPayments = readJson(path.join(localeDir, "vi", "payments.json"));
const enPayments = readJson(path.join(localeDir, "en", "payments.json"));
for (const key of requiredPaywallKeys) {
  for (const [language, resource] of [["vi", viPayments], ["en", enPayments]]) {
    const value = getPath(resource, key);
    if (typeof value !== "string" || value.trim() === "") {
      errors.push(`${language}/payments.json missing parsed key: ${key}`);
    }
  }
}

const requiredLocalizedKeys = {
  auth: [
    "login.forgotPassword",
    "emailVerification.title",
    "emailVerification.loginMessage",
    "emailVerification.resend",
    "forgotPassword.successMessage",
    "resetPassword.invalidLink",
    "resetPassword.submit",
  ],
  profile: [
    "usage.monthlyTitle",
    "usage.foodScan",
    "usage.recipeAi",
    "usage.remainingFormat",
    "usage.renewsOn",
    "usage.loadError",
    "usage.retry",
    "dashboard.monthlyPremium",
    "dashboard.annualPremium",
    "dashboard.subscriptionUnavailable",
    "dashboard.retry",
  ],
  recipes: [
    "quotaExhausted.title",
    "quotaExhausted.features.nutrition_scan",
    "quotaExhausted.features.recipe_ai",
    "quotaExhausted.freeDescription",
    "quotaExhausted.premiumDescription",
    "quotaExhausted.remaining",
    "quotaExhausted.resetsOn",
    "quotaExhausted.manualHint",
    "quotaExhausted.viewPremium",
  ],
};

for (const [namespace, keys] of Object.entries(requiredLocalizedKeys)) {
  for (const language of ["vi", "en"]) {
    const resource = readJson(path.join(localeDir, language, `${namespace}.json`));
    for (const key of keys) {
      const value = getPath(resource, key);
      if (typeof value !== "string" || value.trim() === "") {
        errors.push(`${language}/${namespace}.json missing parsed key: ${key}`);
      }
    }
  }
}
const staticPaymentKeys = [...paywallSource.matchAll(/t\("([^"]+)"/g)]
  .map((match) => match[1])
  .filter((key) => key.startsWith("paywall."));
for (const key of new Set(staticPaymentKeys)) {
  for (const [language, resource] of [["vi", viPayments], ["en", enPayments]]) {
    const value = getPath(resource, key);
    if (typeof value !== "string" || value.trim() === "") {
      errors.push(`${language}/payments.json missing static component key: ${key}`);
    }
  }
}

for (const forbidden of [
  "800 AI",
  "800 Recipe AI",
  "800 điểm",
  "800 credits",
  "scans/day",
  "lượt quét/ngày",
  "Unlimited AI",
  "AI không giới hạn",
]) {
  if (paywallSource.includes(forbidden)) {
    errors.push(`app/paywall.tsx contains inaccurate quota copy: ${forbidden}`);
  }
}

if (paywallSource.includes("Content unavailable")) {
  errors.push("app/paywall.tsx contains the generic missing-content fallback");
}

for (const benefitId of ["adFree", "foodScan", "recipeAi", "advancedDiary"]) {
  if (!paywallSource.includes(`"${benefitId}"`)) {
    errors.push(`app/paywall.tsx missing stable benefit id: ${benefitId}`);
  }
}
for (const oldKey of ["paywall.benefits.", "paywall.benefitsTitles.", "paywall.additionalDetailsTitle"]) {
  if (paywallSource.includes(oldKey)) {
    errors.push(`app/paywall.tsx contains obsolete translation path: ${oldKey}`);
  }
}
if (paywallSource.includes("key={benefit}") || paywallSource.includes("key={detail}")) {
  errors.push("app/paywall.tsx uses translated benefit/detail text as a React key");
}

if (errors.length > 0) {
  console.error("i18n key check failed:");
  for (const error of errors) {
    console.error(`- ${error}`);
  }
  process.exit(1);
}

console.log("i18n key check passed.");
