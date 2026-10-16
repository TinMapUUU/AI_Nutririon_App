export const APP_UPDATE_APPLICATION_ID = "com.ainutrition.app";
export const APP_UPDATE_SNOOZE_STORAGE_KEY = "mupy_app_update_snoozed_until";
export const SNOOZE_DURATION_MS = 24 * 60 * 60 * 1000; // 24 hours

export type AppUpdateType = "up_to_date" | "soft_update" | "force_update";

export type AppUpdateResult = {
  status: AppUpdateType;
  currentVersion: string;
  minVersion?: string;
  latestVersion?: string;
  updateUrl?: string;
};

export type AppVersionConfigShape = {
  min_version: string;
  latest_version: string;
  update_url_android?: string | null;
  enabled: boolean;
};

/**
 * Compare two semver strings: v1 and v2.
 * Returns:
 *   1 if v1 > v2
 *  -1 if v1 < v2
 *   0 if v1 === v2
 */
export function compareSemver(v1: string, v2: string): number {
  const clean1 = (v1 || "").replace(/^v/i, "").trim();
  const clean2 = (v2 || "").replace(/^v/i, "").trim();

  const parts1 = clean1.split(".").map((p) => parseInt(p, 10) || 0);
  const parts2 = clean2.split(".").map((p) => parseInt(p, 10) || 0);

  const maxLength = Math.max(parts1.length, parts2.length);
  for (let i = 0; i < maxLength; i++) {
    const num1 = parts1[i] ?? 0;
    const num2 = parts2[i] ?? 0;
    if (num1 > num2) return 1;
    if (num1 < num2) return -1;
  }
  return 0;
}

export function getCurrentAppVersion(): string {
  try {
    const Application = require("expo-application");
    if (Application.nativeApplicationVersion) {
      return Application.nativeApplicationVersion;
    }
  } catch {
    // Dynamic import fallback for testing environments
  }
  try {
    const Constants = require("expo-constants");
    const expoConfig = Constants.default?.expoConfig || Constants.expoConfig;
    if (expoConfig?.version) {
      return expoConfig.version;
    }
  } catch {
    // Dynamic import fallback for testing environments
  }
  return process.env.EXPO_PUBLIC_APP_VERSION || "1.0.0";
}

export function parseSnoozeTimestamp(raw: string | null): number | null {
  if (!raw) return null;
  const parsed = parseInt(raw, 10);
  return isNaN(parsed) ? null : parsed;
}

export function isSnoozeActive(snoozedUntil: number | null, now: number = Date.now()): boolean {
  return snoozedUntil !== null && now < snoozedUntil;
}

export async function isSoftUpdateSnoozed(
  now: number = Date.now(),
  storageOverride?: { getItem: (key: string) => Promise<string | null> },
): Promise<boolean> {
  try {
    let raw: string | null = null;
    if (storageOverride) {
      raw = await storageOverride.getItem(APP_UPDATE_SNOOZE_STORAGE_KEY);
    } else {
      const { secureStorage } = require("./storage.ts");
      raw = await secureStorage.getItem(APP_UPDATE_SNOOZE_STORAGE_KEY);
    }
    const snoozedUntil = parseSnoozeTimestamp(raw);
    return isSnoozeActive(snoozedUntil, now);
  } catch {
    return false;
  }
}

export async function snoozeSoftUpdate(
  now: number = Date.now(),
  storageOverride?: { setItem: (key: string, value: string) => Promise<void> },
): Promise<void> {
  try {
    const snoozedUntil = now + SNOOZE_DURATION_MS;
    if (storageOverride) {
      await storageOverride.setItem(APP_UPDATE_SNOOZE_STORAGE_KEY, String(snoozedUntil));
    } else {
      const { secureStorage } = require("./storage.ts");
      await secureStorage.setItem(APP_UPDATE_SNOOZE_STORAGE_KEY, String(snoozedUntil));
    }
  } catch {
    // Fail-open
  }
}

export async function clearUpdateSnooze(
  storageOverride?: { removeItem: (key: string) => Promise<void> },
): Promise<void> {
  try {
    if (storageOverride) {
      await storageOverride.removeItem(APP_UPDATE_SNOOZE_STORAGE_KEY);
    } else {
      const { secureStorage } = require("./storage.ts");
      await secureStorage.removeItem(APP_UPDATE_SNOOZE_STORAGE_KEY);
    }
  } catch {
    // Fail-open
  }
}

export function buildDefaultPlayStoreUrl(appId: string = APP_UPDATE_APPLICATION_ID): string {
  return `market://details?id=${appId}`;
}

export async function openAppUpdateStore(
  targetUrl?: string,
  linkingOverride?: { openURL: (url: string) => Promise<any> },
): Promise<void> {
  const primaryUrl = targetUrl || buildDefaultPlayStoreUrl();
  const webFallbackUrl = `https://play.google.com/store/apps/details?id=${APP_UPDATE_APPLICATION_ID}`;

  let linking = linkingOverride;
  if (!linking) {
    try {
      const { Linking } = require("react-native");
      linking = Linking;
    } catch {
      // Graceful fallback if native module cannot be loaded
    }
  }

  if (linking) {
    try {
      await linking.openURL(primaryUrl);
      return;
    } catch {
      // Fall back to web URL on failure (e.g. market:// not handled or filtered by package visibility)
    }

    try {
      await linking.openURL(webFallbackUrl);
    } catch {
      // Graceful fallback
    }
  }
}

export async function evaluateUpdateNeed(
  currentVersion: string,
  minVersion: string,
  latestVersion: string,
  updateUrl: string,
  now: number = Date.now(),
  storageOverride?: { getItem: (key: string) => Promise<string | null> },
): Promise<AppUpdateResult> {
  // If current version is less than min_version -> MUST FORCE UPDATE
  if (compareSemver(currentVersion, minVersion) < 0) {
    return {
      status: "force_update",
      currentVersion,
      minVersion,
      latestVersion,
      updateUrl,
    };
  }

  // If current version is less than latest_version -> SOFT UPDATE
  if (compareSemver(currentVersion, latestVersion) < 0) {
    const snoozed = await isSoftUpdateSnoozed(now, storageOverride);
    if (snoozed) {
      return { status: "up_to_date", currentVersion };
    }
    return {
      status: "soft_update",
      currentVersion,
      minVersion,
      latestVersion,
      updateUrl,
    };
  }

  return { status: "up_to_date", currentVersion };
}

export async function checkForAppUpdate(options: {
  currentVersionOverride?: string;
  now?: number;
  fetchConfig?: () => Promise<AppVersionConfigShape>;
  storageOverride?: {
    getItem: (key: string) => Promise<string | null>;
    setItem: (key: string, value: string) => Promise<void>;
  };
} = {}): Promise<AppUpdateResult> {
  const currentVersion = options.currentVersionOverride || getCurrentAppVersion();
  const now = options.now ?? Date.now();

  // Fail-open flag check: if disabled via environment variable, never block
  if (process.env.EXPO_PUBLIC_ENABLE_IN_APP_UPDATE_CHECK === "false") {
    return { status: "up_to_date", currentVersion };
  }

  // Fail-open network fetch: if offline or API returns error, return up_to_date safely
  try {
    let config: AppVersionConfigShape;
    if (options.fetchConfig) {
      config = await options.fetchConfig();
    } else {
      const { checkAppVersionApi } = require("./api.ts");
      config = await checkAppVersionApi();
    }

    if (!config || !config.enabled) {
      return { status: "up_to_date", currentVersion };
    }

    const targetUrl = config.update_url_android || buildDefaultPlayStoreUrl();
    return await evaluateUpdateNeed(
      currentVersion,
      config.min_version,
      config.latest_version,
      targetUrl,
      now,
      options.storageOverride,
    );
  } catch {
    // Fail-open: network failure or backend unavailable never prevents the user from using the app
    return { status: "up_to_date", currentVersion };
  }
}
