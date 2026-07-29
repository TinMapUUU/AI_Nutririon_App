const fs = require("fs");
const path = require("path");

const rootDir = path.resolve(__dirname, "..");

function read(relativePath) {
  return fs.readFileSync(path.join(rootDir, relativePath), "utf8");
}

const paywall = read("app/paywall.tsx");
const profile = read("app/(tabs)/profile.tsx");
const scan = read("app/(tabs)/scan.tsx");
const recipes = read("app/(tabs)/recipes.tsx");
const api = read("lib/api.ts");
const usageStore = read("stores/usageStore.ts");
const paymentsEn = JSON.parse(read("locales/en/payments.json"));
const paymentsVi = JSON.parse(read("locales/vi/payments.json"));

const errors = [];

function assertIncludes(source, fragment, message) {
  if (!source.includes(fragment)) {
    errors.push(message);
  }
}

function assertNotIncludes(source, fragment, message) {
  if (source.includes(fragment)) {
    errors.push(message);
  }
}

assertIncludes(api, '"/usage/summary"', "API client must use /usage/summary.");
assertIncludes(usageStore, "getUsageSummary", "Usage store must load the summary API.");
assertIncludes(profile, "useUsageStore", "Profile must render usage from the usage store.");
assertIncludes(profile, "formatResetDate", "Profile must format reset_at in the device locale.");
assertIncludes(paywall, "currentPlanProductId", "Paywall must consume the canonical current product.");
assertIncludes(paywall, "paywall.currentPlanBadge", "Paywall must mark the active card.");
assertIncludes(paywall, "paywall.monthlyAiAllowance", "Paywall must show the monthly allowance heading.");
assertIncludes(paywall, "paywall.foodScansPerMonth", "Paywall must show a separate scan allowance.");
assertIncludes(paywall, "paywall.recipeUsesPerMonth", "Paywall must show a separate recipe allowance.");
assertIncludes(scan, "getAIQuotaExhaustedDetail", "Scan must parse structured quota errors.");
assertIncludes(recipes, "getAIQuotaExhaustedDetail", "Recipes must parse structured quota errors.");
assertIncludes(recipes, "refreshUsage", "Recipe actions must refresh usage.");

for (const source of [paywall, paymentsEn, paymentsVi]) {
  const text = typeof source === "string" ? source : JSON.stringify(source);
  for (const forbidden of [
    "800 Recipe AI",
    "800 credits",
    "800 điểm",
    "scans/day",
    "lượt quét/ngày",
    "Unlimited AI",
    "AI không giới hạn",
  ]) {
    assertNotIncludes(text, forbidden, `Quota UI contains forbidden copy: ${forbidden}`);
  }
}

const benefitIds = [...paywall.matchAll(/"([a-zA-Z]+)",/g)]
  .map((match) => match[1])
  .filter((id) => ["adFree", "foodScan", "recipeAi", "advancedDiary"].includes(id));
if (new Set(benefitIds).size !== 4) {
  errors.push("Paywall must keep exactly four stable benefit ids.");
}

if (errors.length) {
  console.error("mobile quota UI check failed:");
  for (const error of errors) {
    console.error(`- ${error}`);
  }
  process.exit(1);
}

console.log("mobile quota UI check passed.");
