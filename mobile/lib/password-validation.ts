export const MIN_NEW_PASSWORD_LENGTH = 8;

export type NewPasswordIssue = "too_short" | "mismatch" | null;

export function getNewPasswordIssue(
  password: string,
  confirmation?: string,
): NewPasswordIssue {
  if (password.length < MIN_NEW_PASSWORD_LENGTH) {
    return "too_short";
  }
  if (confirmation !== undefined && password !== confirmation) {
    return "mismatch";
  }
  return null;
}
