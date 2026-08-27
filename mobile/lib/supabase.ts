import "react-native-url-polyfill/auto";

import { createClient } from "@supabase/supabase-js";
import type { EmailOtpType, Session } from "@supabase/supabase-js";

import { secureStorage } from "@/lib/storage";
import { parseAuthCallbackParams } from "@/lib/auth-flow";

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

async function establishAuthCallbackSession(
  url: string | null,
  acceptedTypes: ReadonlySet<string>,
): Promise<Session> {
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
    if (tokenHash && callbackType) {
      const { data, error } = await supabase.auth.verifyOtp({
        token_hash: tokenHash,
        type: callbackType as EmailOtpType,
      });
      if (error) {
        throw error;
      }
      if (data.session) {
        return data.session;
      }
    }

    const code = params.get("code");
    if (code) {
      const { data, error } = await supabase.auth.exchangeCodeForSession(code);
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
      const { data, error } = await supabase.auth.setSession({
        access_token: accessToken,
        refresh_token: refreshToken,
      });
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
  return establishAuthCallbackSession(url, new Set(["recovery"]));
}

export async function establishEmailVerificationSession(url: string | null): Promise<Session> {
  return establishAuthCallbackSession(url, new Set(["signup", "email", "email_change"]));
}
