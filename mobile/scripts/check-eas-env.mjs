import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const scriptDirectory = path.dirname(fileURLToPath(import.meta.url));
const mobileRoot = path.resolve(scriptDirectory, "..");
const easJsonPath = path.join(mobileRoot, "eas.json");

export function validateEasConfig(rawJsonOrConfig) {
  let easConfig;
  let rawText;

  if (typeof rawJsonOrConfig === "string") {
    rawText = rawJsonOrConfig;
    try {
      easConfig = JSON.parse(rawText);
    } catch (err) {
      throw new Error(`Failed to parse eas.json: ${err.message}`);
    }
  } else if (rawJsonOrConfig && typeof rawJsonOrConfig === "object") {
    easConfig = rawJsonOrConfig;
    rawText = JSON.stringify(rawJsonOrConfig);
  } else {
    throw new Error("Invalid eas configuration input.");
  }

  // 1. Secret leak checks across all profiles in eas.json
  const forbiddenPatterns = [
    { pattern: /service_role/i, name: "service_role key" },
    { pattern: /client_secret/i, name: "client_secret" },
    { pattern: /BEGIN (?:RSA )?PRIVATE KEY/i, name: "private key" },
  ];
  for (const { pattern, name } of forbiddenPatterns) {
    if (pattern.test(rawText)) {
      throw new Error(`eas.json contains forbidden secret marker: ${name}`);
    }
  }

  const build = easConfig.build;
  if (!build) {
    throw new Error("eas.json is missing 'build' configuration.");
  }

  const preview = build.preview;
  if (!preview || !preview.env) {
    throw new Error("eas.json is missing 'build.preview.env' configuration.");
  }

  const production = build.production;
  if (!production || !production.env) {
    throw new Error("eas.json is missing 'build.production.env' configuration.");
  }

  const requiredMandatoryVars = [
    "EXPO_PUBLIC_API_URL_PUBLIC",
    "EXPO_PUBLIC_SUPABASE_URL",
    "EXPO_PUBLIC_SUPABASE_ANON_KEY",
    "EXPO_PUBLIC_GOOGLE_WEB_CLIENT_ID",
    "EXPO_PUBLIC_GOOGLE_SIGNIN_MODE",
    "EXPO_PUBLIC_REVENUECAT_MONTHLY_PRODUCT_ALIASES",
    "EXPO_PUBLIC_REVENUECAT_ANNUAL_PRODUCT_ALIASES",
    "EXPO_PUBLIC_REVENUECAT_LIFETIME_PRODUCT_ALIASES",
    "EXPO_PUBLIC_TERMS_OF_USE_URL",
    "EXPO_PUBLIC_PRIVACY_POLICY_URL",
    "EXPO_PUBLIC_ENABLE_IN_APP_UPDATE_CHECK",
    "EXPO_PUBLIC_ADS_ENABLED",
  ];

  // 1. Verify mandatory variables exist in both preview and production
  for (const envName of ["preview", "production"]) {
    const envObj = build[envName].env;
    for (const key of requiredMandatoryVars) {
      const val = envObj[key];
      if (typeof val !== "string" || val.trim().length === 0) {
        throw new Error(`Profile '${envName}' is missing mandatory env var '${key}' or value is empty.`);
      }
    }

    if (!envObj.EXPO_PUBLIC_API_URL_PUBLIC.startsWith("https://")) {
      throw new Error(`Profile '${envName}': EXPO_PUBLIC_API_URL_PUBLIC must start with https://`);
    }
    if (!envObj.EXPO_PUBLIC_SUPABASE_URL.startsWith("https://")) {
      throw new Error(`Profile '${envName}': EXPO_PUBLIC_SUPABASE_URL must start with https://`);
    }
    if (!envObj.EXPO_PUBLIC_TERMS_OF_USE_URL.startsWith("https://")) {
      throw new Error(`Profile '${envName}': EXPO_PUBLIC_TERMS_OF_USE_URL must start with https://`);
    }
    if (!envObj.EXPO_PUBLIC_PRIVACY_POLICY_URL.startsWith("https://")) {
      throw new Error(`Profile '${envName}': EXPO_PUBLIC_PRIVACY_POLICY_URL must start with https://`);
    }
    if (!envObj.EXPO_PUBLIC_GOOGLE_WEB_CLIENT_ID.includes(".apps.googleusercontent.com")) {
      throw new Error(`Profile '${envName}': EXPO_PUBLIC_GOOGLE_WEB_CLIENT_ID does not look like a valid Google OAuth Client ID.`);
    }
    if (envObj.EXPO_PUBLIC_GOOGLE_SIGNIN_MODE !== "native" && envObj.EXPO_PUBLIC_GOOGLE_SIGNIN_MODE !== "web_fallback") {
      throw new Error(`Profile '${envName}': EXPO_PUBLIC_GOOGLE_SIGNIN_MODE must be 'native' or 'web_fallback'.`);
    }
    if (envObj.EXPO_PUBLIC_ENABLE_IN_APP_UPDATE_CHECK !== "true" && envObj.EXPO_PUBLIC_ENABLE_IN_APP_UPDATE_CHECK !== "false") {
      throw new Error(`Profile '${envName}': EXPO_PUBLIC_ENABLE_IN_APP_UPDATE_CHECK must be 'true' or 'false'.`);
    }
  }

  // 2. Ensure all non-ad variables present in preview.env exist in production.env
  const ALLOWED_PREVIEW_ONLY = new Set([
    "EXPO_PUBLIC_ADMOB_BANNER_ID",
    "EXPO_PUBLIC_ADMOB_INTERSTITIAL_ID",
  ]);
  for (const key of Object.keys(preview.env)) {
    if (!ALLOWED_PREVIEW_ONLY.has(key) && !(key in production.env)) {
      throw new Error(
        `Profile 'production' is missing env var '${key}' present in 'preview'. Production must contain all non-test variables.`
      );
    }
  }

  // 3. Profile-specific checks: preview
  if (preview.env.EXPO_PUBLIC_ADS_ENABLED !== "true") {
    throw new Error(`Profile 'preview': EXPO_PUBLIC_ADS_ENABLED must be 'true' for preview builds.`);
  }
  if (!preview.env.EXPO_PUBLIC_ADMOB_BANNER_ID || !preview.env.EXPO_PUBLIC_ADMOB_BANNER_ID.trim()) {
    throw new Error(`Profile 'preview': EXPO_PUBLIC_ADMOB_BANNER_ID is required.`);
  }
  if (!preview.env.EXPO_PUBLIC_ADMOB_INTERSTITIAL_ID || !preview.env.EXPO_PUBLIC_ADMOB_INTERSTITIAL_ID.trim()) {
    throw new Error(`Profile 'preview': EXPO_PUBLIC_ADMOB_INTERSTITIAL_ID is required.`);
  }

  // 4. Profile-specific checks: production
  if (production.env.EXPO_PUBLIC_ADS_ENABLED === "true") {
    throw new Error(`Profile 'production': EXPO_PUBLIC_ADS_ENABLED must NOT be 'true'. Ads must remain off until production ad approval.`);
  }
  if (production.env.EXPO_PUBLIC_ADS_ENABLED !== "false") {
    throw new Error(`Profile 'production': EXPO_PUBLIC_ADS_ENABLED must be explicitly 'false'.`);
  }

  const GOOGLE_TEST_ADMOB_PREFIX = "ca-app-pub-3940256099942544";
  for (const [key, value] of Object.entries(production.env)) {
    if (typeof value === "string" && value.includes(GOOGLE_TEST_ADMOB_PREFIX)) {
      throw new Error(
        `Profile 'production': Env var '${key}' contains Google test AdMob identifier '${GOOGLE_TEST_ADMOB_PREFIX}'. Production builds must not contain Google test ad IDs.`
      );
    }
  }

  return true;
}

export function validateEasEnv(customPath) {
  const targetPath = customPath || easJsonPath;
  if (!fs.existsSync(targetPath)) {
    throw new Error(`eas.json not found at: ${targetPath}`);
  }

  const raw = fs.readFileSync(targetPath, "utf8");
  return validateEasConfig(raw);
}

// Execute if run directly
const isDirectExecution = process.argv[1] && path.resolve(process.argv[1]) === path.resolve(fileURLToPath(import.meta.url));
if (isDirectExecution) {
  try {
    validateEasEnv();
    console.log("EAS environment configuration check passed.");
  } catch (err) {
    console.error(`EAS environment check failed: ${err.message}`);
    process.exit(1);
  }
}
