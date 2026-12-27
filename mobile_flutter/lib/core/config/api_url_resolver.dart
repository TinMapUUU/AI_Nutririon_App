const String _defaultApiPort = '8000';
const String _defaultApiPath = '/api/v1';

String? _normalizeApiUrl(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;

  final parsed = Uri.tryParse(trimmed);
  if (parsed == null) return null;
  if (parsed.scheme != 'http' && parsed.scheme != 'https') return null;
  if (parsed.host.isEmpty) return null;

  return trimmed.replaceFirst(RegExp(r'/+$'), '');
}

String? getHostname(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  final trimmed = value.trim();
  final normalized = trimmed.contains('://') ? trimmed : 'http://$trimmed';

  final parsed = Uri.tryParse(normalized);
  if (parsed == null || parsed.host.isEmpty) return null;

  return parsed.host.replaceAll(RegExp(r'^\[|\]$'), '').toLowerCase();
}

bool isLoopbackHost(String? host) {
  if (host == null) return false;
  final normalized = host.toLowerCase();
  return normalized == 'localhost' ||
      normalized == '127.0.0.1' ||
      normalized == '0.0.0.0' ||
      normalized == '::1';
}

bool isPrivateIPv4(String? host) {
  if (host == null || host.isEmpty) return false;

  final segments = host.split('.');
  if (segments.length != 4) return false;

  final parts = <int>[];
  for (final segment in segments) {
    final parsed = int.tryParse(segment);
    if (parsed == null || parsed < 0 || parsed > 255) {
      return false;
    }
    parts.add(parsed);
  }

  final first = parts[0];
  final second = parts[1];
  return first == 10 ||
      (first == 172 && second >= 16 && second <= 31) ||
      (first == 192 && second == 168);
}

String _buildLocalApiUrl(String host) {
  final urlHost = host.contains(':') ? '[$host]' : host;
  return 'http://$urlHost:$_defaultApiPort$_defaultApiPath';
}

/// Resolves the backend API base URL while enforcing production release safety.
///
/// Direct parity port of `mobile/lib/api-url.ts`:
/// - `publicUrl` has highest priority; when `!isDev`, it MUST be public HTTPS
///   (no HTTP, no loopback, no RFC1918 private IPv4).
/// - In `dev`, Android falls back to `http://10.0.2.2:8000/api/v1` for emulator.
String resolveApiBaseUrl({
  required String platform,
  required bool isDev,
  String? publicUrl,
  String? webUrl,
  String? nativeUrl,
  String? devHost,
}) {
  final configuredPublicUrl = _normalizeApiUrl(publicUrl);
  final configuredWebUrl = _normalizeApiUrl(webUrl);
  final configuredNativeUrl = _normalizeApiUrl(nativeUrl);
  final detectedDevHost = getHostname(devHost);

  if (configuredPublicUrl != null) {
    final publicHost = getHostname(configuredPublicUrl);
    if (!isDev &&
        (!configuredPublicUrl.startsWith('https://') ||
            isLoopbackHost(publicHost) ||
            isPrivateIPv4(publicHost))) {
      throw StateError('Production API URL must be public HTTPS.');
    }
    return configuredPublicUrl;
  }

  if (platform == 'web') {
    return configuredWebUrl ??
        'http://localhost:$_defaultApiPort$_defaultApiPath';
  }

  if (!isDev) {
    final releaseUrl = configuredNativeUrl ?? configuredWebUrl;
    final releaseHost = getHostname(releaseUrl);
    if (releaseUrl == null ||
        !releaseUrl.startsWith('https://') ||
        isLoopbackHost(releaseHost) ||
        isPrivateIPv4(releaseHost)) {
      throw StateError('Production API URL is missing or is not public HTTPS.');
    }
    return releaseUrl;
  }

  if (configuredNativeUrl != null) {
    final nativeHost = getHostname(configuredNativeUrl);
    final isAndroidEmulatorRoute =
        platform == 'android' && nativeHost == '10.0.2.2';
    final isLocalNativeHost =
        isLoopbackHost(nativeHost) || isPrivateIPv4(nativeHost);

    if (isAndroidEmulatorRoute ||
        !isLocalNativeHost ||
        detectedDevHost == null ||
        nativeHost == detectedDevHost) {
      return configuredNativeUrl;
    }
  }

  if (detectedDevHost != null && !isLoopbackHost(detectedDevHost)) {
    return _buildLocalApiUrl(detectedDevHost);
  }

  if (platform == 'android') {
    return 'http://10.0.2.2:$_defaultApiPort$_defaultApiPath';
  }

  return configuredNativeUrl ??
      configuredWebUrl ??
      'http://localhost:$_defaultApiPort$_defaultApiPath';
}
