enum AppFlavor {
  dev,
  preview,
  production;

  static AppFlavor parse(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'production':
      case 'prod':
        return AppFlavor.production;
      case 'preview':
      case 'staging':
        return AppFlavor.preview;
      default:
        return AppFlavor.dev;
    }
  }
}

/// Canonical Mupy deep-link scheme (`DEC-2026-004`).
const String kAppDeepLinkScheme = 'ainutrition';

/// Google AdMob test publisher prefix — forbidden in production builds.
const String kGoogleTestAdmobPrefix = 'ca-app-pub-3940256099942544';

/// Default RevenueCat product aliases (`DEC-2026-004`).
const String kDefaultMonthlyAliases = 'mupy_premium:monthly';
const String kDefaultAnnualAliases = 'mupy_premium:annual';
const String kDefaultLifetimeAliases = 'mupy_premium_lifetime';

class AppEnvConfig {
  const AppEnvConfig({
    required this.flavor,
    required this.apiUrlPublic,
    required this.apiUrlNative,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.googleWebClientId,
    required this.revenueCatAndroidApiKey,
    required this.revenueCatIosApiKey,
    required this.revenueCatTestApiKey,
    required this.revenueCatEntitlementId,
    required this.revenueCatMonthlyAliases,
    required this.revenueCatAnnualAliases,
    required this.revenueCatLifetimeAliases,
    required this.adsEnabledRaw,
    required this.admobBannerIdRaw,
    required this.admobInterstitialIdRaw,
    required this.enableInAppUpdateCheckRaw,
    required this.enable3dViewerRaw,
    required this.sentryDsn,
    required this.termsOfUseUrl,
    required this.privacyPolicyUrl,
  });

  factory AppEnvConfig.fromEnvironment() {
    const rawEnv = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
    return AppEnvConfig(
      flavor: AppFlavor.parse(rawEnv),
      apiUrlPublic: const String.fromEnvironment('API_URL_PUBLIC'),
      apiUrlNative: const String.fromEnvironment(
        'API_URL_NATIVE',
        defaultValue: 'http://10.0.2.2:8000/api/v1',
      ),
      supabaseUrl: const String.fromEnvironment('SUPABASE_URL'),
      supabaseAnonKey: const String.fromEnvironment('SUPABASE_ANON_KEY'),
      googleWebClientId: const String.fromEnvironment('GOOGLE_WEB_CLIENT_ID'),
      revenueCatAndroidApiKey: const String.fromEnvironment(
        'REVENUECAT_ANDROID_API_KEY',
      ),
      revenueCatIosApiKey: const String.fromEnvironment(
        'REVENUECAT_IOS_API_KEY',
      ),
      revenueCatTestApiKey: const String.fromEnvironment(
        'REVENUECAT_TEST_API_KEY',
      ),
      revenueCatEntitlementId: const String.fromEnvironment(
        'REVENUECAT_ENTITLEMENT_ID',
        defaultValue: 'premium',
      ),
      revenueCatMonthlyAliases: _parseAliases(
        const String.fromEnvironment(
          'REVENUECAT_MONTHLY_ALIASES',
          defaultValue: kDefaultMonthlyAliases,
        ),
      ),
      revenueCatAnnualAliases: _parseAliases(
        const String.fromEnvironment(
          'REVENUECAT_ANNUAL_ALIASES',
          defaultValue: kDefaultAnnualAliases,
        ),
      ),
      revenueCatLifetimeAliases: _parseAliases(
        const String.fromEnvironment(
          'REVENUECAT_LIFETIME_ALIASES',
          defaultValue: kDefaultLifetimeAliases,
        ),
      ),
      adsEnabledRaw: const String.fromEnvironment(
        'ADS_ENABLED',
        defaultValue: 'false',
      ),
      admobBannerIdRaw: const String.fromEnvironment('ADMOB_BANNER_ID'),
      admobInterstitialIdRaw: const String.fromEnvironment(
        'ADMOB_INTERSTITIAL_ID',
      ),
      enableInAppUpdateCheckRaw: const String.fromEnvironment(
        'ENABLE_IN_APP_UPDATE_CHECK',
        defaultValue: '',
      ),
      enable3dViewerRaw: const String.fromEnvironment(
        'ENABLE_3D_VIEWER',
        defaultValue: 'false',
      ),
      sentryDsn: const String.fromEnvironment('SENTRY_DSN'),
      termsOfUseUrl: const String.fromEnvironment(
        'TERMS_OF_USE_URL',
        defaultValue:
            'https://tinmapuuu.github.io/ai-nutrition-legal/terms-of-use.html',
      ),
      privacyPolicyUrl: const String.fromEnvironment(
        'PRIVACY_POLICY_URL',
        defaultValue: 'https://tinmapuuu.github.io/ai-nutrition-legal/privacy-policy.html',
      ),
    );
  }

  final AppFlavor flavor;
  final String apiUrlPublic;
  final String apiUrlNative;
  final String supabaseUrl;
  final String supabaseAnonKey;
  final String googleWebClientId;
  final String revenueCatAndroidApiKey;
  final String revenueCatIosApiKey;
  final String revenueCatTestApiKey;
  final String revenueCatEntitlementId;
  final List<String> revenueCatMonthlyAliases;
  final List<String> revenueCatAnnualAliases;
  final List<String> revenueCatLifetimeAliases;
  final String adsEnabledRaw;
  final String admobBannerIdRaw;
  final String admobInterstitialIdRaw;
  final String enableInAppUpdateCheckRaw;
  final String enable3dViewerRaw;
  final String sentryDsn;
  final String termsOfUseUrl;
  final String privacyPolicyUrl;

  bool get isDev => flavor == AppFlavor.dev;
  bool get isProduction => flavor == AppFlavor.production;

  /// Fail-closed: only strictly `"true"` enables ads.
  bool get adsEnabled => adsEnabledRaw.trim().toLowerCase() == 'true';

  /// Fail-open unless explicitly `"false"`.
  bool get enableInAppUpdateCheck =>
      enableInAppUpdateCheckRaw.trim().toLowerCase() != 'false';

  /// Optional Phase 5B 3D viewer — fail-closed default `false`.
  bool get enable3dViewer => enable3dViewerRaw.trim().toLowerCase() == 'true';

  /// Fail-closed in production: blank or Google test ID returns `null`.
  String? get effectiveAdmobBannerId => _resolveAdUnitId(admobBannerIdRaw);

  /// Fail-closed in production: blank or Google test ID returns `null`.
  String? get effectiveAdmobInterstitialId =>
      _resolveAdUnitId(admobInterstitialIdRaw);

  String? _resolveAdUnitId(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (isProduction && trimmed.contains(kGoogleTestAdmobPrefix)) {
      return null;
    }
    return trimmed;
  }

  static List<String> _parseAliases(String raw) {
    return raw
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }
}

/// Validates auth redirect deep links.
///
/// In non-dev builds (`preview` / `production`), only the locked `ainutrition`
/// custom scheme is accepted.
bool validateAuthRedirectUrl(String rawUrl, {required bool isDev}) {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return false;

  final uri = Uri.tryParse(trimmed);
  if (uri == null || uri.scheme.isEmpty) return false;

  if (uri.scheme.toLowerCase() == kAppDeepLinkScheme) {
    return true;
  }

  if (isDev && (uri.scheme == 'http' || uri.scheme == 'https')) {
    return uri.host == 'localhost' || uri.host == '127.0.0.1';
  }

  return false;
}
