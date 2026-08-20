import assert from "node:assert/strict";
import test from "node:test";

import {
  canReuseDailySummary,
  getCalorieState,
  getDaypart,
} from "../lib/home.ts";

test("calorie state handles normal, over-target, missing, and invalid values", () => {
  assert.deepEqual(getCalorieState(1620, 2100), {
    consumed: 1620,
    progress: 1620 / 2100,
    remaining: 480,
    target: 2100,
  });
  assert.deepEqual(getCalorieState(2280, 2100), {
    consumed: 2280,
    progress: 1,
    remaining: -180,
    target: 2100,
  });
  assert.deepEqual(getCalorieState(Number.NaN, 0), {
    consumed: 0,
    progress: 0,
    remaining: null,
    target: null,
  });
});

test("cached daily summary is never reused for another day", () => {
  assert.equal(canReuseDailySummary(true, "2026-08-18", "2026-08-18"), true);
  assert.equal(canReuseDailySummary(true, "2026-08-17", "2026-08-18"), false);
  assert.equal(canReuseDailySummary(false, "2026-08-18", "2026-08-18"), false);
});

test("daypart follows local device hour boundaries", () => {
  assert.equal(getDaypart(5), "morning");
  assert.equal(getDaypart(12), "afternoon");
  assert.equal(getDaypart(18), "evening");
});
