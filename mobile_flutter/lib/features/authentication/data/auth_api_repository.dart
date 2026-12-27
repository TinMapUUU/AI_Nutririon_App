import 'package:dio/dio.dart';

import '../../../core/errors/error_mapper.dart';
import '../../../core/network/backend_sync_retry.dart';
import '../../../core/network/dio_client.dart';
import '../domain/auth_models.dart';

/// Backend auth endpoints matching `backend/app/api/v1/auth.py`.
class AuthApiRepository {
  AuthApiRepository(this._dio);

  final Dio _dio;

  /// `POST /api/v1/auth/sync` with `15s` timeout and retry policy
  /// (`maxAttempts = 3`, delays `[500ms, 1500ms]`, never retries 4xx).
  Future<BackendUser> syncUser({
    required AuthSessionSnapshot session,
    required String locale,
    void Function(BackendSyncDiagnostic diagnostic)? onDiagnostic,
  }) {
    final payload = <String, dynamic>{
      'supabase_uid': session.userId,
      'email': session.email,
      'name': session.displayName,
      if (session.phone != null) 'phone': session.phone,
      'locale': locale,
    };

    return runBackendSyncWithRetry<BackendUser>(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/sync',
        data: payload,
        options: Options(
          sendTimeout: ApiTimeouts.authSync,
          receiveTimeout: ApiTimeouts.authSync,
        ),
      );
      final body = response.data;
      if (body == null) {
        throw StateError('Empty response body from POST /auth/sync');
      }
      return BackendUser.fromJson(body);
    }, onDiagnostic: onDiagnostic);
  }

  /// `GET /api/v1/auth/me`.
  Future<BackendUser> getMe() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/auth/me');
      final body = response.data;
      if (body == null) {
        throw StateError('Empty response body from GET /auth/me');
      }
      return BackendUser.fromJson(body);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }
}
