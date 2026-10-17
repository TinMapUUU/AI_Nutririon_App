/**
 * Classifies whether an API error corresponds to an underage weight loss 422 error
 * or an aggressive deficit safety violation that requires offering a switch to "maintain".
 */
export function isUnderageWeightLoss422Error(
  err: unknown,
  userAge: number | null | undefined,
  goal: string | null | undefined
): boolean {
  const isWeightLoss = goal === "lose_weight";
  const isUnderage = typeof userAge === "number" && userAge > 0 && userAge < 18;
  const isUnderageWeightLoss = isWeightLoss && isUnderage;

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
  const rawDetail = errObj?.response?.data?.detail;
  const detail =
    typeof rawDetail === "string"
      ? rawDetail
      : Array.isArray(rawDetail)
      ? JSON.stringify(rawDetail)
      : typeof rawDetail === "object" && rawDetail !== null
      ? JSON.stringify(rawDetail)
      : "";

  const hasSafetyKeyword =
    detail.includes("18") ||
    detail.includes("thâm hụt") ||
    detail.includes("deficit") ||
    detail.includes("dưới 18") ||
    detail.includes("under 18");

  const is422Underage = status === 422 && isWeightLoss && (isUnderage || hasSafetyKeyword);

  return isUnderageWeightLoss || is422Underage;
}
