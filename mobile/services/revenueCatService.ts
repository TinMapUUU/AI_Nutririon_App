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

import {
  findPremiumEntitlement,
  resolvePremiumProductId,
  type PremiumProductId,
} from "@/lib/payments";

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
let currentAppUserId: string | null = null;
let customerInfoListener: CustomerInfoUpdateListener | null = null;
let identityTransitionQueue: Promise<void> = Promise.resolve();

function runSerializedIdentityTransition<T>(transition: () => Promise<T>): Promise<T> {
  const result = identityTransitionQueue.then(transition, transition);
  identityTransitionQueue = result.then(
    () => undefined,
    () => undefined,
  );
  return result;
}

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
  return Boolean(getRevenueCatEntitlement(customerInfo)?.isActive);
}

export function getRevenueCatEntitlement(customerInfo: CustomerInfo | null) {
  if (!customerInfo) {
    return null;
  }

  return findPremiumEntitlement(
    customerInfo.entitlements.active,
    REVENUECAT_ENTITLEMENT_ID,
  );
}

export async function configureRevenueCatForUser(appUserId: string): Promise<CustomerInfo | null> {
  if (!isRevenueCatNativeAvailable()) {
    return null;
  }

  if (!appUserId.trim()) {
    throw new RevenueCatConfigurationError("RevenueCat app user id is required.");
  }

  const normalizedAppUserId = appUserId.trim();
  return runSerializedIdentityTransition(async () => {
    if (!isConfigured) {
      try {
        if (__DEV__) {
          await Purchases.setLogLevel(LOG_LEVEL.DEBUG).catch(() => undefined);
        }

        Purchases.configure({
          apiKey: getRevenueCatApiKey(),
          appUserID: normalizedAppUserId,
        });
        isConfigured = true;
      } catch (error) {
        isConfigured = false;
        currentAppUserId = null;
        throw error;
      }
    }

    const sdkAppUserId = await Purchases.getAppUserID();
    if (sdkAppUserId !== normalizedAppUserId) {
      const result = await Purchases.logIn(normalizedAppUserId);
      const verifiedAppUserId = await Purchases.getAppUserID();
      if (verifiedAppUserId !== normalizedAppUserId) {
        throw new RevenueCatConfigurationError(
          "RevenueCat identity verification failed.",
        );
      }
      currentAppUserId = normalizedAppUserId;
      return result.customerInfo;
    }

    currentAppUserId = normalizedAppUserId;
    return Purchases.getCustomerInfo();
  });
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

  return runSerializedIdentityTransition(() => Purchases.getCustomerInfo());
}

export async function getRevenueCatAppUserId(): Promise<string | null> {
  if (!isRevenueCatNativeAvailable() || !isConfigured) {
    return null;
  }

  return runSerializedIdentityTransition(() => Purchases.getAppUserID());
}

export async function getRevenueCatCurrentOffering(): Promise<PurchasesOffering | null> {
  if (!isRevenueCatNativeAvailable() || !isConfigured) {
    return null;
  }

  return runSerializedIdentityTransition(async () => {
    const offerings = await Purchases.getOfferings();
    return (
      offerings.current ??
      offerings.all[REVENUECAT_DEFAULT_OFFERING_ID] ??
      null
    );
  });
}

export function getRevenueCatPackageForProductId(
  offering: PurchasesOffering | null,
  productId: PremiumProductId,
): PurchasesPackage | null {
  if (!offering) {
    return null;
  }

  const matchingProduct = offering.availablePackages.find(
    (item) => resolvePremiumProductId(item.product.identifier) === productId,
  );
  return matchingProduct ?? null;
}

export async function purchaseRevenueCatPackage(
  packageToPurchase: PurchasesPackage,
): Promise<CustomerInfo> {
  return runSerializedIdentityTransition(async () => {
    const result = await Purchases.purchasePackage(packageToPurchase);
    return result.customerInfo;
  });
}

export async function restoreRevenueCatPurchases(): Promise<CustomerInfo | null> {
  if (!isRevenueCatNativeAvailable() || !isConfigured) {
    return null;
  }

  return runSerializedIdentityTransition(() => Purchases.restorePurchases());
}

export async function logOutRevenueCat(): Promise<void> {
  clearRevenueCatCustomerInfoListener();

  if (!isRevenueCatNativeAvailable()) {
    currentAppUserId = null;
    return;
  }

  await runSerializedIdentityTransition(async () => {
    if (!isConfigured || !currentAppUserId) {
      return;
    }
    await Purchases.logOut();
    currentAppUserId = null;
  });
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
  void error;
  return "Subscription service is temporarily unavailable. Please try again.";
}
