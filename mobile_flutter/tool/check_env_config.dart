import 'dart:convert';
import 'dart:io';

import 'package:mupy/core/config/api_url_resolver.dart';
import 'package:mupy/core/config/app_env.dart';

/// Validates a `--dart-define-from-file` JSON string for Mupy Flutter builds.
///
/// Mirrors `mobile/scripts/check-eas-env.mjs`:
/// - Blocks leaked secret markers (`service_role`, `client_secret`, `PRIVATE KEY`)
/// - Enforces HTTPS URLs and valid Google Web Client ID for `preview`/`production`
/// - Enforces RevenueCat product aliases (`mupy_premium:monthly`,
///   `mupy_premium:annual`, `mupy_premium_lifetime`)
/// - Blocks Google test AdMob IDs in `production`
List<String> validateEnvConfigJson(String rawJson) {
  final errors = <String>[];

  final forbiddenPatterns = <(RegExp, String)>[
    (RegExp(r'service_role', caseSensitive: false), 'service_role key'),
    (RegExp(r'client_secret', caseSensitive: false), 'client_secret'),
    (
      RegExp(r'BEGIN (?:RSA )?PRIVATE KEY', caseSensitive: false),
      'private key',
    ),
  ];

  for (final (pattern, label) in forbiddenPatterns) {
    if (pattern.hasMatch(rawJson)) {
      errors.add('Config contains forbidden secret marker: $label');
    }
  }

  final Object? decoded;
  try {
    decoded = jsonDecode(rawJson);
  } catch (e) {
    return <String>[...errors, 'Invalid JSON: $e'];
  }

  if (decoded is! Map<String, dynamic>) {
    return <String>[...errors, 'Root JSON value must be an object.'];
  }

  final Map<String, dynamic> config = decoded;
  final flavor = AppFlavor.parse((config['APP_ENV'] ?? 'dev').toString());
  final isReleaseLike =
      flavor == AppFlavor.preview || flavor == AppFlavor.production;

  String str(String key) => (config[key] ?? '').toString().trim();

  const mandatoryKeys = <String>[
    'APP_ENV',
    'API_URL_PUBLIC',
    'SUPABASE_URL',
    'SUPABASE_ANON_KEY',
    'GOOGLE_WEB_CLIENT_ID',
    'REVENUECAT_MONTHLY_ALIASES',
    'REVENUECAT_ANNUAL_ALIASES',
    'REVENUECAT_LIFETIME_ALIASES',
    'TERMS_OF_USE_URL',
    'PRIVACY_POLICY_URL',
    'ADS_ENABLED',
    'ENABLE_IN_APP_UPDATE_CHECK',
  ];

  for (final key in mandatoryKeys) {
    if (str(key).isEmpty) {
      errors.add("Missing or empty mandatory key '$key'.");
    }
  }

  if (!str('REVENUECAT_MONTHLY_ALIASES').contains(kDefaultMonthlyAliases)) {
    errors.add(
      "REVENUECAT_MONTHLY_ALIASES must include '$kDefaultMonthlyAliases'.",
    );
  }
  if (!str('REVENUECAT_ANNUAL_ALIASES').contains(kDefaultAnnualAliases)) {
    errors.add(
      "REVENUECAT_ANNUAL_ALIASES must include '$kDefaultAnnualAliases'.",
    );
  }
  if (!str('REVENUECAT_LIFETIME_ALIASES').contains(kDefaultLifetimeAliases)) {
    errors.add(
      "REVENUECAT_LIFETIME_ALIASES must include '$kDefaultLifetimeAliases'.",
    );
  }

  for (final boolKey in <String>['ADS_ENABLED', 'ENABLE_IN_APP_UPDATE_CHECK']) {
    final value = str(boolKey).toLowerCase();
    if (value.isNotEmpty && value != 'true' && value != 'false') {
      errors.add("'$boolKey' must be 'true' or 'false' (got '$value').");
    }
  }

  for (final urlKey in <String>[
    'API_URL_PUBLIC',
    'SUPABASE_URL',
    'TERMS_OF_USE_URL',
    'PRIVACY_POLICY_URL',
  ]) {
    final value = str(urlKey);
    if (value.isNotEmpty && !value.startsWith('https://')) {
      errors.add("'$urlKey' must start with https:// (got '$value').");
    }
  }

  if (isReleaseLike) {
    final apiPublic = str('API_URL_PUBLIC');
    final apiHost = getHostname(apiPublic);
    if (apiPublic.isNotEmpty &&
        (isLoopbackHost(apiHost) || isPrivateIPv4(apiHost))) {
      errors.add(
        "Flavor '${flavor.name}' API_URL_PUBLIC must not target loopback or private IPv4 (got '$apiPublic').",
      );
    }
  }

  final googleClientId = str('GOOGLE_WEB_CLIENT_ID');
  if (googleClientId.isNotEmpty &&
      !googleClientId.contains('.apps.googleusercontent.com')) {
    errors.add(
      'GOOGLE_WEB_CLIENT_ID does not look like a Google OAuth Client ID.',
    );
  }

  if (isReleaseLike) {
    for (final placeholderKey in <String>[
      'SUPABASE_URL',
      'SUPABASE_ANON_KEY',
      'GOOGLE_WEB_CLIENT_ID',
    ]) {
      final value = str(placeholderKey).toLowerCase();
      if (value.contains('replace-with') || value.contains('your-project')) {
        errors.add(
          "Flavor '${flavor.name}' still contains placeholder in '$placeholderKey'.",
        );
      }
    }
  }

  if (flavor == AppFlavor.production) {
    if (str('REVENUECAT_TEST_API_KEY').isNotEmpty) {
      errors.add(
        'Production config must not set REVENUECAT_TEST_API_KEY (dev-only).',
      );
    }
    for (final entry in config.entries) {
      final val = entry.value?.toString() ?? '';
      if (val.contains(kGoogleTestAdmobPrefix)) {
        errors.add(
          "Production config key '${entry.key}' contains Google test AdMob ID prefix.",
        );
      }
    }
  }

  return errors;
}

Future<void> main(List<String> args) async {
  final targetPath = args.isNotEmpty ? args.first : 'env/example.json';
  final file = File(targetPath);
  if (!file.existsSync()) {
    stderr.writeln('Environment config file not found: $targetPath');
    exitCode = 1;
    return;
  }

  final raw = await file.readAsString();
  final errors = validateEnvConfigJson(raw);
  if (errors.isNotEmpty) {
    stderr.writeln('Environment config check FAILED ($targetPath):');
    for (final err in errors) {
      stderr.writeln('  - $err');
    }
    exitCode = 1;
    return;
  }

  stdout.writeln('Environment config check PASSED ($targetPath).');
}
