import Constants, { ExecutionEnvironment } from "expo-constants";
import { Linking, Platform } from "react-native";
import Purchases, {
  LOG_LEVEL,
  type CustomerInfo,
  type CustomerInfoUpdateListener,
  type PurchasesError,
  type PurchasesOffering,
  type PurchasesPackage,
} from "react-native-purchases";

import type { PremiumProductId } from "@/lib/payments";

export const REVENUECAT_ENTITLEMENT_ID =
  process.env.EXPO_PUBLIC_REVENUECAT_ENTITLEMENT_ID?.trim() || "premium";

export const REVENUECAT_DEFAULT_OFFERING_ID = "default";

class RevenueCatConfigurationError extends Error {
  constructor(message: string) {
    super(message);
    this.name = "RevenueCatConfigurationError";
  }
}

let isConfigured = false;
let configurePromise: Promise<void> | null = null;
let currentAppUserId: string | null = null;
let customerInfoListener: CustomerInfoUpdateListener | null = null;

function isExpoGoRuntime(): boolean {
  return (
    Constants.executionEnvironment === ExecutionEnvironment.StoreClient ||
    Constants.appOwnership === "expo"
  );
}

export function isRevenueCatExpoGoPreview(): boolean {
  return (Platform.OS === "ios" || Platform.OS === "android") && isExpoGoRuntime();
}

export function isRevenueCatNativeAvailable(): boolean {
  return (Platform.OS === "ios" || Platform.OS === "android") && !isRevenueCatExpoGoPreview();
}

function getRevenueCatApiKey(): string {
  if (__DEV__) {
    const testApiKey = process.env.EXPO_PUBLIC_REVENUECAT_TEST_API_KEY?.trim();
    if (!testApiKey) {
      throw new RevenueCatConfigurationError(
        "RevenueCat Test Store key is missing. Set EXPO_PUBLIC_REVENUECAT_TEST_API_KEY for development.",
      );
    }

    return testApiKey;
  }

  const rawKey =
    Platform.OS === "ios"
      ? process.env.EXPO_PUBLIC_REVENUECAT_IOS_API_KEY
      : Platform.OS === "android"
      ? process.env.EXPO_PUBLIC_REVENUECAT_ANDROID_API_KEY
      : undefined;

  const apiKey = rawKey?.trim();
  if (!apiKey) {
    throw new RevenueCatConfigurationError(
      "RevenueCat native SDK key is missing. Set EXPO_PUBLIC_REVENUECAT_IOS_API_KEY or EXPO_PUBLIC_REVENUECAT_ANDROID_API_KEY.",
    );
  }

  return apiKey;
}

export function isRevenueCatEntitled(customerInfo: CustomerInfo | null): boolean {
  if (!customerInfo) {
    return false;
  }

  return Boolean(customerInfo.entitlements.active[REVENUECAT_ENTITLEMENT_ID]?.isActive);
}

export function getRevenueCatEntitlement(customerInfo: CustomerInfo | null) {
  return customerInfo?.entitlements.active[REVENUECAT_ENTITLEMENT_ID] ?? null;
}

export async function configureRevenueCatForUser(appUserId: string): Promise<CustomerInfo | null> {
  if (!isRevenueCatNativeAvailable()) {
    return null;
  }

  if (!appUserId.trim()) {
    throw new RevenueCatConfigurationError("RevenueCat app user id is required.");
  }

  if (!isConfigured) {
    if (!configurePromise) {
      configurePromise = Promise.resolve()
        .then(async () => {
          if (__DEV__) {
            await Purchases.setLogLevel(LOG_LEVEL.DEBUG).catch(() => undefined);
          }

          Purchases.configure({
            apiKey: getRevenueCatApiKey(),
            appUserID: appUserId,
          });
          isConfigured = true;
          currentAppUserId = appUserId;
        })
        .catch((error) => {
          configurePromise = null;
          isConfigured = false;
          currentAppUserId = null;
          throw error;
        });
    }

    await configurePromise;
    return Purchases.getCustomerInfo();
  }

  if (currentAppUserId !== appUserId) {
    const result = await Purchases.logIn(appUserId);
    currentAppUserId = appUserId;
    return result.customerInfo;
  }

  const sdkAppUserId = await Purchases.getAppUserID().catch(() => currentAppUserId);
  if (sdkAppUserId !== appUserId) {
    const result = await Purchases.logIn(appUserId);
    currentAppUserId = appUserId;
    return result.customerInfo;
  }

  return Purchases.getCustomerInfo();
}

export function setRevenueCatCustomerInfoListener(listener: CustomerInfoUpdateListener): void {
  if (!isRevenueCatNativeAvailable() || !isConfigured) {
    return;
  }

  if (customerInfoListener) {
    Purchases.removeCustomerInfoUpdateListener(customerInfoListener);
  }

  customerInfoListener = listener;
  Purchases.addCustomerInfoUpdateListener(customerInfoListener);
}

export function clearRevenueCatCustomerInfoListener(): void {
  if (!customerInfoListener || !isRevenueCatNativeAvailable() || !isConfigured) {
    customerInfoListener = null;
    return;
  }

  Purchases.removeCustomerInfoUpdateListener(customerInfoListener);
  customerInfoListener = null;
}

export async function getRevenueCatCustomerInfo(): Promise<CustomerInfo | null> {
  if (!isRevenueCatNativeAvailable() || !isConfigured) {
    return null;
  }

  return Purchases.getCustomerInfo();
}

export async function getRevenueCatCurrentOffering(): Promise<PurchasesOffering | null> {
  if (!isRevenueCatNativeAvailable() || !isConfigured) {
    return null;
  }

  const offerings = await Purchases.getOfferings();
  return offerings.current ?? offerings.all[REVENUECAT_DEFAULT_OFFERING_ID] ?? null;
}

export function getRevenueCatPackageForProductId(
  offering: PurchasesOffering | null,
  productId: PremiumProductId,
): PurchasesPackage | null {
  if (!offering) {
    return null;
  }

  const matchingProduct = offering.availablePackages.find(
    (item) => item.product.identifier === productId,
  );
  if (matchingProduct) {
    return matchingProduct;
  }

  if (productId === "premium_monthly") {
    return offering.monthly;
  }
  if (productId === "premium_annual") {
    return offering.annual;
  }
  return offering.lifetime;
}

export async function purchaseRevenueCatPackage(
  packageToPurchase: PurchasesPackage,
): Promise<CustomerInfo> {
  const result = await Purchases.purchasePackage(packageToPurchase);
  return result.customerInfo;
}

export async function restoreRevenueCatPurchases(): Promise<CustomerInfo | null> {
  if (!isRevenueCatNativeAvailable() || !isConfigured) {
    return null;
  }

  return Purchases.restorePurchases();
}

export async function logOutRevenueCat(): Promise<void> {
  clearRevenueCatCustomerInfoListener();

  if (!isRevenueCatNativeAvailable() || !isConfigured) {
    currentAppUserId = null;
    return;
  }

  await Purchases.logOut().catch(() => undefined);
  currentAppUserId = null;
}

export async function openRevenueCatManagementUrl(customerInfo: CustomerInfo | null): Promise<boolean> {
  const managementURL = customerInfo?.managementURL;
  if (!managementURL) {
    return false;
  }

  const canOpen = await Linking.canOpenURL(managementURL);
  if (!canOpen) {
    return false;
  }

  await Linking.openURL(managementURL);
  return true;
}

export function isRevenueCatPurchaseCancelled(error: unknown): boolean {
  const purchasesError = error as Partial<PurchasesError>;
  return (
    purchasesError.userCancelled === true ||
    purchasesError.code === Purchases.PURCHASES_ERROR_CODE.PURCHASE_CANCELLED_ERROR
  );
}

export function getRevenueCatErrorMessage(error: unknown): string {
  if (error instanceof Error && error.message.trim()) {
    return error.message;
  }

  const purchasesError = error as Partial<PurchasesError>;
  if (typeof purchasesError.message === "string" && purchasesError.message.trim()) {
    return purchasesError.message;
  }

  return "RevenueCat purchase failed. Please try again.";
}
