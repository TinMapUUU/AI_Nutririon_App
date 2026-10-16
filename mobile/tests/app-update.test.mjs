import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

import {
  APP_UPDATE_APPLICATION_ID,
  APP_UPDATE_SNOOZE_STORAGE_KEY,
  SNOOZE_DURATION_MS,
  buildDefaultPlayStoreUrl,
  checkForAppUpdate,
  compareSemver,
  evaluateUpdateNeed,
  isSnoozeActive,
  parseSnoozeTimestamp,
} from "../lib/app-update.ts";

test("APP_UPDATE_APPLICATION_ID is com.ainutrition.app", () => {
  assert.equal(APP_UPDATE_APPLICATION_ID, "com.ainutrition.app");
});

test("buildDefaultPlayStoreUrl produces the market URI for com.ainutrition.app", () => {
  assert.equal(
    buildDefaultPlayStoreUrl(),
    "market://details?id=com.ainutrition.app",
  );
  assert.equal(
    buildDefaultPlayStoreUrl("custom.app.id"),
    "market://details?id=custom.app.id",
  );
});

test("compareSemver handles standard and edge semver comparisons", () => {
  // Equal
  assert.equal(compareSemver("1.0.0", "1.0.0"), 0);
  assert.equal(compareSemver("v1.0.0", "1.0.0"), 0);
  assert.equal(compareSemver("1.2", "1.2.0"), 0);

  // Less than
  assert.equal(compareSemver("1.0.0", "1.0.1"), -1);
  assert.equal(compareSemver("1.0.9", "1.1.0"), -1);
  assert.equal(compareSemver("0.9.9", "1.0.0"), -1);

  // Greater than
  assert.equal(compareSemver("1.1.0", "1.0.9"), 1);
  assert.equal(compareSemver("2.0.0", "1.99.99"), 1);
  assert.equal(compareSemver("v2.1.0", "2.0.9"), 1);
});

test("snooze timestamp parser and active checker work correctly", () => {
  const now = 1700000000000;
  assert.equal(parseSnoozeTimestamp(null), null);
  assert.equal(parseSnoozeTimestamp("invalid"), null);
  assert.equal(parseSnoozeTimestamp("1700000000000"), 1700000000000);

  // Not active if null or in the past
  assert.equal(isSnoozeActive(null, now), false);
  assert.equal(isSnoozeActive(now - 1000, now), false);
  assert.equal(isSnoozeActive(now, now), false);

  // Active if in the future
  assert.equal(isSnoozeActive(now + 1000, now), true);
  assert.equal(isSnoozeActive(now + SNOOZE_DURATION_MS, now), true);
});

test("evaluateUpdateNeed flags force_update when current < min_version", async () => {
  const result = await evaluateUpdateNeed(
    "1.0.0",
    "1.1.0",
    "1.2.0",
    "market://details?id=com.ainutrition.app",
  );

  assert.equal(result.status, "force_update");
  assert.equal(result.currentVersion, "1.0.0");
  assert.equal(result.minVersion, "1.1.0");
  assert.equal(result.latestVersion, "1.2.0");
  assert.equal(result.updateUrl, "market://details?id=com.ainutrition.app");
});

test("evaluateUpdateNeed flags soft_update when min <= current < latest and not snoozed", async () => {
  const mockStorage = {
    async getItem() {
      return null;
    },
  };

  const result = await evaluateUpdateNeed(
    "1.1.0",
    "1.0.0",
    "1.2.0",
    "market://details?id=com.ainutrition.app",
    Date.now(),
    mockStorage,
  );

  assert.equal(result.status, "soft_update");
  assert.equal(result.currentVersion, "1.1.0");
  assert.equal(result.latestVersion, "1.2.0");
});

test("evaluateUpdateNeed returns up_to_date when soft update is snoozed within 24h", async () => {
  const now = 1700000000000;
  const mockStorage = {
    async getItem(key) {
      if (key === APP_UPDATE_SNOOZE_STORAGE_KEY) {
        return String(now + 12 * 60 * 60 * 1000); // Snoozed for 12 more hours
      }
      return null;
    },
  };

  const result = await evaluateUpdateNeed(
    "1.1.0",
    "1.0.0",
    "1.2.0",
    "market://details?id=com.ainutrition.app",
    now,
    mockStorage,
  );

  assert.equal(result.status, "up_to_date");
});

test("evaluateUpdateNeed returns up_to_date when current >= latest_version", async () => {
  const result = await evaluateUpdateNeed(
    "1.2.0",
    "1.0.0",
    "1.2.0",
    "market://details?id=com.ainutrition.app",
  );

  assert.equal(result.status, "up_to_date");

  const newerResult = await evaluateUpdateNeed(
    "1.3.0",
    "1.0.0",
    "1.2.0",
    "market://details?id=com.ainutrition.app",
  );
  assert.equal(newerResult.status, "up_to_date");
});

test("checkForAppUpdate fails open on network errors or disabled config", async () => {
  // Scenario 1: API throws an error
  const failApi = async () => {
    throw new Error("Network request failed");
  };

  const errResult = await checkForAppUpdate({
    currentVersionOverride: "1.0.0",
    fetchConfig: failApi,
  });
  assert.equal(errResult.status, "up_to_date");

  // Scenario 2: Remote config enabled: false
  const disabledApi = async () => ({
    min_version: "2.0.0",
    latest_version: "2.0.0",
    enabled: false,
  });

  const disabledResult = await checkForAppUpdate({
    currentVersionOverride: "1.0.0",
    fetchConfig: disabledApi,
  });
  assert.equal(disabledResult.status, "up_to_date");
});

test("checkForAppUpdate respects EXPO_PUBLIC_ENABLE_IN_APP_UPDATE_CHECK=false", async () => {
  const prevEnv = process.env.EXPO_PUBLIC_ENABLE_IN_APP_UPDATE_CHECK;
  try {
    process.env.EXPO_PUBLIC_ENABLE_IN_APP_UPDATE_CHECK = "false";
    const result = await checkForAppUpdate({
      currentVersionOverride: "0.0.1",
      fetchConfig: async () => ({
        min_version: "2.0.0",
        latest_version: "2.0.0",
        enabled: true,
      }),
    });
    assert.equal(result.status, "up_to_date");
  } finally {
    process.env.EXPO_PUBLIC_ENABLE_IN_APP_UPDATE_CHECK = prevEnv;
  }
});

test("getCurrentAppVersion returns valid semver version string", async () => {
  const { getCurrentAppVersion } = await import("../lib/app-update.ts");
  const version = getCurrentAppVersion();
  assert.match(version, /^\d+\.\d+\.\d+/);
});

test("openAppUpdateStore handles fallback to web URL safely without throwing", async () => {
  const { openAppUpdateStore } = await import("../lib/app-update.ts");
  await assert.doesNotReject(async () => {
    await openAppUpdateStore("invalid://scheme");
  });
});

test("openAppUpdateStore falls back to web link when market:// link throws", async () => {
  const { openAppUpdateStore } = await import("../lib/app-update.ts");
  const openedUrls = [];

  const mockLinking = {
    async openURL(url) {
      openedUrls.push(url);
      if (url.startsWith("market://")) {
        throw new Error("No Activity found to handle market:// protocol");
      }
      return true;
    },
  };

  await openAppUpdateStore("market://details?id=com.ainutrition.app", mockLinking);

  assert.equal(openedUrls.length, 2);
  assert.equal(openedUrls[0], "market://details?id=com.ainutrition.app");
  assert.equal(openedUrls[1], "https://play.google.com/store/apps/details?id=com.ainutrition.app");
});

test("openAppUpdateStore opens primary market link when supported without falling back to web", async () => {
  const { openAppUpdateStore } = await import("../lib/app-update.ts");
  const openedUrls = [];

  const mockLinking = {
    async openURL(url) {
      openedUrls.push(url);
      return true;
    },
  };

  await openAppUpdateStore("market://details?id=com.ainutrition.app", mockLinking);

  assert.equal(openedUrls.length, 1);
  assert.equal(openedUrls[0], "market://details?id=com.ainutrition.app");
});

test("app-update.ts does not use expo-linking and uses react-native Linking", async () => {
  const source = await readFile(
    new URL("../lib/app-update.ts", import.meta.url),
    "utf8",
  );
  assert.doesNotMatch(source, /require\(["']expo-linking["']\)/);
  assert.match(source, /require\(["']react-native["']\)/);
});


