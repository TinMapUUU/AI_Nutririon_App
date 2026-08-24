import test from "node:test";
import assert from "node:assert/strict";

import {
  getHeatmapStatus,
  getMicronutrientDetails,
  getRollingDateKeys,
  getTopContributors,
} from "../lib/profile-heatmap.ts";

function log(id, values = {}) {
  return {
    id,
    calories_total: values.calories ?? 0,
    protein_total_g: values.protein ?? 0,
    fiber_total_g: values.fiber ?? 0,
    vitamins: values.vitamins ?? null,
    minerals: values.minerals ?? null,
  };
}

function summary(overrides = {}) {
  return {
    total_calories: 1200,
    calorie_goal: 2000,
    total_protein_g: 90,
    protein_goal_g: 100,
    total_fiber_g: 12,
    total_vitamins: null,
    total_minerals: null,
    reference_goals: {},
    logs: [log("a", { calories: 800, protein: 60, fiber: 8 })],
    ...overrides,
  };
}

test("rolling heatmap always ends today and slides by local calendar day", () => {
  assert.deepEqual(getRollingDateKeys(new Date(2026, 7, 21, 12)), [
    "2026-08-15",
    "2026-08-16",
    "2026-08-17",
    "2026-08-18",
    "2026-08-19",
    "2026-08-20",
    "2026-08-21",
  ]);
  assert.equal(getRollingDateKeys(new Date(2026, 7, 22, 12))[6], "2026-08-22");
});

test("macro cells distinguish no data, below goal, reached goal, and tracked-only", () => {
  assert.equal(getHeatmapStatus(summary({ logs: [] }), "calories", true), "empty");
  assert.equal(getHeatmapStatus(summary(), "calories", true), "under");
  assert.equal(getHeatmapStatus(summary({ total_calories: 2100 }), "calories", true), "met");
  assert.equal(getHeatmapStatus(summary(), "protein", true), "under");
  assert.equal(getHeatmapStatus(summary(), "fiber", true), "tracked");
});

test("micronutrients stay locked for free and never infer an unsafe red state", () => {
  const vitamins = { vitamin_c_mg: 100 };
  const minerals = {
    calcium_mg: 1100,
    iron_mg: 20,
    magnesium_mg: 420,
    potassium_mg: 3600,
    zinc_mg: 12,
  };
  const complete = summary({
    logs: [log("a", { vitamins, minerals })],
    total_vitamins: vitamins,
    total_minerals: minerals,
    reference_goals: {
      vitamin_c_mg: 90,
      calcium_mg: 1000,
      iron_mg: 18,
      magnesium_mg: 400,
      potassium_mg: 3500,
      zinc_mg: 11,
    },
  });

  assert.equal(getHeatmapStatus(complete, "micronutrients", false), "locked");
  assert.equal(getHeatmapStatus(complete, "micronutrients", true), "met");
  assert.equal(getHeatmapStatus({ ...complete, total_vitamins: { vitamin_c_mg: 40 } }, "micronutrients", true), "under");
  assert.equal(getHeatmapStatus({ ...complete, logs: [log("a")] }, "micronutrients", true), "tracked");
});

test("detail helpers expose complete coverage and rank actual food contributions", () => {
  const data = summary({
    logs: [
      log("a", { calories: 300, vitamins: { vitamin_c_mg: 20 } }),
      log("b", { calories: 700, vitamins: { vitamin_c_mg: 40 } }),
    ],
    total_vitamins: { vitamin_c_mg: 60 },
    reference_goals: { vitamin_c_mg: 90 },
  });

  assert.equal(getTopContributors(data, "calories")[0].log.id, "b");
  const vitaminC = getMicronutrientDetails(data).find((row) => row.key === "vitamin_c_mg");
  assert.equal(vitaminC.complete, true);
  assert.equal(vitaminC.topLogId, "b");
});
