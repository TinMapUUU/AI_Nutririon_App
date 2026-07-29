import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import ts from "typescript";

const productModuleUrl = new URL(
  "../lib/subscriptionProducts.ts",
  import.meta.url,
);
const productModuleSource = await readFile(productModuleUrl, "utf8");
const transpiledProductModule = ts.transpileModule(productModuleSource, {
  compilerOptions: {
    module: ts.ModuleKind.ESNext,
    target: ts.ScriptTarget.ES2022,
  },
}).outputText;
const {
  createPremiumProductResolver,
  getPremiumPlanKey,
  isBackendPremiumProductAligned,
} = await import(
  `data:text/javascript;base64,${Buffer.from(transpiledProductModule).toString("base64")}`
);

const resolver = createPremiumProductResolver({
  premium_monthly: "test.monthly, play.monthly",
  premium_annual: ["test.annual", "appstore.annual"],
  premium_lifetime: "legacy.lifetime",
});

assert.equal(resolver.resolve("premium_monthly"), "premium_monthly");
assert.equal(resolver.resolve(" test.monthly "), "premium_monthly");
assert.equal(resolver.resolve("play.monthly"), "premium_monthly");
assert.equal(resolver.resolve("appstore.annual"), "premium_annual");
assert.equal(resolver.resolve("legacy.lifetime"), "premium_lifetime");
assert.equal(resolver.resolve("localized Premium title"), null);
assert.equal(resolver.resolve(null), null);
assert.equal(getPremiumPlanKey("premium_monthly"), "monthly");
assert.equal(getPremiumPlanKey("premium_annual"), "annual");
assert.equal(getPremiumPlanKey("premium_lifetime"), "lifetime");
assert.equal(getPremiumPlanKey(null), null);
assert.equal(
  isBackendPremiumProductAligned("premium_monthly", "premium_monthly"),
  true,
);
assert.equal(
  isBackendPremiumProductAligned("premium_monthly", "premium_annual"),
  false,
  "A stale backend plan must not complete sync after a plan switch.",
);
assert.equal(
  isBackendPremiumProductAligned(null, "premium_annual"),
  true,
);
assert.equal(isBackendPremiumProductAligned("premium_annual", null), false);

const ambiguousResolver = createPremiumProductResolver({
  premium_monthly: "duplicate.store.id",
  premium_annual: "duplicate.store.id",
});
assert.equal(
  ambiguousResolver.resolve("duplicate.store.id"),
  null,
  "Ambiguous aliases must fail closed.",
);

const storeSource = await readFile(
  new URL("../stores/subscriptionStore.ts", import.meta.url),
  "utf8",
);
assert.match(
  storeSource,
  /BACKEND_SYNC_RETRY_DELAYS_MS\s*=\s*\[0,\s*2_000,\s*8_000,\s*30_000\]/,
  "Backend sync retry offsets must remain 0, 2, 8 and 30 seconds.",
);
assert.match(
  storeSource,
  /currentPlanProductId:\s*PremiumProductId\s*\|\s*null/,
  "The subscription store must expose the normalized current product.",
);
assert.match(
  storeSource,
  /cancelBackendSyncRetries\(\)/,
  "Subscription lifecycle must cancel pending sync retries.",
);

console.log("Subscription mapping and retry contract checks passed.");
