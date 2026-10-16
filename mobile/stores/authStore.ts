import * as Linking from "expo-linking";
import * as WebBrowser from "expo-web-browser";
import { create } from "zustand";
import type { Session, User as SupabaseUser } from "@supabase/supabase-js";

import {
  apiClient,
  deleteAccount as deleteAccountRequest,
  getActiveWeightGoal,
  getApiErrorCode,
  getApiErrorMessage,
  getApiStatusCode,
  getWeightGoalHistory,
  submitOnboarding,
  updateProfile,
  updateWeightGoal as updateWeightGoalRequest,
} from "@/lib/api";
import {
  AUTH_REDIRECT_PATHS,
  consumePendingGoogleOAuthCallback,
  getUrlScheme,
  logPasswordRecoveryDiagnostic,
  validateAuthRedirectUrl,
  type AuthRedirectFlow,
} from "@/lib/auth-flow";
import {
  isBackendSyncFailure,
  runBackendSyncWithRetry,
  type BackendSyncDiagnostic,
} from "@/lib/backend-sync";
import {
  getUserMetadataWithPasswordMarker,
  hasPasswordAuthMethod,
  hasMupyPasswordMarker,
  isCurrentPasswordRequiredError,
} from "@/lib/auth-methods";
import {
  createGoogleOAuthCompletionHandler,
  type GoogleOAuthDiagnosticMarker,
} from "@/lib/google-oauth";
import {
  GOOGLE_SIGNIN_MODE,
  performGoogleNativeSignIn,
} from "@/lib/google-signin";
import { getCurrentAppLanguage, getDeviceAuthLocale, normalizeAuthLocale, setAppLanguage } from "@/lib/i18n";
import { clearRecipeLibraryState } from "@/lib/recipe-library-storage";
import {
  assertSupabaseConfigured,
  clearSupabaseSessionLocally,
  establishEmailVerificationSession,
  establishPasswordRecoverySession,
  getFreshSupabaseSession,
  isSupabaseConfigured,
  refreshSupabaseSession,
  supabase,
} from "@/lib/supabase";
import type { OnboardingPayload, UserProfile, UserProfileUpdatePayload, UserResponse, WeightGoalPayload, WeightGoalResponse } from "@/types/api";
import { useFoodStore } from "@/stores/foodStore";
import { useSubscriptionStore } from "@/stores/subscriptionStore";
import { useUsageStore } from "@/stores/usageStore";

WebBrowser.maybeCompleteAuthSession();

let authStateListenerRegistered = false;
let backendSyncPromise: Promise<{ session: Session; user: UserResponse }> | null = null;
let backendSyncUserId: string | null = null;
let passwordRecoveryAuthEventInProgress = false;
let accountDeletionInProgress = false;
let googleOAuthCompletionHandler: ReturnType<typeof createGoogleOAuthCompletionHandler> | null = null;

type AuthState = {
  session: Session | null;
  supabaseUser: SupabaseUser | null;
  backendUser: UserResponse | null;
  activeWeightGoal: WeightGoalResponse | null;
  weightGoalHistory: WeightGoalResponse[];
  initialized: boolean;
  isLoading: boolean;
  error: string | null;
  backendSyncErrorCode: string | null;
  isOnboarded: boolean;
  passwordAuthEnabled: boolean;
  passwordAuthUserId: string | null;
  locale: string;
  initialize: () => Promise<void>;
  signIn: (email: string, password: string) => Promise<void>;
  signUp: (email: string, password: string, name: string, phone: string) => Promise<boolean>;
  resendSignUpConfirmation: (email: string) => Promise<void>;
  completeEmailVerification: (url: string) => Promise<void>;
  requestPasswordReset: (email: string) => Promise<void>;
  preparePasswordRecovery: (url: string | null) => Promise<void>;
  updatePassword: (password: string) => Promise<void>;
  createPassword: (password: string, nonce?: string) => Promise<void>;
  changePassword: (
    currentPassword: string,
    newPassword: string,
    nonce?: string,
  ) => Promise<void>;
  completeGoogleOAuth: (url: string) => Promise<Session>;
  signInWithGoogle: () => Promise<"success" | "cancelled">;
  signOut: () => Promise<void>;
  deleteAccount: () => Promise<void>;
  syncBackend: (session: Session) => Promise<UserResponse>;
  completeOnboarding: (payload: OnboardingPayload) => Promise<WeightGoalResponse | null>;
  finishOnboarding: () => void;
  loadActiveWeightGoal: () => Promise<WeightGoalResponse | null>;
  loadWeightGoalHistory: () => Promise<WeightGoalResponse[]>;
  updateProfileAge: (age: number) => Promise<WeightGoalResponse | null>;
  updateProfileMeasurement: (payload: UserProfileUpdatePayload) => Promise<WeightGoalResponse | null>;
  updateWeightGoal: (payload: WeightGoalPayload) => Promise<WeightGoalResponse>;
  updateBackendUserProfile: (profile: Partial<UserProfile>) => void;
  setLocale: (locale: string) => Promise<void>;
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

/**
 * Persist the password-state UI marker without replacing any other metadata.
 * This is called only after Supabase has already authenticated the user or
 * accepted a password update. It is never used as authentication evidence.
 */
async function persistMupyPasswordMarker(user: SupabaseUser | null | undefined): Promise<SupabaseUser | null> {
  if (!user || hasMupyPasswordMarker(user)) {
    return user ?? null;
  }

  const { data, error } = await supabase.auth.updateUser({
    data: getUserMetadataWithPasswordMarker(user),
  });
  if (error) {
    throw error;
  }
  return data.user ?? user;
}

function logAuthDiagnostic(marker: string, fields: Record<string, string | number | boolean | null> = {}): void {
  const details = Object.entries(fields)
    .map(([key, value]) => `${key}=${String(value)}`)
    .join(" ");
  console.info(`[auth] ${marker}${details ? ` ${details}` : ""}`);
}

export function reportGoogleOAuthDiagnostic(
  marker: GoogleOAuthDiagnosticMarker,
  fields: Record<string, string> = {},
): void {
  logAuthDiagnostic(marker, fields);
}

function createAuthRedirectUrl(flow: AuthRedirectFlow): string {
  const redirectUrl = validateAuthRedirectUrl(
    Linking.createURL(AUTH_REDIRECT_PATHS[flow]),
    __DEV__,
  );
  logAuthDiagnostic("REDIRECT_RESOLVED", {
    flow,
    scheme: getUrlScheme(redirectUrl) ?? "unknown",
  });
  return redirectUrl;
}

function reportBackendSyncDiagnostic(diagnostic: BackendSyncDiagnostic): void {
  let marker: string;
  if (diagnostic.event === "failure") {
    marker = {
      network: "BACKEND_NETWORK_ERROR",
      timeout: "BACKEND_TIMEOUT",
      backend_5xx: "BACKEND_5XX",
      auth_401: "BACKEND_401",
      auth_403: "BACKEND_403",
      backend_4xx: "BACKEND_4XX",
      unknown: "BACKEND_SYNC_FAIL",
    }[diagnostic.failureKind ?? "unknown"];
  } else {
    marker = {
      attempt: "BACKEND_SYNC_START",
      success: "BACKEND_SYNC_SUCCESS",
      retry: "BACKEND_SYNC_RETRY",
    }[diagnostic.event];
  }
  logAuthDiagnostic(marker, {
    attempt: diagnostic.attempt,
    class: diagnostic.failureKind ?? "none",
    status: diagnostic.status ?? "none",
  });
}

async function postSyncUser(session: Session): Promise<UserResponse> {
  const payload = {
    supabase_uid: session.user.id,
    email: session.user.email ?? "",
    name: getDisplayName(session.user, session.user.email ?? "user@example.com"),
    phone: typeof session.user.user_metadata?.phone === "string" ? session.user.user_metadata.phone : null,
    phone_verified: Boolean(session.user.phone_confirmed_at),
    email_verified: Boolean(session.user.email_confirmed_at),
    locale: getCurrentAppLanguage(),
  };

  return runBackendSyncWithRetry(
    async () => {
      const { data } = await apiClient.post<UserResponse>("/auth/sync", payload, {
        timeout: 15000,
      });
      return data;
    },
    { onDiagnostic: reportBackendSyncDiagnostic },
  );
}

async function syncUserWithFreshToken(session: Session): Promise<{ session: Session; user: UserResponse }> {
  if (backendSyncPromise && backendSyncUserId === session.user.id) {
    return backendSyncPromise;
  }

  backendSyncUserId = session.user.id;
  const currentSync = performBackendSync(session);
  backendSyncPromise = currentSync;

  try {
    return await currentSync;
  } finally {
    if (backendSyncPromise === currentSync) {
      backendSyncPromise = null;
      backendSyncUserId = null;
    }
  }
}

async function clearUserScopedLocalState(userId: string | null): Promise<void> {
  useFoodStore.getState().resetUserData();
  useUsageStore.getState().resetUsage();
  backendSyncPromise = null;
  backendSyncUserId = null;
  await Promise.allSettled([
    userId ? clearRecipeLibraryState(userId) : Promise.resolve(),
    useSubscriptionStore.getState().resetSubscription(),
  ]);
}

async function performBackendSync(session: Session): Promise<{ session: Session; user: UserResponse }> {
  const freshSession = await getFreshSupabaseSession(session);
  if (!freshSession) {
    throw new Error("Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.");
  }

  try {
    return { session: freshSession, user: await postSyncUser(freshSession) };
  } catch (error) {
    if (getApiStatusCode(error) !== 401) {
      throw error;
    }

    const refreshedSession = await refreshSupabaseSession();
    if (!refreshedSession) {
      throw error;
    }

    return { session: refreshedSession, user: await postSyncUser(refreshedSession) };
  }
}

export const useAuthStore = create<AuthState>((set, get) => ({
  session: null,
  supabaseUser: null,
  backendUser: null,
  activeWeightGoal: null,
  weightGoalHistory: [],
  initialized: false,
  isLoading: false,
  error: null,
  backendSyncErrorCode: null,
  isOnboarded: false,
  passwordAuthEnabled: false,
  passwordAuthUserId: null,
  locale: getCurrentAppLanguage(),

  initialize: async () => {
    const state = get();
    if (state.initialized || state.isLoading) {
      return;
    }

    if (!isSupabaseConfigured) {
      set({
        initialized: true,
        error: "Missing Supabase environment variables.",
      });
      return;
    }

    let recoveredSession: Session | null = null;
    set({ isLoading: true, error: null, backendSyncErrorCode: null });
    try {
      const session = await getFreshSupabaseSession();
      recoveredSession = session;
      logAuthDiagnostic("SESSION_RESTORE_RESULT", { hasSession: Boolean(session) });
      logAuthDiagnostic(session ? "SESSION_READY" : "SESSION_MISSING");
      set({
        session,
        supabaseUser: session?.user ?? null,
        passwordAuthEnabled: hasPasswordAuthMethod(session?.user),
        passwordAuthUserId: session?.user.id ?? null,
      });

      if (session) {
        await get().syncBackend(session);
      }

      if (!authStateListenerRegistered) {
        authStateListenerRegistered = true;
        supabase.auth.onAuthStateChange((event, nextSession) => {
          logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_AUTH_EVENT", {
            event,
          });
          logPasswordRecoveryDiagnostic("RECOVERY_AUTH_EVENT", { event });
          logPasswordRecoveryDiagnostic("RECOVERY_SESSION_STATE", {
            hasSession: Boolean(nextSession),
          });
          if (event === "INITIAL_SESSION") {
            return;
          }
          if (event === "PASSWORD_RECOVERY") {
            logPasswordRecoveryDiagnostic("RECOVERY_SOURCE", {
              source: "authEvent",
            });
            logAuthDiagnostic("PASSWORD_RECOVERY_EVENT", { hasSession: Boolean(nextSession) });
          }

          set((currentState) => {
            const nextSupabaseUser = nextSession?.user ?? null;
            const identityChanged =
              currentState.supabaseUser?.id !== nextSupabaseUser?.id;
            const passwordAuthEnabled = nextSupabaseUser
              ? hasPasswordAuthMethod(nextSupabaseUser) ||
                (!identityChanged && currentState.passwordAuthEnabled)
              : false;
            return {
              session: nextSession,
              supabaseUser: nextSupabaseUser,
              passwordAuthEnabled,
              passwordAuthUserId: nextSupabaseUser?.id ?? null,
              ...(identityChanged
                ? {
                    backendUser: null,
                    activeWeightGoal: null,
                    weightGoalHistory: [],
                    isOnboarded: false,
                    backendSyncErrorCode: null,
                  }
                : {}),
            };
          });

          const shouldSyncBackend =
            event !== "PASSWORD_RECOVERY" && !passwordRecoveryAuthEventInProgress;

          if (nextSession && shouldSyncBackend) {
            // Supabase holds an internal auth lock while notifying this callback.
            // Defer API work until the callback has returned to avoid a deadlock.
            setTimeout(() => {
              void get().syncBackend(nextSession).catch((error) => {
                if (getApiStatusCode(error) === 401) {
                  void clearSupabaseSessionLocally().catch(() => undefined);
                  void clearUserScopedLocalState(nextSession.user.id);
                  set({
                    session: null,
                    supabaseUser: null,
                    passwordAuthEnabled: false,
                    passwordAuthUserId: null,
                    backendUser: null,
                    activeWeightGoal: null,
                    weightGoalHistory: [],
                    isOnboarded: false,
                    error: getApiErrorMessage(error),
                    backendSyncErrorCode: null,
                  });
                  return;
                }
                set({
                  session: nextSession,
                  supabaseUser: nextSession.user,
                  error: getApiErrorMessage(error),
                });
              });
            }, 0);
          } else {
            set({
              backendUser: null,
              activeWeightGoal: null,
              weightGoalHistory: [],
              isOnboarded: false,
              backendSyncErrorCode: null,
            });
          }
        });
      }
    } catch (error) {
      if (getApiStatusCode(error) === 401) {
        await clearSupabaseSessionLocally().catch(() => undefined);
        await clearUserScopedLocalState(recoveredSession?.user.id ?? null);
        recoveredSession = null;
      }
      set({
        session: recoveredSession,
        supabaseUser: recoveredSession?.user ?? null,
        passwordAuthEnabled: hasPasswordAuthMethod(recoveredSession?.user),
        passwordAuthUserId: recoveredSession?.user.id ?? null,
        backendUser: null,
        activeWeightGoal: null,
        weightGoalHistory: [],
        isOnboarded: false,
        error: getApiErrorMessage(error),
        backendSyncErrorCode: getApiErrorCode(error),
      });
    } finally {
      set({ initialized: true, isLoading: false });
    }
  },

  signIn: async (email, password) => {
    set({ isLoading: true, error: null });
    let providerSucceeded = false;
    try {
      assertSupabaseConfigured();
      logAuthDiagnostic("SUPABASE_LOGIN_START");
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
      providerSucceeded = true;
      logAuthDiagnostic("SUPABASE_LOGIN_SUCCESS");

      // A successful password login is safe evidence for repairing the UI
      // marker on older Google-created accounts. If the metadata write is
      // temporarily unavailable, keep the authenticated session and local
      // positive state; a later successful login can retry the repair.
      let signedInUser = data.session.user;
      try {
        signedInUser = (await persistMupyPasswordMarker(data.session.user)) ?? data.session.user;
      } catch {
        signedInUser = data.session.user;
      }
      set({
        session: data.session,
        supabaseUser: signedInUser,
        passwordAuthEnabled: true,
        passwordAuthUserId: signedInUser.id,
      });
      await get().syncBackend(data.session);
    } catch (error) {
      if (!providerSucceeded) {
        const candidate = error as { code?: unknown; status?: unknown };
        logAuthDiagnostic("SUPABASE_AUTH_ERROR", {
          code: typeof candidate?.code === "string" ? candidate.code : "unknown",
          status: typeof candidate?.status === "number" ? candidate.status : "none",
        });
      }
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  signUp: async (email, password, name, phone) => {
    set({ isLoading: true, error: null });
    let providerSucceeded = false;
    try {
      assertSupabaseConfigured();
      logAuthDiagnostic("SUPABASE_SIGNUP_START");
      const emailRedirectTo = createAuthRedirectUrl("emailVerification");
      const currentLocale = getDeviceAuthLocale(getCurrentAppLanguage());
      const { data, error } = await supabase.auth.signUp({
          email: email.trim(),
          password,
          options: {
            data: {
              name: name.trim(),
              full_name: name.trim(),
              ...(phone ? { phone: phone.trim() } : {}),
              locale: currentLocale,
            },
            emailRedirectTo,
          },
        });
      if (error) {
        throw error;
      }

      providerSucceeded = true;
      logAuthDiagnostic("SUPABASE_SIGNUP_SUCCESS", { hasSession: Boolean(data.session) });

      if (data.session) {
        await get().syncBackend(data.session);
        return true;
      }

      return false;
    } catch (error) {
      if (!providerSucceeded) {
        const candidate = error as { code?: unknown; status?: unknown };
        logAuthDiagnostic("SUPABASE_AUTH_ERROR", {
          code: typeof candidate?.code === "string" ? candidate.code : "unknown",
          status: typeof candidate?.status === "number" ? candidate.status : "none",
        });
      }
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  resendSignUpConfirmation: async (email) => {
    set({ isLoading: true, error: null });
    logAuthDiagnostic("EMAIL_RESEND_START");
    try {
      assertSupabaseConfigured();
      const emailRedirectTo = createAuthRedirectUrl("emailVerification");
      const { error } = await supabase.auth.resend({
        type: "signup",
        email: email.trim(),
        options: { emailRedirectTo },
      });
      if (error) {
        throw error;
      }
      logAuthDiagnostic("EMAIL_RESEND_SUCCESS");
    } catch (error) {
      const err = error as { code?: string; status?: number };
      logAuthDiagnostic("EMAIL_RESEND_ERROR", {
        code: err?.code ?? "unknown",
        status: err?.status ?? "none",
      });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  completeEmailVerification: async (url) => {
    set({ isLoading: true, error: null });
    try {
      assertSupabaseConfigured();
      const session = await establishEmailVerificationSession(url);
      set({ session, supabaseUser: session.user });
      await get().syncBackend(session);
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  requestPasswordReset: async (email) => {
    set({ isLoading: true, error: null });
    try {
      assertSupabaseConfigured();
      const redirectTo = createAuthRedirectUrl("passwordRecovery");
      const { error } = await supabase.auth.resetPasswordForEmail(email.trim(), {
        redirectTo,
      });
      if (error) {
        throw error;
      }
    } finally {
      set({ isLoading: false });
    }
  },

  preparePasswordRecovery: async (url) => {
    assertSupabaseConfigured();
    passwordRecoveryAuthEventInProgress = true;
    logAuthDiagnostic("PASSWORD_RECOVERY_CALLBACK_RECEIVED", {
      hasUrl: Boolean(url),
    });
    try {
      const session = await establishPasswordRecoverySession(url);
      set({
        session,
        supabaseUser: session.user,
        passwordAuthEnabled: hasPasswordAuthMethod(session.user) || get().passwordAuthEnabled,
        passwordAuthUserId: session.user.id,
      });
      logAuthDiagnostic("PASSWORD_RECOVERY_SESSION_READY");
    } catch (error) {
      logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_ERROR", {
        reason: "session_prepare_failed",
      });
      throw error;
    } finally {
      passwordRecoveryAuthEventInProgress = false;
    }
  },

  updatePassword: async (password) => {
    set({ isLoading: true, error: null });
    passwordRecoveryAuthEventInProgress = true;
    logAuthDiagnostic("PASSWORD_RECOVERY_UPDATE_START");
    try {
      assertSupabaseConfigured();
      const recoveryUser = get().session?.user ?? get().supabaseUser;
      const { error } = await supabase.auth.updateUser({
        password,
        data: getUserMetadataWithPasswordMarker(recoveryUser),
      });
      if (error) {
        throw error;
      }

      const userId = get().session?.user.id ?? null;
      await clearSupabaseSessionLocally().catch(() => undefined);
      await clearUserScopedLocalState(userId);
      set({
        session: null,
        supabaseUser: null,
        passwordAuthEnabled: false,
        passwordAuthUserId: null,
        backendUser: null,
        activeWeightGoal: null,
        weightGoalHistory: [],
        isOnboarded: false,
        backendSyncErrorCode: null,
      });
      logAuthDiagnostic("PASSWORD_RECOVERY_SUCCESS");
    } catch (error) {
      logPasswordRecoveryDiagnostic("PASSWORD_RECOVERY_ERROR", {
        reason: "password_update_failed",
      });
      throw error;
    } finally {
      passwordRecoveryAuthEventInProgress = false;
      set({ isLoading: false });
    }
  },

  createPassword: async (password, nonce) => {
    set({ isLoading: true, error: null });
    try {
      assertSupabaseConfigured();
      const currentUser = get().session?.user ?? get().supabaseUser;
      const updatePayload: { password: string; nonce?: string; data: Record<string, unknown> } = {
        password,
        data: getUserMetadataWithPasswordMarker(currentUser),
      };
      const trimmedNonce = typeof nonce === "string" ? nonce.trim() : undefined;
      if (trimmedNonce) {
        updatePayload.nonce = trimmedNonce;
      }
      const { data, error } = await supabase.auth.updateUser(updatePayload);
      if (error) {
        if (isCurrentPasswordRequiredError(error)) {
          // This exact Supabase Auth code means the account requires the
          // existing-password path. Repair the UI marker, but preserve and
          // rethrow the structured error so the screen can guide the user.
          try {
            const markedUser = await persistMupyPasswordMarker(currentUser);
            if (markedUser) {
              set({
                supabaseUser: markedUser,
                passwordAuthEnabled: true,
                passwordAuthUserId: markedUser.id,
              });
            }
          } catch {
            // Keep the original Supabase error as the user-facing outcome.
          }
        }
        throw error;
      }

      const currentSession = get().session;
      const nextUser = data.user ?? currentSession?.user ?? null;
      set({
        session: currentSession,
        supabaseUser: nextUser,
        passwordAuthEnabled: true,
        passwordAuthUserId: nextUser?.id ?? null,
      });
      if (get().backendUser?.profile) {
        await updateProfile({ has_password: true }).catch(() => undefined);
      }
      logAuthDiagnostic("PASSWORD_CREATE_SUCCESS");
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  changePassword: async (currentPassword, newPassword, nonce) => {
    set({ isLoading: true, error: null });

    try {
      assertSupabaseConfigured();

      if (!get().session) {
        throw new Error("Authentication is required to change the password.");
      }

      const currentSession = get().session;
      const updatePayload: {
        password: string;
        current_password: string;
        nonce?: string;
        data: Record<string, unknown>;
      } = {
        password: newPassword,
        current_password: currentPassword,
        data: getUserMetadataWithPasswordMarker(currentSession?.user ?? get().supabaseUser),
      };
      const trimmedNonce = typeof nonce === "string" ? nonce.trim() : undefined;
      if (trimmedNonce) {
        updatePayload.nonce = trimmedNonce;
      }
      const { data, error } = await supabase.auth.updateUser(updatePayload);

      if (error) {
        throw error;
      }
      const nextUser = data.user ?? currentSession?.user ?? get().supabaseUser;
      set({
        session: currentSession,
        supabaseUser: nextUser,
        passwordAuthEnabled: true,
        passwordAuthUserId: nextUser?.id ?? null,
      });
      if (get().backendUser?.profile) {
        await updateProfile({ has_password: true }).catch(() => undefined);
      }
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  completeGoogleOAuth: async (url) => {
    set({ error: null });
    try {
      assertSupabaseConfigured();
      if (!googleOAuthCompletionHandler) {
        throw new Error("Google OAuth callback handler is not ready.");
      }
      // The shared handler updates state as soon as Supabase establishes the
      // session, while syncBackend may replace it with a refreshed token.
      return await googleOAuthCompletionHandler.complete(url);
    } catch (error) {
      if (!isBackendSyncFailure(error)) {
        let currentSession: Session | null = null;
        try {
          const { data, error: sessionError } = await supabase.auth.getSession();
          currentSession = !sessionError ? data.session : null;
        } catch {
          currentSession = null;
        }
        if (currentSession) {
          // A duplicate/already-consumed callback must not overwrite a valid
          // session with a stale provider error in the shared auth state.
          set({ error: null });
          reportGoogleOAuthDiagnostic("GOOGLE_AUTH_STALE_ERROR_IGNORED");
          return currentSession;
        }
      }
      set({ error: getApiErrorMessage(error) });
      throw error;
    }
  },

  signInWithGoogle: async () => {
    set({ isLoading: true, error: null });
    try {
      assertSupabaseConfigured();
      logAuthDiagnostic("GOOGLE_AUTH_START");

      if (GOOGLE_SIGNIN_MODE === "native") {
        const nativeResult = await performGoogleNativeSignIn({
          onDiagnostic: (marker, fields) => logAuthDiagnostic(marker, fields),
        });

        if (nativeResult.type === "cancelled") {
          logAuthDiagnostic("GOOGLE_AUTH_CANCELLED");
          return "cancelled";
        }

        if (nativeResult.type === "success") {
          logAuthDiagnostic("GOOGLE_AUTH_ID_TOKEN_RECEIVED");
          const { data, error } = await supabase.auth.signInWithIdToken({
            provider: "google",
            token: nativeResult.idToken,
          });

          if (error) {
            throw error;
          }

          if (!data.session) {
            throw new Error("Supabase session was not established from Google ID token.");
          }

          const currentLocale = normalizeAuthLocale(getCurrentAppLanguage());
          if (data.user && data.user.user_metadata?.locale !== currentLocale) {
            await supabase.auth.updateUser({
              data: {
                locale: currentLocale,
              },
            }).catch((localeErr) => {
              logAuthDiagnostic("GOOGLE_AUTH_LOCALE_UPDATE_FAILED", {
                reason: String(localeErr),
              });
            });
          }

          logAuthDiagnostic("GOOGLE_AUTH_BACKEND_SYNC_START");
          await get().syncBackend(data.session);
          logAuthDiagnostic("GOOGLE_AUTH_SUCCESS");
          return "success";
        }

        logAuthDiagnostic("GOOGLE_AUTH_NATIVE_FALLBACK_TO_WEB", {
          reason: nativeResult.reason,
        });
      }

      // Web OAuth Fallback flow
      logAuthDiagnostic("GOOGLE_AUTH_WEB_FALLBACK_START");
      const redirectTo = createAuthRedirectUrl("googleOAuth");
      const { data, error } = await supabase.auth.signInWithOAuth({
        provider: "google",
        options: {
          redirectTo,
          skipBrowserRedirect: true,
          queryParams: {
            prompt: "select_account",
          },
        },
      });

      if (error) {
        throw error;
      }
      if (!data.url) {
        throw new Error("Google sign-in URL was not returned.");
      }

      logAuthDiagnostic("GOOGLE_AUTH_BROWSER_OPEN");
      const result = await WebBrowser.openAuthSessionAsync(data.url, redirectTo);
      if (result.type !== "success") {
        const pendingCallback = consumePendingGoogleOAuthCallback();
        if (pendingCallback) {
          logAuthDiagnostic("GOOGLE_AUTH_BROWSER_SUCCESS");
          await get().completeGoogleOAuth(pendingCallback);
          return "success";
        }
        const { data: sessionData } = await supabase.auth.getSession();
        if (sessionData.session) {
          logAuthDiagnostic("GOOGLE_AUTH_BROWSER_SUCCESS");
          await get().syncBackend(sessionData.session);
          return "success";
        }
        logAuthDiagnostic("GOOGLE_AUTH_BROWSER_CANCEL", { code: result.type });
        return "cancelled";
      }

      logAuthDiagnostic("GOOGLE_AUTH_BROWSER_SUCCESS");
      await get().completeGoogleOAuth(result.url);
      return "success";
    } catch (error) {
      const candidate = error as { code?: unknown; status?: unknown };
      const rawCode = typeof candidate?.code === "string" ? candidate.code : "unknown";
      const safeCode = /^[a-z0-9_.-]{1,64}$/i.test(rawCode) ? rawCode : "unknown";
      const status =
        getApiStatusCode(error) ??
        (typeof candidate?.status === "number" ? candidate.status : null);
      logAuthDiagnostic("GOOGLE_AUTH_ERROR", {
        code: safeCode,
        status,
        category: isBackendSyncFailure(error) ? "backend_sync" : "provider_or_callback",
      });
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  signOut: async () => {
    set({ isLoading: true, error: null });
    const userId = get().session?.user.id ?? get().supabaseUser?.id ?? null;
    let signOutError: unknown = null;
    try {
      const { error } = await supabase.auth.signOut();
      if (error) {
        throw error;
      }
    } catch (error) {
      signOutError = error;
      await clearSupabaseSessionLocally().catch(() => undefined);
    } finally {
      await clearUserScopedLocalState(userId);
      set({
        session: null,
        supabaseUser: null,
        passwordAuthEnabled: false,
        passwordAuthUserId: null,
        backendUser: null,
        activeWeightGoal: null,
        weightGoalHistory: [],
        isOnboarded: false,
        backendSyncErrorCode: null,
      });
      set({ isLoading: false });
    }
    if (signOutError) {
      set({ error: getApiErrorMessage(signOutError) });
    }
  },

  syncBackend: async (session) => {
    set({ backendSyncErrorCode: null });
    try {
      const { session: freshSession, user: data } = await syncUserWithFreshToken(session);
      const currentState = get();
      const detectedPasswordAuth =
        hasPasswordAuthMethod(freshSession.user) ||
        (currentState.passwordAuthUserId === freshSession.user.id && currentState.passwordAuthEnabled);
      let activeWeightGoal: WeightGoalResponse | null = null;
      if (isUserOnboarded(data)) {
        try {
          activeWeightGoal = await getActiveWeightGoal();
        } catch {
          activeWeightGoal = null;
        }
      }
      set({
        session: freshSession,
        supabaseUser: freshSession.user,
        passwordAuthEnabled: detectedPasswordAuth,
        passwordAuthUserId: freshSession.user.id,
        backendUser: data,
        activeWeightGoal,
        isOnboarded: isUserOnboarded(data),
        locale: data.locale ?? getCurrentAppLanguage(),
        backendSyncErrorCode: null,
      });
      return data;
    } catch (error) {
      set({ backendSyncErrorCode: getApiErrorCode(error) });
      throw error;
    }
  },

  deleteAccount: async () => {
    if (accountDeletionInProgress) {
      return;
    }
    accountDeletionInProgress = true;
    set({ isLoading: true, error: null });
    try {
      const userId = get().session?.user.id ?? get().supabaseUser?.id;
      await deleteAccountRequest();

      await clearUserScopedLocalState(userId ?? null);
      try {
        await clearSupabaseSessionLocally();
      } catch {
        // The server already removed the Supabase user; local auth state is cleared below.
      }
      set({
        session: null,
        supabaseUser: null,
        passwordAuthEnabled: false,
        passwordAuthUserId: null,
        backendUser: null,
        activeWeightGoal: null,
        weightGoalHistory: [],
        isOnboarded: false,
        backendSyncErrorCode: null,
      });
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      accountDeletionInProgress = false;
      set({ isLoading: false });
    }
  },

  completeOnboarding: async (payload) => {
    set({ isLoading: true, error: null });
    try {
      const data = await submitOnboarding(payload);
      let activeWeightGoal: WeightGoalResponse | null = null;
      try {
        activeWeightGoal = await getActiveWeightGoal();
      } catch {
        activeWeightGoal = null;
      }
      set({
        backendUser: data,
        activeWeightGoal,
        isOnboarded: false,
      });
      return activeWeightGoal;
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  finishOnboarding: () => {
    set({ isOnboarded: isUserOnboarded(get().backendUser) });
  },

  loadActiveWeightGoal: async () => {
    try {
      const activeWeightGoal = await getActiveWeightGoal();
      set({ activeWeightGoal });
      return activeWeightGoal;
    } catch (error) {
      const message = getApiErrorMessage(error);
      if (!message.toLowerCase().includes("not found")) {
        set({ error: message });
      }
      set({ activeWeightGoal: null });
      return null;
    }
  },

  loadWeightGoalHistory: async () => {
    try {
      const weightGoalHistory = await getWeightGoalHistory();
      set({ weightGoalHistory });
      return weightGoalHistory;
    } catch (error) {
      set({ error: getApiErrorMessage(error), weightGoalHistory: [] });
      return [];
    }
  },

  updateProfileAge: async (age) => {
    set({ isLoading: true, error: null });
    try {
      const profile = await updateProfile({ age });
      const backendUser = get().backendUser;
      let activeWeightGoal: WeightGoalResponse | null = null;
      try {
        activeWeightGoal = await getActiveWeightGoal();
      } catch {
        activeWeightGoal = get().activeWeightGoal;
      }

      set({
        activeWeightGoal,
        backendUser: backendUser
          ? {
              ...backendUser,
              age,
              profile: backendUser.profile ? { ...backendUser.profile, ...profile } : profile,
            }
          : backendUser,
      });
      return activeWeightGoal;
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  updateProfileMeasurement: async (payload) => {
    set({ isLoading: true, error: null });
    try {
      const profile = await updateProfile(payload);
      const backendUser = get().backendUser;

      set({
        backendUser: backendUser ? { ...backendUser, profile } : backendUser,
      });

      return get().activeWeightGoal;
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  updateWeightGoal: async (payload) => {
    set({ isLoading: true, error: null });
    try {
      await updateWeightGoalRequest(payload);
      const activeWeightGoal = await getActiveWeightGoal();
      const backendUser = get().backendUser;
      const nextProfile = backendUser?.profile
        ? {
            ...backendUser.profile,
            height_cm: payload.height_cm ?? backendUser.profile.height_cm,
            weight_kg: activeWeightGoal.current_weight_kg,
            target_weight_kg: activeWeightGoal.target_weight_kg,
            target_date: activeWeightGoal.target_date,
            weekly_goal_kg: activeWeightGoal.weekly_rate_kg,
            goal: activeWeightGoal.goal,
            activity_level: activeWeightGoal.activity_level,
            activity_type: payload.activity_type ?? backendUser.profile.activity_type,
            sessions_per_week: payload.sessions_per_week ?? backendUser.profile.sessions_per_week,
            minutes_per_session: payload.minutes_per_session ?? backendUser.profile.minutes_per_session,
            workout_style: payload.workout_style ?? backendUser.profile.workout_style,
            daily_calorie_goal: activeWeightGoal.daily_calorie_goal,
            daily_protein_goal_g: activeWeightGoal.protein_g,
            daily_carbs_goal_g: activeWeightGoal.carb_g,
            daily_fat_goal_g: activeWeightGoal.fat_g,
            updated_at: new Date().toISOString(),
          }
        : null;

      set({
        activeWeightGoal,
        backendUser: backendUser && nextProfile ? { ...backendUser, profile: nextProfile } : backendUser,
        weightGoalHistory: [
          activeWeightGoal,
          ...get().weightGoalHistory.filter((item) => item.id !== activeWeightGoal.id),
        ],
      });
      return activeWeightGoal;
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  setLocale: async (locale) => {
    const normalizedLocale = normalizeAuthLocale(locale);
    await setAppLanguage(normalizedLocale);
    apiClient.defaults.headers.common["Accept-Language"] = normalizedLocale;

    const backendUser = get().backendUser;
    set({
      locale: normalizedLocale,
      backendUser: backendUser ? { ...backendUser, locale: normalizedLocale } : backendUser,
    });

    const session = get().session;
    if (session?.user || get().supabaseUser) {
      await supabase.auth.updateUser({
        data: { locale: normalizedLocale },
      }).catch((updateErr) => {
        logAuthDiagnostic("SET_LOCALE_SUPABASE_UPDATE_FAILED", {
          reason: String(updateErr),
        });
      });
    }

    if (backendUser?.profile) {
      await updateProfile({ locale: normalizedLocale });
    }
  },

  updateBackendUserProfile: (profile) =>
    set((state) => ({
      backendUser: state.backendUser
        ? {
            ...state.backendUser,
            profile: {
              ...state.backendUser.profile,
              ...profile,
            } as UserProfile,
          }
        : null,
    })),

  clearError: () => set({ error: null }),
}));

googleOAuthCompletionHandler = createGoogleOAuthCompletionHandler({
  exchangeCodeForSession: (code) => supabase.auth.exchangeCodeForSession(code),
  setSession: (tokens) => supabase.auth.setSession(tokens),
  getCurrentSession: async () => {
    const { data, error } = await supabase.auth.getSession();
    if (error) {
      throw error;
    }
    return data.session;
  },
  onSessionReady: (session) => {
    const currentLocale = normalizeAuthLocale(getCurrentAppLanguage());
    if (session.user && session.user.user_metadata?.locale !== currentLocale) {
      void supabase.auth.updateUser({
        data: { locale: currentLocale },
      }).catch((err) => {
        logAuthDiagnostic("GOOGLE_AUTH_LOCALE_UPDATE_FAILED", {
          reason: String(err),
        });
      });
    }
    useAuthStore.setState((currentState) => {
      const identityChanged = currentState.supabaseUser?.id !== session.user.id;
      return {
        session,
        supabaseUser: session.user,
        passwordAuthEnabled:
          hasPasswordAuthMethod(session.user) ||
          (!identityChanged && currentState.passwordAuthEnabled),
        passwordAuthUserId: session.user.id,
        ...(identityChanged
          ? {
              backendUser: null,
              activeWeightGoal: null,
              weightGoalHistory: [],
              isOnboarded: false,
              backendSyncErrorCode: null,
            }
          : {}),
      };
    });
  },
  syncBackend: (session) => useAuthStore.getState().syncBackend(session),
  onDiagnostic: reportGoogleOAuthDiagnostic,
});
