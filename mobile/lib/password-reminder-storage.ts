import { secureStorage } from "@/lib/storage";
import {
  calculateNextReminderStats,
  parsePasswordReminderStats,
  PASSWORD_REMINDER_STORAGE_KEY,
  type PasswordReminderStats,
} from "@/lib/password-reminder";

export async function loadPasswordReminderStats(): Promise<PasswordReminderStats> {
  try {
    const raw = await secureStorage.getItem(PASSWORD_REMINDER_STORAGE_KEY);
    return parsePasswordReminderStats(raw);
  } catch {
    return { count: 0, lastPromptAt: null };
  }
}

export async function dismissPasswordReminder(now: number = Date.now()): Promise<PasswordReminderStats> {
  const current = await loadPasswordReminderStats();
  const next = calculateNextReminderStats(current, now);
  try {
    await secureStorage.setItem(PASSWORD_REMINDER_STORAGE_KEY, JSON.stringify(next));
  } catch {
    // Graceful fallback if storage fails
  }
  return next;
}
