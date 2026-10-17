import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const scriptDirectory = path.dirname(fileURLToPath(import.meta.url));
const mobileRoot = path.resolve(scriptDirectory, "..");
const themePath = path.join(mobileRoot, "constants", "theme.ts");
const appConfigPath = path.join(mobileRoot, "app.json");
const androidGradlePath = path.join(mobileRoot, "android", "app", "build.gradle");
const lightColorsPath = path.join(
  mobileRoot,
  "android",
  "app",
  "src",
  "main",
  "res",
  "values",
  "colors.xml",
);
const darkColorsPath = path.join(
  mobileRoot,
  "android",
  "app",
  "src",
  "main",
  "res",
  "values-night",
  "colors.xml",
);

const themeSource = fs.readFileSync(themePath, "utf8");
const appConfig = JSON.parse(fs.readFileSync(appConfigPath, "utf8"));
const androidGradle = fs.readFileSync(androidGradlePath, "utf8");
const lightColors = fs.readFileSync(lightColorsPath, "utf8");
const darkColors = fs.readFileSync(darkColorsPath, "utf8");

const adaptiveResources = new Set(
  [...themeSource.matchAll(/adaptiveColor\("(theme_[a-z_]+)"/g)].map((match) => match[1]),
);
const fallbackEntries = [...themeSource.matchAll(/^\s{2}(theme_[a-z_]+):\s+"(@[^"]+)",$/gm)];
const fallbackResources = new Set(fallbackEntries.map((match) => match[1]));
const legacyAppResources = new Set(["@color/colorPrimary", "@color/splashscreen_background"]);
const lightResources = new Set(
  [...lightColors.matchAll(/<color name="(theme_[a-z_]+)">/g)].map((match) => match[1]),
);
const darkResources = new Set(
  [...darkColors.matchAll(/<color name="(theme_[a-z_]+)">/g)].map((match) => match[1]),
);

function missingFrom(resources) {
  return [...adaptiveResources].filter((resource) => !resources.has(resource));
}

const missingFallbacks = missingFrom(fallbackResources);
const missingLightResources = missingFrom(lightResources);
const missingDarkResources = missingFrom(darkResources);
const invalidLegacyFallbacks = fallbackEntries
  .filter((match) => {
    const fallback = match[2];
    return !fallback?.startsWith("@android:color/") && !legacyAppResources.has(fallback ?? "");
  })
  .map((match) => `${match[1]}=${match[2]}`);

if (!themeSource.includes("PlatformColor(`@color/${resource}`, fallback)")) {
  throw new Error("Android adaptive colors must include a fallback resource path.");
}
if (!themeSource.includes("!hasBundledThemeResources")) {
  throw new Error("Legacy development builds must use the exact JS palette instead of stale native colors.");
}
const gradleMatch = androidGradle.match(/^\s*versionCode\s+(\d+)\s*$/m);
const gradleCode = gradleMatch ? parseInt(gradleMatch[1], 10) : 0;
const appConfigCode = appConfig.expo?.android?.versionCode ?? 0;
if (appConfigCode < 2 || gradleCode < 2 || appConfigCode !== gradleCode) {
  throw new Error("Android versionCode must stay synchronized at 2+ for bundled theme resources.");
}
if (missingFallbacks.length > 0) {
  throw new Error(`Missing Android fallback resources: ${missingFallbacks.join(", ")}`);
}
if (missingLightResources.length > 0) {
  throw new Error(`Missing light Android resources: ${missingLightResources.join(", ")}`);
}
if (missingDarkResources.length > 0) {
  throw new Error(`Missing dark Android resources: ${missingDarkResources.join(", ")}`);
}
if (invalidLegacyFallbacks.length > 0) {
  throw new Error(`Fallbacks unavailable to legacy development builds: ${invalidLegacyFallbacks.join(", ")}`);
}

console.log(`Theme contract check passed (${adaptiveResources.size} adaptive resources).`);
