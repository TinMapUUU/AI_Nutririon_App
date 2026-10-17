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

test("underage 422 error classification recognizes underage weight loss responses", () => {
  function classifyUnderageWeightLossError(err, userAge, goal) {
    const isWeightLoss = goal === "lose_weight";
    const isUnderageWeightLoss = isWeightLoss && userAge !== null && userAge < 18;
    const detail = typeof err?.response?.data?.detail === "string" ? err.response.data.detail : "";
    const is422Underage =
      (err?.response?.status === 422 || err?.status === 422) &&
      isWeightLoss &&
      ((userAge !== null && userAge < 18) ||
        detail.includes("18") ||
        detail.includes("thâm hụt") ||
        detail.includes("deficit"));
    return isUnderageWeightLoss || is422Underage;
  }

  // 1. Underage user selecting lose_weight with HTTP 422
  const err422 = { response: { status: 422, data: { detail: "Người dưới 18 tuổi không nên áp dụng chế độ ăn cắt giảm calo" } } };
  assert.equal(classifyUnderageWeightLossError(err422, 15, "lose_weight"), true);

  // 2. Adult user (age 25) selecting lose_weight with general 422 (e.g. invalid height) -> false
  const errGeneric = { response: { status: 422, data: { detail: "Invalid height_cm" } } };
  assert.equal(classifyUnderageWeightLossError(errGeneric, 25, "lose_weight"), false);

  // 3. User with deficit > 1000 warning in 422 detail -> true
  const errDeficit = { response: { status: 422, data: { detail: "Cảnh báo: Mức thâm hụt calo vượt quá ngưỡng an toàn" } } };
  assert.equal(classifyUnderageWeightLossError(errDeficit, 25, "lose_weight"), true);

  // 4. Underage user selecting maintain -> false
  assert.equal(classifyUnderageWeightLossError(err422, 16, "maintain"), false);
});
