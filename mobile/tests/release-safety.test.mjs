import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

test("logout clears all user-scoped local stores", async () => {
  const source = await readFile(new URL("../stores/authStore.ts", import.meta.url), "utf8");
  const signOutBlock = source.slice(source.indexOf("signOut: async"), source.indexOf("syncBackend: async"));

  assert.match(signOutBlock, /clearUserScopedLocalState\(userId\)/);
  assert.match(source, /useFoodStore\.getState\(\)\.resetUserData\(\)/);
  assert.match(source, /useUsageStore\.getState\(\)\.resetUsage\(\)/);
  assert.match(source, /clearRecipeLibraryState\(userId\)/);
  assert.match(source, /resetSubscription\(\)/);
});

test("release UI contains no localhost demo and exposes change password", async () => {
  const settings = await readFile(new URL("../app/settings.tsx", import.meta.url), "utf8");

  assert.doesNotMatch(settings, /localhost:3000/);
  assert.match(settings, /router\.push\("\/change-password"\)/);
});

test("email auth flows always pass an explicit production-safe redirect", async () => {
  const source = await readFile(new URL("../stores/authStore.ts", import.meta.url), "utf8");
  const flow = await readFile(new URL("../lib/auth-flow.ts", import.meta.url), "utf8");

  assert.match(source, /emailRedirectTo/);
  assert.match(source, /createAuthRedirectUrl\("emailVerification"\)/g);
  assert.match(source, /createAuthRedirectUrl\("passwordRecovery"\)/);
  assert.match(flow, /productionScheme = "ainutrition"/);
});

test("Google OAuth consumes query and fragment callback credentials without logging them", async () => {
  const source = await readFile(new URL("../stores/authStore.ts", import.meta.url), "utf8");
  const flow = await readFile(new URL("../lib/auth-flow.ts", import.meta.url), "utf8");
  const oauth = await readFile(new URL("../lib/google-oauth.ts", import.meta.url), "utf8");

  assert.match(source, /completeGoogleOAuth\(result\.url\)/);
  assert.doesNotMatch(source, /Linking\.parse\(result\.url\)/);
  assert.match(oauth, /parseAuthCallbackParams\(url\)/);
  assert.match(oauth, /exchangeCodeForSession\(code\)/);
  assert.match(oauth, /setSession\(\{[\s\S]*access_token: accessToken/);
  assert.match(flow, /fragmentStart/);
  assert.doesNotMatch(`${source}\n${oauth}`, /console\.(log|info|debug).*\b(access_token|refresh_token|authorization code|JWT)\b/i);
});

test("Google OAuth asks the provider to show the account chooser", async () => {
  const source = await readFile(new URL("../stores/authStore.ts", import.meta.url), "utf8");

  assert.match(source, /queryParams:\s*\{[\s\S]*prompt:\s*["']select_account["']/);
  assert.match(source, /provider:\s*["']google["']/);
  assert.match(source, /skipBrowserRedirect:\s*true/);
});

test("Google callback duplicate handling checks existing session before reporting an error", async () => {
  const oauth = await readFile(new URL("../lib/google-oauth.ts", import.meta.url), "utf8");
  const route = await readFile(new URL("../app/(auth)/auth/callback.tsx", import.meta.url), "utf8");
  const store = await readFile(new URL("../stores/authStore.ts", import.meta.url), "utf8");

  assert.match(oauth, /GOOGLE_AUTH_CALLBACK_DUPLICATE/);
  assert.match(oauth, /GOOGLE_AUTH_EXISTING_SESSION/);
  assert.match(oauth, /GOOGLE_AUTH_CALLBACK_IN_FLIGHT/);
  assert.match(oauth, /getCurrentSession\?:/);
  assert.match(route, /completedRef/);
  assert.match(route, /navigatingRef/);
  assert.match(route, /processedUrlsRef/);
  assert.match(route, /completedRef\.current \|\| navigatingRef\.current/);
  assert.match(route, /markSuccess\(\)/);
  assert.match(route, /GOOGLE_AUTH_STALE_ERROR_IGNORED/);
  assert.match(route, /if \(active\) acceptUrl\(initialUrl\)/);
  assert.doesNotMatch(route, /if \(!currentUrl\)/);
  assert.match(route, /supabase\.auth\.getSession\(\)/);
  assert.match(store, /currentSession: Session \| null/);
  assert.match(store, /GOOGLE_AUTH_STALE_ERROR_IGNORED/);
});

test("Mupy logout stays scoped to Supabase and local state", async () => {
  const source = await readFile(new URL("../stores/authStore.ts", import.meta.url), "utf8");
  const settings = await readFile(new URL("../app/settings.tsx", import.meta.url), "utf8");

  assert.doesNotMatch(`${source}\n${settings}`, /GoogleSignin|google\.accounts|revokeAccess|global.?logout/i);
  assert.match(source, /supabase\.auth\.signOut\(\)/);
});

test("Google callback route consumes initial and live lifecycle URLs", async () => {
  const route = await readFile(new URL("../app/(auth)/auth/callback.tsx", import.meta.url), "utf8");
  const root = await readFile(new URL("../app/_layout.tsx", import.meta.url), "utf8");

  assert.match(route, /Linking\.useURL\(\)/);
  assert.match(route, /Linking\.getInitialURL\(\)/);
  assert.match(route, /Linking\.addEventListener\("url"/);
  assert.match(route, /completeGoogleOAuth\(callbackUrl\)/);
  assert.match(root, /isGoogleOAuthCallbackRoute/);
});

test("Google backend sync failures keep the provider error distinct", async () => {
  const source = await readFile(new URL("../app/(auth)/login.tsx", import.meta.url), "utf8");

  assert.match(source, /isBackendSyncFailure\(caughtError\)/);
  assert.match(source, /backendUnavailableTitle/);
  assert.match(source, /backendUnavailableMessage/);
  assert.match(source, /googleCancelledTitle/);
  assert.match(source, /googleCancelledMessage/);
});

test("Google device transfer uses only the authenticated Supabase session email", async () => {
  const login = await readFile(new URL("../app/(auth)/login.tsx", import.meta.url), "utf8");
  const callback = await readFile(new URL("../app/(auth)/auth/callback.tsx", import.meta.url), "utf8");
  const root = await readFile(new URL("../app/_layout.tsx", import.meta.url), "utf8");
  const store = await readFile(new URL("../stores/authStore.ts", import.meta.url), "utf8");
  const transfer = await readFile(new URL("../app/(auth)/transfer-device.tsx", import.meta.url), "utf8");
  const supabase = await readFile(new URL("../lib/supabase.ts", import.meta.url), "utf8");
  const googleLoginBlock = login.slice(
    login.indexOf("async function handleGoogleLogin"),
    login.indexOf("  return ("),
  );

  for (const source of [googleLoginBlock, callback]) {
    assert.match(source, /getApiErrorCode\([^)]*\) === "device_transfer_required"/);
    assert.match(source, /useAuthStore\.getState\(\)\.session\?\.user\.email\?\.trim\(\)/);
    assert.match(source, /pathname: "\/\(auth\)\/transfer-device"/);
    assert.doesNotMatch(source, /requestPasswordReset|resetPasswordForEmail/);
  }

  assert.doesNotMatch(googleLoginBlock, /params:\s*\{\s*email:\s*email\.trim\(\)/);
  assert.match(store, /backendSyncErrorCode:\s*getApiErrorCode\(error\)/);
  assert.match(root, /backendSyncErrorCode === "device_transfer_required"/);
  assert.match(root, /const authenticatedEmail = session\.user\.email\?\.trim\(\)/);
  assert.match(root, /pathname: "\/\(auth\)\/transfer-device"/);
  assert.match(root, /!isPublicAuthRoute/);
  assert.match(root, /rememberPendingDeviceTransferCallback\(url\)/);
  assert.match(transfer, /Linking\.useURL\(\)/);
  assert.match(transfer, /consumePendingDeviceTransferCallback\(\)/);
  assert.match(transfer, /establishDeviceTransferSession\(callbackUrl\)/);
  const transferRedirectBlock = transfer.slice(
    transfer.indexOf("const redirectTo ="),
    transfer.indexOf("const { error: otpError }"),
  );
  assert.match(
    transferRedirectBlock,
    /DEVICE_TRANSFER_REDIRECT_URL/,
  );
  assert.doesNotMatch(transferRedirectBlock, /queryParams|email/);
  assert.match(supabase, /new Set\(\["magiclink", "email"\]\)/);
});

test("Android requests camera but not unrelated sensitive permissions", async () => {
  const manifest = await readFile(
    new URL("../android/app/src/main/AndroidManifest.xml", import.meta.url),
    "utf8",
  );

  assert.match(manifest, /android\.permission\.CAMERA/);
  assert.match(manifest, /android\.permission\.RECORD_AUDIO" tools:node="remove"/);
  assert.match(manifest, /android\.permission\.READ_EXTERNAL_STORAGE" tools:node="remove"/);
  assert.match(manifest, /android\.permission\.WRITE_EXTERNAL_STORAGE" tools:node="remove"/);
  assert.doesNotMatch(manifest, /SYSTEM_ALERT_WINDOW/);
});
