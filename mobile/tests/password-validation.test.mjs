import assert from "node:assert/strict";
import test from "node:test";

import {
  MIN_NEW_PASSWORD_LENGTH,
  getNewPasswordIssue,
} from "../lib/password-validation.ts";

test("new passwords require at least eight characters", () => {
  assert.equal(MIN_NEW_PASSWORD_LENGTH, 8);
  assert.equal(getNewPasswordIssue("short"), "too_short");
  assert.equal(getNewPasswordIssue("long-enough"), null);
});

test("password confirmation must match", () => {
  assert.equal(getNewPasswordIssue("long-enough", "different"), "mismatch");
  assert.equal(getNewPasswordIssue("long-enough", "long-enough"), null);
});
