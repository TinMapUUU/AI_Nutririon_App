import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/app_providers.dart';
import '../domain/ads_policy.dart';

/// Fail-closed ad banner placeholder slot.
///
/// Collapses to [SizedBox.shrink] whenever [shouldShowBannerAd] returns `false`
/// (Premium users, unconfigured ads, test IDs in prod, or missing consent).
/// Native AdMob SDK binding will plug into this slot when real ad units and UMP
/// consent are provisioned.
class GreenhouseAdBannerSlot extends ConsumerWidget {
  const GreenhouseAdBannerSlot({
    this.consentGranted = false,
    this.adBuilder,
    super.key,
  });

  final bool consentGranted;
  final Widget Function(BuildContext context, String unitId)? adBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(appEnvProvider);
    final isPremium = ref.watch(subscriptionControllerProvider).isPremium;
    final eligible = shouldShowBannerAd(
      env: env,
      isPremium: isPremium,
      consentGranted: consentGranted,
    );
    if (!eligible) {
      return const SizedBox.shrink();
    }
    final unitId = env.effectiveAdmobBannerId;
    if (unitId == null || adBuilder == null) {
      return const SizedBox.shrink();
    }
    return adBuilder!(context, unitId);
  }
}
