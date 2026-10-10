import React, { useState } from "react";
import { View, StyleSheet } from "react-native";
import {
  BannerAd,
  BannerAdSize,
  TestIds,
} from "react-native-google-mobile-ads";
import { useSubscriptionStore } from "@/stores/subscriptionStore";

const adUnitId = __DEV__
  ? TestIds.ADAPTIVE_BANNER
  : "ca-app-pub-xxxxxxxxxxxxxxxx/yyyyyyyyyy"; // TODO: Thay ID that vao day tren production

export function AdBanner() {
  const isPremium = useSubscriptionStore((s) => s.isPremium || s.backendEntitled);
  const isInitialized = useSubscriptionStore((s) => s.isInitialized);
  const [adFailed, setAdFailed] = useState(false);

  // Ẩn hoàn toàn nếu chưa load xong trạng thái gói hoặc nếu là Premium hoặc tải quảng cáo thất bại
  if (!isInitialized || isPremium || adFailed) {
    return null;
  }

  // Uớc lượng chiều cao của Adaptive Banner để giữ chỗ, tránh Layout Shift.
  const estimatedHeight = 55;

  return (
    <View style={[styles.container, { minHeight: estimatedHeight }]}>
      <BannerAd
        unitId={adUnitId}
        size={BannerAdSize.ANCHORED_ADAPTIVE_BANNER}
        requestOptions={{
          requestNonPersonalizedAdsOnly: true, // Quan trong ve mat privacy
        }}
        onAdFailedToLoad={(error) => {
          if (__DEV__) {
            console.error("[Ad] AdBanner failed to load:", error);
          }
          setAdFailed(true);
        }}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    width: "100%",
    alignItems: "center",
    justifyContent: "center",
    marginVertical: 8,
  },
});
