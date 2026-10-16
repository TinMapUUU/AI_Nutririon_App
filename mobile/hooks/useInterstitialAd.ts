import { useCallback, useEffect, useRef, useState } from "react";
import { AppState, type AppStateStatus, Platform } from "react-native";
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
import { updateProfile } from "@/lib/api";
import { useAuthStore } from "@/stores/authStore";
import { useUsageStore } from "@/stores/usageStore";

const AD_SHOW_TIMEOUT_MS = 5000;

export function useInterstitialAd() {
  const { adsEnabled, isPremium } = useAdsEnabled();
  const userId = useAuthStore(
    (state) => state.backendUser?.id || state.supabaseUser?.id || null,
  );
  const backendUser = useAuthStore((state) => state.backendUser);
  const profileAdFreeScansUsed = useAuthStore(
    (state) => state.backendUser?.profile?.ad_free_scans_used ?? null,
  );
  const updateBackendUserProfile = useAuthStore(
    (state) => state.updateBackendUserProfile,
  );
  const backendScanCount = useUsageStore(
    (state) => state.summary?.quotas?.nutrition_scan?.used ?? null,
  );

  const [isLoaded, setIsLoaded] = useState(false);
  const isShowingRef = useRef(false);
  const hasOpenedRef = useRef(false);
  const resolvePromiseRef = useRef<((shown: boolean) => void) | null>(null);
  const timeoutRef = useRef<ReturnType<typeof setTimeout> | null>(null);
  const interstitialRef = useRef<InterstitialAd | null>(null);

  const cleanupShowTimeout = useCallback(() => {
    if (timeoutRef.current) {
      clearTimeout(timeoutRef.current);
      timeoutRef.current = null;
    }
  }, []);

  const finishShowing = useCallback((shown: boolean) => {
    cleanupShowTimeout();
    isShowingRef.current = false;
    hasOpenedRef.current = false;
    if (resolvePromiseRef.current) {
      const resolve = resolvePromiseRef.current;
      resolvePromiseRef.current = null;
      resolve(shown);
    }
  }, [cleanupShowTimeout]);

  // AppState listener: resolve false immediately if app transitions to background while showing before ad opens
  useEffect(() => {
    const handleAppStateChange = (nextAppState: AppStateStatus) => {
      if (nextAppState === "background" || nextAppState === "inactive") {
        if (isShowingRef.current && !hasOpenedRef.current) {
          finishShowing(false);
        }
      }
    };

    const subscription = AppState.addEventListener("change", handleAppStateChange);
    return () => {
      subscription.remove();
    };
  }, [finishShowing]);

  // Initialize or re-create Interstitial ad when adsEnabled status changes
  useEffect(() => {
    if (!adsEnabled || Platform.OS === "web") {
      interstitialRef.current = null;
      setIsLoaded(false);
      return;
    }

    const adUnitId = getInterstitialAdUnitId();
    if (!adUnitId) {
      interstitialRef.current = null;
      setIsLoaded(false);
      return;
    }

    try {
      const ad = InterstitialAd.createForAdRequest(adUnitId, SAFE_AD_REQUEST_CONFIG);

      const unsubscribeLoaded = ad.addAdEventListener(AdEventType.LOADED, () => {
        setIsLoaded(true);
      });

      const unsubscribeOpened = ad.addAdEventListener(AdEventType.OPENED, () => {
        // Record impression accurately when the ad actually opens on screen
        hasOpenedRef.current = true;
        cleanupShowTimeout();
        void recordInterstitialImpression(userId);
      });

      const unsubscribeClosed = ad.addAdEventListener(AdEventType.CLOSED, () => {
        setIsLoaded(false);
        // Preload next ad
        try {
          ad.load();
        } catch {
          // ignore preload failures
        }
        finishShowing(true);
      });

      const unsubscribeError = ad.addAdEventListener(AdEventType.ERROR, (error) => {
        if (__DEV__) {
          console.warn("[useInterstitialAd] Ad loading error:", error);
        }
        setIsLoaded(false);
        finishShowing(false);
      });

      ad.load();
      interstitialRef.current = ad;

      return () => {
        unsubscribeLoaded();
        unsubscribeOpened();
        unsubscribeClosed();
        unsubscribeError();
        finishShowing(false);
        interstitialRef.current = null;
      };
    } catch (error) {
      if (__DEV__) {
        console.warn("[useInterstitialAd] Failed to initialize interstitial ad:", error);
      }
      setIsLoaded(false);
    }
  }, [adsEnabled, userId, cleanupShowTimeout, finishShowing]);

  const registerSuccessfulScan = useCallback(async (): Promise<void> => {
    try {
      const nextStats = await recordScan(
        userId,
        backendScanCount,
        profileAdFreeScansUsed,
      );
      if (backendUser?.id) {
        updateBackendUserProfile({
          ad_free_scans_used: nextStats.localScanCount,
        });
        void updateProfile({
          ad_free_scans_used: nextStats.localScanCount,
        }).catch((err) => {
          if (__DEV__) {
            console.warn(
              "[useInterstitialAd] Failed to sync ad_free_scans_used to backend profile:",
              err,
            );
          }
        });
      }
    } catch (error) {
      if (__DEV__) {
        console.warn("[useInterstitialAd] Failed to register scan count:", error);
      }
    }
  }, [
    userId,
    backendScanCount,
    profileAdFreeScansUsed,
    backendUser?.id,
    updateBackendUserProfile,
  ]);

  const showAdIfReady = useCallback(async (): Promise<boolean> => {
    if (!adsEnabled || isPremium || Platform.OS === "web") {
      return false;
    }

    // Re-entrancy guard: if already showing or waiting, second invocation immediately returns false
    if (isShowingRef.current) {
      return false;
    }

    try {
      const stats = await loadAdInterstitialStats(userId);
      const effectiveScanCount = getEffectiveScanCount(
        stats,
        backendScanCount,
        profileAdFreeScansUsed,
      );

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

      return new Promise<boolean>((resolve) => {
        resolvePromiseRef.current = resolve;
        isShowingRef.current = true;
        hasOpenedRef.current = false;

        // Safety timeout: if ad does not trigger OPENED within 5s, resolve false safely
        timeoutRef.current = setTimeout(() => {
          if (__DEV__) {
            console.warn("[useInterstitialAd] Ad display timed out before OPENED");
          }
          finishShowing(false);
        }, AD_SHOW_TIMEOUT_MS);

        try {
          const showResult = ad.show();
          if (showResult && typeof (showResult as any).catch === "function") {
            (showResult as any).catch((err: any) => {
              if (__DEV__) {
                console.warn("[useInterstitialAd] Async rejection in ad.show():", err);
              }
              finishShowing(false);
            });
          }
        } catch (error) {
          if (__DEV__) {
            console.warn("[useInterstitialAd] Error presenting interstitial ad:", error);
          }
          finishShowing(false);
        }
      });
    } catch (error) {
      if (__DEV__) {
        console.warn("[useInterstitialAd] Error presenting interstitial ad:", error);
      }
      finishShowing(false);
      return false;
    }
  }, [
    adsEnabled,
    isPremium,
    userId,
    backendScanCount,
    profileAdFreeScansUsed,
    isLoaded,
    finishShowing,
  ]);

  return {
    isLoaded,
    showAdIfReady,
    registerSuccessfulScan,
  };
}
