import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";
import { isUnderageWeightLoss422Error } from "../lib/underage-goal.ts";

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

test("422 Pydantic with input:180 for adult seeking weight loss does NOT trigger underage weight loss alert", () => {
  const errPydantic180 = {
    response: {
      status: 422,
      data: {
        detail: [
          {
            loc: ["body", "height_cm"],
            msg: "Input should be less than or equal to 300",
            input: 180,
            type: "less_than_equal",
          },
        ],
      },
    },
  };
  // Adult (age 25) selecting lose_weight with error containing "180" must NOT trigger underage dialog
  assert.equal(isUnderageWeightLoss422Error(errPydantic180, 25, "lose_weight"), false);
});

test("422 calorie deficit warning for adult seeking weight loss does NOT trigger underage alert (shows normal error)", () => {
  const errDeficitVi = {
    response: {
      status: 422,
      data: { detail: "Cảnh báo: Mức thâm hụt calo vượt quá ngưỡng an toàn (> 1000 kcal/ngày)" },
    },
  };
  // Adult user (age 25) with deficit > 1000 must NOT trigger the underage dialog
  assert.equal(isUnderageWeightLoss422Error(errDeficitVi, 25, "lose_weight"), false);

  const errDeficitEn = {
    response: {
      status: 422,
      data: { detail: "Warning: Calorie deficit exceeds safe threshold (> 1000 kcal/day)" },
    },
  };
  assert.equal(isUnderageWeightLoss422Error(errDeficitEn, 30, "lose_weight"), false);
});

test("underage user selecting weight loss with backend 422 UNDER_18_WEIGHT_LOSS code triggers alert", () => {
  const err422Code = {
    response: {
      status: 422,
      data: {
        detail: {
          code: "UNDER_18_WEIGHT_LOSS",
          message: "Người dưới 18 tuổi không nên áp dụng chế độ ăn cắt giảm calo",
        },
      },
    },
  };
  assert.equal(isUnderageWeightLoss422Error(err422Code, 15, "lose_weight"), true);
});

test("underage user selecting weight loss with client-side or network error triggers alert", () => {
  const errClient = new Error("Network Error");
  assert.equal(isUnderageWeightLoss422Error(errClient, 14, "lose_weight"), true);
});

test("user with unknown age on client receiving backend 422 UNDER_18_WEIGHT_LOSS code triggers alert", () => {
  const err422Code = {
    response: {
      status: 422,
      data: {
        detail: {
          code: "UNDER_18_WEIGHT_LOSS",
          message: "Individuals under 18 should not follow calorie-deficit regimens",
        },
      },
    },
  };
  assert.equal(isUnderageWeightLoss422Error(err422Code, null, "lose_weight"), true);
  assert.equal(isUnderageWeightLoss422Error(err422Code, undefined, "lose_weight"), true);
});

test("FastAPI array detail with UNDER_18_WEIGHT_LOSS code triggers alert", () => {
  const errFastApiArray = {
    response: {
      status: 422,
      data: {
        detail: [{ code: "UNDER_18_WEIGHT_LOSS", msg: "Under 18 weight loss blocked" }],
      },
    },
  };
  assert.equal(isUnderageWeightLoss422Error(errFastApiArray, null, "lose_weight"), true);
});

test("underage user selecting maintain or gain_muscle does NOT trigger underage weight loss alert", () => {
  const errGeneric = { response: { status: 422, data: { detail: "Invalid value" } } };
  assert.equal(isUnderageWeightLoss422Error(errGeneric, 16, "maintain"), false);
  assert.equal(isUnderageWeightLoss422Error(errGeneric, 17, "gain_muscle"), false);
});

test("adult user selecting maintain does NOT trigger underage weight loss alert", () => {
  const errGeneric = { response: { status: 422, data: { detail: "Invalid value" } } };
  assert.equal(isUnderageWeightLoss422Error(errGeneric, 25, "maintain"), false);
});

test("null, undefined, empty, or 500 error inputs return false safely", () => {
  assert.equal(isUnderageWeightLoss422Error(null, null, null), false);
  assert.equal(isUnderageWeightLoss422Error(undefined, undefined, undefined), false);
  assert.equal(isUnderageWeightLoss422Error({}, null, "lose_weight"), false);
  assert.equal(isUnderageWeightLoss422Error({ status: 500 }, 25, "lose_weight"), false);
  assert.equal(isUnderageWeightLoss422Error({ status: 500 }, 15, "lose_weight"), false);
  assert.equal(isUnderageWeightLoss422Error({ response: { status: 500 } }, 15, "lose_weight"), false);
  assert.equal(isUnderageWeightLoss422Error({ response: { status: 401 } }, 15, "lose_weight"), false);
});
