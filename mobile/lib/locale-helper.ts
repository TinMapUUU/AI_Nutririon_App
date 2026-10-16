/**
 * Pure locale normalization helper for authentication and email metadata.
 * Rule: any string starting with "vi" -> "vi", all other values -> "en".
 * Null/undefined/empty string defaults to "vi" (default app language).
 */
export function normalizeAuthLocale(value?: string | null): "vi" | "en" {
  if (typeof value === "string") {
    const trimmed = value.trim().toLowerCase();
    if (trimmed.startsWith("vi")) {
      return "vi";
    }
    if (trimmed.length > 0) {
      return "en";
    }
  }
  return "vi";
}
