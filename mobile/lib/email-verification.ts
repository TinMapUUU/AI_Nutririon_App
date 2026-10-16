export type EmailResendErrorKind =
  | "rate_limit_user"
  | "rate_limit_project"
  | "already_confirmed"
  | "email_not_confirmed"
  | "network_error"
  | "smtp_error"
  | "unknown";

export const EMAIL_RESEND_COUNTDOWN_SECONDS = 60;

export function classifyEmailResendError(error: unknown): EmailResendErrorKind {
  if (!error || typeof error !== "object") {
    return "unknown";
  }

  const err = error as {
    message?: string;
    code?: string;
    status?: number;
    name?: string;
  };
  const code = String(err.code || "").toLowerCase();
  const message = String(err.message || "").toLowerCase();
  const status = Number(err.status || 0);

  // Rate limit: distinguish per-user 60s cooldown from project hourly/daily rate limit
  if (
    message.includes("60 seconds") ||
    message.includes("once every") ||
    code.includes("over_email_send_rate_limit_user")
  ) {
    return "rate_limit_user";
  }

  if (
    status === 429 ||
    code.includes("rate_limit") ||
    code.includes("over_email_send_rate_limit") ||
    message.includes("rate limit") ||
    message.includes("too many requests")
  ) {
    return "rate_limit_project";
  }

  // Already confirmed
  if (
    code.includes("already_confirmed") ||
    code.includes("email_already_confirmed") ||
    message.includes("already confirmed") ||
    message.includes("đã được xác nhận")
  ) {
    return "already_confirmed";
  }

  // Email not confirmed yet (distinct from already_confirmed)
  if (
    code.includes("email_not_confirmed") ||
    message.includes("email not confirmed") ||
    message.includes("chưa được xác nhận")
  ) {
    return "email_not_confirmed";
  }

  // Network error: only match explicit network messages, never generic TypeError
  if (
    code.includes("network") ||
    code.includes("offline") ||
    message.includes("network request failed") ||
    message.includes("fetch failed") ||
    message.includes("không có kết nối") ||
    message.includes("network error") ||
    message.includes("econnrefused")
  ) {
    return "network_error";
  }

  // SMTP / Server error 500
  if (
    status >= 500 ||
    code.includes("smtp") ||
    code.includes("internal") ||
    message.includes("smtp") ||
    message.includes("error sending confirmation mail")
  ) {
    return "smtp_error";
  }

  return "unknown";
}

export function getEmailResendErrorMessage(
  error: unknown,
  t: (key: string) => string,
): string {
  const kind = classifyEmailResendError(error);
  switch (kind) {
    case "rate_limit_user":
      return t("emailVerification.resendRateLimit");
    case "rate_limit_project":
      return t("emailVerification.resendRateLimitGeneral");
    case "already_confirmed":
      return t("emailVerification.alreadyConfirmed");
    case "email_not_confirmed":
      return t("emailVerification.emailNotConfirmedYet");
    case "network_error":
      return t("emailVerification.networkError");
    case "smtp_error":
      return t("emailVerification.smtpError");
    case "unknown": {
      if (error && typeof error === "object") {
        const msg = (error as { message?: string }).message;
        if (typeof msg === "string" && msg.trim()) {
          return msg;
        }
      }
      return t("emailVerification.resendFailed");
    }
  }
}
