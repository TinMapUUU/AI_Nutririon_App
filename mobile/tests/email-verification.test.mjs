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

test("classifyEmailResendError classifies rate-limit and 429 status", () => {
  assert.equal(classifyEmailResendError({ status: 429 }), "rate_limit");
  assert.equal(
    classifyEmailResendError({ code: "over_email_send_rate_limit" }),
    "rate_limit",
  );
  assert.equal(
    classifyEmailResendError({ message: "For security purposes, you can only request this after 60 seconds." }),
    "rate_limit",
  );
  assert.equal(
    classifyEmailResendError({ message: "rate limit exceeded" }),
    "rate_limit",
  );
});

test("classifyEmailResendError classifies already confirmed errors", () => {
  assert.equal(
    classifyEmailResendError({ code: "already_confirmed" }),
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
});

test("classifyEmailResendError classifies network failures", () => {
  assert.equal(
    classifyEmailResendError({ message: "Network request failed" }),
    "network_error",
  );
  assert.equal(
    classifyEmailResendError({ message: "fetch failed" }),
    "network_error",
  );
  assert.equal(
    classifyEmailResendError({ name: "TypeError", message: "Failed to fetch" }),
    "network_error",
  );
  assert.equal(
    classifyEmailResendError({ code: "network_error" }),
    "network_error",
  );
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

test("getEmailResendErrorMessage maps classified errors to i18n keys", () => {
  const mockT = (key) => `translated:${key}`;

  assert.equal(
    getEmailResendErrorMessage({ status: 429 }, mockT),
    "translated:emailVerification.resendRateLimit",
  );
  assert.equal(
    getEmailResendErrorMessage({ code: "already_confirmed" }, mockT),
    "translated:emailVerification.alreadyConfirmed",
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
  assert.ok(viJson.emailVerification.smtpError);
  assert.ok(viJson.emailVerification.networkError);

  assert.ok(enJson.emailVerification.resendCountdown);
  assert.ok(enJson.emailVerification.smtpError);
  assert.ok(enJson.emailVerification.networkError);
});
