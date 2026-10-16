import { secureStorage } from "@/lib/storage";
import {
  calculateNextReminderStats,
  parsePasswordReminderStats,
  getPasswordReminderStorageKey,
  type PasswordReminderStats,
} from "@/lib/password-reminder";

export async function loadPasswordReminderStats(
  userId?: string | null,
): Promise<PasswordReminderStats> {
  try {
    const key = getPasswordReminderStorageKey(userId);
    const raw = await secureStorage.getItem(key);
    return parsePasswordReminderStats(raw);
  } catch {
    return { count: 0, lastPromptAt: null };
  }
}

export async function dismissPasswordReminder(
  userId?: string | null,
  now: number = Date.now(),
): Promise<PasswordReminderStats> {
  const current = await loadPasswordReminderStats(userId);
  const next = calculateNextReminderStats(current, now);
  try {
    const key = getPasswordReminderStorageKey(userId);
    await secureStorage.setItem(key, JSON.stringify(next));
  } catch {
    // Graceful fallback if storage fails
  }
  return next;
}
