const fs = require("fs");
const path = require("path");

const rootDir = path.resolve(__dirname, "..");
const localeDir = path.join(rootDir, "locales");
const baseLanguage = "vi";
const targetLanguage = "en";

function readJson(filePath) {
  return JSON.parse(fs.readFileSync(filePath, "utf8"));
}

function flattenKeys(value, prefix = "") {
  if (!value || typeof value !== "object" || Array.isArray(value)) {
    return prefix ? [prefix] : [];
  }

  return Object.entries(value).flatMap(([key, child]) => {
    const nextPrefix = prefix ? `${prefix}.${key}` : key;
    return flattenKeys(child, nextPrefix);
  });
}

function getNamespaces(language) {
  return fs
    .readdirSync(path.join(localeDir, language))
    .filter((fileName) => fileName.endsWith(".json"))
    .map((fileName) => path.basename(fileName, ".json"))
    .sort();
}

function compareKeySets(namespace) {
  const basePath = path.join(localeDir, baseLanguage, `${namespace}.json`);
  const targetPath = path.join(localeDir, targetLanguage, `${namespace}.json`);

  if (!fs.existsSync(targetPath)) {
    return [`${targetLanguage}/${namespace}.json is missing`];
  }

  const baseKeys = new Set(flattenKeys(readJson(basePath)));
  const targetKeys = new Set(flattenKeys(readJson(targetPath)));
  const missing = [...baseKeys].filter((key) => !targetKeys.has(key));
  const extra = [...targetKeys].filter((key) => !baseKeys.has(key));

  return [
    ...missing.map((key) => `${targetLanguage}/${namespace}.json missing key: ${key}`),
    ...extra.map((key) => `${targetLanguage}/${namespace}.json extra key: ${key}`),
  ];
}

const errors = getNamespaces(baseLanguage).flatMap(compareKeySets);

if (errors.length > 0) {
  console.error("i18n key check failed:");
  for (const error of errors) {
    console.error(`- ${error}`);
  }
  process.exit(1);
}

console.log("i18n key check passed.");
