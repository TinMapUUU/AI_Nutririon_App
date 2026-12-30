import 'package:dio/dio.dart';

import '../../../core/errors/error_mapper.dart';
import '../domain/profile_models.dart';

abstract interface class ProfileRepository {
  Future<UserPersonalizationModel> fetchPersonalization({
    CancelToken? cancelToken,
  });

  Future<UserPersonalizationModel> updatePersonalization(
    UserPersonalizationModel model,
  );

  Future<String> deleteAccount();

  Future<AppVersionCheckModel> checkAppVersion({CancelToken? cancelToken});
}

class ApiProfileRepository implements ProfileRepository {
  ApiProfileRepository(this._dio);

  final Dio _dio;

  @override
  Future<UserPersonalizationModel> fetchPersonalization({
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/profiles/me',
        cancelToken: cancelToken,
      );
      return UserPersonalizationModel.fromJson(
        response.data ?? const <String, dynamic>{},
      );
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<UserPersonalizationModel> updatePersonalization(
    UserPersonalizationModel model,
  ) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/profiles/me',
        data: model.toProfileUpdateJson(),
      );
      return UserPersonalizationModel.fromJson(
        response.data ?? const <String, dynamic>{},
      );
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<String> deleteAccount() async {
    try {
      final response = await _dio.delete<Map<String, dynamic>>('/account');
      return (response.data?['message'] as String?) ??
          'Account deleted successfully.';
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<AppVersionCheckModel> checkAppVersion({
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/app/version-check',
        cancelToken: cancelToken,
      );
      return AppVersionCheckModel.fromJson(
        response.data ?? const <String, dynamic>{},
      );
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }
}
