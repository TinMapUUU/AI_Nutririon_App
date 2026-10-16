import type { User as SupabaseUser } from "@supabase/supabase-js";

export const MUPY_PASSWORD_SET_METADATA_KEY = "mupy_password_set" as const;

/**
 * Supabase exposes linked sign-in methods through identity and app metadata.
 * Passwords are never read or persisted. The Mupy marker is only a durable UI
 * hint written after Supabase has confirmed a password update or login.
 */
export function getSupabaseAuthProviders(user: SupabaseUser | null | undefined): string[] {
  if (!user) {
    return [];
  }

  const identityProviders = user.identities?.map((identity) => identity.provider) ?? [];
  const metadataProviders = Array.isArray(user.app_metadata?.providers)
    ? user.app_metadata.providers.filter((provider): provider is string => typeof provider === "string")
    : [];
  const firstProvider = typeof user.app_metadata?.provider === "string" ? [user.app_metadata.provider] : [];

  return Array.from(new Set([...identityProviders, ...metadataProviders, ...firstProvider]));
}

export function hasMupyPasswordMarker(user: SupabaseUser | null | undefined): boolean {
  return user?.user_metadata?.[MUPY_PASSWORD_SET_METADATA_KEY] === true;
}

export function getUserMetadataWithPasswordMarker(
  user: SupabaseUser | null | undefined,
): Record<string, unknown> {
  const metadata = user?.user_metadata;
  return {
    ...(metadata && typeof metadata === "object" && !Array.isArray(metadata) ? metadata : {}),
    [MUPY_PASSWORD_SET_METADATA_KEY]: true,
  };
}

/**
 * GoTrue uses a dedicated error code when an existing password is being
 * updated without the required current password. Message matching is unsafe,
 * so only this structured signal is accepted.
 */
export function isCurrentPasswordRequiredError(error: unknown): boolean {
  if (typeof error !== "object" || error === null) {
    return false;
  }

  return (error as { code?: unknown }).code === "current_password_required";
}

export function hasPasswordAuthMethod(user: SupabaseUser | null | undefined): boolean {
  return (
    getSupabaseAuthProviders(user).some((provider) => provider === "email" || provider === "password") ||
    hasMupyPasswordMarker(user)
  );
}

export function isGoogleOnlyUser(user: SupabaseUser | null | undefined): boolean {
  const providers = getSupabaseAuthProviders(user);
  return providers.includes("google") && !hasPasswordAuthMethod(user);
}

export function isReauthenticationNeededError(error: unknown): boolean {
  if (typeof error !== "object" || error === null) {
    return false;
  }
  const candidate = error as { code?: unknown; message?: unknown };
  const code = String(candidate.code || "").toLowerCase();
  const message = String(candidate.message || "").toLowerCase();
  return (
    code === "reauthentication_needed" ||
    code.includes("reauthenticate") ||
    message.includes("reauthenticate") ||
    message.includes("reauthentication")
  );
}
