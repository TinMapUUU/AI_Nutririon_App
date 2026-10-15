import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

import {
  shouldShowPasswordReminder,
  parsePasswordReminderStats,
  calculateNextReminderStats,
  MIN_ACCOUNT_AGE_MS,
  REMINDER_INTERVAL_MS,
  MAX_REMINDER_COUNT,
} from "../lib/password-reminder.ts";

test("constants match product specification: 2 days min age, 7 days interval, 3 max prompts", () => {
  assert.equal(MIN_ACCOUNT_AGE_MS, 2 * 24 * 60 * 60 * 1000);
  assert.equal(REMINDER_INTERVAL_MS, 7 * 24 * 60 * 60 * 1000);
  assert.equal(MAX_REMINDER_COUNT, 3);
});

test("stats parser and incrementer handle missing and valid storage states", () => {
  assert.deepEqual(parsePasswordReminderStats(null), { count: 0, lastPromptAt: null });
  assert.deepEqual(parsePasswordReminderStats("invalid json"), { count: 0, lastPromptAt: null });
  assert.deepEqual(parsePasswordReminderStats(JSON.stringify({ count: 1, lastPromptAt: 12345 })), {
    count: 1,
    lastPromptAt: 12345,
  });

  const next = calculateNextReminderStats({ count: 1, lastPromptAt: 12345 }, 99999);
  assert.deepEqual(next, { count: 2, lastPromptAt: 99999 });
});

test("shouldShowPasswordReminder returns false if user has a password or is not Google user", () => {
  const emailUser = {
    id: "usr_1",
    app_metadata: { provider: "email", providers: ["email"] },
    created_at: new Date(Date.now() - 5 * 24 * 60 * 60 * 1000).toISOString(),
  };
  assert.equal(shouldShowPasswordReminder(emailUser, null), false);

  const googleUserWithPassword = {
    id: "usr_2",
    app_metadata: { provider: "google", providers: ["google"] },
    user_metadata: { mupy_password_set: true },
    created_at: new Date(Date.now() - 5 * 24 * 60 * 60 * 1000).toISOString(),
  };
  assert.equal(shouldShowPasswordReminder(googleUserWithPassword, null), false);
  assert.equal(shouldShowPasswordReminder(null, null), false);
});

test("shouldShowPasswordReminder enforces account age of at least 2 days", () => {
  const now = Date.now();
  const brandNewGoogleUser = {
    id: "usr_google_new",
    app_metadata: { provider: "google", providers: ["google"] },
    created_at: new Date(now - 12 * 60 * 60 * 1000).toISOString(), // 12 hours old
  };
  assert.equal(shouldShowPasswordReminder(brandNewGoogleUser, null, now), false);

  const matureGoogleUser = {
    id: "usr_google_mature",
    app_metadata: { provider: "google", providers: ["google"] },
    created_at: new Date(now - 3 * 24 * 60 * 60 * 1000).toISOString(), // 3 days old
  };
  assert.equal(shouldShowPasswordReminder(matureGoogleUser, null, now), true);
});

test("shouldShowPasswordReminder respects 7-day interval and max 3 prompt limit", () => {
  const now = Date.now();
  const googleUser = {
    id: "usr_google",
    app_metadata: { provider: "google", providers: ["google"] },
    created_at: new Date(now - 30 * 24 * 60 * 60 * 1000).toISOString(),
  };

  // Recent prompt (< 7 days) -> false
  const recentPromptStats = {
    count: 1,
    lastPromptAt: now - 3 * 24 * 60 * 60 * 1000,
  };
  assert.equal(shouldShowPasswordReminder(googleUser, recentPromptStats, now), false);

  // Mature prompt (>= 7 days) with count < 3 -> true
  const duePromptStats = {
    count: 2,
    lastPromptAt: now - 8 * 24 * 60 * 60 * 1000,
  };
  assert.equal(shouldShowPasswordReminder(googleUser, duePromptStats, now), true);

  // Max count reached (>= 3) -> false
  const exhaustedStats = {
    count: 3,
    lastPromptAt: now - 14 * 24 * 60 * 60 * 1000,
  };
  assert.equal(shouldShowPasswordReminder(googleUser, exhaustedStats, now), false);
});

test("registration screen treats phone number as optional", async () => {
  const registerSrc = await readFile(
    new URL("../app/(auth)/register.tsx", import.meta.url),
    "utf8",
  );

  assert.match(registerSrc, /phoneOptional/);
  assert.match(registerSrc, /!isPhoneFilled \|\| validatePhone\(phone\)/);
  assert.match(registerSrc, /const normalizedPhone = isPhoneFilled \? normalizePhone\(phone\) : "";/);
});

test("settings screen does not show false verification badges for phone", async () => {
  const settingsSrc = await readFile(
    new URL("../app/settings.tsx", import.meta.url),
    "utf8",
  );

  const phoneRowBlock = settingsSrc.slice(
    settingsSrc.indexOf('icon={<Phone color={colors.primary} size={18} />}'),
    settingsSrc.indexOf('icon={<KeyRound color={colors.primary} size={18} />}'),
  );

  assert.doesNotMatch(phoneRowBlock, /verified=/);
});

test("change password screen includes Google fallback hint in create mode", async () => {
  const changePasswordSrc = await readFile(
    new URL("../app/change-password.tsx", import.meta.url),
    "utf8",
  );

  assert.match(changePasswordSrc, /googleBackupHint/);
});
