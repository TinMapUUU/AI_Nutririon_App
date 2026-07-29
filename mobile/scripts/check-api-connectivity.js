const fs = require("node:fs");
const path = require("node:path");

const mobileRoot = path.resolve(__dirname, "..");
const envPath = path.join(mobileRoot, ".env");

function readEnv(filePath) {
  if (!fs.existsSync(filePath)) {
    return {};
  }
  return Object.fromEntries(
    fs.readFileSync(filePath, "utf8")
      .split(/\r?\n/)
      .map((line) => line.trim())
      .filter((line) => line && !line.startsWith("#") && line.includes("="))
      .map((line) => {
        const separator = line.indexOf("=");
        return [line.slice(0, separator), line.slice(separator + 1)];
      }),
  );
}

async function main() {
  const env = readEnv(envPath);
  const configuredUrl = env.EXPO_PUBLIC_API_URL_NATIVE || env.EXPO_PUBLIC_API_URL;
  if (!configuredUrl) {
    throw new Error("Missing EXPO_PUBLIC_API_URL and EXPO_PUBLIC_API_URL_NATIVE in mobile/.env");
  }

  const nativeUrl = new URL(configuredUrl);
  const hostCheckUrl = new URL(nativeUrl);
  if (hostCheckUrl.hostname === "10.0.2.2") {
    hostCheckUrl.hostname = "localhost";
  }
  hostCheckUrl.pathname = "/health";
  hostCheckUrl.search = "";

  const response = await fetch(hostCheckUrl, { signal: AbortSignal.timeout(5000) });
  if (!response.ok) {
    throw new Error(`Backend health returned HTTP ${response.status}: ${hostCheckUrl}`);
  }

  console.log(`Backend health OK: ${hostCheckUrl}`);
  console.log(`Android API URL: ${nativeUrl}`);
  if (nativeUrl.hostname === "10.0.2.2") {
    console.log("Target: Android emulator. For a physical device, replace 10.0.2.2 with the computer LAN IP.");
  }
}

main().catch((error) => {
  console.error(`API connectivity check failed: ${error.message}`);
  console.error("Run `docker compose up -d backend`, verify mobile/.env, then restart Expo with `--clear`.");
  process.exit(1);
});
