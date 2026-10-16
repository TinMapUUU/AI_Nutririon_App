import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

import {
  classifyEmailResendError,
  getEmailResendErrorMessage,
  EMAIL_RESEND_COUNTDOWN_SECONDS,
} from "../lib/email-verification.ts";

test("EMAIL_RESEND_COUNTDOWN_SECONDS is configured to 60s matching SMTP rate limit", () => {
  assert.equal(EMAIL_RESEND_COUNTDOWN_SECONDS, 60);
});

test("classifyEmailResendError distinguishes user 60s cooldown from project rate limit", () => {
  // User 60-second cooldown
  assert.equal(
    classifyEmailResendError({ message: "For security purposes, you can only request this once every 60 seconds." }),
    "rate_limit_user",
  );
  assert.equal(
    classifyEmailResendError({ message: "please wait 60 seconds before retrying" }),
    "rate_limit_user",
  );

  // Project / general rate limit
  assert.equal(classifyEmailResendError({ status: 429 }), "rate_limit_project");
  assert.equal(
    classifyEmailResendError({ code: "over_email_send_rate_limit" }),
    "rate_limit_project",
  );
  assert.equal(
    classifyEmailResendError({ message: "Email rate limit exceeded" }),
    "rate_limit_project",
  );
});

test("classifyEmailResendError separates already_confirmed and email_not_confirmed", () => {
  // Already confirmed
  assert.equal(
    classifyEmailResendError({ code: "already_confirmed" }),
    "already_confirmed",
  );
  assert.equal(
    classifyEmailResendError({ code: "email_already_confirmed" }),
    "already_confirmed",
  );
  assert.equal(
    classifyEmailResendError({ message: "Email is already confirmed" }),
    "already_confirmed",
  );
  assert.equal(
    classifyEmailResendError({ message: "Email này đã được xác nhận" }),
    "already_confirmed",
  );

  // Not confirmed yet
  assert.equal(
    classifyEmailResendError({ code: "email_not_confirmed" }),
    "email_not_confirmed",
  );
  assert.equal(
    classifyEmailResendError({ message: "Email not confirmed" }),
    "email_not_confirmed",
  );
  assert.equal(
    classifyEmailResendError({ message: "Email chưa được xác nhận" }),
    "email_not_confirmed",
  );
});

test("classifyEmailResendError classifies network failures without treating generic TypeErrors as network", () => {
  assert.equal(
    classifyEmailResendError({ message: "Network request failed" }),
    "network_error",
  );
  assert.equal(
    classifyEmailResendError({ message: "fetch failed" }),
    "network_error",
  );
  assert.equal(
    classifyEmailResendError({ code: "network_error" }),
    "network_error",
  );
  assert.equal(
    classifyEmailResendError({ message: "Thiết bị không có kết nối internet" }),
    "network_error",
  );

  // Generic TypeError without network message should NOT be classified as network error
  const genericTypeError = new TypeError("Cannot read properties of undefined (reading 'foo')");
  assert.notEqual(classifyEmailResendError(genericTypeError), "network_error");
  assert.equal(classifyEmailResendError(genericTypeError), "unknown");
});

test("classifyEmailResendError classifies SMTP delivery / 500 errors", () => {
  assert.equal(classifyEmailResendError({ status: 500 }), "smtp_error");
  assert.equal(classifyEmailResendError({ status: 502 }), "smtp_error");
  assert.equal(
    classifyEmailResendError({ code: "smtp_error" }),
    "smtp_error",
  );
  assert.equal(
    classifyEmailResendError({ message: "Error sending confirmation mail: smtp connection failed" }),
    "smtp_error",
  );
});

test("getEmailResendErrorMessage maps all classified errors to correct i18n keys", () => {
  const mockT = (key) => `translated:${key}`;

  assert.equal(
    getEmailResendErrorMessage({ message: "wait 60 seconds" }, mockT),
    "translated:emailVerification.resendRateLimit",
  );
  assert.equal(
    getEmailResendErrorMessage({ status: 429 }, mockT),
    "translated:emailVerification.resendRateLimitGeneral",
  );
  assert.equal(
    getEmailResendErrorMessage({ code: "already_confirmed" }, mockT),
    "translated:emailVerification.alreadyConfirmed",
  );
  assert.equal(
    getEmailResendErrorMessage({ code: "email_not_confirmed" }, mockT),
    "translated:emailVerification.emailNotConfirmedYet",
  );
  assert.equal(
    getEmailResendErrorMessage({ message: "Network request failed" }, mockT),
    "translated:emailVerification.networkError",
  );
  assert.equal(
    getEmailResendErrorMessage({ status: 500 }, mockT),
    "translated:emailVerification.smtpError",
  );
  assert.equal(
    getEmailResendErrorMessage(null, mockT),
    "translated:emailVerification.resendFailed",
  );
  assert.equal(
    getEmailResendErrorMessage({ message: "Custom edge error" }, mockT),
    "Custom edge error",
  );
});

test("authStore resendSignUpConfirmation logs diagnostics without PII", async () => {
  const store = await readFile(
    new URL("../stores/authStore.ts", import.meta.url),
    "utf8",
  );

  const resendBlock = store.slice(
    store.indexOf("resendSignUpConfirmation: async"),
    store.indexOf("completeEmailVerification: async"),
  );

  assert.match(resendBlock, /EMAIL_RESEND_START/);
  assert.match(resendBlock, /EMAIL_RESEND_SUCCESS/);
  assert.match(resendBlock, /EMAIL_RESEND_ERROR/);
  assert.match(resendBlock, /code:\s*err\?\.code/);
  assert.match(resendBlock, /status:\s*err\?\.status/);
  assert.doesNotMatch(resendBlock, /logAuthDiagnostic\([^)]*,\s*\{[^}]*\bemail\b/i);
});

test("locale files contain no Supabase references in user-facing auth copy", async () => {
  const viAuth = await readFile(
    new URL("../locales/vi/auth.json", import.meta.url),
    "utf8",
  );
  const enAuth = await readFile(
    new URL("../locales/en/auth.json", import.meta.url),
    "utf8",
  );

  assert.doesNotMatch(viAuth, /supabase/i);
  assert.doesNotMatch(enAuth, /supabase/i);

  const viJson = JSON.parse(viAuth);
  const enJson = JSON.parse(enAuth);

  assert.ok(viJson.emailVerification.resendCountdown);
  assert.ok(viJson.emailVerification.resendRateLimitGeneral);
  assert.ok(viJson.emailVerification.emailNotConfirmedYet);
  assert.ok(viJson.emailVerification.smtpError);
  assert.ok(viJson.emailVerification.networkError);

  assert.ok(enJson.emailVerification.resendCountdown);
  assert.ok(enJson.emailVerification.resendRateLimitGeneral);
  assert.ok(enJson.emailVerification.emailNotConfirmedYet);
  assert.ok(enJson.emailVerification.smtpError);
  assert.ok(enJson.emailVerification.networkError);
});

test("verify-email.tsx handleResend activates 60s countdown on both rate_limit_user and rate_limit_project", async () => {
  const verifyEmailSource = await readFile(
    new URL("../app/(auth)/verify-email.tsx", import.meta.url),
    "utf8",
  );

  const handleResendStart = verifyEmailSource.indexOf("async function handleResend()");
  const handleResendBlock = verifyEmailSource.slice(
    handleResendStart,
    verifyEmailSource.indexOf("async function handleBackendRetry()", handleResendStart),
  );

  assert.match(handleResendBlock, /const errorKind = classifyEmailResendError\(error\)/);
  assert.match(
    handleResendBlock,
    /if\s*\(\s*errorKind === "rate_limit_user" \|\| errorKind === "rate_limit_project"\s*\)\s*\{\s*setCountdown\(EMAIL_RESEND_COUNTDOWN_SECONDS\);\s*\}/,
  );
});

