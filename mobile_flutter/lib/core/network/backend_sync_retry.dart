import 'package:dio/dio.dart';

enum BackendSyncFailureKind {
  network,
  timeout,
  backend5xx,
  auth401,
  auth403,
  backend4xx,
  cancelled,
  unknown,
}

enum BackendSyncEventType { attempt, success, failure, retry }

class BackendSyncDiagnostic {
  const BackendSyncDiagnostic({
    required this.event,
    required this.attempt,
    this.failureKind,
    this.status,
  });

  final BackendSyncEventType event;
  final int attempt;
  final BackendSyncFailureKind? failureKind;
  final int? status;
}

class BackendSyncError implements Exception {
  const BackendSyncError({
    required this.cause,
    required this.failureKind,
    required this.status,
  });

  final Object? cause;
  final BackendSyncFailureKind failureKind;
  final int? status;

  @override
  String toString() =>
      'BackendSyncError(kind=$failureKind, status=$status, cause=$cause)';
}

/// Retry schedule parity with `mobile/lib/backend-sync.ts`: `[500ms, 1500ms]`.
const List<Duration> kBackendSyncRetryDelays = <Duration>[
  Duration(milliseconds: 500),
  Duration(milliseconds: 1500),
];

int? getBackendSyncStatus(Object error) {
  if (error is DioException) {
    return error.response?.statusCode;
  }
  return null;
}

BackendSyncFailureKind classifyBackendSyncError(Object error) {
  if (error is DioException) {
    if (error.type == DioExceptionType.cancel) {
      return BackendSyncFailureKind.cancelled;
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.transformTimeout) {
      return BackendSyncFailureKind.timeout;
    }

    final status = error.response?.statusCode;
    if (status == 401) return BackendSyncFailureKind.auth401;
    if (status == 403) return BackendSyncFailureKind.auth403;
    if (status != null && status >= 500) {
      return BackendSyncFailureKind.backend5xx;
    }
    if (status != null && status >= 400) {
      return BackendSyncFailureKind.backend4xx;
    }
    if (status == null) return BackendSyncFailureKind.network;
  }

  final message = error.toString().toLowerCase();
  if (message.contains('timeout')) {
    return BackendSyncFailureKind.timeout;
  }
  return BackendSyncFailureKind.unknown;
}

bool _isRetryableFailure(BackendSyncFailureKind kind) {
  return kind == BackendSyncFailureKind.network ||
      kind == BackendSyncFailureKind.timeout ||
      kind == BackendSyncFailureKind.backend5xx;
}

/// Runs `POST /auth/sync` with bounded retries (`maxAttempts = 3`, delays
/// `500ms`, `1500ms`). Retries only transient `network | timeout | backend5xx`
/// failures; never retries `401/403/4xx`.
Future<T> runBackendSyncWithRetry<T>(
  Future<T> Function() operation, {
  int maxAttempts = 3,
  void Function(BackendSyncDiagnostic diagnostic)? onDiagnostic,
  Future<void> Function(Duration delay)? sleep,
}) async {
  final boundedAttempts = maxAttempts.clamp(1, 3);
  final wait = sleep ?? Future<void>.delayed;

  for (var attempt = 1; attempt <= boundedAttempts; attempt++) {
    onDiagnostic?.call(
      BackendSyncDiagnostic(
        event: BackendSyncEventType.attempt,
        attempt: attempt,
      ),
    );

    try {
      final result = await operation();
      onDiagnostic?.call(
        BackendSyncDiagnostic(
          event: BackendSyncEventType.success,
          attempt: attempt,
        ),
      );
      return result;
    } catch (error) {
      final failureKind = classifyBackendSyncError(error);
      final status = getBackendSyncStatus(error);
      onDiagnostic?.call(
        BackendSyncDiagnostic(
          event: BackendSyncEventType.failure,
          attempt: attempt,
          failureKind: failureKind,
          status: status,
        ),
      );

      if (!_isRetryableFailure(failureKind) || attempt == boundedAttempts) {
        throw BackendSyncError(
          cause: error,
          failureKind: failureKind,
          status: status,
        );
      }

      onDiagnostic?.call(
        BackendSyncDiagnostic(
          event: BackendSyncEventType.retry,
          attempt: attempt,
          failureKind: failureKind,
          status: status,
        ),
      );
      final delayIndex = (attempt - 1).clamp(
        0,
        kBackendSyncRetryDelays.length - 1,
      );
      await wait(kBackendSyncRetryDelays[delayIndex]);
    }
  }

  throw const BackendSyncError(
    cause: null,
    failureKind: BackendSyncFailureKind.unknown,
    status: null,
  );
}
