import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/network/dio_client.dart';
import '../domain/scan_models.dart';

abstract interface class ScanRepository {
  Future<BatchScanResponseModel> scanBatch({
    required List<ScanImageDraft> images,
    required String locale,
    void Function(double progress)? onUploadProgress,
    CancelToken? cancelToken,
  });

  Future<ConfirmScanResponseModel> confirmScan(ConfirmScanPayload payload);
}

class ApiScanRepository implements ScanRepository {
  ApiScanRepository(this._dio);

  final Dio _dio;

  @override
  Future<BatchScanResponseModel> scanBatch({
    required List<ScanImageDraft> images,
    required String locale,
    void Function(double progress)? onUploadProgress,
    CancelToken? cancelToken,
  }) async {
    final formData = FormData();
    for (final img in images) {
      formData.files.add(
        MapEntry<String, MultipartFile>(
          'files',
          MultipartFile.fromBytes(
            img.bytes,
            filename: img.filename,
            contentType: MediaType.parse(img.mimeType),
          ),
        ),
      );
    }
    formData.fields.add(MapEntry<String, String>('locale', locale));

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/ai-scan/batch',
        data: formData,
        cancelToken: cancelToken,
        options: Options(
          sendTimeout: ApiTimeouts.aiScanBatch,
          receiveTimeout: ApiTimeouts.aiScanBatch,
        ),
        onSendProgress: (sent, total) {
          if (onUploadProgress == null || total <= 0) return;
          onUploadProgress((sent / total).clamp(0.0, 1.0));
        },
      );
      final data = response.data;
      if (data == null) {
        throw const UnknownFailure();
      }
      return BatchScanResponseModel.fromJson(data);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }

  @override
  Future<ConfirmScanResponseModel> confirmScan(
    ConfirmScanPayload payload,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/ai-scan/confirm',
        data: payload.toJson(),
      );
      final data = response.data;
      if (data == null) {
        throw const UnknownFailure();
      }
      return ConfirmScanResponseModel.fromJson(data);
    } on DioException catch (error) {
      throw mapDioExceptionToFailure(error);
    }
  }
}
