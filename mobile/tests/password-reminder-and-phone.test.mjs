import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

import {
  shouldShowPasswordReminder,
  parsePasswordReminderStats,
  calculateNextReminderStats,
  getPasswordReminderStorageKey,
  MIN_ACCOUNT_AGE_MS,
  REMINDER_INTERVAL_MS,
  MAX_REMINDER_COUNT,
} from "../lib/password-reminder.ts";

test("constants match product specification: 2 days min age, 7 days interval, 3 max prompts", () => {
  assert.equal(MIN_ACCOUNT_AGE_MS, 2 * 24 * 60 * 60 * 1000);
  assert.equal(REMINDER_INTERVAL_MS, 7 * 24 * 60 * 60 * 1000);
  assert.equal(MAX_REMINDER_COUNT, 3);
});

test("getPasswordReminderStorageKey produces per-user scoped storage key", () => {
  assert.equal(getPasswordReminderStorageKey("user_123"), "mupy_password_reminder_stats_user_123");
  assert.equal(getPasswordReminderStorageKey(null), "mupy_password_reminder_stats");
});

test("two different userIds have completely isolated storage keys and do not share counter", () => {
  const keyA = getPasswordReminderStorageKey("user_alice");
  const keyB = getPasswordReminderStorageKey("user_bob");

  assert.notEqual(keyA, keyB);
  assert.equal(keyA, "mupy_password_reminder_stats_user_alice");
  assert.equal(keyB, "mupy_password_reminder_stats_user_bob");

  const storageMap = new Map();
  function mockSave(userId, stats) {
    storageMap.set(getPasswordReminderStorageKey(userId), JSON.stringify(stats));
  }
  function mockLoad(userId) {
    return parsePasswordReminderStats(storageMap.get(getPasswordReminderStorageKey(userId)) ?? null);
  }

  mockSave("user_alice", calculateNextReminderStats(mockLoad("user_alice"), 100000));
  mockSave("user_alice", calculateNextReminderStats(mockLoad("user_alice"), 200000));

  const aliceStats = mockLoad("user_alice");
  const bobStats = mockLoad("user_bob");

  assert.equal(aliceStats.count, 2);
  assert.equal(aliceStats.lastPromptAt, 200000);
  assert.equal(bobStats.count, 0);
  assert.equal(bobStats.lastPromptAt, null);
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

test("shouldShowPasswordReminder falls back to user_metadata.mupy_password_set if profile has_password is false or missing", () => {
  const googleUserWithMarker = {
    id: "usr_google_marker",
    app_metadata: { provider: "google", providers: ["google"] },
    user_metadata: { mupy_password_set: true },
    created_at: new Date(Date.now() - 5 * 24 * 60 * 60 * 1000).toISOString(),
  };

  assert.equal(shouldShowPasswordReminder(googleUserWithMarker, { has_password: false }), false);
  assert.equal(shouldShowPasswordReminder(googleUserWithMarker, { has_password: null }), false);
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

test("shouldShowPasswordReminder respects backend profile password columns", () => {
  const now = Date.now();
  const googleUser = {
    id: "usr_google_backend",
    app_metadata: { provider: "google", providers: ["google"] },
    created_at: new Date(now - 30 * 24 * 60 * 60 * 1000).toISOString(),
  };

  // Profile says has_password is true -> false
  assert.equal(
    shouldShowPasswordReminder(googleUser, { has_password: true, password_prompt_count: 0 }, now),
    false,
  );

  // Profile prompt count exhausted (>= 3) -> false
  assert.equal(
    shouldShowPasswordReminder(
      googleUser,
      { has_password: false, password_prompt_count: 3, password_prompt_last_at: new Date(now - 14 * 86400000).toISOString() },
      now,
    ),
    false,
  );

  // Profile prompted recently (< 7 days) -> false
  assert.equal(
    shouldShowPasswordReminder(
      googleUser,
      { has_password: false, password_prompt_count: 1, password_prompt_last_at: new Date(now - 3 * 86400000).toISOString() },
      now,
    ),
    false,
  );

  // Profile eligible (has_password false, count 1, last prompted 8 days ago) -> true
  assert.equal(
    shouldShowPasswordReminder(
      googleUser,
      { has_password: false, password_prompt_count: 1, password_prompt_last_at: new Date(now - 8 * 86400000).toISOString() },
      now,
    ),
    true,
  );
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

test("change password screen includes Google fallback hint in create mode and supports reauth", async () => {
  const changePasswordSrc = await readFile(
    new URL("../app/change-password.tsx", import.meta.url),
    "utf8",
  );

  assert.match(changePasswordSrc, /googleBackupHint/);
  assert.match(changePasswordSrc, /reauthTitle/);
  assert.match(changePasswordSrc, /otpPlaceholder/);
  assert.match(changePasswordSrc, /isReauthenticationNeededError/);
});

test("isReauthenticationNeededError recognizes reauthentication errors", async () => {
  const { isReauthenticationNeededError } = await import("../lib/auth-methods.ts");

  assert.equal(isReauthenticationNeededError({ code: "reauthentication_needed" }), true);
  assert.equal(isReauthenticationNeededError({ message: "A user is required to reauthenticate before updating password" }), true);
  assert.equal(isReauthenticationNeededError({ code: "invalid_credentials" }), false);
  assert.equal(isReauthenticationNeededError(null), false);
  assert.equal(isReauthenticationNeededError("string"), false);
});
