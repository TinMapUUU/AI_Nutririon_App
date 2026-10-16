import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

import {
  ALLOWED_AD_REQUEST_KEYS,
  DEFAULT_AD_INTERSTITIAL_STORAGE_KEY,
  FORBIDDEN_HEALTH_KEYS,
  FREE_SCAN_COUNT_EXEMPTION,
  GOOGLE_TEST_APP_ID,
  GOOGLE_TEST_BANNER_AD_UNIT_ID,
  GOOGLE_TEST_INTERSTITIAL_AD_UNIT_ID,
  MAX_INTERSTITIAL_PER_DAY,
  SAFE_AD_REQUEST_CONFIG,
  calculateNextImpressionStats,
  calculateNextScanStats,
  createSafeAdRequestConfig,
  evaluateAdsEnabled,
  getAdInterstitialStorageKey,
  getBannerAdUnitId,
  getInterstitialAdUnitId,
  getUtc7DateString,
  isAdsFeatureEnabled,
  parseAdInterstitialStats,
  shouldShowInterstitialAd,
  validateAdRequestConfig,
} from "../lib/ads-policy.ts";

import {
  getEffectiveScanCount,
  loadAdInterstitialStats,
  recordInterstitialImpression,
  recordScan,
  setAdStorageOverride,
} from "../lib/ads-storage.ts";

function createMemoryStorage() {
  const store = new Map();
  return {
    async getItem(key) {
      return store.has(key) ? store.get(key) : null;
    },
    async setItem(key, value) {
      store.set(key, String(value));
    },
    async removeItem(key) {
      store.delete(key);
    },
    dump() {
      return Object.fromEntries(store.entries());
    },
  };
}

test("Google AdMob test IDs and constants match Google specifications", () => {
  assert.equal(GOOGLE_TEST_APP_ID, "ca-app-pub-3940256099942544~3347511713");
  assert.equal(GOOGLE_TEST_BANNER_AD_UNIT_ID, "ca-app-pub-3940256099942544/6300978111");
  assert.equal(GOOGLE_TEST_INTERSTITIAL_AD_UNIT_ID, "ca-app-pub-3940256099942544/1033173712");
  assert.equal(FREE_SCAN_COUNT_EXEMPTION, 3);
  assert.equal(MAX_INTERSTITIAL_PER_DAY, 3);
  assert.equal(DEFAULT_AD_INTERSTITIAL_STORAGE_KEY, "mupy_ad_interstitial_stats");
});

test("evaluateAdsEnabled fails closed on loading, uninitialized, error, offline, paid, and flag OFF", () => {
  const healthyFreeState = {
    isFeatureEnabled: true,
    isInitialized: true,
    isLoading: false,
    error: null,
    isPremium: false,
  };

  // Healthy free user with flag ON: ads enabled
  assert.equal(evaluateAdsEnabled(healthyFreeState), true);

  // Requirement 1 & 10: Fail-closed on loading (prevents ad flashing for paid users)
  assert.equal(evaluateAdsEnabled({ ...healthyFreeState, isLoading: true }), false);

  // Fail-closed on uninitialized
  assert.equal(evaluateAdsEnabled({ ...healthyFreeState, isInitialized: false }), false);

  // Fail-closed on subscription error or network down
  assert.equal(evaluateAdsEnabled({ ...healthyFreeState, error: "Network error / offline" }), false);

  // Requirement 1: Paid users NEVER see ads (disappear immediately upon upgrade)
  assert.equal(evaluateAdsEnabled({ ...healthyFreeState, isPremium: true }), false);

  // Requirement 3: Master feature flag OFF disables all ads
  assert.equal(evaluateAdsEnabled({ ...healthyFreeState, isFeatureEnabled: false }), false);
});


test("Ad unit resolvers fallback to Google Test IDs when env is unset", () => {
  const originalBanner = process.env.EXPO_PUBLIC_ADMOB_BANNER_ID;
  const originalInterstitial = process.env.EXPO_PUBLIC_ADMOB_INTERSTITIAL_ID;

  delete process.env.EXPO_PUBLIC_ADMOB_BANNER_ID;
  delete process.env.EXPO_PUBLIC_ADMOB_INTERSTITIAL_ID;

  assert.equal(getBannerAdUnitId(), GOOGLE_TEST_BANNER_AD_UNIT_ID);
  assert.equal(getInterstitialAdUnitId(), GOOGLE_TEST_INTERSTITIAL_AD_UNIT_ID);

  process.env.EXPO_PUBLIC_ADMOB_BANNER_ID = "ca-app-pub-custom/banner123";
  process.env.EXPO_PUBLIC_ADMOB_INTERSTITIAL_ID = "ca-app-pub-custom/interstitial456";

  assert.equal(getBannerAdUnitId(), "ca-app-pub-custom/banner123");
  assert.equal(getInterstitialAdUnitId(), "ca-app-pub-custom/interstitial456");

  if (originalBanner) {
    process.env.EXPO_PUBLIC_ADMOB_BANNER_ID = originalBanner;
  } else {
    delete process.env.EXPO_PUBLIC_ADMOB_BANNER_ID;
  }
  if (originalInterstitial) {
    process.env.EXPO_PUBLIC_ADMOB_INTERSTITIAL_ID = originalInterstitial;
  } else {
    delete process.env.EXPO_PUBLIC_ADMOB_INTERSTITIAL_ID;
  }
});

test("Health data privacy: SAFE_AD_REQUEST_CONFIG strictly excludes all health data and forbidden fields", () => {
  assert.deepEqual(Object.keys(SAFE_AD_REQUEST_CONFIG), ["requestNonPersonalizedAdsOnly"]);
  assert.equal(SAFE_AD_REQUEST_CONFIG.requestNonPersonalizedAdsOnly, true);

  const validation = validateAdRequestConfig(SAFE_AD_REQUEST_CONFIG);
  assert.equal(validation.isValid, true);
  assert.equal(validation.violations.length, 0);

  // Validate whitelist
  assert.deepEqual(Array.from(ALLOWED_AD_REQUEST_KEYS), ["requestNonPersonalizedAdsOnly"]);

  // Must reject any attempt to pass health data, keywords, contentUrl, or extras
  for (const forbiddenKey of FORBIDDEN_HEALTH_KEYS) {
    const dangerousConfig = {
      requestNonPersonalizedAdsOnly: true,
      [forbiddenKey]: "sensitive-value",
    };
    const result = validateAdRequestConfig(dangerousConfig);
    assert.equal(result.isValid, false, `Failed to reject forbidden key: ${forbiddenKey}`);
  }
});

test("createSafeAdRequestConfig builds clean object matching schema", () => {
  const config = createSafeAdRequestConfig(true);
  assert.deepEqual(config, { requestNonPersonalizedAdsOnly: true });
  assert.equal(validateAdRequestConfig(config).isValid, true);
});

test("UTC+7 calendar date calculation correctly derives Vietnam date without timezone skew", () => {
  // 2026-10-16 17:00 UTC = 2026-10-17 00:00 UTC+7 (next day in VN)
  const utcEvening = new Date("2026-10-16T17:00:00Z").getTime();
  assert.equal(getUtc7DateString(utcEvening), "2026-10-17");

  // 2026-10-16 16:59 UTC = 2026-10-16 23:59 UTC+7 (same day in VN)
  const utcJustBeforeMidnight = new Date("2026-10-16T16:59:00Z").getTime();
  assert.equal(getUtc7DateString(utcJustBeforeMidnight), "2026-10-16");
});

test("shouldShowInterstitialAd enforces fail-closed rules and frequency caps", () => {
  const todayUtc7 = "2026-10-16";

  // Base eligible state
  const baseEligible = {
    adsEnabled: true,
    isPremium: false,
    scanCount: 4, // 4th scan, > 3 free initial scans
    countToday: 1, // 1 impression today, < 3 max
    lastImpressionDate: todayUtc7,
    currentDateUtc7: todayUtc7,
  };
  assert.equal(shouldShowInterstitialAd(baseEligible), true);

  // Rule 1: Free 3 initial scans
  assert.equal(shouldShowInterstitialAd({ ...baseEligible, scanCount: 1 }), false);
  assert.equal(shouldShowInterstitialAd({ ...baseEligible, scanCount: 2 }), false);
  assert.equal(shouldShowInterstitialAd({ ...baseEligible, scanCount: 3 }), false);
  assert.equal(shouldShowInterstitialAd({ ...baseEligible, scanCount: 4 }), true);

  // Rule 2: Max 3 interstitial ads per day in UTC+7
  assert.equal(shouldShowInterstitialAd({ ...baseEligible, countToday: 2 }), true);
  assert.equal(shouldShowInterstitialAd({ ...baseEligible, countToday: 3 }), false);
  assert.equal(shouldShowInterstitialAd({ ...baseEligible, countToday: 4 }), false);

  // Rule 3: Day rollover resets daily cap
  assert.equal(
    shouldShowInterstitialAd({
      ...baseEligible,
      countToday: 3,
      lastImpressionDate: "2026-10-15", // yesterday
      currentDateUtc7: "2026-10-16", // today
    }),
    true,
  );

  // Rule 4: Paying users never see ads
  assert.equal(shouldShowInterstitialAd({ ...baseEligible, isPremium: true }), false);

  // Rule 5: Ads disabled (flag off, loading, error, offline) never shows ads
  assert.equal(shouldShowInterstitialAd({ ...baseEligible, adsEnabled: false }), false);
});

test("Storage key per-user isolation: User A and User B never collide", () => {
  const keyA = getAdInterstitialStorageKey("user-aaa-111");
  const keyB = getAdInterstitialStorageKey("user-bbb-222");
  const keyAnon = getAdInterstitialStorageKey(null);

  assert.equal(keyA, "mupy_ad_interstitial_stats_user-aaa-111");
  assert.equal(keyB, "mupy_ad_interstitial_stats_user-bbb-222");
  assert.equal(keyAnon, DEFAULT_AD_INTERSTITIAL_STORAGE_KEY);
  assert.notEqual(keyA, keyB);
  assert.notEqual(keyA, keyAnon);
});

test("Real loadAdInterstitialStats, recordScan, and recordInterstitialImpression with storage mock", async () => {
  const mockStorage = createMemoryStorage();
  setAdStorageOverride(mockStorage);

  try {
    const user1 = "user-123";
    const user2 = "user-456";

    // Initial load returns zeroed stats
    const initial1 = await loadAdInterstitialStats(user1, mockStorage);
    assert.deepEqual(initial1, { countToday: 0, lastImpressionDate: null, localScanCount: 0 });

    // Record scans for user 1
    const scan1 = await recordScan(user1, 0, mockStorage);
    assert.equal(scan1.localScanCount, 1);

    const scan2 = await recordScan(user1, 1, mockStorage);
    assert.equal(scan2.localScanCount, 2);

    // User 2 remains untouched (complete user isolation)
    const statsUser2 = await loadAdInterstitialStats(user2, mockStorage);
    assert.equal(statsUser2.localScanCount, 0);

    // Record impression for user 1
    const testTimestamp = new Date("2026-10-16T08:00:00Z").getTime();
    const imp1 = await recordInterstitialImpression(user1, testTimestamp, mockStorage);
    assert.equal(imp1.countToday, 1);
    assert.equal(imp1.lastImpressionDate, "2026-10-16");

    // Second impression same day increments count
    const imp2 = await recordInterstitialImpression(user1, testTimestamp + 1000, mockStorage);
    assert.equal(imp2.countToday, 2);

    // Rollover to next day resets countToday to 1
    const nextDayTimestamp = new Date("2026-10-17T02:00:00Z").getTime();
    const impNextDay = await recordInterstitialImpression(user1, nextDayTimestamp, mockStorage);
    assert.equal(impNextDay.countToday, 1);
    assert.equal(impNextDay.lastImpressionDate, "2026-10-17");
  } finally {
    setAdStorageOverride(null);
  }
});

test("App reinstall protection: backend scan count prevents regaining 3 free scans", async () => {
  const freshStorageAfterReinstall = createMemoryStorage();
  const userId = "reinstalled-user";

  // User has empty local storage on a fresh install
  const localStats = await loadAdInterstitialStats(userId, freshStorageAfterReinstall);
  assert.equal(localStats.localScanCount, 0);

  // But backend usageStore indicates they already used 5 scans
  const backendScanUsed = 5;
  const effectiveCount = getEffectiveScanCount(localStats, backendScanUsed);
  assert.equal(effectiveCount, 5);

  // Since effectiveCount = 5 (> 3), reinstall does NOT grant free scans
  const eligible = shouldShowInterstitialAd({
    adsEnabled: true,
    isPremium: false,
    scanCount: effectiveCount,
    countToday: 0,
    lastImpressionDate: null,
    currentDateUtc7: "2026-10-16",
  });
  assert.equal(eligible, true);
});

test("Static contract: AndroidManifest.xml contains APPLICATION_ID and AD_ID permission", async () => {
  const manifest = await readFile(
    new URL("../android/app/src/main/AndroidManifest.xml", import.meta.url),
    "utf8",
  );

  assert.match(manifest, /com\.google\.android\.gms\.permission\.AD_ID/);
  assert.match(manifest, /com\.google\.android\.gms\.ads\.APPLICATION_ID/);
  assert.match(manifest, /ca-app-pub-3940256099942544~3347511713/);
});

test("Static contract: app.json declares plugin and permission for documentation", async () => {
  const appJson = JSON.parse(
    await readFile(new URL("../app.json", import.meta.url), "utf8"),
  );

  assert.ok(
    appJson.expo.android.permissions.includes("com.google.android.gms.permission.AD_ID"),
  );

  const adsPlugin = appJson.expo.plugins.find(
    (plugin) => Array.isArray(plugin) && plugin[0] === "react-native-google-mobile-ads",
  );
  assert.ok(adsPlugin, "react-native-google-mobile-ads plugin must be listed in app.json");
  assert.equal(adsPlugin[1].androidAppId, "ca-app-pub-3940256099942544~3347511713");
});

test("Static contract: AdBanner placements comply strictly with placement policy", async () => {
  const home = await readFile(new URL("../app/(tabs)/index.tsx", import.meta.url), "utf8");
  const diary = await readFile(new URL("../app/(tabs)/diary.tsx", import.meta.url), "utf8");
  const profile = await readFile(new URL("../app/(tabs)/profile.tsx", import.meta.url), "utf8");

  // Must be in Home, Diary, Profile
  assert.match(home, /<AdBanner \/>/);
  assert.match(diary, /<AdBanner \/>/);
  assert.match(profile, /<AdBanner \/>/);

  // Must NOT be in forbidden screens: auth, onboarding, coach/insights, paywall
  const forbiddenFiles = [
    "../app/(auth)/login.tsx",
    "../app/(auth)/register.tsx",
    "../app/(auth)/onboarding.tsx",
    "../app/(auth)/forgot-password.tsx",
    "../app/(auth)/reset-password.tsx",
    "../app/(auth)/verify-email.tsx",
    "../app/nutrition-insights.tsx",
    "../app/paywall.tsx",
  ];

  for (const file of forbiddenFiles) {
    const content = await readFile(new URL(file, import.meta.url), "utf8");
    assert.doesNotMatch(content, /<AdBanner/);
    assert.doesNotMatch(content, /useInterstitialAd/);
  }
});

test("Static contract: Interstitial is invoked after meal save at natural transition in scan.tsx", async () => {
  const scan = await readFile(new URL("../app/(tabs)/scan.tsx", import.meta.url), "utf8");

  assert.match(scan, /const \{ showAdIfReady, registerSuccessfulScan \} = useInterstitialAd\(\);/);
  assert.match(scan, /await registerSuccessfulScan\(\);/);
  assert.match(scan, /await showAdIfReady\(\);/);
});

test("calculateNextScanStats strictly protects 3 free scans and avoids double-counting updated backend quota", () => {
  let stats = { countToday: 0, lastImpressionDate: null, localScanCount: 0 };

  // Scan 1: backend refreshed to 1 during AI scan
  stats = calculateNextScanStats(stats, 1);
  assert.equal(stats.localScanCount, 1, "First scan must yield count 1, not double-counted to 2");
  assert.equal(
    shouldShowInterstitialAd({
      adsEnabled: true,
      isPremium: false,
      scanCount: stats.localScanCount,
      countToday: 0,
      lastImpressionDate: null,
    }),
    false,
    "First scan must be ad-exempt",
  );

  // Scan 2: backend refreshed to 2
  stats = calculateNextScanStats(stats, 2);
  assert.equal(stats.localScanCount, 2);
  assert.equal(
    shouldShowInterstitialAd({
      adsEnabled: true,
      isPremium: false,
      scanCount: stats.localScanCount,
      countToday: 0,
      lastImpressionDate: null,
    }),
    false,
    "Second scan must be ad-exempt",
  );

  // Scan 3: backend refreshed to 3
  stats = calculateNextScanStats(stats, 3);
  assert.equal(stats.localScanCount, 3);
  assert.equal(
    shouldShowInterstitialAd({
      adsEnabled: true,
      isPremium: false,
      scanCount: stats.localScanCount,
      countToday: 0,
      lastImpressionDate: null,
    }),
    false,
    "Third scan must be ad-exempt",
  );

  // Scan 4: backend refreshed to 4
  stats = calculateNextScanStats(stats, 4);
  assert.equal(stats.localScanCount, 4);
  assert.equal(
    shouldShowInterstitialAd({
      adsEnabled: true,
      isPremium: false,
      scanCount: stats.localScanCount,
      countToday: 0,
      lastImpressionDate: null,
    }),
    true,
    "Fourth scan must show interstitial ad",
  );
});

test("Static contract: useInterstitialAd lifecycle, impression timing, and promise resolution", async () => {
  const source = await readFile(new URL("../hooks/useInterstitialAd.ts", import.meta.url), "utf8");

  // Impression must be recorded at OPENED event, not prematurely
  assert.match(source, /ad\.addAdEventListener\(AdEventType\.OPENED/);
  assert.match(source, /recordInterstitialImpression/);

  // Re-entrancy guard
  assert.match(source, /isShowingRef/);

  // Awaits close before returning
  assert.match(source, /resolvePromiseRef/);
  assert.match(source, /ad\.addAdEventListener\(AdEventType\.CLOSED/);
});
