import * as WebBrowser from "expo-web-browser";

import type { PremiumProductId } from "@/lib/subscriptionProducts";

export {
  findPremiumEntitlement,
  getConfiguredProductIdentifiers,
  getPremiumPlanKey,
  isBackendPremiumProductAligned,
  resolvePremiumProductId,
} from "@/lib/subscriptionProducts";
export type {
  PremiumPlanKey,
  PremiumProductId,
} from "@/lib/subscriptionProducts";

const checkoutUrls: Record<PremiumProductId, string | undefined> = {
  premium_monthly: process.env.EXPO_PUBLIC_REVENUECAT_PLUS_URL,
  premium_annual: process.env.EXPO_PUBLIC_REVENUECAT_PRO_URL,
  premium_lifetime: process.env.EXPO_PUBLIC_REVENUECAT_LIFETIME_URL,
};

export function getCheckoutUrl(productId: PremiumProductId, appUserId: string): string | null {
  const rawUrl = checkoutUrls[productId]?.trim();
  if (!rawUrl) {
    return null;
  }

  const url = new URL(rawUrl);
  if (!url.searchParams.has("app_user_id")) {
    url.searchParams.set("app_user_id", appUserId);
  }
  return url.toString();
}

export async function openRevenueCatCheckout(productId: PremiumProductId, appUserId: string): Promise<boolean> {
  const checkoutUrl = getCheckoutUrl(productId, appUserId);
  if (!checkoutUrl) {
    return false;
  }
  await WebBrowser.openBrowserAsync(checkoutUrl);
  return true;
}
