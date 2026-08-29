import assert from "node:assert/strict";
import test from "node:test";

import {
  hasAuthCallbackCredentials,
  isPasswordRecoveryCallbackRouteUrl,
  isPasswordRecoveryCallbackUrl,
  parseAuthCallbackParams,
  validateAuthRedirectUrl,
} from "../lib/auth-flow.ts";

test("auth callback parser accepts PKCE query parameters", () => {
  const params = parseAuthCallbackParams("ainutrition://verify-email?code=abc%20123&type=signup");
  assert.equal(params.get("code"), "abc 123");
  assert.equal(params.get("type"), "signup");
});

test("auth callback parser accepts implicit tokens in a fragment", () => {
  const url = "ainutrition://reset-password#access_token=access&refresh_token=refresh&type=recovery";
  assert.equal(hasAuthCallbackCredentials(url), true);
  assert.equal(parseAuthCallbackParams(url).get("refresh_token"), "refresh");
});

test("auth callback parser recognizes Supabase token-hash links", () => {
  assert.equal(
    hasAuthCallbackCredentials("ainutrition://verify-email?token_hash=hash&type=signup"),
    true,
  );
});

test("ordinary verify-email navigation is not mistaken for an auth callback", () => {
  assert.equal(hasAuthCallbackCredentials("ainutrition://verify-email?email=user%40example.com"), false);
});

test("password recovery accepts only the app route and supported callback credentials", () => {
  const valid = "ainutrition://reset-password?code=abc&type=recovery";
  assert.equal(isPasswordRecoveryCallbackRouteUrl(valid), true);
  assert.equal(isPasswordRecoveryCallbackUrl(valid), true);
  assert.equal(isPasswordRecoveryCallbackRouteUrl("ainutrition://auth/callback?code=abc"), false);
  assert.equal(isPasswordRecoveryCallbackUrl("https://example.com/reset-password?code=abc"), false);
});

test("production auth redirects fail closed outside the Mupy scheme", () => {
  assert.equal(validateAuthRedirectUrl("ainutrition://verify-email", false), "ainutrition://verify-email");
  assert.throws(() => validateAuthRedirectUrl("http://localhost:3000", false), /Mupy app scheme/);
});
