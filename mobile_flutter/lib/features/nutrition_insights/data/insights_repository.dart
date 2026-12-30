import 'package:dio/dio.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_mapper.dart';
import '../domain/insights_models.dart';

abstract interface class InsightsRepository {
  Future<NutritionTrendsModel> fetchTrends({
    required String fromIso,
    required String toIso,
    CancelToken? cancelToken,
  });

  Future<WeeklyReportModel> fetchWeeklyReport({
    String? weekStartIso,
    CancelToken? cancelToken,
  });
}

class ApiInsightsRepository implements InsightsRepository {
  ApiInsightsRepository(this._dio);

  final Dio _dio;

  @override
  Future<NutritionTrendsModel> fetchTrends({
    required String fromIso,
    required String toIso,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/nutrition/trends',
        queryParameters: <String, dynamic>{'from': fromIso, 'to': toIso},
        cancelToken: cancelToken,
      );
      final data = response.data;
      if (data == null) throw const UnknownFailure();
      return NutritionTrendsModel.fromJson(data);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<WeeklyReportModel> fetchWeeklyReport({
    String? weekStartIso,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/nutrition/weekly-report',
        queryParameters: weekStartIso != null
            ? <String, dynamic>{'week_start': weekStartIso}
            : null,
        cancelToken: cancelToken,
      );
      final data = response.data;
      if (data == null) throw const UnknownFailure();
      return WeeklyReportModel.fromJson(data);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }
}
