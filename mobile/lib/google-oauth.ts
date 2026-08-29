import type { Session } from "@supabase/supabase-js";

import {
  isGoogleOAuthCallbackUrl,
  parseAuthCallbackParams,
} from "./auth-flow.ts";

export type GoogleOAuthDiagnosticMarker =
  | "GOOGLE_AUTH_CALLBACK_RECEIVED"
  | "GOOGLE_AUTH_CALLBACK_DUPLICATE"
  | "GOOGLE_AUTH_CALLBACK_IN_FLIGHT"
  | "GOOGLE_AUTH_EXISTING_SESSION"
  | "GOOGLE_AUTH_CODE_FOUND"
  | "GOOGLE_AUTH_SESSION_READY"
  | "GOOGLE_AUTH_BACKEND_SYNC_START"
  | "GOOGLE_AUTH_SUCCESS"
  | "GOOGLE_AUTH_CALLBACK_SUCCESS"
  | "GOOGLE_AUTH_NAVIGATION_START"
  | "GOOGLE_AUTH_STALE_ERROR_IGNORED"
  | "GOOGLE_AUTH_CALLBACK_ERROR";

export type GoogleOAuthCallbackErrorCode =
  | "invalid_callback"
  | "provider_error"
  | "missing_session"
  | "exchange_failed"
  | "session_failed"
  | "backend_sync_failed";

export class GoogleOAuthCallbackError extends Error {
  readonly callbackCode: GoogleOAuthCallbackErrorCode;

  constructor(callbackCode: GoogleOAuthCallbackErrorCode, message: string, options?: { cause?: unknown }) {
    super(message, options);
    this.name = "GoogleOAuthCallbackError";
    this.callbackCode = callbackCode;
  }
}

type SessionResponse = {
  data: { session: Session | null };
  error: unknown;
};

export type GoogleOAuthCompletionDependencies = {
  exchangeCodeForSession: (code: string) => Promise<SessionResponse>;
  setSession: (tokens: { access_token: string; refresh_token: string }) => Promise<SessionResponse>;
  getCurrentSession?: () => Promise<Session | null>;
  onSessionReady?: (session: Session) => void;
  syncBackend: (session: Session) => Promise<unknown>;
  onDiagnostic?: (marker: GoogleOAuthDiagnosticMarker, fields?: Record<string, string>) => void;
};

function getCallbackKey(url: string): string {
  const params = parseAuthCallbackParams(url);
  return [
    params.get("code") ?? "",
    params.get("access_token") ?? "",
    params.get("refresh_token") ?? "",
    params.get("error") ?? "",
    params.get("error_code") ?? "",
  ].join("\u001f");
}

function callbackError(
  dependencies: GoogleOAuthCompletionDependencies,
  callbackCode: GoogleOAuthCallbackErrorCode,
  message: string,
  cause?: unknown,
): GoogleOAuthCallbackError {
  dependencies.onDiagnostic?.("GOOGLE_AUTH_CALLBACK_ERROR", { code: callbackCode });
  return new GoogleOAuthCallbackError(callbackCode, message, { cause });
}

async function readExistingSession(
  dependencies: GoogleOAuthCompletionDependencies,
): Promise<Session | null> {
  if (!dependencies.getCurrentSession) {
    return null;
  }

  try {
    return await dependencies.getCurrentSession();
  } catch {
    // A session read is only an idempotency safeguard. Preserve the original
    // callback/exchange error when the read itself cannot complete.
    return null;
  }
}

/**
 * Creates one callback completion path for browser results and deep-link
 * lifecycle events. Session establishment is cached separately from backend
 * sync so a backend outage can be retried without exchanging a PKCE code a
 * second time. A successful callback is cached end-to-end and is therefore
 * not exchanged or synced twice when Android delivers it more than once.
 */
export function createGoogleOAuthCompletionHandler(
  dependencies: GoogleOAuthCompletionDependencies,
) {
  const sessionPromises = new Map<string, Promise<Session>>();
  const completionPromises = new Map<string, Promise<Session>>();

  async function establishSession(url: string, key: string): Promise<Session> {
    const existing = sessionPromises.get(key);
    if (existing) {
      return existing;
    }

    const params = parseAuthCallbackParams(url);
    const providerError = params.get("error") || params.get("error_code");
    if (providerError) {
      throw callbackError(
        dependencies,
        "provider_error",
        "Google sign-in was not completed.",
      );
    }

    const code = params.get("code");
    const accessToken = params.get("access_token");
    const refreshToken = params.get("refresh_token");

    const sessionPromise = (async () => {
      let response: SessionResponse;
      if (code) {
        dependencies.onDiagnostic?.("GOOGLE_AUTH_CODE_FOUND");
        try {
          response = await dependencies.exchangeCodeForSession(code);
        } catch (error) {
          const existingSession = await readExistingSession(dependencies);
          if (existingSession) {
            dependencies.onDiagnostic?.("GOOGLE_AUTH_EXISTING_SESSION");
            dependencies.onSessionReady?.(existingSession);
            return existingSession;
          }
          throw callbackError(
            dependencies,
            "exchange_failed",
            "Google sign-in could not be completed.",
            error,
          );
        }
        if (response.error) {
          const existingSession = await readExistingSession(dependencies);
          if (existingSession) {
            dependencies.onDiagnostic?.("GOOGLE_AUTH_EXISTING_SESSION");
            dependencies.onSessionReady?.(existingSession);
            return existingSession;
          }
          throw callbackError(
            dependencies,
            "exchange_failed",
            "Google sign-in could not be completed.",
            response.error,
          );
        }
      } else if (accessToken && refreshToken) {
        try {
          response = await dependencies.setSession({
            access_token: accessToken,
            refresh_token: refreshToken,
          });
        } catch (error) {
          const existingSession = await readExistingSession(dependencies);
          if (existingSession) {
            dependencies.onDiagnostic?.("GOOGLE_AUTH_EXISTING_SESSION");
            dependencies.onSessionReady?.(existingSession);
            return existingSession;
          }
          throw callbackError(
            dependencies,
            "session_failed",
            "Google sign-in could not be completed.",
            error,
          );
        }
        if (response.error) {
          const existingSession = await readExistingSession(dependencies);
          if (existingSession) {
            dependencies.onDiagnostic?.("GOOGLE_AUTH_EXISTING_SESSION");
            dependencies.onSessionReady?.(existingSession);
            return existingSession;
          }
          throw callbackError(
            dependencies,
            "session_failed",
            "Google sign-in could not be completed.",
            response.error,
          );
        }
      } else {
        throw callbackError(
          dependencies,
          "invalid_callback",
          "Google sign-in callback did not include valid credentials.",
        );
      }

      if (!response.data.session) {
        const existingSession = await readExistingSession(dependencies);
        if (existingSession) {
          dependencies.onDiagnostic?.("GOOGLE_AUTH_EXISTING_SESSION");
          dependencies.onSessionReady?.(existingSession);
          return existingSession;
        }
        throw callbackError(
          dependencies,
          "missing_session",
          "Google sign-in did not return a Supabase session.",
        );
      }

      dependencies.onSessionReady?.(response.data.session);
      return response.data.session;
    })();

    sessionPromises.set(key, sessionPromise);
    sessionPromise.catch(() => {
      if (sessionPromises.get(key) === sessionPromise) {
        sessionPromises.delete(key);
      }
    });
    return sessionPromise;
  }

  async function complete(url: string): Promise<Session> {
    if (!isGoogleOAuthCallbackUrl(url)) {
      throw callbackError(
        dependencies,
        "invalid_callback",
        "Google sign-in callback URL is invalid.",
      );
    }

    const key = getCallbackKey(url);
    const existingCompletion = completionPromises.get(key);
    if (existingCompletion) {
      dependencies.onDiagnostic?.("GOOGLE_AUTH_CALLBACK_DUPLICATE");
      dependencies.onDiagnostic?.("GOOGLE_AUTH_CALLBACK_IN_FLIGHT");
      if (await readExistingSession(dependencies)) {
        dependencies.onDiagnostic?.("GOOGLE_AUTH_EXISTING_SESSION");
      }
      return existingCompletion;
    }

    if (sessionPromises.has(key)) {
      dependencies.onDiagnostic?.("GOOGLE_AUTH_CALLBACK_DUPLICATE");
      dependencies.onDiagnostic?.("GOOGLE_AUTH_CALLBACK_IN_FLIGHT");
      if (await readExistingSession(dependencies)) {
        dependencies.onDiagnostic?.("GOOGLE_AUTH_EXISTING_SESSION");
      }
    }

    dependencies.onDiagnostic?.("GOOGLE_AUTH_CALLBACK_RECEIVED");
    const sessionPromise = establishSession(url, key);
    const completionPromise = sessionPromise.then(async (session) => {
      dependencies.onDiagnostic?.("GOOGLE_AUTH_SESSION_READY");
      dependencies.onDiagnostic?.("GOOGLE_AUTH_BACKEND_SYNC_START");
      try {
        await dependencies.syncBackend(session);
      } catch (error) {
        dependencies.onDiagnostic?.("GOOGLE_AUTH_CALLBACK_ERROR", {
          code: "backend_sync_failed",
        });
        // Preserve the existing BackendSyncError so callers can distinguish a
        // service outage from a Google/provider failure and retry safely.
        throw error;
      }
      dependencies.onDiagnostic?.("GOOGLE_AUTH_CALLBACK_SUCCESS");
      dependencies.onDiagnostic?.("GOOGLE_AUTH_SUCCESS");
      return session;
    });

    completionPromises.set(key, completionPromise);
    completionPromise.catch(() => {
      // Keep the established Supabase session cached, but allow backend sync
      // to be retried after a transient outage. Provider failures are also
      // removed so a fresh callback can be attempted.
      if (completionPromises.get(key) === completionPromise) {
        completionPromises.delete(key);
      }
    });
    return completionPromise;
  }

  function resetForTests(): void {
    sessionPromises.clear();
    completionPromises.clear();
  }

  return { complete, resetForTests };
}
