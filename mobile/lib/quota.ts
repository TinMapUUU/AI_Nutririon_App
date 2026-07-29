import type { AIQuotaExhaustedDetail } from "@/types/api";

function asRecord(value: unknown): Record<string, unknown> | null {
  return value !== null && typeof value === "object" && !Array.isArray(value)
    ? (value as Record<string, unknown>)
    : null;
}

function finiteNumber(value: unknown): number | null {
  const parsed = typeof value === "number" ? value : Number(value);
  return Number.isFinite(parsed) ? parsed : null;
}

export function getAIQuotaExhaustedDetail(error: unknown): AIQuotaExhaustedDetail | null {
  const errorRecord = asRecord(error);
  const response = asRecord(errorRecord?.response);
  const responseData = asRecord(response?.data);
  const detail = asRecord(responseData?.detail) ?? responseData;
  if (!detail || detail.code !== "ai_quota_exhausted") {
    return null;
  }

  const feature = detail.feature;
  const limit = finiteNumber(detail.limit);
  const used = finiteNumber(detail.used);
  const remaining = finiteNumber(detail.remaining);
  if (
    (feature !== "nutrition_scan" && feature !== "recipe_ai") ||
    typeof detail.plan !== "string" ||
    typeof detail.reset_at !== "string" ||
    limit === null ||
    used === null ||
    remaining === null
  ) {
    return null;
  }

  return {
    code: "ai_quota_exhausted",
    feature,
    limit: Math.max(0, limit),
    plan: detail.plan,
    remaining: Math.max(0, remaining),
    reset_at: detail.reset_at,
    used: Math.max(0, used),
  };
}

export function isPremiumQuotaPlan(plan: string): boolean {
  return plan === "premium_monthly" || plan === "premium_annual" || plan === "premium_lifetime";
}

export function formatResetDate(resetAt: string, locale: string): string | null {
  const date = new Date(resetAt);
  if (Number.isNaN(date.getTime())) {
    return null;
  }

  try {
    return new Intl.DateTimeFormat(locale, {
      dateStyle: "medium",
      timeStyle: "short",
    }).format(date);
  } catch {
    return null;
  }
}
