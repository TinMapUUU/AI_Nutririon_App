import { evaluateAdsEnabled, isAdsFeatureEnabled } from "@/lib/ads-policy";
import { useSubscriptionStore } from "@/stores/subscriptionStore";

export function useAdsEnabled(): {
  adsEnabled: boolean;
  isLoading: boolean;
  isPremium: boolean;
} {
  const isFeatureEnabled = isAdsFeatureEnabled();
  const isLoading = useSubscriptionStore((state) => state.isLoading);
  const isInitialized = useSubscriptionStore((state) => state.isInitialized);
  const error = useSubscriptionStore((state) => state.error);
  const isPremium = useSubscriptionStore(
    (state) => state.isPremium || state.backendEntitled || state.backendSyncPending,
  );

  // Must fail closed:
  // - If feature flag EXPO_PUBLIC_ADS_ENABLED is not 'true' -> false
  // - If subscription is still loading or uninitialized -> false (prevents ad flashing for paying users)
  // - If subscription has an error (e.g. offline / network down) -> false
  // - If user is premium -> false
  const adsEnabled = evaluateAdsEnabled({
    isFeatureEnabled,
    isInitialized,
    isLoading,
    error,
    isPremium: Boolean(isPremium),
  });

  return {
    adsEnabled,
    isLoading: !isInitialized || isLoading,
    isPremium: Boolean(isPremium),
  };
}
