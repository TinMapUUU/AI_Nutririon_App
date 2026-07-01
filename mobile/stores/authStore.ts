import * as Linking from "expo-linking";
import * as WebBrowser from "expo-web-browser";
import { create } from "zustand";
import type { Session, User as SupabaseUser } from "@supabase/supabase-js";

import { apiClient, getApiErrorMessage } from "@/lib/api";
import { assertSupabaseConfigured, isSupabaseConfigured, supabase } from "@/lib/supabase";
import type { OnboardingPayload, UserResponse } from "@/types/api";

WebBrowser.maybeCompleteAuthSession();

type AuthState = {
  session: Session | null;
  supabaseUser: SupabaseUser | null;
  backendUser: UserResponse | null;
  initialized: boolean;
  isLoading: boolean;
  error: string | null;
  isOnboarded: boolean;
  initialize: () => Promise<void>;
  signIn: (email: string, password: string) => Promise<void>;
  signUp: (email: string, password: string, name: string) => Promise<boolean>;
  signInWithGoogle: () => Promise<void>;
  signOut: () => Promise<void>;
  syncBackend: (session: Session) => Promise<UserResponse>;
  completeOnboarding: (payload: OnboardingPayload) => Promise<void>;
  clearError: () => void;
};

function isUserOnboarded(user: UserResponse | null): boolean {
  return Boolean(
    user?.profile?.height_cm &&
      user.profile.weight_kg &&
      user.profile.goal &&
      user.profile.activity_level &&
      user.profile.daily_calorie_goal,
  );
}

function getDisplayName(user: SupabaseUser, fallbackEmail: string): string {
  const metadataName =
    user.user_metadata?.full_name ??
    user.user_metadata?.name ??
    fallbackEmail.split("@")[0];

  return String(metadataName || "Nutrition User");
}

export const useAuthStore = create<AuthState>((set, get) => ({
  session: null,
  supabaseUser: null,
  backendUser: null,
  initialized: false,
  isLoading: false,
  error: null,
  isOnboarded: false,

  initialize: async () => {
    if (!isSupabaseConfigured) {
      set({
        initialized: true,
        error: "Missing Supabase environment variables.",
      });
      return;
    }

    set({ isLoading: true, error: null });
    try {
      const { data, error } = await supabase.auth.getSession();
      if (error) {
        throw error;
      }

      const session = data.session;
      set({
        session,
        supabaseUser: session?.user ?? null,
      });

      if (session) {
        await get().syncBackend(session);
      }

      supabase.auth.onAuthStateChange((_event, nextSession) => {
        set({
          session: nextSession,
          supabaseUser: nextSession?.user ?? null,
        });

        if (nextSession) {
          void get().syncBackend(nextSession).catch((error) => {
            set({
              session: null,
              supabaseUser: null,
              backendUser: null,
              isOnboarded: false,
              error: getApiErrorMessage(error),
            });
          });
        } else {
          set({ backendUser: null, isOnboarded: false });
        }
      });
    } catch (error) {
      set({
        session: null,
        supabaseUser: null,
        backendUser: null,
        isOnboarded: false,
        error: getApiErrorMessage(error),
      });
    } finally {
      set({ initialized: true, isLoading: false });
    }
  },

  signIn: async (email, password) => {
    set({ isLoading: true, error: null });
    try {
      assertSupabaseConfigured();
      const { data, error } = await supabase.auth.signInWithPassword({
        email: email.trim(),
        password,
      });
      if (error) {
        throw error;
      }
      if (!data.session) {
        throw new Error("No session returned from Supabase.");
      }
      await get().syncBackend(data.session);
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  signUp: async (email, password, name) => {
    set({ isLoading: true, error: null });
    try {
      assertSupabaseConfigured();
      const { data, error } = await supabase.auth.signUp({
        email: email.trim(),
        password,
        options: {
          data: { name: name.trim() },
        },
      });
      if (error) {
        throw error;
      }

      if (data.session) {
        await get().syncBackend(data.session);
        return true;
      }

      return false;
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  signInWithGoogle: async () => {
    set({ isLoading: true, error: null });
    try {
      assertSupabaseConfigured();
      const redirectTo = Linking.createURL("auth/callback");
      const { data, error } = await supabase.auth.signInWithOAuth({
        provider: "google",
        options: {
          redirectTo,
          skipBrowserRedirect: true,
        },
      });

      if (error) {
        throw error;
      }
      if (!data.url) {
        throw new Error("Google sign-in URL was not returned.");
      }

      const result = await WebBrowser.openAuthSessionAsync(data.url, redirectTo);
      if (result.type !== "success") {
        return;
      }

      const parsed = Linking.parse(result.url);
      const code = parsed.queryParams?.code;
      const accessToken = parsed.queryParams?.access_token;
      const refreshToken = parsed.queryParams?.refresh_token;

      if (typeof code === "string") {
        const { data: sessionData, error: exchangeError } =
          await supabase.auth.exchangeCodeForSession(code);
        if (exchangeError) {
          throw exchangeError;
        }
        if (sessionData.session) {
          await get().syncBackend(sessionData.session);
        }
        return;
      }

      if (typeof accessToken === "string" && typeof refreshToken === "string") {
        const { data: sessionData, error: sessionError } = await supabase.auth.setSession({
          access_token: accessToken,
          refresh_token: refreshToken,
        });
        if (sessionError) {
          throw sessionError;
        }
        if (sessionData.session) {
          await get().syncBackend(sessionData.session);
        }
      }
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  signOut: async () => {
    set({ isLoading: true, error: null });
    try {
      const { error } = await supabase.auth.signOut();
      if (error) {
        throw error;
      }
      set({
        session: null,
        supabaseUser: null,
        backendUser: null,
        isOnboarded: false,
      });
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  syncBackend: async (session) => {
    const payload = {
      supabase_uid: session.user.id,
      email: session.user.email ?? "",
      name: getDisplayName(session.user, session.user.email ?? "user@example.com"),
    };

    const { data } = await apiClient.post<UserResponse>("/auth/sync", payload);
    set({
      session,
      supabaseUser: session.user,
      backendUser: data,
      isOnboarded: isUserOnboarded(data),
    });
    return data;
  },

  completeOnboarding: async (payload) => {
    set({ isLoading: true, error: null });
    try {
      const { data } = await apiClient.post<UserResponse>("/auth/onboarding", payload);
      set({
        backendUser: data,
        isOnboarded: isUserOnboarded(data),
      });
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  clearError: () => set({ error: null }),
}));
