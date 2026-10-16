import { useCallback, useEffect, useRef, useState } from "react";
import { Platform } from "react-native";
import { AdEventType, InterstitialAd } from "react-native-google-mobile-ads";

import { useAdsEnabled } from "@/hooks/useAdsEnabled";
import {
  getInterstitialAdUnitId,
  SAFE_AD_REQUEST_CONFIG,
  shouldShowInterstitialAd,
} from "@/lib/ads-policy";
import {
  getEffectiveScanCount,
  loadAdInterstitialStats,
  recordInterstitialImpression,
  recordScan,
} from "@/lib/ads-storage";
import { useAuthStore } from "@/stores/authStore";
import { useUsageStore } from "@/stores/usageStore";

export function useInterstitialAd() {
  const { adsEnabled, isPremium } = useAdsEnabled();
  const userId = useAuthStore(
    (state) => state.backendUser?.id || state.supabaseUser?.id || null,
  );
  const backendScanCount = useUsageStore(
    (state) => state.summary?.quotas?.nutrition_scan?.used ?? null,
  );

  const [isLoaded, setIsLoaded] = useState(false);
  const interstitialRef = useRef<InterstitialAd | null>(null);

  // Initialize or re-create Interstitial ad when adsEnabled status changes
  useEffect(() => {
    if (!adsEnabled || Platform.OS === "web") {
      interstitialRef.current = null;
      setIsLoaded(false);
      return;
    }

    try {
      const adUnitId = getInterstitialAdUnitId();
      const ad = InterstitialAd.createForAdRequest(adUnitId, SAFE_AD_REQUEST_CONFIG);

      const unsubscribeLoaded = ad.addAdEventListener(AdEventType.LOADED, () => {
        setIsLoaded(true);
      });

      const unsubscribeClosed = ad.addAdEventListener(AdEventType.CLOSED, () => {
        setIsLoaded(false);
        // Preload next ad
        try {
          ad.load();
        } catch {
          // ignore preload failures
        }
      });

      const unsubscribeError = ad.addAdEventListener(AdEventType.ERROR, (error) => {
        if (__DEV__) {
          console.warn("[useInterstitialAd] Ad loading error:", error);
        }
        setIsLoaded(false);
      });

      ad.load();
      interstitialRef.current = ad;

      return () => {
        unsubscribeLoaded();
        unsubscribeClosed();
        unsubscribeError();
        interstitialRef.current = null;
      };
    } catch (error) {
      if (__DEV__) {
        console.warn("[useInterstitialAd] Failed to initialize interstitial ad:", error);
      }
      setIsLoaded(false);
    }
  }, [adsEnabled]);

  const registerSuccessfulScan = useCallback(async (): Promise<void> => {
    try {
      await recordScan(userId, backendScanCount);
    } catch (error) {
      if (__DEV__) {
        console.warn("[useInterstitialAd] Failed to register scan count:", error);
      }
    }
  }, [userId, backendScanCount]);

  const showAdIfReady = useCallback(async (): Promise<boolean> => {
    if (!adsEnabled || isPremium || Platform.OS === "web") {
      return false;
    }

    try {
      const stats = await loadAdInterstitialStats(userId);
      const effectiveScanCount = getEffectiveScanCount(stats, backendScanCount);

      const eligible = shouldShowInterstitialAd({
        adsEnabled,
        isPremium,
        scanCount: effectiveScanCount,
        countToday: stats.countToday,
        lastImpressionDate: stats.lastImpressionDate,
      });

      if (!eligible) {
        return false;
      }

      const ad = interstitialRef.current;
      if (!ad || !isLoaded) {
        return false;
      }

      await ad.show();
      await recordInterstitialImpression(userId);
      return true;
    } catch (error) {
      if (__DEV__) {
        console.warn("[useInterstitialAd] Error presenting interstitial ad:", error);
      }
      return false;
    }
  }, [adsEnabled, isPremium, userId, backendScanCount, isLoaded]);

  return {
    isLoaded,
    showAdIfReady,
    registerSuccessfulScan,
  };
}
