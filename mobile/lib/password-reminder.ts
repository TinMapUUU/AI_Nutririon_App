import type { User as SupabaseUser } from "@supabase/supabase-js";
import { isGoogleOnlyUser } from "./auth-methods.ts";

export const PASSWORD_REMINDER_STORAGE_KEY = "mupy.password_reminder_stats";

export const MIN_ACCOUNT_AGE_MS = 2 * 24 * 60 * 60 * 1000; // 2 days
export const REMINDER_INTERVAL_MS = 7 * 24 * 60 * 60 * 1000; // 7 days
export const MAX_REMINDER_COUNT = 3;

export type PasswordReminderStats = {
  count: number;
  lastPromptAt: number | null;
};

export function parsePasswordReminderStats(raw: string | null): PasswordReminderStats {
  if (!raw) {
    return { count: 0, lastPromptAt: null };
  }
  try {
    const parsed = JSON.parse(raw);
    return {
      count: typeof parsed?.count === "number" ? parsed.count : 0,
      lastPromptAt: typeof parsed?.lastPromptAt === "number" ? parsed.lastPromptAt : null,
    };
  } catch {
    return { count: 0, lastPromptAt: null };
  }
}

export function calculateNextReminderStats(
  current: PasswordReminderStats,
  now: number = Date.now(),
): PasswordReminderStats {
  return {
    count: current.count + 1,
    lastPromptAt: now,
  };
}

export function shouldShowPasswordReminder(
  user: SupabaseUser | null | undefined,
  stats: PasswordReminderStats | null,
  now: number = Date.now(),
): boolean {
  if (!user || !isGoogleOnlyUser(user)) {
    return false;
  }

  // Account creation age check (wait at least 2 days after signup)
  if (user.created_at) {
    const createdAtMs = new Date(user.created_at).getTime();
    if (!isNaN(createdAtMs) && now - createdAtMs < MIN_ACCOUNT_AGE_MS) {
      return false;
    }
  }

  const promptCount = stats?.count ?? 0;
  if (promptCount >= MAX_REMINDER_COUNT) {
    return false;
  }

  const lastPromptAt = stats?.lastPromptAt ?? null;
  if (lastPromptAt !== null && now - lastPromptAt < REMINDER_INTERVAL_MS) {
    return false;
  }

  return true;
}
