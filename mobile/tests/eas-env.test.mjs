import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

import { validateEasConfig, validateEasEnv } from "../scripts/check-eas-env.mjs";
import { validateEasEnv as validateEasEnvUnderscore } from "../scripts/check_eas_env.mjs";

const scriptDirectory = path.dirname(fileURLToPath(import.meta.url));
const mobileRoot = path.resolve(scriptDirectory, "..");
const easJsonPath = path.join(mobileRoot, "eas.json");

test("eas.json exists and passes all production and preview environment contract checks", () => {
  assert.equal(validateEasEnv(), true);
  assert.equal(validateEasEnvUnderscore(), true);
});

test("eas.json preview profile contains all required preview env vars", () => {
  const easConfig = JSON.parse(fs.readFileSync(easJsonPath, "utf8"));
  const previewEnv = easConfig.build.preview.env;

  assert.equal(previewEnv.EXPO_PUBLIC_ADS_ENABLED, "true");
  assert.equal(
    previewEnv.EXPO_PUBLIC_GOOGLE_WEB_CLIENT_ID,
    "408379263875-m0254h1ml7ttb93gbqe8vpms62obeqdi.apps.googleusercontent.com"
  );
  assert.equal(previewEnv.EXPO_PUBLIC_GOOGLE_SIGNIN_MODE, "native");
  assert.equal(previewEnv.EXPO_PUBLIC_ENABLE_IN_APP_UPDATE_CHECK, "true");
  assert.equal(
    previewEnv.EXPO_PUBLIC_ADMOB_BANNER_ID,
    "ca-app-pub-3940256099942544/9214589741"
  );
  assert.equal(
    previewEnv.EXPO_PUBLIC_ADMOB_INTERSTITIAL_ID,
    "ca-app-pub-3940256099942544/1033173712"
  );
});

test("eas.json production profile keeps ads disabled and contains NO Google test ad IDs", () => {
  const easConfig = JSON.parse(fs.readFileSync(easJsonPath, "utf8"));
  const prodEnv = easConfig.build.production.env;

  assert.equal(prodEnv.EXPO_PUBLIC_ADS_ENABLED, "false");
  assert.equal(prodEnv.EXPO_PUBLIC_GOOGLE_SIGNIN_MODE, "native");
  assert.equal(prodEnv.EXPO_PUBLIC_ENABLE_IN_APP_UPDATE_CHECK, "true");
  assert.equal(
    prodEnv.EXPO_PUBLIC_GOOGLE_WEB_CLIENT_ID,
    "408379263875-m0254h1ml7ttb93gbqe8vpms62obeqdi.apps.googleusercontent.com"
  );

  // Assert NO Google test ad IDs appear in production
  const serialized = JSON.stringify(prodEnv);
  assert.equal(serialized.includes("ca-app-pub-3940256099942544"), false);
});

test("eas.json does not leak server-side secrets or private keys", () => {
  const raw = fs.readFileSync(easJsonPath, "utf8");
  assert.doesNotMatch(raw, /service_role/i);
  assert.doesNotMatch(raw, /client_secret/i);
  assert.doesNotMatch(raw, /BEGIN (?:RSA )?PRIVATE KEY/i);
});

test("validateEasConfig rejects production with EXPO_PUBLIC_ADS_ENABLED = 'true'", () => {
  const validConfig = JSON.parse(fs.readFileSync(easJsonPath, "utf8"));
  const invalidConfig = structuredClone(validConfig);
  invalidConfig.build.production.env.EXPO_PUBLIC_ADS_ENABLED = "true";

  assert.throws(
    () => validateEasConfig(invalidConfig),
    /EXPO_PUBLIC_ADS_ENABLED must NOT be 'true'/
  );
});

test("validateEasConfig rejects production containing Google test AdMob IDs", () => {
  const validConfig = JSON.parse(fs.readFileSync(easJsonPath, "utf8"));
  const invalidConfig = structuredClone(validConfig);
  invalidConfig.build.production.env.EXPO_PUBLIC_ADMOB_BANNER_ID = "ca-app-pub-3940256099942544/9214589741";

  assert.throws(
    () => validateEasConfig(invalidConfig),
    /contains Google test AdMob identifier/
  );
});

test("validateEasConfig rejects production if missing a non-ad env var present in preview", () => {
  const validConfig = JSON.parse(fs.readFileSync(easJsonPath, "utf8"));
  const invalidConfig = structuredClone(validConfig);
  delete invalidConfig.build.production.env.EXPO_PUBLIC_ENABLE_IN_APP_UPDATE_CHECK;

  assert.throws(
    () => validateEasConfig(invalidConfig),
    /Profile 'production' is missing (mandatory )?env var/
  );
});

test("validateEasConfig rejects configuration containing leaked secrets", () => {
  const validConfig = JSON.parse(fs.readFileSync(easJsonPath, "utf8"));
  
  const leakedServiceRole = structuredClone(validConfig);
  leakedServiceRole.build.preview.env.EXPO_PUBLIC_TEST_KEY = "service_role_secret_xyz";
  assert.throws(
    () => validateEasConfig(leakedServiceRole),
    /contains forbidden secret marker: service_role key/
  );

  const leakedClientSecret = structuredClone(validConfig);
  leakedClientSecret.build.production.env.EXPO_PUBLIC_TEST_KEY = "client_secret_xyz";
  assert.throws(
    () => validateEasConfig(leakedClientSecret),
    /contains forbidden secret marker: client_secret/
  );
});
