import type { DailySummary, FoodLogResponse } from "@/types/api";

export type HeatmapMetric = "calories" | "protein" | "fiber" | "micronutrients";
export type HeatmapStatus = "empty" | "under" | "met" | "tracked" | "locked" | "unavailable";

export const HEATMAP_METRICS: HeatmapMetric[] = [
  "calories",
  "protein",
  "fiber",
  "micronutrients",
];

export const HEATMAP_MICRONUTRIENTS = [
  { group: "vitamins", key: "vitamin_c_mg", labelKey: "scan.nutrientLabels.vitaminC", unit: "mg" },
  { group: "minerals", key: "calcium_mg", labelKey: "scan.nutrientLabels.calcium", unit: "mg" },
  { group: "minerals", key: "iron_mg", labelKey: "scan.nutrientLabels.iron", unit: "mg" },
  { group: "minerals", key: "magnesium_mg", labelKey: "scan.nutrientLabels.magnesium", unit: "mg" },
  { group: "minerals", key: "potassium_mg", labelKey: "scan.nutrientLabels.potassium", unit: "mg" },
  { group: "minerals", key: "zinc_mg", labelKey: "scan.nutrientLabels.zinc", unit: "mg" },
] as const;

export type MicronutrientDetail = {
  amount: number | null;
  complete: boolean;
  goal: number | null;
  group: "vitamins" | "minerals";
  key: string;
  labelKey: string;
  topLogId: string | null;
  unit: string;
};

export function toLocalDateKey(date: Date): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

export function getRollingDateKeys(referenceDate = new Date(), days = 7): string[] {
  return Array.from({ length: days }, (_, index) => {
    const date = new Date(referenceDate);
    date.setHours(12, 0, 0, 0);
    date.setDate(date.getDate() - (days - index - 1));
    return toLocalDateKey(date);
  });
}

export function getHeatmapStatus(
  summary: DailySummary | null,
  metric: HeatmapMetric,
  isPremium: boolean,
): HeatmapStatus {
  if (metric === "micronutrients" && !isPremium) {
    return "locked";
  }
  if (!summary?.logs.length) {
    return "empty";
  }

  if (metric === "calories") {
    return statusAgainstGoal(summary.total_calories, summary.calorie_goal);
  }
  if (metric === "protein") {
    return statusAgainstGoal(summary.total_protein_g, summary.protein_goal_g);
  }
  if (metric === "fiber") {
    return summary.total_fiber_g > 0 ? "tracked" : "empty";
  }

  const rows = getMicronutrientDetails(summary);
  const completeRows = rows.filter((row) => row.complete && row.amount != null && row.goal != null);
  if (completeRows.length !== rows.length) {
    return rows.some((row) => row.amount != null) ? "tracked" : "empty";
  }
  return completeRows.every((row) => (row.amount ?? 0) >= (row.goal ?? Number.POSITIVE_INFINITY))
    ? "met"
    : "under";
}

export function getMicronutrientDetails(summary: DailySummary): MicronutrientDetail[] {
  return HEATMAP_MICRONUTRIENTS.map((definition) => {
    const totals = definition.group === "vitamins" ? summary.total_vitamins : summary.total_minerals;
    const amount = finiteOrNull(totals?.[definition.key]);
    const goal = finiteOrNull(summary.reference_goals?.[definition.key]);
    const complete = Boolean(
      summary.logs.length
      && summary.logs.every((log) => {
        const values = definition.group === "vitamins" ? log.vitamins : log.minerals;
        return finiteOrNull(values?.[definition.key]) != null;
      }),
    );
    const topLog = [...summary.logs]
      .filter((log) => getLogMicronutrient(log, definition.group, definition.key) > 0)
      .sort(
        (left, right) =>
          getLogMicronutrient(right, definition.group, definition.key)
          - getLogMicronutrient(left, definition.group, definition.key),
      )[0];

    return {
      amount,
      complete,
      goal,
      group: definition.group,
      key: definition.key,
      labelKey: definition.labelKey,
      topLogId: topLog?.id ?? null,
      unit: definition.unit,
    };
  });
}

export function getTopContributors(
  summary: DailySummary,
  metric: Exclude<HeatmapMetric, "micronutrients">,
  limit = 3,
): Array<{ amount: number; log: FoodLogResponse }> {
  return summary.logs
    .map((log) => ({ amount: getLogMetric(log, metric), log }))
    .filter((item) => item.amount > 0)
    .sort((left, right) => right.amount - left.amount)
    .slice(0, limit);
}

function statusAgainstGoal(value: number, goal: number | null): HeatmapStatus {
  if (!Number.isFinite(value) || value <= 0) {
    return "empty";
  }
  if (!Number.isFinite(goal) || (goal ?? 0) <= 0) {
    return "tracked";
  }
  return value >= (goal ?? 0) ? "met" : "under";
}

function getLogMetric(
  log: FoodLogResponse,
  metric: Exclude<HeatmapMetric, "micronutrients">,
): number {
  if (metric === "calories") {
    return log.calories_total;
  }
  if (metric === "protein") {
    return log.protein_total_g;
  }
  return log.fiber_total_g ?? 0;
}

function getLogMicronutrient(
  log: FoodLogResponse,
  group: "vitamins" | "minerals",
  key: string,
): number {
  const values = group === "vitamins" ? log.vitamins : log.minerals;
  return finiteOrNull(values?.[key]) ?? 0;
}

function finiteOrNull(value: unknown): number | null {
  return typeof value === "number" && Number.isFinite(value) && value >= 0 ? value : null;
}
