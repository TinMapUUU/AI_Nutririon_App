import { useEffect, useRef, useState, useCallback } from "react";
import { InterstitialAd, AdEventType, TestIds } from "react-native-google-mobile-ads";
import { secureStorage } from "@/lib/storage";
import { useSubscriptionStore } from "@/stores/subscriptionStore";

const adUnitId = __DEV__
  ? TestIds.INTERSTITIAL
  : "ca-app-pub-xxxxxxxxxxxxxxxx/zzzzzzzzzz"; // TODO: Thay ID that tren production

// ──── Configuration ────────────────────────────────
const GRACE_PERIOD_SCANS = 3; // Miễn quảng cáo cho N lượt lưu thành công đầu tiên
const CAP_MINUTES = 5;        // Tối thiểu 5 phút giữa 2 lần hiện
const CAP_DAILY_MAX = 3;      // Tối đa 3 lần/ngày

const STORAGE_KEYS = {
  SCAN_COUNT: "ad_scan_count",
  LAST_AD_TIME: "ad_last_shown_time",
  DAILY_AD_COUNT: "ad_daily_count",
  LAST_AD_DATE: "ad_last_shown_date",
} as const;

// ──── Helpers ──────────────────────────────────────
function getTodayString(): string {
  return new Date().toLocaleDateString("vi-VN", { timeZone: "Asia/Ho_Chi_Minh" });
}

// ──── Hook ─────────────────────────────────────────
export function useInterstitialAd() {
  const isPremium = useSubscriptionStore((s) => s.isPremium || s.backendEntitled);
  const isInitialized = useSubscriptionStore((s) => s.isInitialized);

  const [isLoaded, setIsLoaded] = useState(false);
  const isShowingRef = useRef(false);
  const resolvePromiseRef = useRef<(() => void) | null>(null);
  const interstitialRef = useRef<InterstitialAd | null>(null);

  /**
   * Ghi nhận quảng cáo đã thực sự hiển thị.
   * CHỈ gọi khi ad thực sự mở trên màn hình (AdEventType.OPENED).
   */
  const markAdShown = useCallback(async () => {
    try {
      const todayStr = getTodayString();

      const [dailyCountStr, lastAdDateStr] = await Promise.all([
        secureStorage.getItem(STORAGE_KEYS.DAILY_AD_COUNT),
        secureStorage.getItem(STORAGE_KEYS.LAST_AD_DATE),
      ]);

      let dailyCount = dailyCountStr ? parseInt(dailyCountStr, 10) : 0;
      if (lastAdDateStr !== todayStr) {
        dailyCount = 0;
      }

      await Promise.all([
        secureStorage.setItem(STORAGE_KEYS.LAST_AD_TIME, Date.now().toString()),
        secureStorage.setItem(STORAGE_KEYS.LAST_AD_DATE, todayStr),
        secureStorage.setItem(STORAGE_KEYS.DAILY_AD_COUNT, (dailyCount + 1).toString()),
      ]);
    } catch (e) {
      if (__DEV__) console.error("[Ad] Failed to mark ad shown", e);
    }
  }, []);

  // Preload ad
  useEffect(() => {
    if (isPremium || !isInitialized) return;

    const interstitial = InterstitialAd.createForAdRequest(adUnitId, {
      requestNonPersonalizedAdsOnly: true,
    });
    interstitialRef.current = interstitial;

    const unsubscribeLoaded = interstitial.addAdEventListener(
      AdEventType.LOADED,
      () => {
        setIsLoaded(true);
      },
    );

    const unsubscribeOpened = interstitial.addAdEventListener(
      AdEventType.OPENED,
      () => {
        // Cập nhật Cap đúng tại sự kiện quảng cáo đã thực sự mở trên màn hình
        void markAdShown();
      },
    );

    const unsubscribeClosed = interstitial.addAdEventListener(
      AdEventType.CLOSED,
      () => {
        isShowingRef.current = false;
        setIsLoaded(false);
        // Preload next ad
        interstitial.load();
        // Resolve promise to continue navigation
        if (resolvePromiseRef.current) {
          resolvePromiseRef.current();
          resolvePromiseRef.current = null;
        }
      },
    );

    const unsubscribeError = interstitial.addAdEventListener(
      AdEventType.ERROR,
      (error) => {
        if (__DEV__) {
          console.error("[Ad] Interstitial error:", error);
        }
        setIsLoaded(false);
        isShowingRef.current = false;
        // Resolve immediately so user is never stuck
        if (resolvePromiseRef.current) {
          resolvePromiseRef.current();
          resolvePromiseRef.current = null;
        }
      },
    );

    // Start loading
    interstitial.load();

    return () => {
      unsubscribeLoaded();
      unsubscribeOpened();
      unsubscribeClosed();
      unsubscribeError();
      interstitialRef.current = null;
    };
  }, [isPremium, isInitialized, markAdShown]);

  /**
   * Tăng bộ đếm lượt lưu thành công.
   * Chỉ gọi sau khi API lưu nhật ký trả về thành công.
   */
  const registerSuccessfulScan = useCallback(async () => {
    if (isPremium) return;
    try {
      const currentStr = await secureStorage.getItem(STORAGE_KEYS.SCAN_COUNT);
      const current = currentStr ? parseInt(currentStr, 10) : 0;
      await secureStorage.setItem(STORAGE_KEYS.SCAN_COUNT, (current + 1).toString());
    } catch (e) {
      if (__DEV__) console.error("[Ad] Failed to update scan count", e);
    }
  }, [isPremium]);

  /**
   * Kiểm tra tất cả điều kiện cap trước khi hiện ad.
   */
  const checkCapAllowed = useCallback(async (): Promise<boolean> => {
    try {
      const todayStr = getTodayString();

      const [scanCountStr, lastAdTimeStr, dailyCountStr, lastAdDateStr] = await Promise.all([
        secureStorage.getItem(STORAGE_KEYS.SCAN_COUNT),
        secureStorage.getItem(STORAGE_KEYS.LAST_AD_TIME),
        secureStorage.getItem(STORAGE_KEYS.DAILY_AD_COUNT),
        secureStorage.getItem(STORAGE_KEYS.LAST_AD_DATE),
      ]);

      const scanCount = scanCountStr ? parseInt(scanCountStr, 10) : 0;

      // 1. Grace Period: miễn quảng cáo cho N lượt đầu
      if (scanCount < GRACE_PERIOD_SCANS) {
        if (__DEV__) console.log(`[Ad] Skipped: Grace period (${scanCount}/${GRACE_PERIOD_SCANS})`);
        return false;
      }

      // 2. Daily cap
      let dailyCount = dailyCountStr ? parseInt(dailyCountStr, 10) : 0;
      if (lastAdDateStr !== todayStr) {
        dailyCount = 0; // New day, reset
      }
      if (dailyCount >= CAP_DAILY_MAX) {
        if (__DEV__) console.log(`[Ad] Skipped: Daily cap reached (${dailyCount}/${CAP_DAILY_MAX})`);
        return false;
      }

      // 3. Time cap
      if (lastAdTimeStr) {
        const lastTime = parseInt(lastAdTimeStr, 10);
        const diffMinutes = (Date.now() - lastTime) / (1000 * 60);
        if (diffMinutes < CAP_MINUTES) {
          if (__DEV__) console.log(`[Ad] Skipped: Time cap (${diffMinutes.toFixed(1)} < ${CAP_MINUTES} mins)`);
          return false;
        }
      }

      return true;
    } catch (e) {
      if (__DEV__) console.error("[Ad] Failed to check caps", e);
      return false; // Safe fallback: don't show ad if check fails
    }
  }, []);

  /**
   * Hiển thị Interstitial nếu sẵn sàng và thoả mãn tất cả điều kiện.
   * Trả về Promise resolve khi ad đóng hoặc bị bỏ qua.
   * User không bao giờ bị kẹt: resolve luôn được gọi.
   */
  const showAdIfReady = useCallback(async (): Promise<void> => {
    return new Promise<void>(async (resolve) => {
      // 1. Premium hoặc chưa init => skip
      if (isPremium || !isInitialized) {
        return resolve();
      }

      // 2. Ad chưa load hoặc đang show => skip (không bắt user chờ)
      if (!isLoaded || isShowingRef.current || !interstitialRef.current) {
        if (__DEV__) console.log("[Ad] Skipped: Not loaded or already showing");
        return resolve();
      }

      // 3. Kiểm tra cap
      const allowed = await checkCapAllowed();
      if (!allowed) {
        return resolve();
      }

      // 4. Show ad
      resolvePromiseRef.current = resolve;
      isShowingRef.current = true;

      try {
        interstitialRef.current.show();
      } catch (e) {
        if (__DEV__) console.error("[Ad] Error showing interstitial:", e);
        isShowingRef.current = false;
        if (resolvePromiseRef.current) {
          resolvePromiseRef.current();
          resolvePromiseRef.current = null;
        }
      }
    });
  }, [isPremium, isInitialized, isLoaded, checkCapAllowed]);

  return {
    isLoaded,
    showAdIfReady,
    registerSuccessfulScan,
  };
}
