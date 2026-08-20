export type Daypart = "morning" | "afternoon" | "evening";

export type CalorieState = {
  consumed: number;
  progress: number;
  remaining: number | null;
  target: number | null;
};

export function getDaypart(hour: number): Daypart {
  if (hour >= 5 && hour < 12) return "morning";
  if (hour >= 12 && hour < 18) return "afternoon";
  return "evening";
}

export function getCalorieState(consumed: number, target: number): CalorieState {
  const safeConsumed = normalizeNonnegativeNumber(consumed);
  const safeTarget = Number.isFinite(target) && target > 0 ? target : null;
  return {
    consumed: safeConsumed,
    progress: safeTarget ? Math.min(safeConsumed / safeTarget, 1) : 0,
    remaining: safeTarget ? safeTarget - safeConsumed : null,
    target: safeTarget,
  };
}

export function normalizeNonnegativeNumber(value: number): number {
  return Number.isFinite(value) && value > 0 ? value : 0;
}

export function canReuseDailySummary(
  hasSummary: boolean,
  lastFetchDate: string | null,
  requestedDate: string,
): boolean {
  return hasSummary && lastFetchDate === requestedDate;
}
