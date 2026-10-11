import "react-native-url-polyfill/auto";

import { createClient } from "@supabase/supabase-js";
import type { EmailOtpType, Session } from "@supabase/supabase-js";

import { secureStorage } from "@/lib/storage";
import {
  isDeviceTransferCallbackRouteUrl,
  isPasswordRecoveryCallbackRouteUrl,
  isPasswordRecoveryCallbackUrl,
  logPasswordRecoveryDiagnostic,
  parseAuthCallbackParams,
} from "@/lib/auth-flow";

const supabaseUrl = process.env.EXPO_PUBLIC_SUPABASE_URL;
const supabaseAnonKey = process.env.EXPO_PUBLIC_SUPABASE_ANON_KEY;

function isConfiguredValue(value: string | undefined): value is string {
  if (!value) {
    return false;
  }

  return !/your-|your_|placeholder|change_me|missing-/i.test(value);
}

export const isSupabaseConfigured =
  isConfiguredValue(supabaseUrl) && isConfiguredValue(supabaseAnonKey);

export function assertSupabaseConfigured() {
  if (!isSupabaseConfigured) {
    throw new Error(
      "Supabase public env is not configured. Set EXPO_PUBLIC_SUPABASE_URL and EXPO_PUBLIC_SUPABASE_ANON_KEY in mobile/.env, then restart Expo.",
    );
  }
}

const resolvedSupabaseUrl =
  isSupabaseConfigured && supabaseUrl ? supabaseUrl : "http://localhost:54321";
const resolvedSupabaseAnonKey =
  isSupabaseConfigured && supabaseAnonKey ? supabaseAnonKey : "missing-anon-key";

export const supabase = createClient(
  resolvedSupabaseUrl,
  resolvedSupabaseAnonKey,
  {
    auth: {
      autoRefreshToken: true,
      detectSessionInUrl: false,
      persistSession: true,
      storage: secureStorage,
    },
  },
);

const SESSION_REFRESH_WINDOW_SECONDS = 60;

function shouldRefreshSession(session: Session): boolean {
  if (!session.expires_at) {
    return false;
  }

  return session.expires_at <= Math.floor(Date.now() / 1000) + SESSION_REFRESH_WINDOW_SECONDS;
}

export async function refreshSupabaseSession(): Promise<Session | null> {
  const { data, error } = await supabase.auth.refreshSession();
  if (error) {
    throw error;
  }
  return data.session;
}

export async function getFreshSupabaseSession(session?: Session | null): Promise<Session | null> {
  let currentSession = session ?? null;

  if (!currentSession) {
    const { data, error } = await supabase.auth.getSession();
    if (error) {
      throw error;
    }
    currentSession = data.session;
  }

  if (currentSession && shouldRefreshSession(currentSession)) {
    return refreshSupabaseSession();
  }

  return currentSession;
}

export async function clearSupabaseSessionLocally(): Promise<void> {
  await supabase.auth.signOut({ scope: "local" });
}

const passwordRecoveryCompletionPromises = new Map<string, Promise<Session>>();

function getRecoveryErrorName(error: unknown): string {
  if (error instanceof Error && error.name) {
    return error.name;
  }
  if (typeof error === "object" && error !== null && "name" in error) {
    const name = (error as { name?: unknown }).name;
    if (typeof name === "string" && /^[a-z0-9_.-]{1,64}$/i.test(name)) {
      return name;
    }
  }
  return "unknown";
}

function getRecoveryErrorStatus(error: unknown): string | number {
  if (typeof error === "object" && error !== null && "status" in error) {
    const status = (error as { status?: unknown }).status;
    if (typeof status === "number" && Number.isFinite(status)) {
      return status;
    }
    if (typeof status === "string" && /^\d{3}$/.test(status)) {
      return status;
    }
  }
  return "none";
}

function logRecoveryExchangeError(error: unknown): void {
  logPasswordRecoveryDiagnostic("RECOVERY_EXCHANGE_STATE", {
    state: "error",
    errorName: getRecoveryErrorName(error),
    errorStatus: getRecoveryErrorStatus(error),
  });
}

async function establishAuthCallbackSession(
  url: string | null,
  acceptedTypes: ReadonlySet<string>,
): Promise<Session> {
  const isPasswordRecovery = acceptedTypes.has("recovery");

  if (url) {
    const params = parseAuthCallbackParams(url);
    const callbackType = params.get("type");

    if (params.get("error") || params.get("error_code")) {
      throw new Error("The authentication link is invalid or has expired.");
    }
    if (callbackType && !acceptedTypes.has(callbackType)) {
      throw new Error("The authentication link has the wrong purpose.");
    }

    const tokenHash = params.get("token_hash");
    const effectiveType =
      (callbackType as EmailOtpType) ||
      (acceptedTypes.has("signup")
        ? ("signup" as EmailOtpType)
        : acceptedTypes.has("recovery")
          ? ("recovery" as EmailOtpType)
          : undefined);
    if (tokenHash && effectiveType) {
      if (isPasswordRecovery) {
        logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_TOKEN_HASH_FOUND");
        logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_EXCHANGE_START", {
          method: "token_hash",
        });
        logPasswordRecoveryDiagnostic("RECOVERY_EXCHANGE_STATE", { state: "start" });
      }
      let data: Awaited<ReturnType<typeof supabase.auth.verifyOtp>>["data"];
      let error: Awaited<ReturnType<typeof supabase.auth.verifyOtp>>["error"];
      try {
        ({ data, error } = await supabase.auth.verifyOtp({
          token_hash: tokenHash,
          type: effectiveType,
        }));
      } catch (caughtError) {
        if (isPasswordRecovery) {
          logRecoveryExchangeError(caughtError);
          logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_EXCHANGE_RESULT", {
            hasSession: false,
          });
        }
        throw caughtError;
      }
      if (isPasswordRecovery) {
        if (error) {
          logRecoveryExchangeError(error);
        } else {
          logPasswordRecoveryDiagnostic("RECOVERY_EXCHANGE_STATE", {
            state: "success",
            hasSession: Boolean(data.session),
          });
        }
        logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_EXCHANGE_RESULT", {
          hasSession: Boolean(data.session),
        });
      }
      if (error) {
        throw error;
      }
      if (data.session) {
        return data.session;
      }
    }

    const code = params.get("code");
    if (code) {
      if (isPasswordRecovery) {
        logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_CODE_FOUND");
        logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_EXCHANGE_START", {
          method: "code",
        });
        logPasswordRecoveryDiagnostic("RECOVERY_EXCHANGE_STATE", { state: "start" });
      }
      let data: Awaited<ReturnType<typeof supabase.auth.exchangeCodeForSession>>["data"];
      let error: Awaited<ReturnType<typeof supabase.auth.exchangeCodeForSession>>["error"];
      try {
        ({ data, error } = await supabase.auth.exchangeCodeForSession(code));
      } catch (caughtError) {
        if (isPasswordRecovery) {
          logRecoveryExchangeError(caughtError);
          logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_EXCHANGE_RESULT", {
            hasSession: false,
          });
        }
        throw caughtError;
      }
      if (isPasswordRecovery) {
        if (error) {
          logRecoveryExchangeError(error);
        } else {
          logPasswordRecoveryDiagnostic("RECOVERY_EXCHANGE_STATE", {
            state: "success",
            hasSession: Boolean(data.session),
          });
        }
        logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_EXCHANGE_RESULT", {
          hasSession: Boolean(data.session),
        });
      }
      if (error) {
        throw error;
      }
      if (data.session) {
        return data.session;
      }
    }

    const accessToken = params.get("access_token");
    const refreshToken = params.get("refresh_token");
    if (accessToken && refreshToken) {
      if (isPasswordRecovery) {
        logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_EXCHANGE_START", {
          method: "token_pair",
        });
        logPasswordRecoveryDiagnostic("RECOVERY_EXCHANGE_STATE", { state: "start" });
      }
      let data: Awaited<ReturnType<typeof supabase.auth.setSession>>["data"];
      let error: Awaited<ReturnType<typeof supabase.auth.setSession>>["error"];
      try {
        ({ data, error } = await supabase.auth.setSession({
          access_token: accessToken,
          refresh_token: refreshToken,
        }));
      } catch (caughtError) {
        if (isPasswordRecovery) {
          logRecoveryExchangeError(caughtError);
          logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_EXCHANGE_RESULT", {
            hasSession: false,
          });
        }
        throw caughtError;
      }
      if (isPasswordRecovery) {
        if (error) {
          logRecoveryExchangeError(error);
        } else {
          logPasswordRecoveryDiagnostic("RECOVERY_EXCHANGE_STATE", {
            state: "success",
            hasSession: Boolean(data.session),
          });
        }
        logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_EXCHANGE_RESULT", {
          hasSession: Boolean(data.session),
        });
      }
      if (error) {
        throw error;
      }
      if (data.session) {
        return data.session;
      }
    }
  }

  throw new Error("Authentication callback session is missing.");
}

export async function establishPasswordRecoverySession(url: string | null): Promise<Session> {
  const key = url ?? "__password_recovery_existing_session__";
  const inFlight = passwordRecoveryCompletionPromises.get(key);
  if (inFlight) {
    return inFlight;
  }

  const completion = (async () => {
    const readCurrentSession = async (): Promise<Session | null> => {
      const { data, error } = await supabase.auth.getSession();
      if (error) {
        throw error;
      }
      logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_EXISTING_SESSION", {
        hasSession: Boolean(data.session),
      });
      return data.session;
    };

    if (!url) {
      const currentSession = await readCurrentSession();
      if (currentSession) {
        return currentSession;
      }
      throw new Error("Authentication callback session is missing.");
    }

    if (!isPasswordRecoveryCallbackRouteUrl(url)) {
      throw new Error("Authentication callback URL is not a password recovery link.");
    }

    const params = parseAuthCallbackParams(url);
    if (params.get("error") || params.get("error_code")) {
      throw new Error("The password reset link is invalid or has expired.");
    }
    const callbackType = params.get("type");
    if (callbackType && callbackType !== "recovery") {
      throw new Error("The authentication callback has the wrong purpose.");
    }
    if (params.get("token_hash") && callbackType !== "recovery") {
      throw new Error("The password recovery token is missing its recovery type.");
    }
    if (
      (params.get("access_token") || params.get("refresh_token")) &&
      callbackType !== "recovery"
    ) {
      throw new Error("The password recovery session is missing its recovery type.");
    }
    if (!isPasswordRecoveryCallbackUrl(url)) {
      // A route-only deep link can arrive before Supabase has emitted its
      // PASSWORD_RECOVERY event. Use the session that event may have created.
      const currentSession = await readCurrentSession();
      if (currentSession) {
        return currentSession;
      }
      throw new Error("Authentication callback session is missing.");
    }

    try {
      return await establishAuthCallbackSession(url, new Set(["recovery"]));
    } catch (error) {
      // Android can deliver the callback after Supabase has already consumed
      // it. A valid session is authoritative and wins over that stale error.
      const currentSession = await readCurrentSession();
      if (currentSession) {
        return currentSession;
      }
      throw error;
    }
  })();

  const tracked = completion.catch((error) => {
    logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_ERROR", {
      reason: "session_completion_failed",
    });
    passwordRecoveryCompletionPromises.delete(key);
    throw error;
  });
  passwordRecoveryCompletionPromises.set(key, tracked);
  return tracked;
}

export async function establishEmailVerificationSession(url: string | null): Promise<Session> {
  const readCurrentSession = async (): Promise<Session | null> => {
    const { data, error } = await supabase.auth.getSession();
    if (error) {
      throw error;
    }
    return data.session;
  };

  if (!url) {
    const currentSession = await readCurrentSession();
    if (currentSession) {
      return currentSession;
    }
    throw new Error("Authentication callback session is missing.");
  }

  try {
    return await establishAuthCallbackSession(url, new Set(["signup", "email", "email_change"]));
  } catch (error) {
    const currentSession = await readCurrentSession();
    if (currentSession) {
      return currentSession;
    }
    throw error;
  }
}

export async function establishDeviceTransferSession(url: string | null): Promise<Session> {
  if (!isDeviceTransferCallbackRouteUrl(url)) {
    throw new Error("Authentication callback URL is not a device transfer link.");
  }
  return establishAuthCallbackSession(url, new Set(["magiclink", "email"]));
}
