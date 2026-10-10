export function useInterstitialAd() {
  return {
    isLoaded: false,
    showAdIfReady: async () => {},
    registerSuccessfulScan: async () => {},
  };
}
