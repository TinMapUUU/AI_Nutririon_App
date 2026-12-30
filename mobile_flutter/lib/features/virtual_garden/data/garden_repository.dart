import 'package:dio/dio.dart';

import '../../../core/errors/error_mapper.dart';
import '../domain/garden_models.dart';

abstract interface class GardenRepository {
  Future<GardenStateModel> fetchGardenState({CancelToken? cancelToken});

  Future<ClaimMilestoneResult> claimMilestone(String achievementCode);

  Future<GardenStateModel> updateTheme(GardenBiome biome);
}

class ApiGardenRepository implements GardenRepository {
  ApiGardenRepository(this._dio);

  final Dio _dio;

  @override
  Future<GardenStateModel> fetchGardenState({CancelToken? cancelToken}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/garden/state',
        cancelToken: cancelToken,
      );
      final body = response.data;
      if (body == null) return GardenStateModel.initial();
      return GardenStateModel.fromJson(body);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<ClaimMilestoneResult> claimMilestone(String achievementCode) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/garden/claim-milestone',
        data: <String, dynamic>{'achievement_code': achievementCode},
      );
      final body = response.data;
      if (body == null) {
        throw StateError('Empty response from POST /garden/claim-milestone');
      }
      return ClaimMilestoneResult.fromJson(body);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<GardenStateModel> updateTheme(GardenBiome biome) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/garden/theme',
        data: <String, dynamic>{'theme': biome.wireValue},
      );
      final body = response.data;
      if (body == null) return GardenStateModel.initial();
      return GardenStateModel.fromJson(body);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }
}
