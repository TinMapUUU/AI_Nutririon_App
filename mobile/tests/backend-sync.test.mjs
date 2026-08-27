import assert from "node:assert/strict";
import test from "node:test";

import {
  BackendSyncError,
  classifyBackendSyncError,
  runBackendSyncWithRetry,
} from "../lib/backend-sync.ts";

test("backend sync failure classification distinguishes network, timeout, auth, and 5xx", () => {
  assert.equal(classifyBackendSyncError({ code: "ERR_NETWORK" }), "network");
  assert.equal(classifyBackendSyncError({ code: "ECONNABORTED" }), "timeout");
  assert.equal(classifyBackendSyncError({ response: { status: 401 } }), "auth_401");
  assert.equal(classifyBackendSyncError({ response: { status: 503 } }), "backend_5xx");
});

test("backend sync retries only bounded transient failures", async () => {
  let attempts = 0;
  const delays = [];
  const result = await runBackendSyncWithRetry(
    async () => {
      attempts += 1;
      if (attempts < 3) throw { code: "ERR_NETWORK" };
      return "ok";
    },
    { sleep: async (milliseconds) => delays.push(milliseconds) },
  );

  assert.equal(result, "ok");
  assert.equal(attempts, 3);
  assert.deepEqual(delays, [500, 1500]);
});

test("backend sync does not retry deterministic 4xx failures", async () => {
  let attempts = 0;
  await assert.rejects(
    runBackendSyncWithRetry(async () => {
      attempts += 1;
      throw { response: { status: 409 } };
    }),
    BackendSyncError,
  );
  assert.equal(attempts, 1);
});
