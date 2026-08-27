const DEFAULT_API_PORT = "8000";
const DEFAULT_API_PATH = "/api/v1";

export type ApiUrlResolutionOptions = {
  platform: string;
  isDev: boolean;
  publicUrl?: string;
  webUrl?: string;
  nativeUrl?: string;
  expoHost?: string | null;
};

function normalizeApiUrl(value: string | undefined): string | null {
  const trimmed = value?.trim();
  if (!trimmed) return null;

  try {
    const parsed = new URL(trimmed);
    if (parsed.protocol !== "http:" && parsed.protocol !== "https:") return null;
    return trimmed.replace(/\/+$/, "");
  } catch {
    return null;
  }
}

export function getHostname(value: string | undefined): string | null {
  if (!value) return null;
  const normalized = value.includes("://") ? value : `http://${value}`;

  try {
    return new URL(normalized).hostname.replace(/^\[|\]$/g, "");
  } catch {
    return null;
  }
}

export function isLoopbackHost(host: string | null): boolean {
  return host === "localhost" || host === "127.0.0.1" || host === "0.0.0.0" || host === "::1";
}

export function isPrivateIPv4(host: string | null): boolean {
  if (!host) return false;

  const parts = host.split(".").map((part) => Number(part));
  if (parts.length !== 4 || parts.some((part) => !Number.isInteger(part) || part < 0 || part > 255)) {
    return false;
  }

  const [first, second] = parts;
  if (first === undefined || second === undefined) return false;
  return first === 10 || (first === 172 && second >= 16 && second <= 31) || (first === 192 && second === 168);
}

function buildLocalApiUrl(host: string): string {
  const urlHost = host.includes(":") ? `[${host}]` : host;
  return `http://${urlHost}:${DEFAULT_API_PORT}${DEFAULT_API_PATH}`;
}

export function resolveApiBaseUrl({
  platform,
  isDev,
  publicUrl,
  webUrl,
  nativeUrl,
  expoHost,
}: ApiUrlResolutionOptions): string {
  const configuredPublicUrl = normalizeApiUrl(publicUrl);
  const configuredWebUrl = normalizeApiUrl(webUrl);
  const configuredNativeUrl = normalizeApiUrl(nativeUrl);
  const detectedExpoHost = getHostname(expoHost ?? undefined);

  // A public HTTPS endpoint is the only option that can work across unrelated
  // Wi-Fi/mobile networks, so it has explicit highest priority when configured.
  if (configuredPublicUrl) {
    const publicHost = getHostname(configuredPublicUrl);
    if (
      !isDev &&
      (!configuredPublicUrl.startsWith("https://") ||
        isLoopbackHost(publicHost) ||
        isPrivateIPv4(publicHost))
    ) {
      throw new Error("Production API URL must be public HTTPS.");
    }
    return configuredPublicUrl;
  }

  if (platform === "web") {
    return configuredWebUrl ?? `http://localhost:${DEFAULT_API_PORT}${DEFAULT_API_PATH}`;
  }

  if (!isDev) {
    const releaseUrl = configuredNativeUrl ?? configuredWebUrl;
    const releaseHost = getHostname(releaseUrl ?? undefined);
    if (
      !releaseUrl ||
      !releaseUrl.startsWith("https://") ||
      isLoopbackHost(releaseHost) ||
      isPrivateIPv4(releaseHost)
    ) {
      throw new Error("Production API URL is missing or is not public HTTPS.");
    }
    return releaseUrl;
  }

  if (configuredNativeUrl) {
    const nativeHost = getHostname(configuredNativeUrl);
    const isAndroidEmulatorRoute = platform === "android" && nativeHost === "10.0.2.2";
    const isLocalNativeHost = isLoopbackHost(nativeHost) || isPrivateIPv4(nativeHost);

    if (isAndroidEmulatorRoute || !isDev || !isLocalNativeHost || !detectedExpoHost || nativeHost === detectedExpoHost) {
      return configuredNativeUrl;
    }
  }

  if (isDev && detectedExpoHost && !isLoopbackHost(detectedExpoHost)) {
    return buildLocalApiUrl(detectedExpoHost);
  }

  if (isDev && platform === "android") {
    return `http://10.0.2.2:${DEFAULT_API_PORT}${DEFAULT_API_PATH}`;
  }

  return configuredNativeUrl ?? configuredWebUrl ?? `http://localhost:${DEFAULT_API_PORT}${DEFAULT_API_PATH}`;
}
