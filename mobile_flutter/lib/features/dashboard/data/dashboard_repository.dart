import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/errors/error_mapper.dart';
import '../../../core/storage/app_database.dart';
import '../domain/dashboard_models.dart';

abstract interface class DashboardRepository {
  Future<DashboardSummaryResult> loadDailySummary({
    required String userId,
    required String dateIso,
    CancelToken? cancelToken,
    bool forceRefresh = false,
  });
}

class ApiDashboardRepository implements DashboardRepository {
  ApiDashboardRepository({required this._dio, required AppDatabase database})
    : _db = database;

  final Dio _dio;
  final AppDatabase _db;

  @override
  Future<DashboardSummaryResult> loadDailySummary({
    required String userId,
    required String dateIso,
    CancelToken? cancelToken,
    bool forceRefresh = false,
  }) async {
    final cached = await _db.getDailySummary(userId, dateIso);
    if (!forceRefresh && cached != null && _db.isDailySummaryFresh(cached)) {
      final decoded = jsonDecode(cached.payloadJson) as Map<String, dynamic>;
      return DashboardSummaryResult(
        summary: DailySummaryModel.fromJson(decoded),
        isFromCache: true,
      );
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/food-logs/daily',
        queryParameters: <String, dynamic>{'date': dateIso},
        cancelToken: cancelToken,
      );
      final body = response.data;
      if (body == null) {
        throw StateError('Empty response from GET /food-logs/daily');
      }
      final model = DailySummaryModel.fromJson(body);
      await _db.upsertDailySummary(
        userId: userId,
        dateIso: dateIso,
        payloadJson: jsonEncode(model.toJson()),
      );
      return DashboardSummaryResult(summary: model, isFromCache: false);
    } on DioException catch (error) {
      if (error.type == DioExceptionType.cancel) {
        throw mapDioExceptionToFailure(error);
      }
      if (cached != null) {
        final decoded = jsonDecode(cached.payloadJson) as Map<String, dynamic>;
        return DashboardSummaryResult(
          summary: DailySummaryModel.fromJson(decoded),
          isFromCache: true,
        );
      }
      throw mapDioExceptionToFailure(error);
    }
  }
}
