import assert from "node:assert/strict";
import test from "node:test";

import { constraintLabelKey, formatCoachConstraintLabel } from "../lib/coach-labels.ts";

test("coach constraint labels localize known machine values", () => {
  const labels = { gain_muscle: "Tăng cơ", exclude_pork: "Không thịt heo" };

  assert.equal(formatCoachConstraintLabel("gain_muscle", labels), "Tăng cơ");
  assert.equal(formatCoachConstraintLabel("exclude:pork", labels), "Không thịt heo");
  assert.equal(constraintLabelKey("Higher Protein"), "higher_protein");
});

test("coach constraint labels preserve custom user text", () => {
  assert.equal(formatCoachConstraintLabel("Cá thu", {}), "Cá thu");
});
