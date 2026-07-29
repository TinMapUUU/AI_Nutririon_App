const { spawnSync } = require("node:child_process");
const path = require("node:path");

const exporter = path.resolve(__dirname, "../../backend/scripts/export_quota_manifest.py");
const python = process.platform === "win32" ? "python" : "python3";
const result = spawnSync(python, [exporter, "--check"], { stdio: "inherit" });

if (result.error) {
  console.error(`Unable to run quota manifest checker: ${result.error.message}`);
  process.exit(1);
}

process.exit(result.status ?? 1);
