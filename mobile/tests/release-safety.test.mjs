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
