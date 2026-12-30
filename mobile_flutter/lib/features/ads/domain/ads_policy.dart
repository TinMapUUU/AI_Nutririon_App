import 'package:flutter/foundation.dart';

import '../../../core/config/app_env.dart';

/// Fail-closed banner eligibility check matching Mupy's monetization rules.
///
/// Always returns `false` when:
/// - user is Premium
/// - `ADS_ENABLED` is not strictly `"true"`
/// - `effectiveAdmobBannerId` is `null` (blank or Google test ID in production)
/// - user has not granted advertising consent
bool shouldShowBannerAd({
  required AppEnvConfig env,
  required bool isPremium,
  required bool consentGranted,
}) {
  if (isPremium) return false;
  if (!env.adsEnabled) return false;
  if (!consentGranted) return false;
  if (env.effectiveAdmobBannerId == null) return false;
  return true;
}

/// Pure frequency-cap policy for interstitial ads after AI food scans.
///
/// Rules:
/// - Strictly blocked for Premium users, disabled ads, missing/test prod ID, or
///   missing consent.
/// - Grace period: first [graceScans] scans (`3`) never trigger an interstitial.
/// - Cooldown: at least [cooldown] (`180s`) since the previous interstitial.
/// - Daily cap: strictly fewer than [dailyCap] (`3`) interstitials per day.
@immutable
class InterstitialCapPolicy {
  const InterstitialCapPolicy({
    this.graceScans = 3,
    this.cooldown = const Duration(seconds: 180),
    this.dailyCap = 3,
  });

  final int graceScans;
  final Duration cooldown;
  final int dailyCap;

  bool canShow({
    required AppEnvConfig env,
    required bool isPremium,
    required bool consentGranted,
    required int totalScansUsed,
    required int shownTodayCount,
    DateTime? lastShownAtUtc,
    DateTime? nowUtc,
  }) {
    if (isPremium) return false;
    if (!env.adsEnabled) return false;
    if (!consentGranted) return false;
    if (env.effectiveAdmobInterstitialId == null) return false;
    if (totalScansUsed < graceScans) return false;
    if (shownTodayCount >= dailyCap) return false;

    if (lastShownAtUtc != null) {
      final reference = (nowUtc ?? DateTime.now()).toUtc();
      final elapsed = reference.difference(lastShownAtUtc.toUtc());
      if (elapsed < cooldown) return false;
    }
    return true;
  }
}
