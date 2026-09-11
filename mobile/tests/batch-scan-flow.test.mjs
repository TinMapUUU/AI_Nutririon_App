import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

const scanSource = await readFile(new URL("../app/(tabs)/scan.tsx", import.meta.url), "utf8");
const storeSource = await readFile(new URL("../stores/foodStore.ts", import.meta.url), "utf8");
const apiTypesSource = await readFile(new URL("../types/api.ts", import.meta.url), "utf8");

test("batch result uses horizontal paging with independent result state", () => {
  assert.match(scanSource, /<FlatList/);
  assert.match(scanSource, /horizontal/);
  assert.match(scanSource, /pagingEnabled/);
  for (const field of ["asset", "result", "status", "error", "saved", "deleted"]) {
    assert.match(scanSource, new RegExp(`\\b${field}:`));
  }
});

test("batch queue and save flow preserve required contracts", () => {
  assert.match(scanSource, /MAX_BATCH_SIZE = 5/);
  assert.match(storeSource, /post<BatchScanResponse>\("\/ai-scan\/batch"/);
  assert.match(storeSource, /post<ConfirmScanResponse>\("\/ai-scan\/confirm"/);
  assert.match(apiTypesSource, /image_index: number/);
  assert.match(apiTypesSource, /status: BatchScanItemStatus/);
  assert.doesNotMatch(scanSource, /refundQuota|refund_quota|\/refund/);
});
