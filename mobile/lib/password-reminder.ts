import type { User as SupabaseUser } from "@supabase/supabase-js";
import { isGoogleOnlyUser } from "./auth-methods.ts";

export const MIN_ACCOUNT_AGE_MS = 2 * 24 * 60 * 60 * 1000; // 2 days
export const REMINDER_INTERVAL_MS = 7 * 24 * 60 * 60 * 1000; // 7 days
export const MAX_REMINDER_COUNT = 3;
export const DEFAULT_PASSWORD_REMINDER_STORAGE_KEY = "mupy_password_reminder_stats";
export const PASSWORD_REMINDER_STORAGE_KEY = DEFAULT_PASSWORD_REMINDER_STORAGE_KEY;

export function getPasswordReminderStorageKey(userId?: string | null): string {
  return userId ? `mupy_password_reminder_stats_${userId}` : DEFAULT_PASSWORD_REMINDER_STORAGE_KEY;
}

export type PasswordReminderStats = {
  count: number;
  lastPromptAt: number | null;
};

export type ProfilePasswordReminderData = {
  has_password?: boolean | null;
  password_prompt_count?: number | null;
  password_prompt_last_at?: string | number | null;
};

export function parsePasswordReminderStats(raw: string | null): PasswordReminderStats {
  if (!raw) {
    return { count: 0, lastPromptAt: null };
  }
  try {
    const parsed = JSON.parse(raw);
    return {
      count:
        typeof parsed?.count === "number" && !Number.isNaN(parsed.count)
          ? parsed.count
          : 0,
      lastPromptAt:
        typeof parsed?.lastPromptAt === "number" && !Number.isNaN(parsed.lastPromptAt)
          ? parsed.lastPromptAt
          : null,
    };
  } catch {
    return { count: 0, lastPromptAt: null };
  }
}

export function calculateNextReminderStats(
  current: PasswordReminderStats | ProfilePasswordReminderData | null | undefined,
  now: number = Date.now(),
): PasswordReminderStats {
  const rawCount =
    (current as PasswordReminderStats)?.count ??
    (current as ProfilePasswordReminderData)?.password_prompt_count ??
    0;
  const count =
    typeof rawCount === "number" && !Number.isNaN(rawCount) ? rawCount : 0;
  return {
    count: count + 1,
    lastPromptAt: now,
  };
}

export function shouldShowPasswordReminder(
  user: SupabaseUser | null | undefined,
  profileOrStats: ProfilePasswordReminderData | PasswordReminderStats | null | undefined,
  now: number = Date.now(),
): boolean {
  if (!user || !isGoogleOnlyUser(user)) {
    return false;
  }

  // Profile-based has_password flag takes absolute precedence
  if ((profileOrStats as ProfilePasswordReminderData)?.has_password === true) {
    return false;
  }

  // Mobile fallback: user_metadata.mupy_password_set === true prevents prompt if profile backfill is missing
  if (user.user_metadata?.mupy_password_set === true) {
    return false;
  }

  // Account creation age check (wait at least 2 days after signup)
  if (user.created_at) {
    const createdAtMs = new Date(user.created_at).getTime();
    if (!isNaN(createdAtMs) && now - createdAtMs < MIN_ACCOUNT_AGE_MS) {
      return false;
    }
  }

  const promptCount =
    (profileOrStats as ProfilePasswordReminderData)?.password_prompt_count ??
    (profileOrStats as PasswordReminderStats)?.count ??
    0;

  if (promptCount >= MAX_REMINDER_COUNT) {
    return false;
  }

  const rawLastPrompt =
    (profileOrStats as ProfilePasswordReminderData)?.password_prompt_last_at ??
    (profileOrStats as PasswordReminderStats)?.lastPromptAt;

  if (rawLastPrompt != null) {
    const lastPromptAt =
      typeof rawLastPrompt === "number"
        ? rawLastPrompt
        : new Date(rawLastPrompt).getTime();
    if (!isNaN(lastPromptAt) && now - lastPromptAt < REMINDER_INTERVAL_MS) {
      return false;
    }
  }

  return true;
}
