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
  const publicUrl = (process.env.EXPO_PUBLIC_API_URL_PUBLIC || env.EXPO_PUBLIC_API_URL_PUBLIC)?.trim();
  const nativeOverride = (process.env.EXPO_PUBLIC_API_URL_NATIVE || env.EXPO_PUBLIC_API_URL_NATIVE)?.trim();
  const webUrl = (process.env.EXPO_PUBLIC_API_URL || env.EXPO_PUBLIC_API_URL)?.trim();
  const configuredUrl = publicUrl || nativeOverride || webUrl;
  if (!configuredUrl) {
    throw new Error("Missing API URL configuration in mobile/.env");
  }

  const resolvedUrl = new URL(configuredUrl);
  const isPhysicalDeviceCheck = process.argv.includes("--physical");
  const isPublicNetworkCheck = process.argv.includes("--public");
  const isPrivateIPv4 = (hostname) => {
    const parts = hostname.split(".").map(Number);
    return parts.length === 4 && (
      parts[0] === 10 ||
      (parts[0] === 172 && parts[1] >= 16 && parts[1] <= 31) ||
      (parts[0] === 192 && parts[1] === 168)
    );
  };
  const isLocalHost = ["localhost", "127.0.0.1", "0.0.0.0", "10.0.2.2", "::1"].includes(resolvedUrl.hostname);

  if (isPublicNetworkCheck && !publicUrl) {
    throw new Error("EXPO_PUBLIC_API_URL_PUBLIC is required for cross-network connectivity");
  }
  if (publicUrl && (resolvedUrl.protocol !== "https:" || isLocalHost || isPrivateIPv4(resolvedUrl.hostname))) {
    throw new Error("EXPO_PUBLIC_API_URL_PUBLIC must be a public HTTPS URL");
  }
  if (
    isPhysicalDeviceCheck &&
    nativeOverride &&
    !publicUrl &&
    isLocalHost
  ) {
    throw new Error(`Physical-device API URL must not use ${resolvedUrl.hostname}`);
  }

  const hostCheckUrl = new URL(resolvedUrl);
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
  console.log(`Configured API URL: ${resolvedUrl}`);
  console.log(`Resolution mode: ${publicUrl ? "public HTTPS" : nativeOverride ? "explicit native" : "automatic Expo host"}`);
  if (isPhysicalDeviceCheck) {
    console.log(publicUrl
      ? "Target: physical device on any Internet-connected network."
      : "Target: Expo Go or another physical device on the same LAN; runtime derives the Expo host automatically.");
  }
  if (resolvedUrl.hostname === "10.0.2.2") {
    console.log("Target: Android emulator only. For Expo Go on iOS or another physical device, replace 10.0.2.2 with the computer LAN IP.");
  }
}

main().catch((error) => {
  console.error(`API connectivity check failed: ${error.message}`);
  console.error("Run `docker compose up -d backend`, verify mobile/.env, then restart Expo with `npm run start:clear`.");
  process.exit(1);
});
