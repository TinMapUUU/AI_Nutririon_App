/**
 * Classifies whether an API error corresponds to an underage weight loss 422 error
 * that requires offering a switch to "maintain".
 * Recognizes structured error code `UNDER_18_WEIGHT_LOSS` from backend rather than raw string matching.
 */
export function isUnderageWeightLoss422Error(
  err: unknown,
  userAge: number | null | undefined,
  goal: string | null | undefined
): boolean {
  const isWeightLoss = goal === "lose_weight";
  if (!isWeightLoss) {
    return false;
  }

  const isUnderage = typeof userAge === "number" && userAge > 0 && userAge < 18;

  const errObj = err as {
    status?: number;
    response?: {
      status?: number;
      data?: {
        detail?: unknown;
      };
    };
  };

  const status = errObj?.response?.status ?? errObj?.status;
  if (status !== undefined && status !== 422) {
    return false;
  }

  const rawDetail = errObj?.response?.data?.detail;

  // Check structured backend code first
  let hasUnderageCode = false;
  if (typeof rawDetail === "string") {
    hasUnderageCode = rawDetail === "UNDER_18_WEIGHT_LOSS";
  } else if (typeof rawDetail === "object" && rawDetail !== null) {
    if (Array.isArray(rawDetail)) {
      hasUnderageCode = rawDetail.some(
        (item) =>
          (typeof item === "object" && item !== null && (item as any).code === "UNDER_18_WEIGHT_LOSS") ||
          (typeof item === "string" && item === "UNDER_18_WEIGHT_LOSS")
      );
    } else {
      hasUnderageCode = (rawDetail as any).code === "UNDER_18_WEIGHT_LOSS";
    }
  }

  // User recognized as underage weight loss via structured backend code
  if (hasUnderageCode) {
    return true;
  }

  // Underage user selecting weight loss (client check or pre-network / network error)
  if (isUnderage) {
    return true;
  }

  return false;
}
