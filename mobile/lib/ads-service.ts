import { isAdsFeatureEnabled } from "./ads-policy.ts";

let isAdsInitialized = false;
let nativeAdsModuleOverride: any = null;

export function setNativeAdsModuleOverride(override: any): void {
  nativeAdsModuleOverride = override;
}

export function resetAdsSDKInitializationForTesting(): void {
  isAdsInitialized = false;
  nativeAdsModuleOverride = null;
}

function getPlatformOS(): string {
  try {
    const { Platform } = require("react-native");
    return Platform?.OS ?? "unknown";
  } catch {
    return "unknown";
  }
}

function getNativeAdsModule() {
  if (nativeAdsModuleOverride !== null) {
    return nativeAdsModuleOverride;
  }
  const os = getPlatformOS();
  if (os !== "android" && os !== "ios") {
    return null;
  }
  try {
    // Dynamic require so tests and unsupported environments won't crash
    const adsModule = require("react-native-google-mobile-ads");
    return adsModule;
  } catch (error) {
    if (__DEV__) {
      console.warn("[getNativeAdsModule] react-native-google-mobile-ads is unavailable:", error);
    }
    return null;
  }
}

/**
 * Initializes the Google Mobile Ads SDK after ensuring valid UMP consent.
 * 
 * In accordance with Phase 6 rules:
 * - If EXPO_PUBLIC_ADS_ENABLED is false, returns false immediately without requesting ads or UMP.
 * - If enabled, requests UMP consent update, displays consent form if required, and initializes MobileAds.
 */
export async function initializeAdsSDK(): Promise<boolean> {
  if (!isAdsFeatureEnabled()) {
    return false;
  }

  if (isAdsInitialized) {
    return true;
  }

  const ads = getNativeAdsModule();
  if (!ads) {
    return false;
  }

  try {
    const { AdsConsent, default: mobileAds } = ads;

    // 1. Request UMP Consent Information update
    const consentInfo = await AdsConsent.requestInfoUpdate();

    // 2. Load and present consent form if consent is required
    if (consentInfo.isConsentFormAvailable) {
      await AdsConsent.loadAndShowConsentFormIfRequired();
    }

    // 3. Verify if ads can be requested
    const updatedInfo = await AdsConsent.getConsentInfo();
    if (!updatedInfo.canRequestAds) {
      return false;
    }

    // 4. Initialize MobileAds SDK
    await mobileAds().initialize();
    isAdsInitialized = true;
    return true;
  } catch (error) {
    if (__DEV__) {
      console.warn("[initializeAdsSDK] Error during UMP consent or Ads initialization:", error);
    }
    return false;
  }
}

/**
 * Re-presents the UMP privacy options form from Settings screen if required by regulations.
 */
export async function showPrivacyOptions(): Promise<boolean> {
  if (!isAdsFeatureEnabled()) {
    return false;
  }

  const ads = getNativeAdsModule();
  if (!ads) {
    return false;
  }

  try {
    const { AdsConsent } = ads;
    await AdsConsent.showPrivacyOptionsForm();
    return true;
  } catch (error) {
    if (__DEV__) {
      console.warn("[showPrivacyOptions] Error showing privacy options form:", error);
    }
    return false;
  }
}

export function isAdsSDKInitialized(): boolean {
  return isAdsInitialized;
}
