import {
  calculateNextImpressionStats,
  calculateNextScanStats,
  getAdInterstitialStorageKey,
  parseAdInterstitialStats,
  type AdInterstitialStats,
} from "./ads-policy.ts";

export interface AdStorageAdapter {
  getItem: (key: string) => Promise<string | null>;
  setItem: (key: string, value: string) => Promise<void>;
  removeItem?: (key: string) => Promise<void>;
}

let defaultStorageOverride: AdStorageAdapter | null = null;

export function setAdStorageOverride(override: AdStorageAdapter | null): void {
  defaultStorageOverride = override;
}

function getStorage(override?: AdStorageAdapter | null): AdStorageAdapter {
  if (override) return override;
  if (defaultStorageOverride) return defaultStorageOverride;
  const { secureStorage } = require("./storage.ts");
  return secureStorage;
}

export async function loadAdInterstitialStats(
  userId?: string | null,
  storageOverride?: AdStorageAdapter | null,
): Promise<AdInterstitialStats> {
  try {
    const storage = getStorage(storageOverride);
    const key = getAdInterstitialStorageKey(userId);
    const raw = await storage.getItem(key);
    return parseAdInterstitialStats(raw);
  } catch {
    return { countToday: 0, lastImpressionDate: null, localScanCount: 0 };
  }
}

export function getEffectiveScanCount(
  stats: AdInterstitialStats,
  backendScanCount?: number | null,
  profileAdFreeScansUsed?: number | null,
): number {
  const safeBackend =
    typeof backendScanCount === "number" && !Number.isNaN(backendScanCount) && backendScanCount >= 0
      ? Math.floor(backendScanCount)
      : 0;
  const safeProfile =
    typeof profileAdFreeScansUsed === "number" && !Number.isNaN(profileAdFreeScansUsed) && profileAdFreeScansUsed >= 0
      ? Math.floor(profileAdFreeScansUsed)
      : 0;
  return Math.max(stats.localScanCount, safeBackend, safeProfile);
}

export async function recordScan(
  userId?: string | null,
  backendScanCount?: number | null,
  profileAdFreeScansUsed?: number | null,
  storageOverride?: AdStorageAdapter | null,
): Promise<AdInterstitialStats> {
  const storage = getStorage(storageOverride);
  const key = getAdInterstitialStorageKey(userId);
  const current = await loadAdInterstitialStats(userId, storageOverride);
  const next = calculateNextScanStats(current, backendScanCount, profileAdFreeScansUsed);

  try {
    await storage.setItem(key, JSON.stringify(next));
  } catch (err) {
    if (__DEV__) {
      console.warn("[recordScan] Failed to persist ad interstitial stats:", err);
    }
  }

  return next;
}

export async function recordInterstitialImpression(
  userId?: string | null,
  now: number = Date.now(),
  storageOverride?: AdStorageAdapter | null,
): Promise<AdInterstitialStats> {
  const storage = getStorage(storageOverride);
  const key = getAdInterstitialStorageKey(userId);
  const current = await loadAdInterstitialStats(userId, storageOverride);
  const next = calculateNextImpressionStats(current, now);

  try {
    await storage.setItem(key, JSON.stringify(next));
  } catch (err) {
    if (__DEV__) {
      console.warn("[recordInterstitialImpression] Failed to persist ad interstitial stats:", err);
    }
  }

  return next;
}
