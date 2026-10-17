import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

test("underage weight loss alert copy exists in both vi and en auth locales", async () => {
  const viRaw = await readFile(new URL("../locales/vi/auth.json", import.meta.url), "utf8");
  const enRaw = await readFile(new URL("../locales/en/auth.json", import.meta.url), "utf8");

  const vi = JSON.parse(viRaw);
  const en = JSON.parse(enRaw);

  assert.ok(vi.onboarding?.alerts?.under18WeightLossTitle);
  assert.ok(vi.onboarding?.alerts?.under18WeightLossMessage);
  assert.ok(vi.onboarding?.alerts?.switchToMaintain);

  assert.ok(en.onboarding?.alerts?.under18WeightLossTitle);
  assert.ok(en.onboarding?.alerts?.under18WeightLossMessage);
  assert.ok(en.onboarding?.alerts?.switchToMaintain);

  assert.match(vi.onboarding.alerts.under18WeightLossTitle, /vị thành niên|sức khỏe/i);
  assert.match(vi.onboarding.alerts.switchToMaintain, /Duy trì/i);

  assert.match(en.onboarding.alerts.under18WeightLossTitle, /Adolescent|Health/i);
  assert.match(en.onboarding.alerts.switchToMaintain, /Maintain/i);
});

import { isUnderageWeightLoss422Error } from "../lib/underage-goal.ts";

test("underage 422 error classification recognizes underage weight loss responses", () => {
  // 1. Underage user selecting lose_weight with HTTP 422 (Vietnamese detail)
  const err422Vi = { response: { status: 422, data: { detail: "Người dưới 18 tuổi không nên áp dụng chế độ ăn cắt giảm calo" } } };
  assert.equal(isUnderageWeightLoss422Error(err422Vi, 15, "lose_weight"), true);

  // 2. Underage user selecting lose_weight with HTTP 422 (English detail)
  const err422En = { response: { status: 422, data: { detail: "Individuals under 18 should not follow calorie-deficit regimens" } } };
  assert.equal(isUnderageWeightLoss422Error(err422En, 16, "lose_weight"), true);

  // 3. Underage user selecting lose_weight with client-side/pre-network error
  const errClient = new Error("Network Error");
  assert.equal(isUnderageWeightLoss422Error(errClient, 14, "lose_weight"), true);

  // 4. Adult user (age 25) selecting lose_weight with general 422 (e.g. invalid height) -> false
  const errGeneric = { response: { status: 422, data: { detail: "Invalid height_cm" } } };
  assert.equal(isUnderageWeightLoss422Error(errGeneric, 25, "lose_weight"), false);

  // 5. Adult user with deficit > 1000 warning in 422 detail -> true
  const errDeficitVi = { response: { status: 422, data: { detail: "Cảnh báo: Mức thâm hụt calo vượt quá ngưỡng an toàn" } } };
  assert.equal(isUnderageWeightLoss422Error(errDeficitVi, 25, "lose_weight"), true);

  const errDeficitEn = { response: { status: 422, data: { detail: "Warning: Calorie deficit exceeds safe threshold" } } };
  assert.equal(isUnderageWeightLoss422Error(errDeficitEn, 30, "lose_weight"), true);

  // 6. Underage user selecting maintain -> false
  assert.equal(isUnderageWeightLoss422Error(err422Vi, 16, "maintain"), false);

  // 7. Underage user selecting gain_muscle -> false
  assert.equal(isUnderageWeightLoss422Error(err422Vi, 17, "gain_muscle"), false);

  // 8. FastAPI validation error format (array of detail objects)
  const errFastApiArray = {
    response: {
      status: 422,
      data: {
        detail: [{ loc: ["body", "daily_calories"], msg: "Mức thâm hụt calo vượt quá 1000", type: "value_error" }],
      },
    },
  };
  assert.equal(isUnderageWeightLoss422Error(errFastApiArray, 28, "lose_weight"), true);

  // 9. Null, undefined, empty inputs -> false, no exceptions thrown
  assert.equal(isUnderageWeightLoss422Error(null, null, null), false);
  assert.equal(isUnderageWeightLoss422Error(undefined, undefined, undefined), false);
  assert.equal(isUnderageWeightLoss422Error({}, null, "lose_weight"), false);
  assert.equal(isUnderageWeightLoss422Error({ status: 500 }, 25, "lose_weight"), false);
});
