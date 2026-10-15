export type GoogleSignInMode = "native" | "web_fallback";

export const GOOGLE_SIGNIN_MODE: GoogleSignInMode =
  (process.env.EXPO_PUBLIC_GOOGLE_SIGNIN_MODE as GoogleSignInMode) || "native";

export function getRuntimePlatform(): string {
  if (typeof process !== "undefined" && process.env?.EXPO_OS) {
    return process.env.EXPO_OS;
  }
  return "android";
}

export type GoogleNativeSignInDiagnosticMarker =
  | "GOOGLE_AUTH_NATIVE_START"
  | "GOOGLE_AUTH_NATIVE_CONFIG_SKIPPED"
  | "GOOGLE_AUTH_NATIVE_CONFIG_READY"
  | "GOOGLE_AUTH_NATIVE_PLAY_SERVICES_CHECK"
  | "GOOGLE_AUTH_NATIVE_SIGNIN_PROMPT"
  | "GOOGLE_AUTH_NATIVE_SUCCESS"
  | "GOOGLE_AUTH_NATIVE_CANCEL"
  | "GOOGLE_AUTH_NATIVE_ERROR"
  | "GOOGLE_AUTH_NATIVE_FALLBACK_TO_WEB";

export type GoogleNativeSignInResult =
  | { type: "success"; idToken: string; user?: unknown }
  | { type: "cancelled" }
  | { type: "fallback_to_web"; reason: string };

export type GoogleSignInClientShape = {
  configure: (options?: { webClientId?: string; offlineAccess?: boolean; scopes?: string[] }) => void;
  hasPlayServices: (options?: { showPlayServicesUpdateDialog: boolean }) => Promise<boolean>;
  signIn: () => Promise<any>;
  signOut?: () => Promise<null>;
};

let cachedGoogleSignInModule: {
  GoogleSignin: GoogleSignInClientShape;
  [key: string]: any;
} | null = null;

let isConfigured = false;

export function resetGoogleSignInConfiguredState(): void {
  isConfigured = false;
}

export async function loadNativeGoogleSignInModule(): Promise<typeof cachedGoogleSignInModule> {
  if (cachedGoogleSignInModule) {
    return cachedGoogleSignInModule;
  }
  try {
    const mod = await import("@react-native-google-signin/google-signin");
    cachedGoogleSignInModule = mod;
    return mod;
  } catch {
    return null;
  }
}

export function isGooglePlayServicesError(error: unknown): boolean {
  if (!error || typeof error !== "object") {
    return false;
  }
  const candidate = error as { code?: unknown; message?: unknown };
  const code = String(candidate.code ?? "");
  const message = String(candidate.message ?? "").toLowerCase();
  return (
    code === "PLAY_SERVICES_NOT_AVAILABLE" ||
    code === "12500" ||
    message.includes("play services not available") ||
    message.includes("play services outdated")
  );
}

export function isGoogleDeveloperError(error: unknown): boolean {
  if (!error || typeof error !== "object") {
    return false;
  }
  const candidate = error as { code?: unknown; message?: unknown };
  const code = String(candidate.code ?? "");
  const message = String(candidate.message ?? "").toLowerCase();
  return (
    code === "DEVELOPER_ERROR" ||
    code === "10" ||
    message.includes("developer_error")
  );
}

export function isGoogleSignInCancelled(error: unknown): boolean {
  if (!error || typeof error !== "object") {
    return false;
  }
  const candidate = error as { code?: unknown; message?: unknown };
  const code = String(candidate.code ?? "");
  return (
    code === "SIGN_IN_CANCELLED" ||
    code === "12501" ||
    code === "IN_PROGRESS" ||
    code === "ASYNC_OP_IN_PROGRESS"
  );
}

export function isNetworkError(error: unknown): boolean {
  if (!error || typeof error !== "object") {
    return false;
  }
  const candidate = error as { code?: unknown; message?: unknown };
  const code = String(candidate.code ?? "");
  const message = String(candidate.message ?? "").toLowerCase();
  return (
    code === "NETWORK_ERROR" ||
    code === "7" ||
    code === "ERR_NETWORK" ||
    message.includes("network") ||
    message.includes("internet")
  );
}

export async function performGoogleNativeSignIn(options: {
  webClientId?: string;
  platform?: string;
  allowFallbackToWeb?: boolean;
  clientOverride?: GoogleSignInClientShape | null;
  onDiagnostic?: (marker: GoogleNativeSignInDiagnosticMarker, fields?: Record<string, string>) => void;
} = {}): Promise<GoogleNativeSignInResult> {
  const {
    webClientId = process.env.EXPO_PUBLIC_GOOGLE_WEB_CLIENT_ID,
    platform = getRuntimePlatform(),
    allowFallbackToWeb = true,
    clientOverride,
    onDiagnostic,
  } = options;

  onDiagnostic?.("GOOGLE_AUTH_NATIVE_START");

  // On non-Android platforms (e.g. web), native is not applicable
  if (platform !== "android") {
    if (allowFallbackToWeb) {
      onDiagnostic?.("GOOGLE_AUTH_NATIVE_FALLBACK_TO_WEB", { reason: "non_android_platform" });
      return { type: "fallback_to_web", reason: "non_android_platform" };
    }
    throw new Error("Native Google Sign-In is only supported on Android.");
  }

  const module = clientOverride ? { GoogleSignin: clientOverride } : await loadNativeGoogleSignInModule();
  if (!module?.GoogleSignin) {
    if (allowFallbackToWeb) {
      onDiagnostic?.("GOOGLE_AUTH_NATIVE_FALLBACK_TO_WEB", { reason: "module_not_available" });
      return { type: "fallback_to_web", reason: "module_not_available" };
    }
    throw new Error("Google Sign-In native module is not available in this runtime.");
  }

  const GoogleSignin = module.GoogleSignin;

  if (!webClientId) {
    if (allowFallbackToWeb) {
      onDiagnostic?.("GOOGLE_AUTH_NATIVE_FALLBACK_TO_WEB", { reason: "web_client_id_missing" });
      return { type: "fallback_to_web", reason: "web_client_id_missing" };
    }
    throw new Error("EXPO_PUBLIC_GOOGLE_WEB_CLIENT_ID is not configured.");
  }

  try {
    if (!isConfigured) {
      GoogleSignin.configure({
        webClientId,
        offlineAccess: true,
        scopes: ["profile", "email"],
      });
      isConfigured = true;
      onDiagnostic?.("GOOGLE_AUTH_NATIVE_CONFIG_READY");
    }

    onDiagnostic?.("GOOGLE_AUTH_NATIVE_PLAY_SERVICES_CHECK");
    await GoogleSignin.hasPlayServices({ showPlayServicesUpdateDialog: true });

    onDiagnostic?.("GOOGLE_AUTH_NATIVE_SIGNIN_PROMPT");
    const response = await GoogleSignin.signIn();

    if (response && response.type === "cancelled") {
      onDiagnostic?.("GOOGLE_AUTH_NATIVE_CANCEL");
      return { type: "cancelled" };
    }

    const userData = response?.data ?? response;
    const idToken = userData?.idToken ?? response?.idToken;

    if (!idToken || typeof idToken !== "string") {
      throw new Error("Google Sign-In succeeded but no ID token was returned.");
    }

    onDiagnostic?.("GOOGLE_AUTH_NATIVE_SUCCESS");
    return {
      type: "success",
      idToken,
      user: userData,
    };
  } catch (error) {
    if (isGoogleSignInCancelled(error)) {
      onDiagnostic?.("GOOGLE_AUTH_NATIVE_CANCEL");
      return { type: "cancelled" };
    }

    const rawCode = (error as { code?: unknown })?.code;
    const safeCode = typeof rawCode === "string" || typeof rawCode === "number" ? String(rawCode) : "unknown";
    onDiagnostic?.("GOOGLE_AUTH_NATIVE_ERROR", { code: safeCode });

    throw error;
  }
}
