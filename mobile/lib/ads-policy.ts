/**
 * Google Mobile Ads & UMP Policy Definitions for Mupy Nutrition
 * 
 * Enforces:
 * 1. Strict health data privacy: Zero health data, keywords, contentUrl, or extras in ad requests.
 * 2. Natural non-blocking interstitial cap: 3 free initial scans, max 3 impressions per day (UTC+7).
 * 3. User-isolated storage keys and fail-closed evaluation.
 */

export const GOOGLE_TEST_APP_ID = "ca-app-pub-3940256099942544~3347511713";
export const GOOGLE_TEST_BANNER_AD_UNIT_ID = "ca-app-pub-3940256099942544/6300978111";
export const GOOGLE_TEST_INTERSTITIAL_AD_UNIT_ID = "ca-app-pub-3940256099942544/1033173712";

export const FREE_SCAN_COUNT_EXEMPTION = 3;
export const MAX_INTERSTITIAL_PER_DAY = 3;
export const DEFAULT_AD_INTERSTITIAL_STORAGE_KEY = "mupy_ad_interstitial_stats";

/**
 * Strict whitelist of allowed keys for Google AdMob ad requests.
 * Any field not in this whitelist is strictly rejected.
 */
export const ALLOWED_AD_REQUEST_KEYS = [
  "requestNonPersonalizedAdsOnly",
] as const;

/**
 * Explicit blacklisted sensitive/health-related keys to guard against accidental inclusion.
 */
export const FORBIDDEN_HEALTH_KEYS = [
  "keywords",
  "contentUrl",
  "networkExtras",
  "extras",
  "weight",
  "height",
  "weight_kg",
  "target_weight_kg",
  "dietary",
  "dietary_preferences",
  "allergies",
  "health_conditions",
  "chat_messages",
  "coach",
  "calories",
  "carbs",
  "protein",
  "fat",
  "macros",
  "food_name",
  "ingredients",
] as const;

export type SafeAdRequestConfig = {
  requestNonPersonalizedAdsOnly: boolean;
};

export const SAFE_AD_REQUEST_CONFIG: Readonly<SafeAdRequestConfig> = Object.freeze({
  requestNonPersonalizedAdsOnly: true,
});

export function isAdsFeatureEnabled(): boolean {
  return process.env.EXPO_PUBLIC_ADS_ENABLED === "true";
}

export function isDevEnvironment(): boolean {
  if (typeof __DEV__ !== "undefined") {
    return Boolean(__DEV__);
  }
  return process.env.NODE_ENV !== "production";
}

/**
 * Pure evaluation function for whether ads should be displayed.
 * Fail-closed: returns false if flag OFF, or subscription is loading/uninitialized/error, or user is premium/backendSyncPending.
 */
export function evaluateAdsEnabled(params: {
  isFeatureEnabled: boolean;
  isInitialized: boolean;
  isLoading: boolean;
  error: string | null;
  isPremium: boolean;
  backendSyncPending?: boolean;
}): boolean {
  return Boolean(
    params.isFeatureEnabled &&
      params.isInitialized &&
      !params.isLoading &&
      !params.error &&
      !params.isPremium &&
      !params.backendSyncPending,
  );
}

export function getBannerAdUnitId(): string | null {
  const envId = process.env.EXPO_PUBLIC_ADMOB_BANNER_ID?.trim();
  if (isDevEnvironment()) {
    return envId || GOOGLE_TEST_BANNER_AD_UNIT_ID;
  }
  return envId || null;
}

export function getInterstitialAdUnitId(): string | null {
  const envId = process.env.EXPO_PUBLIC_ADMOB_INTERSTITIAL_ID?.trim();
  if (isDevEnvironment()) {
    return envId || GOOGLE_TEST_INTERSTITIAL_AD_UNIT_ID;
  }
  return envId || null;
}

export function getAdInterstitialStorageKey(userId?: string | null): string {
  return userId ? `mupy_ad_interstitial_stats_${userId}` : DEFAULT_AD_INTERSTITIAL_STORAGE_KEY;
}

/**
 * Formats a timestamp into a UTC+7 calendar date string: YYYY-MM-DD.
 * Vietnam Standard Time (Asia/Ho_Chi_Minh) is fixed UTC+7 with no DST.
 */
export function getUtc7DateString(timestamp: number = Date.now()): string {
  const UTC7_OFFSET_MS = 7 * 60 * 60 * 1000;
  const date = new Date(timestamp + UTC7_OFFSET_MS);
  const year = date.getUTCFullYear();
  const month = String(date.getUTCMonth() + 1).padStart(2, "0");
  const day = String(date.getUTCDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

/**
 * Validates that an ad request configuration object strictly contains
 * NO health data, NO keywords, NO contentUrl, NO extras, and ONLY allowed keys.
 */
export function validateAdRequestConfig(config: unknown): {
  isValid: boolean;
  violations: string[];
} {
  const violations: string[] = [];

  if (!config || typeof config !== "object" || Array.isArray(config)) {
    violations.push("Config must be a non-null object");
    return { isValid: false, violations };
  }

  const obj = config as Record<string, unknown>;
  const keys = Object.keys(obj);

  for (const key of keys) {
    if (!ALLOWED_AD_REQUEST_KEYS.includes(key as any)) {
      violations.push(`Disallowed property key: "${key}"`);
    }
  }

  for (const forbidden of FORBIDDEN_HEALTH_KEYS) {
    if (forbidden in obj) {
      violations.push(`Forbidden health/tracking property key: "${forbidden}"`);
    }
  }

  return {
    isValid: violations.length === 0,
    violations,
  };
}

/**
 * Creates a sanitized, strictly safe ad request configuration.
 */
export function createSafeAdRequestConfig(
  requestNonPersonalizedAdsOnly: boolean = true,
): SafeAdRequestConfig {
  return {
    requestNonPersonalizedAdsOnly: Boolean(requestNonPersonalizedAdsOnly),
  };
}

export type AdInterstitialStats = {
  countToday: number;
  lastImpressionDate: string | null;
  localScanCount: number;
};

export function parseAdInterstitialStats(raw: string | null): AdInterstitialStats {
  if (!raw) {
    return { countToday: 0, lastImpressionDate: null, localScanCount: 0 };
  }
  try {
    const parsed = JSON.parse(raw);
    const countToday =
      typeof parsed?.countToday === "number" && !Number.isNaN(parsed.countToday) && parsed.countToday >= 0
        ? Math.floor(parsed.countToday)
        : 0;
    const lastImpressionDate =
      typeof parsed?.lastImpressionDate === "string" && parsed.lastImpressionDate.length > 0
        ? parsed.lastImpressionDate
        : null;
    const localScanCount =
      typeof parsed?.localScanCount === "number" && !Number.isNaN(parsed.localScanCount) && parsed.localScanCount >= 0
        ? Math.floor(parsed.localScanCount)
        : 0;

    return { countToday, lastImpressionDate, localScanCount };
  } catch {
    return { countToday: 0, lastImpressionDate: null, localScanCount: 0 };
  }
}

/**
 * Determines whether an interstitial ad should be displayed.
 * 
 * Rules:
 * - adsEnabled must be true (flag ON, subscription initialized, not loading, no error, not premium)
 * - isPremium must be false
 * - Free 3 initial scans: scanCount > 3
 * - Daily cap: countToday < 3 for the current UTC+7 date
 */
export function shouldShowInterstitialAd(params: {
  adsEnabled: boolean;
  isPremium: boolean;
  scanCount: number;
  countToday: number;
  lastImpressionDate: string | null;
  currentDateUtc7?: string;
}): boolean {
  const {
    adsEnabled,
    isPremium,
    scanCount,
    countToday,
    lastImpressionDate,
    currentDateUtc7 = getUtc7DateString(),
  } = params;

  if (!adsEnabled || isPremium) {
    return false;
  }

  // Exempt first 3 scans
  if (scanCount <= FREE_SCAN_COUNT_EXEMPTION) {
    return false;
  }

  // Check daily impressions in UTC+7
  const effectiveCountToday = lastImpressionDate === currentDateUtc7 ? countToday : 0;
  if (effectiveCountToday >= MAX_INTERSTITIAL_PER_DAY) {
    return false;
  }

  return true;
}

/**
 * Calculates updated stats after a successful scan registration.
 */
export function calculateNextScanStats(
  current: AdInterstitialStats,
  backendScanCount?: number | null,
  profileAdFreeScansUsed?: number | null,
): AdInterstitialStats {
  const safeBackend =
    typeof backendScanCount === "number" && !Number.isNaN(backendScanCount) && backendScanCount >= 0
      ? Math.floor(backendScanCount)
      : 0;
  const safeProfile =
    typeof profileAdFreeScansUsed === "number" && !Number.isNaN(profileAdFreeScansUsed) && profileAdFreeScansUsed >= 0
      ? Math.floor(profileAdFreeScansUsed)
      : 0;
  // Effective count before this scan is at least local count and profile count.
  // We advance that by 1, and ensure it is also at least safeBackend (in case backend already recorded the current scan).
  const effectiveBase = Math.max(current.localScanCount, safeProfile);
  const nextLocal = Math.max(effectiveBase + 1, safeBackend);

  return {
    ...current,
    localScanCount: nextLocal,
  };
}

/**
 * Calculates updated stats after an interstitial ad impression is displayed.
 */
export function calculateNextImpressionStats(
  current: AdInterstitialStats,
  now: number = Date.now(),
): AdInterstitialStats {
  const todayUtc7 = getUtc7DateString(now);
  const countToday = current.lastImpressionDate === todayUtc7 ? current.countToday + 1 : 1;

  return {
    ...current,
    countToday,
    lastImpressionDate: todayUtc7,
  };
}
