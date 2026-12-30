import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mupy/core/config/app_env.dart';
import 'package:mupy/core/providers/app_providers.dart';
import 'package:mupy/features/ads/domain/ads_policy.dart';
import 'package:mupy/features/ads/presentation/greenhouse_ad_banner_slot.dart';
import 'package:mupy/features/subscription/domain/subscription_models.dart';

AppEnvConfig _env({
  required AppFlavor flavor,
  required String adsEnabledRaw,
  required String bannerId,
  required String interstitialId,
}) {
  return AppEnvConfig(
    flavor: flavor,
    apiUrlPublic: '',
    apiUrlNative: 'http://10.0.2.2:8000/api/v1',
    supabaseUrl: '',
    supabaseAnonKey: '',
    googleWebClientId: '',
    revenueCatAndroidApiKey: '',
    revenueCatIosApiKey: '',
    revenueCatTestApiKey: '',
    revenueCatEntitlementId: 'premium',
    revenueCatMonthlyAliases: const <String>[],
    revenueCatAnnualAliases: const <String>[],
    revenueCatLifetimeAliases: const <String>[],
    adsEnabledRaw: adsEnabledRaw,
    admobBannerIdRaw: bannerId,
    admobInterstitialIdRaw: interstitialId,
    enableInAppUpdateCheckRaw: 'true',
    enable3dViewerRaw: 'false',
    sentryDsn: '',
    termsOfUseUrl: 'https://example.com/terms',
    privacyPolicyUrl: 'https://example.com/privacy',
  );
}

class _FixedSub extends SubscriptionController {
  _FixedSub(this._premium);
  final bool _premium;
  @override
  SubscriptionState build() => SubscriptionState(
    isInitialized: true,
    isPremium: _premium,
    guardState: _premium
        ? PurchaseGuardState.active
        : PurchaseGuardState.eligible,
  );
  @override
  Future<void> refresh() async {}
}

void main() {
  const realBanner = 'ca-app-pub-1234567890123456/1111111111';
  const realInterstitial = 'ca-app-pub-1234567890123456/2222222222';
  const testBanner = '$kGoogleTestAdmobPrefix/6300978111';

  test('shouldShowBannerAd fails closed on premium, flag, consent, or prod test ID', () {
    final prodValid = _env(
      flavor: AppFlavor.production,
      adsEnabledRaw: 'true',
      bannerId: realBanner,
      interstitialId: realInterstitial,
    );
    final prodTestId = _env(
      flavor: AppFlavor.production,
      adsEnabledRaw: 'true',
      bannerId: testBanner,
      interstitialId: realInterstitial,
    );
    final disabled = _env(
      flavor: AppFlavor.production,
      adsEnabledRaw: 'false',
      bannerId: realBanner,
      interstitialId: realInterstitial,
    );

    expect(
      shouldShowBannerAd(
        env: prodValid,
        isPremium: false,
        consentGranted: true,
      ),
      isTrue,
    );
    expect(
      shouldShowBannerAd(env: prodValid, isPremium: true, consentGranted: true),
      isFalse,
    );
    expect(
      shouldShowBannerAd(
        env: prodValid,
        isPremium: false,
        consentGranted: false,
      ),
      isFalse,
    );
    expect(
      shouldShowBannerAd(
        env: prodTestId,
        isPremium: false,
        consentGranted: true,
      ),
      isFalse,
    );
    expect(
      shouldShowBannerAd(env: disabled, isPremium: false, consentGranted: true),
      isFalse,
    );
  });

  test(
    'InterstitialCapPolicy enforces grace scans, cooldown, and daily cap',
    () {
      const policy = InterstitialCapPolicy();
      final env = _env(
        flavor: AppFlavor.production,
        adsEnabledRaw: 'true',
        bannerId: realBanner,
        interstitialId: realInterstitial,
      );
      final now = DateTime.utc(2026, 12, 30, 12, 0, 0);

      // Grace period (< 3 scans)
      expect(
        policy.canShow(
          env: env,
          isPremium: false,
          consentGranted: true,
          totalScansUsed: 2,
          shownTodayCount: 0,
          nowUtc: now,
        ),
        isFalse,
      );
      // Eligible after grace period
      expect(
        policy.canShow(
          env: env,
          isPremium: false,
          consentGranted: true,
          totalScansUsed: 3,
          shownTodayCount: 0,
          nowUtc: now,
        ),
        isTrue,
      );
      // Cooldown (< 180s)
      expect(
        policy.canShow(
          env: env,
          isPremium: false,
          consentGranted: true,
          totalScansUsed: 5,
          shownTodayCount: 1,
          lastShownAtUtc: now.subtract(const Duration(seconds: 179)),
          nowUtc: now,
        ),
        isFalse,
      );
      // Cooldown satisfied (>= 180s)
      expect(
        policy.canShow(
          env: env,
          isPremium: false,
          consentGranted: true,
          totalScansUsed: 5,
          shownTodayCount: 1,
          lastShownAtUtc: now.subtract(const Duration(seconds: 180)),
          nowUtc: now,
        ),
        isTrue,
      );
      // Daily cap (>= 3)
      expect(
        policy.canShow(
          env: env,
          isPremium: false,
          consentGranted: true,
          totalScansUsed: 8,
          shownTodayCount: 3,
          lastShownAtUtc: now.subtract(const Duration(hours: 2)),
          nowUtc: now,
        ),
        isFalse,
      );
    },
  );

  testWidgets(
    'GreenhouseAdBannerSlot collapses to SizedBox.shrink for Premium or disabled ads',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appEnvProvider.overrideWithValue(
              _env(
                flavor: AppFlavor.production,
                adsEnabledRaw: 'true',
                bannerId: realBanner,
                interstitialId: realInterstitial,
              ),
            ),
            subscriptionControllerProvider.overrideWith(() => _FixedSub(true)),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: GreenhouseAdBannerSlot(
                consentGranted: true,
                adBuilder: (_, _) => const Text('AD_BANNER'),
              ),
            ),
          ),
        ),
      );
      expect(find.text('AD_BANNER'), findsNothing);
      expect(find.byType(SizedBox), findsOneWidget);
    },
  );
}
