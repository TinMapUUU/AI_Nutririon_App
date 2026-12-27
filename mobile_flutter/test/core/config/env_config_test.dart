import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/core/config/app_env.dart';

import '../../../tool/check_env_config.dart';

void main() {
  group('AppEnvConfig & redirect guards', () {
    test('validateAuthRedirectUrl enforces ainutrition:// in non-dev', () {
      expect(
        validateAuthRedirectUrl('ainutrition://auth/callback', isDev: false),
        isTrue,
      );
      expect(
        validateAuthRedirectUrl('https://evil.example/callback', isDev: false),
        isFalse,
      );
      expect(
        validateAuthRedirectUrl('http://localhost:3000/callback', isDev: false),
        isFalse,
      );
      expect(
        validateAuthRedirectUrl('http://localhost:3000/callback', isDev: true),
        isTrue,
      );
      expect(validateAuthRedirectUrl('', isDev: true), isFalse);
    });

    test('fail-closed ads and production Google test AdMob ID rejection', () {
      const prodWithTestAd = AppEnvConfig(
        flavor: AppFlavor.production,
        apiUrlPublic: 'https://api.nutritionhealth.id.vn/api/v1',
        apiUrlNative: '',
        supabaseUrl: 'https://proj.supabase.co',
        supabaseAnonKey: 'anon-key',
        googleWebClientId: '123.apps.googleusercontent.com',
        revenueCatAndroidApiKey: 'goog_live',
        revenueCatIosApiKey: 'appl_live',
        revenueCatTestApiKey: '',
        revenueCatEntitlementId: 'premium',
        revenueCatMonthlyAliases: <String>['mupy_premium:monthly'],
        revenueCatAnnualAliases: <String>['mupy_premium:annual'],
        revenueCatLifetimeAliases: <String>['mupy_premium_lifetime'],
        adsEnabledRaw: 'false',
        admobBannerIdRaw: 'ca-app-pub-3940256099942544/6300978111',
        admobInterstitialIdRaw: '',
        enableInAppUpdateCheckRaw: 'true',
        enable3dViewerRaw: 'false',
        sentryDsn: '',
        termsOfUseUrl:
            'https://tinmapuuu.github.io/ai-nutrition-legal/terms-of-use.html',
        privacyPolicyUrl: 'https://tinmapuuu.github.io/ai-nutrition-legal/privacy-policy.html',
      );

      expect(prodWithTestAd.adsEnabled, isFalse);
      expect(prodWithTestAd.enable3dViewer, isFalse);
      expect(prodWithTestAd.enableInAppUpdateCheck, isTrue);
      expect(prodWithTestAd.effectiveAdmobBannerId, isNull);
      expect(prodWithTestAd.effectiveAdmobInterstitialId, isNull);
    });

    test(
      'fromEnvironment defaults enableInAppUpdateCheck fail-open (true)',
      () {
        final defaultEnv = AppEnvConfig.fromEnvironment();
        expect(defaultEnv.enableInAppUpdateCheck, isTrue);
        expect(defaultEnv.adsEnabled, isFalse);
        expect(defaultEnv.enable3dViewer, isFalse);
      },
    );
  });

  group('check_env_config validator', () {
    test('committed env/example.json passes validation', () {
      final raw = File('env/example.json').readAsStringSync();
      expect(validateEnvConfigJson(raw), isEmpty);
    });

    test(
      'rejects leaked service_role, client_secret, and private key markers',
      () {
        for (final leaked in <String>[
          '{"SUPABASE_ANON_KEY":"service_role_secret"}',
          '{"GOOGLE_CLIENT_SECRET":"client_secret_123"}',
          '{"KEY":"-----BEGIN PRIVATE KEY-----"}',
        ]) {
          final errors = validateEnvConfigJson(leaked);
          expect(
            errors.any((e) => e.contains('forbidden secret marker')),
            isTrue,
            reason: 'Expected secret leak error for $leaked',
          );
        }
      },
    );

    test('rejects Google test AdMob ID and missing lifetime alias in production', () {
      final badProd = jsonEncode(<String, String>{
        'APP_ENV': 'production',
        'API_URL_PUBLIC': 'https://api.nutritionhealth.id.vn/api/v1',
        'SUPABASE_URL': 'https://proj.supabase.co',
        'SUPABASE_ANON_KEY': 'sb_publishable_live_key',
        'GOOGLE_WEB_CLIENT_ID': '123.apps.googleusercontent.com',
        'REVENUECAT_MONTHLY_ALIASES': 'mupy_premium:monthly',
        'REVENUECAT_ANNUAL_ALIASES': 'mupy_premium:annual',
        'REVENUECAT_LIFETIME_ALIASES': 'mupy_premium:lifetime',
        'TERMS_OF_USE_URL':
            'https://tinmapuuu.github.io/ai-nutrition-legal/terms-of-use.html',
        'PRIVACY_POLICY_URL': 'https://tinmapuuu.github.io/ai-nutrition-legal/privacy-policy.html',
        'ADS_ENABLED': 'false',
        'ADMOB_BANNER_ID': 'ca-app-pub-3940256099942544/6300978111',
        'ENABLE_IN_APP_UPDATE_CHECK': 'true',
      });

      final errors = validateEnvConfigJson(badProd);
      expect(errors.any((e) => e.contains('mupy_premium_lifetime')), isTrue);
      expect(errors.any((e) => e.contains('Google test AdMob ID')), isTrue);
    });

    test('rejects loopback/private API_URL_PUBLIC, missing monthly/annual aliases, and prod RevenueCat test key', () {
      final badProd = jsonEncode(<String, String>{
        'APP_ENV': 'production',
        'API_URL_PUBLIC': 'https://192.168.1.50:8000/api/v1',
        'SUPABASE_URL': 'https://proj.supabase.co',
        'SUPABASE_ANON_KEY': 'sb_publishable_live_key',
        'GOOGLE_WEB_CLIENT_ID': '123.apps.googleusercontent.com',
        'REVENUECAT_TEST_API_KEY': 'test_abc123',
        'REVENUECAT_MONTHLY_ALIASES': 'wrong_monthly',
        'REVENUECAT_ANNUAL_ALIASES': 'wrong_annual',
        'REVENUECAT_LIFETIME_ALIASES': 'mupy_premium_lifetime',
        'TERMS_OF_USE_URL':
            'https://tinmapuuu.github.io/ai-nutrition-legal/terms-of-use.html',
        'PRIVACY_POLICY_URL': 'https://tinmapuuu.github.io/ai-nutrition-legal/privacy-policy.html',
        'ADS_ENABLED': 'maybe',
        'ENABLE_IN_APP_UPDATE_CHECK': 'true',
      });

      final errors = validateEnvConfigJson(badProd);
      expect(errors.any((e) => e.contains('loopback or private IPv4')), isTrue);
      expect(errors.any((e) => e.contains('mupy_premium:monthly')), isTrue);
      expect(errors.any((e) => e.contains('mupy_premium:annual')), isTrue);
      expect(errors.any((e) => e.contains('REVENUECAT_TEST_API_KEY')), isTrue);
      expect(errors.any((e) => e.contains('ADS_ENABLED')), isTrue);
    });
  });
}
