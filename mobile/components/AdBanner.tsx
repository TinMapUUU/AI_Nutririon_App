import React, { useState } from "react";
import { Platform, StyleSheet, View } from "react-native";
import { BannerAd, BannerAdSize } from "react-native-google-mobile-ads";

import { useAdsEnabled } from "@/hooks/useAdsEnabled";
import { getBannerAdUnitId, SAFE_AD_REQUEST_CONFIG } from "@/lib/ads-policy";
import { spacing } from "@/constants/theme";

export function AdBanner() {
  const { adsEnabled } = useAdsEnabled();
  const [loadFailed, setLoadFailed] = useState(false);

  const adUnitId = getBannerAdUnitId();

  // Return null if ads are disabled (free only, not loading, no error, flag on)
  // or on non-native platforms, or if the ad failed to load, or if adUnitId is missing.
  if (!adsEnabled || Platform.OS === "web" || loadFailed || !adUnitId) {
    return null;
  }

  return (
    <View style={styles.container}>
      <BannerAd
        unitId={adUnitId}
        size={BannerAdSize.ANCHORED_ADAPTIVE_BANNER}
        requestOptions={SAFE_AD_REQUEST_CONFIG}
        onAdFailedToLoad={(error) => {
          if (__DEV__) {
            console.warn("[AdBanner] Ad failed to load:", error);
          }
          setLoadFailed(true);
        }}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    alignItems: "center",
    justifyContent: "center",
    marginVertical: spacing.md,
    minHeight: 50,
    width: "100%",
  },
});
