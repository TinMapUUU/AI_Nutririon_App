export type EmailResendErrorKind =
  | "rate_limit"
  | "already_confirmed"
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

  // Rate limit / 429
  if (
    status === 429 ||
    code.includes("rate_limit") ||
    code.includes("over_email_send_rate_limit") ||
    message.includes("security purposes") ||
    message.includes("rate limit") ||
    message.includes("60 seconds")
  ) {
    return "rate_limit";
  }

  // Already confirmed
  if (
    code.includes("already_confirmed") ||
    code.includes("email_not_confirmed") ||
    message.includes("already confirmed") ||
    message.includes("đã được xác nhận")
  ) {
    return "already_confirmed";
  }

  // Network error
  if (
    code.includes("network") ||
    code.includes("offline") ||
    message.includes("network request failed") ||
    message.includes("fetch failed") ||
    message.includes("không có kết nối") ||
    err.name === "TypeError"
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
    case "rate_limit":
      return t("emailVerification.resendRateLimit");
    case "already_confirmed":
      return t("emailVerification.alreadyConfirmed");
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
