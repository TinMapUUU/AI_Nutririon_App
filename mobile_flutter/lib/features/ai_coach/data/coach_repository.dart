import 'package:dio/dio.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/network/dio_client.dart';
import '../domain/coach_models.dart';

abstract interface class CoachRepository {
  Future<List<CoachMessageModel>> fetchHistory({
    int limit = 50,
    CancelToken? cancelToken,
  });

  Future<CoachChatResponseModel> sendMessage({
    required String message,
    required String requestId,
    required CoachSessionContextModel session,
    String? dateIso,
  });
}

class ApiCoachRepository implements CoachRepository {
  ApiCoachRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<CoachMessageModel>> fetchHistory({
    int limit = 50,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/nutrition/coach/history',
        queryParameters: <String, dynamic>{'limit': limit},
        cancelToken: cancelToken,
      );
      final raw = response.data?['messages'];
      if (raw is! List<Object?>) return const <CoachMessageModel>[];
      return raw
          .whereType<Map<Object?, Object?>>()
          .map(
            (entry) => CoachMessageModel.fromHistoryJson(
              Map<String, dynamic>.from(
                entry.map((k, v) => MapEntry<String, dynamic>('$k', v)),
              ),
            ),
          )
          .toList(growable: false);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<CoachChatResponseModel> sendMessage({
    required String message,
    required String requestId,
    required CoachSessionContextModel session,
    String? dateIso,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/nutrition/coach/chat',
        data: <String, dynamic>{
          'message': message,
          'request_id': requestId,
          'session': session.toJson(),
          if (dateIso != null && dateIso.isNotEmpty) 'date': dateIso,
        },
        options: Options(
          sendTimeout: ApiTimeouts.aiGeneration,
          receiveTimeout: ApiTimeouts.aiGeneration,
        ),
      );
      final data = response.data;
      if (data == null) throw const UnknownFailure();
      return CoachChatResponseModel.fromJson(data);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }
}
