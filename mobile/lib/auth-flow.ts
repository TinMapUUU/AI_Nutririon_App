export const AUTH_REDIRECT_PATHS = {
  deviceTransfer: "transfer-device",
  emailVerification: "verify-email",
  googleOAuth: "auth/callback",
  passwordRecovery: "reset-password",
} as const;

export const DEVICE_TRANSFER_REDIRECT_URL =
  `ainutrition://${AUTH_REDIRECT_PATHS.deviceTransfer}` as const;

export type AuthRedirectFlow = keyof typeof AUTH_REDIRECT_PATHS;

export type PasswordRecoveryDiagnosticMarker =
  | "RECOVERY_ROUTE_ENTERED"
  | "RECOVERY_ROUTE_UNMOUNTED"
  | "RECOVERY_GUARD_STATE"
  | "RECOVERY_NATIVE_HANDOFF"
  | "RECOVERY_ROUTER_STATE"
  | "RECOVERY_URL_REPLACED"
  | "RECOVERY_SOURCE"
  | "RECOVERY_CALLBACK_SHAPE"
  | "RECOVERY_CALLBACK_PATH"
  | "RECOVERY_CALLBACK_SCHEME"
  | "RECOVERY_AUTH_EVENT"
  | "RECOVERY_SESSION_STATE"
  | "RECOVERY_EXCHANGE_STATE"
  | "RECOVERY_DECISION"
  | "PASSWORD_RECOVERY_SCREEN_MOUNT"
  | "PASSWORD_RECOVERY_INITIAL_URL"
  | "PASSWORD_RECOVERY_ROUTE_PARAMS"
  | "PASSWORD_RECOVERY_URL_EVENT"
  | "PASSWORD_RECOVERY_AUTH_EVENT"
  | "PASSWORD_RECOVERY_PROCESS_START"
  | "PASSWORD_RECOVERY_CODE_FOUND"
  | "PASSWORD_RECOVERY_TOKEN_HASH_FOUND"
  | "PASSWORD_RECOVERY_EXISTING_SESSION"
  | "PASSWORD_RECOVERY_EXCHANGE_START"
  | "PASSWORD_RECOVERY_EXCHANGE_RESULT"
  | "PASSWORD_RECOVERY_READY"
  | "PASSWORD_RECOVERY_ERROR"
  | "PASSWORD_RECOVERY_WAITING";

export type PasswordRecoveryDiagnosticFields = Partial<{
  event: string;
  decision:
    | "wait"
    | "process_pkce"
    | "process_token_hash"
    | "use_existing_session"
    | "invalid"
    | "timeout";
  elapsedMs: number;
  errorName: string;
  errorStatus: string | number;
  hasCode: boolean;
  hasAccessToken: boolean;
  hasRefreshToken: boolean;
  hasSession: boolean;
  hasTokenHash: boolean;
  hasType: boolean;
  hasUrl: boolean;
  method: "code" | "token_hash" | "token_pair";
  path: "reset-password" | "expo-development-client" | "other";
  pathname: "reset-password" | "other";
  previousPath: "reset-password" | "expo-development-client" | "other";
  previousScheme: "ainutrition" | "expDevClient" | "other";
  route: "reset-password";
  reason:
    | "callback_completion_failed"
    | "callback_timeout"
    | "password_update_failed"
    | "session_completion_failed"
    | "session_prepare_failed";
  source:
    | "initialUrl"
    | "linkingEvent"
    | "routeParams"
    | "rootLinking"
    | "router"
    | "urlEvent"
    | "authEvent"
    | "existingSession"
    | "other"
    | "none";
  scheme: "ainutrition" | "expDevClient" | "other";
  state: "start" | "success" | "error";
  nextPath: "reset-password" | "expo-development-client" | "other";
  nextScheme: "ainutrition" | "expDevClient" | "other";
  redirectBlocked: boolean;
}>;

export type PasswordRecoveryHandoffSource =
  | "rootLinking"
  | "router"
  | "initialUrl"
  | "urlEvent"
  | "other";

export type PasswordRecoveryHandoffScheme =
  | "ainutrition"
  | "expDevClient"
  | "other";

export type PasswordRecoveryHandoffPath =
  | "reset-password"
  | "expo-development-client"
  | "other";

let pendingPasswordRecoveryCallbackUrl: string | null = null;
let pendingDeviceTransferCallbackUrl: string | null = null;
let pendingEmailVerificationCallbackUrl: string | null = null;
let pendingGoogleOAuthCallbackUrl: string | null = null;

export type AuthCallbackRouteParams = {
  access_token?: string | string[];
  code?: string | string[];
  error?: string | string[];
  error_code?: string | string[];
  refresh_token?: string | string[];
  token_hash?: string | string[];
  type?: string | string[];
};

export type PasswordRecoveryCallbackRouteParams = AuthCallbackRouteParams;

const PASSWORD_RECOVERY_CALLBACK_PARAM_KEYS = [
  "code",
  "token_hash",
  "type",
  "access_token",
  "refresh_token",
  "error",
  "error_code",
] as const;

function getRouteParamValue(value: string | string[] | undefined): string | null {
  if (Array.isArray(value)) {
    return value.find((item) => item.length > 0) ?? null;
  }
  return typeof value === "string" && value.length > 0 ? value : null;
}

function buildAuthCallbackUrlFromRouteParams(
  path: string,
  sources: ReadonlyArray<AuthCallbackRouteParams>,
): string | null {
  const values = new Map<string, string>();

  for (const key of PASSWORD_RECOVERY_CALLBACK_PARAM_KEYS) {
    for (const source of sources) {
      const value = getRouteParamValue(source[key]);
      if (value) {
        values.set(key, value);
        break;
      }
    }
  }

  const hasCredentials = Boolean(
    values.get("code") ||
      values.get("token_hash") ||
      (values.get("access_token") && values.get("refresh_token")) ||
      values.get("error") ||
      values.get("error_code"),
  );
  if (!hasCredentials) {
    return null;
  }

  const query = PASSWORD_RECOVERY_CALLBACK_PARAM_KEYS.flatMap((key) => {
    const value = values.get(key);
    return value ? [`${encodeURIComponent(key)}=${encodeURIComponent(value)}`] : [];
  }).join("&");

  return `ainutrition://${path}?${query}`;
}

export function buildPasswordRecoveryCallbackUrlFromRouteParams(
  ...sources: ReadonlyArray<PasswordRecoveryCallbackRouteParams>
): string | null {
  return buildAuthCallbackUrlFromRouteParams(AUTH_REDIRECT_PATHS.passwordRecovery, sources);
}

export function buildDeviceTransferCallbackUrlFromRouteParams(
  ...sources: ReadonlyArray<AuthCallbackRouteParams>
): string | null {
  return buildAuthCallbackUrlFromRouteParams(AUTH_REDIRECT_PATHS.deviceTransfer, sources);
}

export function buildEmailVerificationCallbackUrlFromRouteParams(
  ...sources: ReadonlyArray<AuthCallbackRouteParams>
): string | null {
  return buildAuthCallbackUrlFromRouteParams(AUTH_REDIRECT_PATHS.emailVerification, sources);
}

export function buildGoogleOAuthCallbackUrlFromRouteParams(
  ...sources: ReadonlyArray<AuthCallbackRouteParams>
): string | null {
  return buildAuthCallbackUrlFromRouteParams(AUTH_REDIRECT_PATHS.googleOAuth, sources);
}

export function logPasswordRecoveryDiagnostic(
  marker: PasswordRecoveryDiagnosticMarker,
  fields: PasswordRecoveryDiagnosticFields = {},
): void {
  const details = Object.entries(fields)
    .map(([key, value]) => `${key}=${String(value)}`)
    .join(" ");
  console.info(`[auth] ${marker}${details ? ` ${details}` : ""}`);
}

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

/**
 * Classifies only non-sensitive URL metadata used while diagnosing native
 * deep-link handoff. Query and fragment values are never returned.
 */
export function getPasswordRecoveryHandoffMetadata(url: string | null): {
  scheme: PasswordRecoveryHandoffScheme;
  path: PasswordRecoveryHandoffPath;
  hasCode: boolean;
  hasTokenHash: boolean;
  hasType: boolean;
  hasAccessToken: boolean;
  hasRefreshToken: boolean;
} {
  const rawScheme = url ? getUrlScheme(url) : null;
  const rawPath = url ? getUrlPath(url) : null;
  const path: PasswordRecoveryHandoffPath =
    rawPath === AUTH_REDIRECT_PATHS.passwordRecovery
      ? "reset-password"
      : rawPath === "expo-development-client"
        ? "expo-development-client"
        : "other";
  const scheme: PasswordRecoveryHandoffScheme =
    rawScheme === "ainutrition"
      ? "ainutrition"
      : rawScheme?.startsWith("exp+") && path === "expo-development-client"
        ? "expDevClient"
        : "other";
  const params = url ? parseAuthCallbackParams(url) : new Map<string, string>();

  return {
    scheme,
    path,
    hasCode: Boolean(params.get("code")),
    hasTokenHash: Boolean(params.get("token_hash")),
    hasType: Boolean(params.get("type")),
    hasAccessToken: Boolean(params.get("access_token")),
    hasRefreshToken: Boolean(params.get("refresh_token")),
  };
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

function getUrlPath(url: string): string | null {
  const separator = url.indexOf(":");
  if (separator <= 0) {
    return null;
  }

  const withoutScheme = url.slice(separator + 1).split(/[?#]/, 1)[0] ?? "";
  return withoutScheme.replace(/^\/+/, "").replace(/\/+$/, "").toLowerCase();
}

/**
 * Confirms that a URL is addressed to the Google OAuth callback route.
 * This intentionally does not accept arbitrary app URLs or web redirects.
 */
export function isGoogleOAuthCallbackRouteUrl(url: string | null): url is string {
  return Boolean(
    url &&
      getUrlScheme(url) === "ainutrition" &&
      getUrlPath(url) === AUTH_REDIRECT_PATHS.googleOAuth,
  );
}

/**
 * Confirms both the callback route and the limited set of Supabase OAuth
 * parameters that this app knows how to consume.
 */
export function isGoogleOAuthCallbackUrl(url: string | null): url is string {
  if (!isGoogleOAuthCallbackRouteUrl(url)) {
    return false;
  }

  const params = parseAuthCallbackParams(url);
  return Boolean(
    params.get("error") ||
      params.get("error_code") ||
      params.get("code") ||
      (params.get("access_token") && params.get("refresh_token")),
  );
}

/** Keeps one Google OAuth callback transiently until the callback route can consume it. */
export function rememberPendingGoogleOAuthCallback(url: string | null): void {
  if (pendingGoogleOAuthCallbackUrl || !isGoogleOAuthCallbackUrl(url)) {
    return;
  }
  pendingGoogleOAuthCallbackUrl = url;
}

export function consumePendingGoogleOAuthCallback(): string | null {
  const callbackUrl = pendingGoogleOAuthCallbackUrl;
  pendingGoogleOAuthCallbackUrl = null;
  return callbackUrl;
}

/** Confirms the app-owned password recovery route before consuming credentials. */
export function isPasswordRecoveryCallbackRouteUrl(url: string | null): url is string {
  return Boolean(
    url &&
      getUrlScheme(url) === "ainutrition" &&
      getUrlPath(url) === AUTH_REDIRECT_PATHS.passwordRecovery,
  );
}

export function isPasswordRecoveryCallbackUrl(url: string | null): url is string {
  if (!isPasswordRecoveryCallbackRouteUrl(url)) {
    return false;
  }

  const params = parseAuthCallbackParams(url);
  return Boolean(
    params.get("error") ||
      params.get("error_code") ||
      params.get("code") ||
      params.get("token_hash") ||
      (params.get("access_token") && params.get("refresh_token")),
  );
}

/** Confirms that a callback is addressed to the app-owned device-transfer route. */
export function isDeviceTransferCallbackRouteUrl(url: string | null): url is string {
  return Boolean(
    url &&
      getUrlScheme(url) === "ainutrition" &&
      getUrlPath(url) === AUTH_REDIRECT_PATHS.deviceTransfer,
  );
}

export function isDeviceTransferCallbackUrl(url: string | null): url is string {
  return isDeviceTransferCallbackRouteUrl(url) && hasAuthCallbackCredentials(url);
}

/** Keeps one device-transfer callback transiently until the route can consume it. */
export function rememberPendingDeviceTransferCallback(url: string | null): void {
  if (pendingDeviceTransferCallbackUrl || !isDeviceTransferCallbackUrl(url)) {
    return;
  }
  pendingDeviceTransferCallbackUrl = url;
}

export function consumePendingDeviceTransferCallback(): string | null {
  const callbackUrl = pendingDeviceTransferCallbackUrl;
  pendingDeviceTransferCallbackUrl = null;
  return callbackUrl;
}

/** Confirms that a callback is addressed to the app-owned email-verification route. */
export function isEmailVerificationCallbackRouteUrl(url: string | null): url is string {
  return Boolean(
    url &&
      getUrlScheme(url) === "ainutrition" &&
      getUrlPath(url) === AUTH_REDIRECT_PATHS.emailVerification,
  );
}

export function isEmailVerificationCallbackUrl(url: string | null): url is string {
  return isEmailVerificationCallbackRouteUrl(url) && hasAuthCallbackCredentials(url);
}

/** Keeps one email-verification callback transiently until the route can consume it. */
export function rememberPendingEmailVerificationCallback(url: string | null): void {
  if (pendingEmailVerificationCallbackUrl || !isEmailVerificationCallbackUrl(url)) {
    return;
  }
  pendingEmailVerificationCallbackUrl = url;
}

export function consumePendingEmailVerificationCallback(): string | null {
  const callbackUrl = pendingEmailVerificationCallbackUrl;
  pendingEmailVerificationCallbackUrl = null;
  return callbackUrl;
}

/**
 * Keeps one valid recovery callback only in the current JS runtime. This is
 * intentionally transient: it is never written to storage, logs or a server.
 */
export function rememberPendingPasswordRecoveryCallback(url: string | null): void {
  if (pendingPasswordRecoveryCallbackUrl || !isPasswordRecoveryCallbackUrl(url)) {
    return;
  }
  pendingPasswordRecoveryCallbackUrl = url;
}

/** Consumes the one transient callback captured before the reset screen mounted. */
export function consumePendingPasswordRecoveryCallback(): string | null {
  const callbackUrl = pendingPasswordRecoveryCallbackUrl;
  pendingPasswordRecoveryCallbackUrl = null;
  return callbackUrl;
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
