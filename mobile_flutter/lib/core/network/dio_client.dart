import 'package:dio/dio.dart';

import 'api_interceptors.dart';
import 'device_identity.dart';

/// Standard API timeout constants (`PHASE2_FLUTTER_ARCHITECTURE.md` §6.1).
abstract final class ApiTimeouts {
  static const Duration standard = Duration(seconds: 30);
  static const Duration authSync = Duration(seconds: 15);
  static const Duration aiGeneration = Duration(seconds: 60);
  static const Duration aiScanBatch = Duration(seconds: 90);
}

/// Resolves image MIME type by file extension for multipart uploads.
String resolveImageMimeType(String filenameOrPath) {
  final lower = filenameOrPath.trim().toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  if (lower.endsWith('.heic') || lower.endsWith('.heif')) return 'image/heic';
  return 'image/jpeg';
}

/// Creates a configured [Dio] client with Mupy's standard timeouts and headers.
Dio createMupyDio({
  required String baseUrl,
  required DeviceIdentityProvider deviceIdentityProvider,
  required LocaleReader readLocale,
  required TimezoneReader readTimezone,
  AccessTokenReader? readAccessToken,
  AccessTokenRefresher? refreshAccessToken,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: ApiTimeouts.standard,
      receiveTimeout: ApiTimeouts.standard,
      sendTimeout: ApiTimeouts.standard,
      headers: const <String, Object?>{'Accept': 'application/json'},
    ),
  );

  dio.interceptors.add(
    MupyRequestInterceptor(
      deviceIdentityProvider: deviceIdentityProvider,
      readLocale: readLocale,
      readTimezone: readTimezone,
      readAccessToken: readAccessToken,
      refreshAccessToken: refreshAccessToken,
    ),
  );

  return dio;
}
