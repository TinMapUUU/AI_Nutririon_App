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

const purchasePolicySource = await readFile(
  new URL("../lib/subscriptionPurchasePolicy.ts", import.meta.url),
  "utf8",
);
const transpiledPurchasePolicy = ts.transpileModule(purchasePolicySource, {
  compilerOptions: {
    module: ts.ModuleKind.ESNext,
    target: ts.ScriptTarget.ES2022,
  },
}).outputText;
const { getSubscriptionPurchaseState } = await import(
  `data:text/javascript;base64,${Buffer.from(transpiledPurchasePolicy).toString("base64")}`
);

assert.equal(
  getSubscriptionPurchaseState({
    error: null,
    isInitialized: true,
    isLoading: false,
    isPremium: false,
  }),
  "eligible",
);
assert.equal(
  getSubscriptionPurchaseState({
    error: null,
    isInitialized: true,
    isLoading: true,
    isPremium: false,
  }),
  "unknown",
);
assert.equal(
  getSubscriptionPurchaseState({
    error: "sync failed",
    isInitialized: true,
    isLoading: false,
    isPremium: false,
  }),
  "unknown",
);
assert.equal(
  getSubscriptionPurchaseState({
    error: "stale error",
    isInitialized: false,
    isLoading: true,
    isPremium: true,
  }),
  "active",
  "Confirmed Premium must stay purchase-blocked while refresh state changes.",
);

const resolver = createPremiumProductResolver({
  premium_monthly: "test.monthly, play.monthly",
  premium_annual: ["test.annual", "appstore.annual"],
  premium_lifetime: "legacy.lifetime",
});

assert.equal(resolver.resolve("premium_monthly"), "premium_monthly");
assert.equal(resolver.resolve("mupy_premium:monthly"), "premium_monthly");
assert.equal(resolver.resolve("mupy_premium:annual"), "premium_annual");
assert.equal(resolver.resolve("mupy_premium_lifetime"), "premium_lifetime");
assert.equal(resolver.resolve(" test.monthly "), "premium_monthly");
assert.equal(resolver.resolve("play.monthly"), "premium_monthly");
assert.equal(resolver.resolve("appstore.annual"), "premium_annual");
assert.equal(resolver.resolve("legacy.lifetime"), "premium_lifetime");
assert.equal(resolver.resolve("localized Premium title"), null);
assert.equal(resolver.resolve(null), null);

const defaultResolver = createPremiumProductResolver();
assert.equal(defaultResolver.resolve("mupy_premium:monthly"), "premium_monthly");
assert.equal(defaultResolver.resolve("mupy_premium:annual"), "premium_annual");
assert.equal(defaultResolver.resolve("mupy_premium_lifetime"), "premium_lifetime");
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

const activePurchaseGuardIndex = storeSource.indexOf(
  'purchase_blocked_active_subscription',
);
const unknownStateGuardIndex = storeSource.indexOf(
  'purchase_blocked_unknown_state',
);
const providerPurchaseIndex = storeSource.indexOf(
  'await purchaseRevenueCatPackage',
);
assert.ok(
  activePurchaseGuardIndex >= 0 &&
    unknownStateGuardIndex >= 0 &&
    providerPurchaseIndex >= 0 &&
    activePurchaseGuardIndex < providerPurchaseIndex &&
    unknownStateGuardIndex < providerPurchaseIndex,
  "Active or unknown subscription state must be rejected before the RevenueCat purchase call.",
);
assert.match(
  storeSource,
  /existingSnapshot\.hasActiveEntitlement/,
  "The store must re-check active entitlement state immediately before purchase.",
);

const paywallSource = await readFile(
  new URL("../app/paywall.tsx", import.meta.url),
  "utf8",
);
assert.doesNotMatch(
  paywallSource,
  /paywall\.switchPlan/,
  "The MVP paywall must not advertise unsupported plan switching.",
);
assert.match(
  paywallSource,
  /const purchaseActionsLocked = subscriptionPurchaseState !== "eligible"/,
  "The paywall must fail closed for active or unknown subscription state.",
);
assert.match(
  paywallSource,
  /if \(isPremium\) \{\s*await handleManageSubscription\(\);\s*return;\s*\}/,
  "The subscribe handler must route active Premium users to plan management before purchase.",
);

console.log("Subscription mapping, retry and purchase-guard contract checks passed.");
