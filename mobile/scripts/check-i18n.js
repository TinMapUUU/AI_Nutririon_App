const fs = require("fs");
const path = require("path");
const { TextDecoder } = require("util");

const rootDir = path.resolve(__dirname, "..");
const localeDir = path.join(rootDir, "locales");
const baseLanguage = "vi";
const targetLanguage = "en";
const strictUtf8Decoder = new TextDecoder("utf-8", { fatal: true });

function readTextStrict(filePath) {
  const buffer = fs.readFileSync(filePath);
  try {
    return strictUtf8Decoder.decode(buffer);
  } catch {
    throw new Error(`${path.relative(rootDir, filePath)} is not valid UTF-8`);
  }
}

function readJson(filePath) {
  return JSON.parse(readTextStrict(filePath));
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

function getLanguages() {
  return fs
    .readdirSync(localeDir)
    .filter((entryName) => fs.statSync(path.join(localeDir, entryName)).isDirectory())
    .sort();
}

function hasSuspiciousQuestionMark(value) {
  return /\?{2,}/.test(value) || /\p{L}\?\p{L}/u.test(value) || /(^|\s)\?\s*\p{L}/u.test(value);
}

function findSuspiciousQuestionMarks(value, filePath, prefix = "") {
  if (typeof value === "string") {
    return hasSuspiciousQuestionMark(value)
      ? [`${path.relative(rootDir, filePath)} suspicious replacement "?": ${prefix}`]
      : [];
  }

  if (!value || typeof value !== "object") {
    return [];
  }

  if (Array.isArray(value)) {
    return value.flatMap((child, index) => findSuspiciousQuestionMarks(child, filePath, `${prefix}[${index}]`));
  }

  return Object.entries(value).flatMap(([key, child]) => {
    const nextPrefix = prefix ? `${prefix}.${key}` : key;
    return findSuspiciousQuestionMarks(child, filePath, nextPrefix);
  });
}

function validateLocaleFiles() {
  return getLanguages().flatMap((language) =>
    getNamespaces(language).flatMap((namespace) => {
      const filePath = path.join(localeDir, language, `${namespace}.json`);
      try {
        return findSuspiciousQuestionMarks(readJson(filePath), filePath);
      } catch (error) {
        return [error instanceof Error ? error.message : String(error)];
      }
    }),
  );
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

const errors = [...validateLocaleFiles(), ...getNamespaces(baseLanguage).flatMap(compareKeySets)];

if (errors.length > 0) {
  console.error("i18n key check failed:");
  for (const error of errors) {
    console.error(`- ${error}`);
  }
  process.exit(1);
}

console.log("i18n key check passed.");
