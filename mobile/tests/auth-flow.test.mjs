import assert from "node:assert/strict";
import test from "node:test";

import {
  buildDeviceTransferCallbackUrlFromRouteParams,
  buildEmailVerificationCallbackUrlFromRouteParams,
  buildGoogleOAuthCallbackUrlFromRouteParams,
  consumePendingDeviceTransferCallback,
  consumePendingEmailVerificationCallback,
  consumePendingGoogleOAuthCallback,
  DEVICE_TRANSFER_REDIRECT_URL,
  hasAuthCallbackCredentials,
  isDeviceTransferCallbackRouteUrl,
  isDeviceTransferCallbackUrl,
  isEmailVerificationCallbackRouteUrl,
  isEmailVerificationCallbackUrl,
  isPasswordRecoveryCallbackRouteUrl,
  isPasswordRecoveryCallbackUrl,
  parseAuthCallbackParams,
  rememberPendingDeviceTransferCallback,
  rememberPendingEmailVerificationCallback,
  rememberPendingGoogleOAuthCallback,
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

test("device transfer accepts only the app route with supported callback credentials", () => {
  assert.equal(DEVICE_TRANSFER_REDIRECT_URL, "ainutrition://transfer-device");
  const implicit =
    "ainutrition://transfer-device?email=user%40example.com#access_token=access&refresh_token=refresh&type=magiclink";
  assert.equal(isDeviceTransferCallbackRouteUrl(implicit), true);
  assert.equal(isDeviceTransferCallbackUrl(implicit), true);
  assert.equal(isDeviceTransferCallbackUrl("https://example.com/#access_token=access&refresh_token=refresh"), false);
});

test("device transfer rebuilds callback credentials delivered as route params", () => {
  const callbackUrl = buildDeviceTransferCallbackUrlFromRouteParams({
    code: "transfer-code",
    type: "magiclink",
  });
  assert.equal(callbackUrl, "ainutrition://transfer-device?code=transfer-code&type=magiclink");
});

test("device transfer root handoff is transient, first-valid-wins, and consumed once", () => {
  const first =
    "ainutrition://transfer-device#access_token=first&refresh_token=refresh&type=magiclink";
  const later =
    "ainutrition://transfer-device#access_token=later&refresh_token=refresh&type=magiclink";

  rememberPendingDeviceTransferCallback(first);
  rememberPendingDeviceTransferCallback(later);
  assert.equal(consumePendingDeviceTransferCallback(), first);
  assert.equal(consumePendingDeviceTransferCallback(), null);
});

test("email verification accepts only the app route with supported callback credentials", () => {
  const pkce = "ainutrition://verify-email?code=email-code";
  const tokenHash = "ainutrition://verify-email?token_hash=th123&type=signup";
  const implicit =
    "ainutrition://verify-email#access_token=token1&refresh_token=token2&type=signup";

  assert.equal(isEmailVerificationCallbackRouteUrl(pkce), true);
  assert.equal(isEmailVerificationCallbackUrl(pkce), true);
  assert.equal(isEmailVerificationCallbackUrl(tokenHash), true);
  assert.equal(isEmailVerificationCallbackUrl(implicit), true);
  assert.equal(isEmailVerificationCallbackRouteUrl("https://nutritionhealth.id.vn/verify-email?code=email-code"), false);
  assert.equal(isEmailVerificationCallbackUrl("ainutrition://verify-email?email=user@test.com"), false);
});

test("email verification rebuilds callback credentials delivered as route params", () => {
  const callbackUrl = buildEmailVerificationCallbackUrlFromRouteParams({
    token_hash: "hash-456",
    type: "signup",
  });
  assert.equal(callbackUrl, "ainutrition://verify-email?code=&token_hash=hash-456&type=signup".replace("code=&", ""));
});

test("email verification root handoff is transient, first-valid-wins, and consumed once", () => {
  const first = "ainutrition://verify-email?code=first-code";
  const later = "ainutrition://verify-email?code=later-code";

  rememberPendingEmailVerificationCallback(first);
  rememberPendingEmailVerificationCallback(later);
  assert.equal(consumePendingEmailVerificationCallback(), first);
  assert.equal(consumePendingEmailVerificationCallback(), null);
});

test("Google OAuth rebuilds callback credentials delivered as route params", () => {
  const callbackUrl = buildGoogleOAuthCallbackUrlFromRouteParams({
    code: "google-pkce-code-123",
  });
  assert.equal(callbackUrl, "ainutrition://auth/callback?code=google-pkce-code-123");
});

test("Google OAuth root handoff is transient, first-valid-wins, and consumed once", () => {
  const first = "ainutrition://auth/callback?code=first-google-code";
  const later = "ainutrition://auth/callback?code=later-google-code";

  rememberPendingGoogleOAuthCallback(first);
  rememberPendingGoogleOAuthCallback(later);
  assert.equal(consumePendingGoogleOAuthCallback(), first);
  assert.equal(consumePendingGoogleOAuthCallback(), null);
});

