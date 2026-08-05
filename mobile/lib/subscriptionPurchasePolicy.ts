export type SubscriptionPurchaseState = "active" | "eligible" | "unknown";

type SubscriptionPurchaseStateInput = {
  error: string | null;
  isInitialized: boolean;
  isLoading: boolean;
  isPremium: boolean;
};

export function getSubscriptionPurchaseState({
  error,
  isInitialized,
  isLoading,
  isPremium,
}: SubscriptionPurchaseStateInput): SubscriptionPurchaseState {
  if (isPremium) {
    return "active";
  }
  if (!isInitialized || isLoading || error) {
    return "unknown";
  }
  return "eligible";
}
