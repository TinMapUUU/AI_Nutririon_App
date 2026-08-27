export const AUTH_REDIRECT_PATHS = {
  deviceTransfer: "transfer-device",
  emailVerification: "verify-email",
  googleOAuth: "auth/callback",
  passwordRecovery: "reset-password",
} as const;

export type AuthRedirectFlow = keyof typeof AUTH_REDIRECT_PATHS;

function safeDecode(value: string): string {
  try {
    return decodeURIComponent(value.replace(/\+/g, " "));
  } catch {
    return value;
  }
}

export function parseAuthCallbackParams(url: string): Map<string, string> {
  const params = new Map<string, string>();
  const queryStart = url.indexOf("?");
  const fragmentStart = url.indexOf("#");
  const queryEnd = fragmentStart >= 0 ? fragmentStart : url.length;
  const encodedSections = [
    queryStart >= 0 ? url.slice(queryStart + 1, queryEnd) : "",
    fragmentStart >= 0 ? url.slice(fragmentStart + 1) : "",
  ];

  for (const section of encodedSections) {
    for (const pair of section.split("&")) {
      if (!pair) continue;
      const [encodedKey, ...encodedValueParts] = pair.split("=");
      if (!encodedKey) continue;
      params.set(safeDecode(encodedKey), safeDecode(encodedValueParts.join("=")));
    }
  }

  return params;
}

export function hasAuthCallbackCredentials(url: string | null): url is string {
  if (!url) return false;
  const params = parseAuthCallbackParams(url);
  return Boolean(
    params.get("error") ||
      params.get("error_code") ||
      params.get("code") ||
      params.get("token_hash") ||
      (params.get("access_token") && params.get("refresh_token")),
  );
}

export function getUrlScheme(url: string): string | null {
  const separator = url.indexOf(":");
  return separator > 0 ? url.slice(0, separator).toLowerCase() : null;
}

export function validateAuthRedirectUrl(
  url: string,
  isDev: boolean,
  productionScheme = "ainutrition",
): string {
  const scheme = getUrlScheme(url);
  if (!scheme) {
    throw new Error("Auth redirect URL is invalid.");
  }
  if (!isDev && scheme !== productionScheme) {
    throw new Error("Production auth redirect must use the Mupy app scheme.");
  }
  return url;
}
