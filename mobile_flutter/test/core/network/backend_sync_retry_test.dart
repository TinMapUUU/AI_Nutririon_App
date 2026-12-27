import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/core/network/backend_sync_retry.dart';

DioException _dioError({
  DioExceptionType type = DioExceptionType.badResponse,
  int? statusCode,
}) {
  final req = RequestOptions(path: '/auth/sync');
  return DioException(
    requestOptions: req,
    type: type,
    response: statusCode == null
        ? null
        : Response<void>(requestOptions: req, statusCode: statusCode),
  );
}

void main() {
  group('runBackendSyncWithRetry', () {
    test('retries transient network/5xx errors with [500ms, 1500ms] delays and succeeds on attempt 3', () async {
      var attempts = 0;
      final delays = <Duration>[];

      final result = await runBackendSyncWithRetry<String>(() async {
        attempts++;
        if (attempts == 1) {
          throw _dioError(type: DioExceptionType.connectionError);
        }
        if (attempts == 2) {
          throw _dioError(statusCode: 503);
        }
        return 'synced';
      }, sleep: (delay) async => delays.add(delay));

      expect(result, 'synced');
      expect(attempts, 3);
      expect(delays, const <Duration>[
        Duration(milliseconds: 500),
        Duration(milliseconds: 1500),
      ]);
    });

    test('never retries 401, 403, or 409 client errors', () async {
      for (final status in <int>[401, 403, 409]) {
        var attempts = 0;
        await expectLater(
          () => runBackendSyncWithRetry<void>(() async {
            attempts++;
            throw _dioError(statusCode: status);
          }, sleep: (_) async {}),
          throwsA(
            isA<BackendSyncError>().having((e) => e.status, 'status', status),
          ),
        );
        expect(attempts, 1, reason: 'Status $status must not be retried');
      }
    });

    test('fails with BackendSyncError(timeout) after exhausting 3 timeout attempts', () async {
      var attempts = 0;
      await expectLater(
        () => runBackendSyncWithRetry<void>(() async {
          attempts++;
          throw _dioError(type: DioExceptionType.receiveTimeout);
        }, sleep: (_) async {}),
        throwsA(
          isA<BackendSyncError>().having(
            (e) => e.failureKind,
            'failureKind',
            BackendSyncFailureKind.timeout,
          ),
        ),
      );
      expect(attempts, 3);
    });

    test('never retries cancelled Dio requests', () async {
      var attempts = 0;
      await expectLater(
        () => runBackendSyncWithRetry<void>(() async {
          attempts++;
          throw _dioError(type: DioExceptionType.cancel);
        }, sleep: (_) async {}),
        throwsA(
          isA<BackendSyncError>().having(
            (e) => e.failureKind,
            'failureKind',
            BackendSyncFailureKind.cancelled,
          ),
        ),
      );
      expect(attempts, 1);
    });

    test('classifies transformTimeout as timeout', () {
      expect(
        classifyBackendSyncError(
          _dioError(type: DioExceptionType.transformTimeout),
        ),
        BackendSyncFailureKind.timeout,
      );
    });
  });
}
