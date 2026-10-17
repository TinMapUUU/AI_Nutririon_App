import path from "node:path";
import { fileURLToPath } from "node:url";
import { validateEasConfig, validateEasEnv } from "./check-eas-env.mjs";

export { validateEasConfig, validateEasEnv };

const isDirectExecution = process.argv[1] && path.resolve(process.argv[1]) === path.resolve(fileURLToPath(import.meta.url));
if (isDirectExecution) {
  try {
    validateEasEnv();
    console.log("EAS environment configuration check passed.");
  } catch (err) {
    console.error(`EAS environment check failed: ${err.message}`);
    process.exit(1);
  }
}
