import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

import {
  getUserMetadataWithPasswordMarker,
  hasPasswordAuthMethod,
  isCurrentPasswordRequiredError,
  isGoogleOnlyUser,
} from "../lib/auth-methods.ts";
import {
  buildPasswordRecoveryCallbackUrlFromRouteParams,
  consumePendingPasswordRecoveryCallback,
  getPasswordRecoveryHandoffMetadata,
  isPasswordRecoveryCallbackUrl,
  rememberPendingPasswordRecoveryCallback,
} from "../lib/auth-flow.ts";

const read = (path) =>
  readFile(new URL(`../${path}`, import.meta.url), "utf8");

test("provider metadata distinguishes Google-only from password-enabled users", () => {
  const googleOnly = {
    identities: [{ provider: "google" }],
    app_metadata: { providers: ["google"] },
  };

  const googleWithPassword = {
    identities: [{ provider: "google" }, { provider: "email" }],
    app_metadata: { providers: ["google", "email"] },
  };

  assert.equal(isGoogleOnlyUser(googleOnly), true);
  assert.equal(hasPasswordAuthMethod(googleOnly), false);
  assert.equal(isGoogleOnlyUser(googleWithPassword), false);
  assert.equal(hasPasswordAuthMethod(googleWithPassword), true);
});

test("password marker distinguishes Google-only and password-enabled accounts", () => {
  const googleOnlyWithEmail = {
    email: "google@example.com",
    identities: [{ provider: "google" }],
    app_metadata: { providers: ["google"] },
    user_metadata: { name: "Google User" },
  };
  const googleWithMarker = {
    ...googleOnlyWithEmail,
    user_metadata: { name: "Google User", mupy_password_set: true },
  };
  const emailPasswordWithoutMarker = {
    identities: [{ provider: "email" }],
    app_metadata: { providers: ["email"] },
    user_metadata: {},
  };

  assert.equal(hasPasswordAuthMethod(googleOnlyWithEmail), false);
  assert.equal(hasPasswordAuthMethod(googleWithMarker), true);
  assert.equal(hasPasswordAuthMethod(emailPasswordWithoutMarker), true);
  assert.deepEqual(getUserMetadataWithPasswordMarker(googleOnlyWithEmail), {
    name: "Google User",
    mupy_password_set: true,
  });
  assert.equal(
    isCurrentPasswordRequiredError({ code: "current_password_required" }),
    true,
  );
  assert.equal(
    isCurrentPasswordRequiredError({ code: "reauthentication_needed", status: 400 }),
    false,
  );
  assert.equal(
    isCurrentPasswordRequiredError({ message: "Current password required" }),
    false,
  );
});

test("password marker repairs are only wired after successful password auth operations", async () => {
  const store = await read("stores/authStore.ts");
  const methods = await read("lib/auth-methods.ts");
  const change = await read("app/change-password.tsx");

  assert.match(store, /persistMupyPasswordMarker/);
  assert.match(store, /signInWithPassword/);
  assert.match(store, /getUserMetadataWithPasswordMarker/);
  assert.match(store, /passwordAuthEnabled: true/);
  assert.match(store, /current_password: currentPassword/);
  assert.match(change, /isCurrentPasswordRequiredError/);
  assert.match(change, /settings:changePassword\.alreadySet/);
  assert.match(methods, /current_password_required/);
  assert.doesNotMatch(store, /error\.message.*current password/i);
});

test("password recovery screen waits for a callback or existing session", async () => {
  const screen = await read("app/(auth)/reset-password.tsx");

  assert.match(screen, /waitingForCallback/);
  assert.match(screen, /processingCallback/);
  assert.match(screen, /readyForNewPassword/);
  assert.match(screen, /submitting/);
  assert.match(screen, /success/);
  assert.match(screen, /error/);

  assert.match(screen, /Linking\.getInitialURL\(\)/);

  assert.match(
    screen,
    /buildPasswordRecoveryCallbackUrlFromRouteParams/,
  );

  assert.match(
    screen,
    /const callbackUrl =\s*pendingRecoveryUrlRef\.current \?\? \(useRouteParams \? routeParamUrl : initialUrl\);/,
  );

  assert.match(
    screen,
    /if \(!callbackUrl \|\| !isPasswordRecoveryCallbackRouteUrl\(callbackUrl\)\)/,
  );

  assert.match(
    screen,
    /await preparePasswordRecovery\(callbackUrl\)/,
  );

  assert.doesNotMatch(
    screen,
    /processedUrl\.current = callbackUrl/,
  );
});

test("PKCE route params without type are processed as the recovery callback", async () => {
  const callbackUrl = buildPasswordRecoveryCallbackUrlFromRouteParams({ code: "test-code" });
  const screen = await read("app/(auth)/reset-password.tsx");

  assert.equal(callbackUrl, "ainutrition://reset-password?code=test-code");
  assert.equal(isPasswordRecoveryCallbackUrl(callbackUrl), true);
  assert.match(screen, /const useRouteParams = Boolean\(routeParamUrl\)/);
  assert.match(screen, /await preparePasswordRecovery\(callbackUrl\)/);
});

test("handoff metadata distinguishes dev-client bootstrap from recovery callback", () => {
  assert.deepEqual(
    getPasswordRecoveryHandoffMetadata(
      "exp+ai-nutrition://expo-development-client/?url=ainutrition%3A%2F%2Freset-password%3Fcode%3Dtest-code",
    ),
    {
      scheme: "expDevClient",
      path: "expo-development-client",
      hasCode: false,
      hasTokenHash: false,
      hasType: false,
      hasAccessToken: false,
      hasRefreshToken: false,
    },
  );

  assert.deepEqual(
    getPasswordRecoveryHandoffMetadata("ainutrition://reset-password?code=test-code"),
    {
      scheme: "ainutrition",
      path: "reset-password",
      hasCode: true,
      hasTokenHash: false,
      hasType: false,
      hasAccessToken: false,
      hasRefreshToken: false,
    },
  );

  const tokenPairMetadata = getPasswordRecoveryHandoffMetadata(
    "ainutrition://reset-password#access_token=access&refresh_token=refresh&type=recovery",
  );
  assert.equal(tokenPairMetadata.hasAccessToken, true);
  assert.equal(tokenPairMetadata.hasRefreshToken, true);
});

test("root recovery handoff is transient, first-valid-wins, and consumed once", () => {
  const recoveryUrl =
    "ainutrition://reset-password#access_token=access&refresh_token=refresh&type=recovery";
  const bootstrapUrl =
    "exp+ai-nutrition://expo-development-client/?url=ainutrition%3A%2F%2Freset-password";
  const laterRecoveryUrl = "ainutrition://reset-password?code=later-code";

  rememberPendingPasswordRecoveryCallback(recoveryUrl);
  rememberPendingPasswordRecoveryCallback(bootstrapUrl);
  rememberPendingPasswordRecoveryCallback(laterRecoveryUrl);

  assert.equal(consumePendingPasswordRecoveryCallback(), recoveryUrl);
  assert.equal(consumePendingPasswordRecoveryCallback(), null);
});

test("CASE-B recovery wiring preserves root callback over empty Router params and dev bootstrap", async () => {
  const layout = await read("app/_layout.tsx");
  const screen = await read("app/(auth)/reset-password.tsx");

  assert.match(layout, /rememberPendingPasswordRecoveryCallback\(url\)/);
  assert.match(layout, /source: "rootLinking"/);
  assert.match(screen, /consumePendingPasswordRecoveryCallback\(\)/);
  assert.match(screen, /pendingRecoveryUrlRef/);
  assert.match(
    screen,
    /pendingRecoveryUrlRef\.current \?\? \(useRouteParams \? routeParamUrl : initialUrl\)/,
  );
  assert.match(screen, /recoveryState === "processingCallback"/);
  assert.match(screen, /recoveryReadyRef\.current/);
  assert.match(
    screen,
    /if \(recoveryState !== "waitingForCallback"\) \{\s+return;\s+\}/,
  );
  assert.match(screen, /await preparePasswordRecovery\(callbackUrl\)/);
  assert.match(screen, /processedUrlsRef/);
});

test("recovery callback supports PKCE, token fallback, and PASSWORD_RECOVERY session truth", async () => {
  const supabase = await read("lib/supabase.ts");
  const screen = await read("app/(auth)/reset-password.tsx");
  const store = await read("stores/authStore.ts");

  assert.match(
    supabase,
    /exchangeCodeForSession\(code\)/,
  );

  assert.match(
    supabase,
    /setSession\(\{[\s\S]*access_token: accessToken/,
  );

  assert.match(
    store,
    /PASSWORD_RECOVERY/,
  );

  assert.match(
    screen,
    /event === "PASSWORD_RECOVERY"/,
  );

  assert.match(
    screen,
    /supabase\.auth\.getSession\(\)/,
  );

  assert.match(
    screen,
    /hasSession/,
  );

  assert.match(
    store,
    /PASSWORD_RECOVERY_CALLBACK_RECEIVED/,
  );

  assert.match(
    store,
    /PASSWORD_RECOVERY_SESSION_READY/,
  );
});

test("same recovery callback is exchanged once and stale errors cannot replace success", async () => {
  const supabase = await read("lib/supabase.ts");
  const screen = await read("app/(auth)/reset-password.tsx");

  assert.match(
    supabase,
    /passwordRecoveryCompletionPromises/,
  );

  assert.match(
    supabase,
    /const inFlight = passwordRecoveryCompletionPromises\.get\(key\)/,
  );

  assert.match(
    screen,
    /processedUrlsRef/,
  );

  assert.match(
    screen,
    /successRef\.current/,
  );

  assert.match(
    screen,
    /if \(!active \|\| !mountedRef\.current \|\| successRef\.current\)/,
  );
});

test("invalid or unrelated links are not consumed as recovery callbacks", async () => {
  const flow = await read("lib/auth-flow.ts");
  const supabase = await read("lib/supabase.ts");

  assert.match(
    flow,
    /isPasswordRecoveryCallbackRouteUrl/,
  );

  assert.match(
    flow,
    /isPasswordRecoveryCallbackUrl/,
  );

  assert.match(
    supabase,
    /Authentication callback URL is not a password recovery link/,
  );

  assert.match(
    supabase,
    /The password reset link is invalid or has expired/,
  );
});

test("reset and create-password forms never require or prefill a current password", async () => {
  const reset = await read("app/(auth)/reset-password.tsx");
  const change = await read("app/change-password.tsx");

  assert.doesNotMatch(
    reset,
    /currentPassword/,
  );

  assert.match(
    change,
    /const \[currentPassword, setCurrentPassword\] = useState\(""\)/,
  );

  assert.match(
    change,
    /isCreateMode/,
  );

  assert.match(
    change,
    /createPassword\(password\)/,
  );

  assert.match(
    change,
    /forgotCurrentPassword/,
  );

  assert.match(
    change,
    /value=\{currentPassword\}/,
  );
});

test("settings derives password status from providers and keeps missing phone visible", async () => {
  const settings = await read("app/settings.tsx");
  const methods = await read("lib/auth-methods.ts");

  assert.match(
    methods,
    /identities/,
  );

  assert.match(
    methods,
    /app_metadata/,
  );

  assert.match(
    methods,
    /provider === "email"/,
  );

  assert.match(
    settings,
    /hasPasswordAuthMethod\(supabaseUser\)/,
  );

  assert.match(
    settings,
    /settings:account\.notSet/,
  );

  assert.match(
    settings,
    /settings:account\.createPassword/,
  );

  assert.match(
    settings,
    /settings:account\.notAdded/,
  );

  assert.match(
    settings,
    /settings:account\.addPhone/,
  );
});

test("recovery update errors use a safe localized message", async () => {
  const reset = await read("app/(auth)/reset-password.tsx");
  const change = await read("app/change-password.tsx");

  assert.doesNotMatch(
    reset,
    /console\.(log|error|warn).*PASSWORD|error\.message/,
  );

  assert.doesNotMatch(
    change,
    /console\.(log|error|warn).*PASSWORD|error\.message/,
  );

  assert.match(
    reset,
    /resetPassword\.failedMessage/,
  );

  assert.match(
    change,
    /settings:changePassword\.failed/,
  );
});
