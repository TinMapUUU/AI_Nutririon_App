import 'dart:async';

import 'package:sentry_flutter/sentry_flutter.dart';

import '../config/app_env.dart';

const String kRedactedValue = '[REDACTED]';

/// Sensitive keys that MUST NEVER leave the device in crash telemetry or ads.
///
/// Covers auth tokens, PII, and the 21+ health/nutrition keys locked in
/// `PHASE2_FLUTTER_ARCHITECTURE.md` §8.3.
const Set<String> kSensitiveTelemetryKeys = <String>{
  'authorization',
  'cookie',
  'set-cookie',
  'token',
  'access_token',
  'refresh_token',
  'id_token',
  'password',
  'secret',
  'api_key',
  'code',
  'challenge_id',
  'otp',
  'x-device-id',
  'email',
  'phone',
  'full_name',
  'weight',
  'weight_kg',
  'target_weight_kg',
  'height',
  'height_cm',
  'age',
  'date_of_birth',
  'gender',
  'allergies',
  'health_conditions',
  'medical_conditions',
  'dietary_restrictions',
  'calories',
  'daily_calorie_goal',
  'macros',
  'protein',
  'carbs',
  'fat',
  'fiber',
  'water_ml',
  'food_name',
  'meal_items',
  'chat_messages',
  'coach',
  'coach_message',
  'bmi',
  'bmr',
  'tdee',
};

bool isSensitiveTelemetryKey(String key) {
  final normalized = key.trim().toLowerCase();
  if (kSensitiveTelemetryKeys.contains(normalized)) return true;
  return normalized.contains('token') ||
      normalized.contains('password') ||
      normalized.contains('secret') ||
      normalized.contains('authorization');
}

/// Recursively strips sensitive keys from arbitrary telemetry maps/lists.
Object? scrubTelemetryValue(Object? value) {
  if (value is Map<Object?, Object?>) {
    final result = <String, Object?>{};
    for (final entry in value.entries) {
      final key = entry.key.toString();
      if (isSensitiveTelemetryKey(key)) {
        result[key] = kRedactedValue;
      } else {
        result[key] = scrubTelemetryValue(entry.value);
      }
    }
    return result;
  }
  if (value is List<Object?>) {
    return value.map(scrubTelemetryValue).toList(growable: false);
  }
  return value;
}

Map<String, Object?> scrubTelemetryMap(Map<String, Object?> input) {
  final scrubbed = scrubTelemetryValue(input);
  if (scrubbed is Map<String, Object?>) return scrubbed;
  return const <String, Object?>{};
}

/// Redacts sensitive query parameters from a raw query string (`a=1&token=x`).
String? scrubQueryString(String? queryString) {
  if (queryString == null || queryString.isEmpty) return queryString;
  final parts = queryString.split('&');
  final scrubbedParts = parts.map((part) {
    final eqIndex = part.indexOf('=');
    if (eqIndex <= 0) return part;
    final rawKey = part.substring(0, eqIndex);
    final decodedKey = Uri.decodeQueryComponent(rawKey);
    if (isSensitiveTelemetryKey(decodedKey)) {
      return '$rawKey=$kRedactedValue';
    }
    return part;
  });
  return scrubbedParts.join('&');
}

/// Redacts sensitive query parameters and fragment tokens embedded in a URL.
String? scrubUrl(String? rawUrl) {
  if (rawUrl == null || rawUrl.isEmpty) return rawUrl;
  final uri = Uri.tryParse(rawUrl);
  if (uri == null) return rawUrl;

  var result = rawUrl;
  if (uri.hasQuery) {
    final queryStart = result.indexOf('?');
    final fragmentStart = result.indexOf('#');
    if (queryStart != -1) {
      final queryEnd = fragmentStart == -1 ? result.length : fragmentStart;
      final scrubbedQuery = scrubQueryString(
        result.substring(queryStart + 1, queryEnd),
      );
      result =
          '${result.substring(0, queryStart + 1)}$scrubbedQuery${result.substring(queryEnd)}';
    }
  }
  if (uri.hasFragment && uri.fragment.contains('=')) {
    final fragmentStart = result.indexOf('#');
    if (fragmentStart != -1) {
      final scrubbedFragment = scrubQueryString(
        result.substring(fragmentStart + 1),
      );
      result = '${result.substring(0, fragmentStart + 1)}$scrubbedFragment';
    }
  }
  return result;
}

/// Sentry `beforeSend` hook that scrubs user PII, request headers/query/URL,
/// breadcrumbs, tags, and custom contexts.
FutureOr<SentryEvent?> scrubSentryEvent(SentryEvent event, Hint hint) {
  event.user = null;

  final req = event.request;
  if (req != null) {
    final scrubbedHeaders = Map<String, String>.fromEntries(
      req.headers.entries.map(
        (entry) => MapEntry<String, String>(
          entry.key,
          isSensitiveTelemetryKey(entry.key) ? kRedactedValue : entry.value,
        ),
      ),
    );
    event.request = SentryRequest(
      url: scrubUrl(req.url),
      method: req.method,
      queryString: scrubQueryString(req.queryString),
      headers: scrubbedHeaders,
      cookies: null,
      data: null,
    );
  }

  final crumbs = event.breadcrumbs;
  if (crumbs != null) {
    for (final crumb in crumbs) {
      if (crumb.data != null) {
        crumb.data = scrubTelemetryMap(crumb.data!);
      }
    }
  }

  final tags = event.tags;
  if (tags != null) {
    event.tags = Map<String, String>.fromEntries(
      tags.entries.map(
        (entry) => MapEntry<String, String>(
          entry.key,
          isSensitiveTelemetryKey(entry.key) ? kRedactedValue : entry.value,
        ),
      ),
    );
  }

  for (final key in event.contexts.keys.toList(growable: false)) {
    final value = event.contexts[key];
    if (value is Map<Object?, Object?>) {
      event.contexts[key] = scrubTelemetryValue(value);
    }
  }

  return event;
}

/// Bootstraps Sentry only when a DSN is explicitly configured (disabled in dev
/// when blank).
Future<void> bootstrapTelemetryAndRun({
  required AppEnvConfig env,
  required FutureOr<void> Function() appRunner,
}) async {
  final dsn = env.sentryDsn.trim();
  if (dsn.isEmpty) {
    await appRunner();
    return;
  }

  await SentryFlutter.init((options) {
    options.dsn = dsn;
    options.environment = env.flavor.name;
    options.sendDefaultPii = false;
    options.beforeSend = scrubSentryEvent;
  }, appRunner: appRunner);
}
