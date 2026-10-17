import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

import { validateEasEnv } from "../scripts/check-eas-env.mjs";

const scriptDirectory = path.dirname(fileURLToPath(import.meta.url));
const mobileRoot = path.resolve(scriptDirectory, "..");
const easJsonPath = path.join(mobileRoot, "eas.json");

test("eas.json exists and passes all production and preview environment contract checks", () => {
  assert.equal(validateEasEnv(), true);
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
