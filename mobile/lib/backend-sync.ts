export type BackendSyncFailureKind =
  | "network"
  | "timeout"
  | "backend_5xx"
  | "auth_401"
  | "auth_403"
  | "backend_4xx"
  | "unknown";

type ErrorLike = {
  code?: unknown;
  message?: unknown;
  response?: { status?: unknown };
};

export type BackendSyncDiagnostic = {
  event: "attempt" | "success" | "failure" | "retry";
  attempt: number;
  failureKind?: BackendSyncFailureKind;
  status?: number | null;
};

export class BackendSyncError extends Error {
  readonly failureKind: BackendSyncFailureKind;
  readonly status: number | null;

  constructor(cause: unknown, failureKind: BackendSyncFailureKind, status: number | null) {
    super("Backend account synchronization failed.", { cause });
    this.name = "BackendSyncError";
    this.failureKind = failureKind;
    this.status = status;
  }
}

export function getBackendSyncStatus(error: unknown): number | null {
  if (!error || typeof error !== "object") return null;
  const status = (error as ErrorLike).response?.status;
  return typeof status === "number" ? status : null;
}

export function classifyBackendSyncError(error: unknown): BackendSyncFailureKind {
  if (!error || typeof error !== "object") return "unknown";
  const candidate = error as ErrorLike;
  const status = getBackendSyncStatus(error);
  const code = typeof candidate.code === "string" ? candidate.code.toUpperCase() : "";
  const message = typeof candidate.message === "string" ? candidate.message : "";

  if (code === "ECONNABORTED" || code === "ETIMEDOUT" || /timeout/i.test(message)) {
    return "timeout";
  }
  if (status === 401) return "auth_401";
  if (status === 403) return "auth_403";
  if (status !== null && status >= 500) return "backend_5xx";
  if (status !== null && status >= 400) return "backend_4xx";
  if (status === null) return "network";
  return "unknown";
}

export function isBackendSyncFailure(error: unknown): error is BackendSyncError {
  return error instanceof BackendSyncError;
}

function isRetryableFailure(kind: BackendSyncFailureKind): boolean {
  return kind === "network" || kind === "timeout" || kind === "backend_5xx";
}

type RetryOptions = {
  maxAttempts?: number;
  onDiagnostic?: (diagnostic: BackendSyncDiagnostic) => void;
  sleep?: (milliseconds: number) => Promise<void>;
};

const RETRY_DELAYS_MS = [500, 1500];

export async function runBackendSyncWithRetry<T>(
  operation: () => Promise<T>,
  options: RetryOptions = {},
): Promise<T> {
  const maxAttempts = Math.max(1, Math.min(options.maxAttempts ?? 3, 3));
  const sleep = options.sleep ?? ((milliseconds) => new Promise((resolve) => setTimeout(resolve, milliseconds)));

  for (let attempt = 1; attempt <= maxAttempts; attempt += 1) {
    options.onDiagnostic?.({ event: "attempt", attempt });
    try {
      const result = await operation();
      options.onDiagnostic?.({ event: "success", attempt });
      return result;
    } catch (error) {
      const failureKind = classifyBackendSyncError(error);
      const status = getBackendSyncStatus(error);
      options.onDiagnostic?.({ event: "failure", attempt, failureKind, status });

      if (!isRetryableFailure(failureKind) || attempt === maxAttempts) {
        throw new BackendSyncError(error, failureKind, status);
      }

      options.onDiagnostic?.({ event: "retry", attempt, failureKind, status });
      const retryDelay =
        RETRY_DELAYS_MS[Math.min(attempt - 1, RETRY_DELAYS_MS.length - 1)] ?? 1500;
      await sleep(retryDelay);
    }
  }

  throw new BackendSyncError(null, "unknown", null);
}
