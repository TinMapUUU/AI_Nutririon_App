import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

import { normalizeAuthLocale } from "../lib/locale-helper.ts";

test("normalizeAuthLocale correctly maps vi variants to 'vi' and all other locales to 'en'", () => {
  assert.equal(normalizeAuthLocale("vi"), "vi");
  assert.equal(normalizeAuthLocale("vi-VN"), "vi");
  assert.equal(normalizeAuthLocale("VI"), "vi");
  assert.equal(normalizeAuthLocale("vi_vn"), "vi");

  assert.equal(normalizeAuthLocale("en"), "en");
  assert.equal(normalizeAuthLocale("en-US"), "en");
  assert.equal(normalizeAuthLocale("fr"), "en");
  assert.equal(normalizeAuthLocale("ja-JP"), "en");

  assert.equal(normalizeAuthLocale(""), "vi");
  assert.equal(normalizeAuthLocale(null), "vi");
  assert.equal(normalizeAuthLocale(undefined), "vi");
});

test("signUp passes explicit app locale in user_metadata options.data", async () => {
  const source = await readFile(
    new URL("../stores/authStore.ts", import.meta.url),
    "utf8",
  );

  const signUpBlock = source.slice(
    source.indexOf("signUp: async"),
    source.indexOf("resendSignUpConfirmation: async"),
  );

  assert.match(signUpBlock, /currentLocale = normalizeAuthLocale\(getCurrentAppLanguage\(\)\)/);
  assert.match(signUpBlock, /options:\s*\{[\s\S]*data:\s*\{[\s\S]*locale:\s*currentLocale/);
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
