import {
  calculateNextReminderStats,
  parsePasswordReminderStats,
  getPasswordReminderStorageKey,
  type PasswordReminderStats,
  type ProfilePasswordReminderData,
} from "./password-reminder.ts";

export interface PasswordReminderStorageAdapter {
  getItem: (key: string) => Promise<string | null>;
  setItem: (key: string, value: string) => Promise<void>;
  removeItem?: (key: string) => Promise<void>;
}

let defaultStorageOverride: PasswordReminderStorageAdapter | null = null;

export function setPasswordReminderStorageOverride(
  override: PasswordReminderStorageAdapter | null,
): void {
  defaultStorageOverride = override;
}

function getStorage(
  override?: PasswordReminderStorageAdapter | null,
): PasswordReminderStorageAdapter {
  if (override) return override;
  if (defaultStorageOverride) return defaultStorageOverride;
  const { secureStorage } = require("./storage.ts");
  return secureStorage;
}

export async function loadPasswordReminderStats(
  userId?: string | null,
  storageOverride?: PasswordReminderStorageAdapter | null,
): Promise<PasswordReminderStats> {
  try {
    const storage = getStorage(storageOverride);
    const key = getPasswordReminderStorageKey(userId);
    const raw = await storage.getItem(key);
    return parsePasswordReminderStats(raw);
  } catch {
    return { count: 0, lastPromptAt: null };
  }
}

export async function dismissPasswordReminder(
  userId?: string | null,
  now: number = Date.now(),
  baseStats?: PasswordReminderStats | ProfilePasswordReminderData | null,
  storageOverride?: PasswordReminderStorageAdapter | null,
): Promise<PasswordReminderStats> {
  const localStats = await loadPasswordReminderStats(userId, storageOverride);
  const rawBaseCount =
    (baseStats as PasswordReminderStats)?.count ??
    (baseStats as ProfilePasswordReminderData)?.password_prompt_count ??
    0;
  const validBaseCount =
    typeof rawBaseCount === "number" && !Number.isNaN(rawBaseCount) ? rawBaseCount : 0;
  const validLocalCount =
    typeof localStats.count === "number" && !Number.isNaN(localStats.count) ? localStats.count : 0;
  const baseCount = Math.max(validLocalCount, validBaseCount);

  const rawBaseLastPromptAt =
    typeof (baseStats as PasswordReminderStats)?.lastPromptAt === "number"
      ? (baseStats as PasswordReminderStats).lastPromptAt!
      : (baseStats as ProfilePasswordReminderData)?.password_prompt_last_at
        ? new Date((baseStats as ProfilePasswordReminderData).password_prompt_last_at!).getTime()
        : 0;
  const validBaseLastPromptAt =
    typeof rawBaseLastPromptAt === "number" &&
    !Number.isNaN(rawBaseLastPromptAt) &&
    rawBaseLastPromptAt > 0
      ? rawBaseLastPromptAt
      : 0;
  const validLocalLastPromptAt =
    typeof localStats.lastPromptAt === "number" &&
    !Number.isNaN(localStats.lastPromptAt) &&
    localStats.lastPromptAt > 0
      ? localStats.lastPromptAt
      : 0;
  const baseLastPromptAt = Math.max(validLocalLastPromptAt, validBaseLastPromptAt);

  const current: PasswordReminderStats = {
    count: baseCount,
    lastPromptAt: baseLastPromptAt > 0 ? baseLastPromptAt : null,
  };
  const next = calculateNextReminderStats(current, now);
  try {
    const storage = getStorage(storageOverride);
    const key = getPasswordReminderStorageKey(userId);
    await storage.setItem(key, JSON.stringify(next));
  } catch {
    // Graceful fallback if storage fails
  }
  return next;
}
