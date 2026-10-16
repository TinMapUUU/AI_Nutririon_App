import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

import { getDeviceAuthLocale, normalizeAuthLocale } from "../lib/locale-helper.ts";

test("normalizeAuthLocale correctly maps vi variants to 'vi' and all other locales to 'en'", () => {
  assert.equal(normalizeAuthLocale("vi"), "vi");
  assert.equal(normalizeAuthLocale("vi-VN"), "vi");
  assert.equal(normalizeAuthLocale("VI"), "vi");
  assert.equal(normalizeAuthLocale("vi_vn"), "vi");

  assert.equal(normalizeAuthLocale("en"), "en");
  assert.equal(normalizeAuthLocale("en-US"), "en");
  assert.equal(normalizeAuthLocale("fr"), "en");
  assert.equal(normalizeAuthLocale("ja-JP"), "en");

  assert.equal(normalizeAuthLocale(""), "en");
  assert.equal(normalizeAuthLocale(null), "en");
  assert.equal(normalizeAuthLocale(undefined), "en");
});

test("getDeviceAuthLocale falls back to caller-provided app locale, and strictly to 'en' when absent", () => {
  assert.equal(getDeviceAuthLocale("vi"), "vi");
  assert.equal(getDeviceAuthLocale("en"), "en");
  assert.equal(getDeviceAuthLocale("vi-VN"), "vi");
  assert.equal(getDeviceAuthLocale(""), "en"); // No device locale and no fallback -> strict default "en"
  assert.equal(getDeviceAuthLocale(), "en");
});

test("signUp passes both name and full_name and device locale in user_metadata options.data", async () => {
  const source = await readFile(
    new URL("../stores/authStore.ts", import.meta.url),
    "utf8",
  );

  const signUpBlock = source.slice(
    source.indexOf("signUp: async"),
    source.indexOf("resendSignUpConfirmation: async"),
  );

  assert.match(signUpBlock, /currentLocale = getDeviceAuthLocale\(getCurrentAppLanguage\(\)\)/);
  assert.match(signUpBlock, /name:\s*name\.trim\(\)/);
  assert.match(signUpBlock, /full_name:\s*name\.trim\(\)/);
  assert.match(signUpBlock, /locale:\s*currentLocale/);
});

test("setLocale updates Supabase user_metadata with the new locale when authenticated", async () => {
  const source = await readFile(
    new URL("../stores/authStore.ts", import.meta.url),
    "utf8",
  );

  const setLocaleStart = source.indexOf("setLocale: async");
  const setLocaleBlock = source.slice(
    setLocaleStart,
    source.indexOf("clearError:", setLocaleStart),
  );

  assert.match(setLocaleBlock, /normalizedLocale = normalizeAuthLocale\(locale\)/);
  assert.match(setLocaleBlock, /supabase\.auth\.updateUser/);
  assert.match(setLocaleBlock, /data:\s*\{\s*locale:\s*normalizedLocale\s*\}/);
});

test("Google Sign-In updates Supabase user_metadata with the current app locale", async () => {
  const source = await readFile(
    new URL("../stores/authStore.ts", import.meta.url),
    "utf8",
  );

  // Native Google Sign-In flow
  const googleNativeStart = source.indexOf("signInWithGoogle: async");
  const googleNativeBlock = source.slice(
    googleNativeStart,
    source.indexOf("signOut: async", googleNativeStart),
  );
  assert.match(googleNativeBlock, /currentLocale = normalizeAuthLocale\(getCurrentAppLanguage\(\)\)/);
  assert.match(googleNativeBlock, /supabase\.auth\.updateUser\(\{[\s\S]*data:\s*\{[\s\S]*locale:\s*currentLocale/);

  // Web fallback Google OAuth completion handler
  const handlerBlock = source.slice(
    source.indexOf("createGoogleOAuthCompletionHandler("),
  );
  assert.match(handlerBlock, /currentLocale = normalizeAuthLocale\(getCurrentAppLanguage\(\)\)/);
  assert.match(handlerBlock, /supabase\.auth\.updateUser\(\{[\s\S]*data:\s*\{[\s\S]*locale:\s*currentLocale/);
});

test("docs/email-templates contains all 6 templates and subjects without Supabase branding", async () => {
  const subjectsRaw = await readFile(
    new URL("../../docs/email-templates/subjects.json", import.meta.url),
    "utf8",
  );
  const subjects = JSON.parse(subjectsRaw);

  const expectedTemplates = [
    "confirm-sign-up",
    "invite-user",
    "magic-link-or-otp",
    "change-email-address",
    "reset-password",
    "reauthentication",
  ];

  for (const name of expectedTemplates) {
    assert.ok(subjects[name], `Missing subject for ${name}`);
    assert.doesNotMatch(subjects[name], /supabase/i);

    const content = await readFile(
      new URL(`../../docs/email-templates/${name}.html`, import.meta.url),
      "utf8",
    );
    assert.doesNotMatch(content, /supabase/i);
    assert.match(content, /\{\{\s*if and \.Data\.locale \(eq \.Data\.locale "vi"\)\s*\}\}/);
    assert.match(content, /\{\{\s*else\s*\}\}/);
    assert.match(content, /\{\{\s*end\s*\}\}/);
    assert.match(content, /Mupy/);
  }
});
