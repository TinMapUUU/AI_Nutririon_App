import { create } from "zustand";
import type { CustomerInfo, PurchasesOffering } from "react-native-purchases";

import { getEntitlement, getApiErrorMessage, syncRevenueCatEntitlement } from "@/lib/api";
import type { PremiumProductId } from "@/lib/payments";
import type { Subscription } from "@/types/api";
import {
  clearRevenueCatCustomerInfoListener,
  configureRevenueCatForUser,
  getRevenueCatCurrentOffering,
  getRevenueCatCustomerInfo,
  getRevenueCatEntitlement,
  getRevenueCatErrorMessage,
  getRevenueCatPackageForProductId,
  isRevenueCatEntitled,
  isRevenueCatNativeAvailable,
  isRevenueCatPurchaseCancelled,
  logOutRevenueCat,
  openRevenueCatManagementUrl,
  purchaseRevenueCatPackage,
  restoreRevenueCatPurchases,
  setRevenueCatCustomerInfoListener,
} from "@/services/revenueCatService";

type SubscriptionState = {
  appUserId: string | null;
  backendEntitled: boolean;
  backendSubscription: Subscription | null;
  customerInfo: CustomerInfo | null;
  currentOffering: PurchasesOffering | null;
  error: string | null;
  expirationDate: string | null;
  isInitialized: boolean;
  isLoading: boolean;
  isNativeAvailable: boolean;
  isPremium: boolean;
  managementURL: string | null;
  willRenew: boolean;
  clearError: () => void;
  initializeSubscription: (appUserId: string) => Promise<void>;
  loadOfferings: () => Promise<PurchasesOffering | null>;
  openManageSubscription: () => Promise<boolean>;
  purchaseProduct: (productId: PremiumProductId) => Promise<boolean>;
  refreshCustomerInfo: () => Promise<void>;
  resetSubscription: () => Promise<void>;
  restorePurchases: () => Promise<boolean>;
};

type CustomerInfoSnapshot = {
  customerInfo: CustomerInfo | null;
  expirationDate: string | null;
  isPremium: boolean;
  managementURL: string | null;
  willRenew: boolean;
};

function getCustomerInfoSnapshot(customerInfo: CustomerInfo | null): CustomerInfoSnapshot {
  const entitlement = getRevenueCatEntitlement(customerInfo);
  return {
    customerInfo,
    expirationDate: entitlement?.expirationDate ?? customerInfo?.latestExpirationDate ?? null,
    isPremium: isRevenueCatEntitled(customerInfo),
    managementURL: customerInfo?.managementURL ?? null,
    willRenew: entitlement?.willRenew ?? false,
  };
}

async function fetchBackendEntitlement() {
  return getEntitlement();
}

export const useSubscriptionStore = create<SubscriptionState>((set, get) => ({
  appUserId: null,
  backendEntitled: false,
  backendSubscription: null,
  customerInfo: null,
  currentOffering: null,
  error: null,
  expirationDate: null,
  isInitialized: false,
  isLoading: false,
  isNativeAvailable: isRevenueCatNativeAvailable(),
  isPremium: false,
  managementURL: null,
  willRenew: false,

  clearError: () => set({ error: null }),

  initializeSubscription: async (appUserId) => {
    const trimmedAppUserId = appUserId.trim();
    if (!trimmedAppUserId) {
      set({ error: "RevenueCat app user id is required." });
      return;
    }

    const state = get();
    const nativeAvailable = isRevenueCatNativeAvailable();
    if (
      state.isInitialized &&
      state.appUserId === trimmedAppUserId &&
      state.isNativeAvailable === nativeAvailable
    ) {
      return;
    }

    set({
      appUserId: trimmedAppUserId,
      error: null,
      isLoading: true,
      isNativeAvailable: nativeAvailable,
    });

    try {
      let customerInfo: CustomerInfo | null = null;

      if (nativeAvailable) {
        customerInfo = await configureRevenueCatForUser(trimmedAppUserId);
        setRevenueCatCustomerInfoListener((nextCustomerInfo) => {
          const snapshot = getCustomerInfoSnapshot(nextCustomerInfo);
          set((currentState) => ({
            ...snapshot,
            isPremium: snapshot.isPremium || currentState.backendEntitled,
          }));
        });

        const offering = await getRevenueCatCurrentOffering();
        set({ currentOffering: offering });
      }

      const backendEntitlement = await fetchBackendEntitlement();
      const snapshot = getCustomerInfoSnapshot(customerInfo);
      set({
        ...snapshot,
        backendEntitled: backendEntitlement.entitled,
        backendSubscription: backendEntitlement.subscription,
        isInitialized: true,
        isLoading: false,
        isPremium: snapshot.isPremium || backendEntitlement.entitled,
      });
    } catch (error) {
      set({
        error: getRevenueCatErrorMessage(error),
        isInitialized: true,
        isLoading: false,
      });
    }
  },

  refreshCustomerInfo: async () => {
    const { appUserId } = get();
    if (!appUserId) {
      return;
    }

    set({ error: null, isLoading: true });

    try {
      const customerInfo = isRevenueCatNativeAvailable()
        ? await getRevenueCatCustomerInfo()
        : null;
      const backendEntitlement = await fetchBackendEntitlement();
      const snapshot = getCustomerInfoSnapshot(customerInfo);
      set({
        ...snapshot,
        backendEntitled: backendEntitlement.entitled,
        backendSubscription: backendEntitlement.subscription,
        isLoading: false,
        isPremium: snapshot.isPremium || backendEntitlement.entitled,
      });
    } catch (error) {
      set({ error: getApiErrorMessage(error), isLoading: false });
    }
  },

  loadOfferings: async () => {
    if (!isRevenueCatNativeAvailable()) {
      return null;
    }

    set({ error: null, isLoading: true });

    try {
      const offering = await getRevenueCatCurrentOffering();
      set({ currentOffering: offering, isLoading: false });
      return offering;
    } catch (error) {
      set({ error: getRevenueCatErrorMessage(error), isLoading: false });
      return null;
    }
  },

  purchaseProduct: async (productId) => {
    const { appUserId } = get();
    if (!appUserId || !isRevenueCatNativeAvailable()) {
      set({ error: "Native purchases require an EAS Development Build or production build." });
      return false;
    }

    set({ error: null, isLoading: true });

    try {
      const offering = get().currentOffering ?? (await get().loadOfferings());
      const packageToPurchase = getRevenueCatPackageForProductId(offering, productId);
      if (!packageToPurchase) {
        throw new Error("RevenueCat offering does not include this product.");
      }

      set({ isLoading: true });
      const customerInfo = await purchaseRevenueCatPackage(packageToPurchase);
      const backendEntitlement = await syncRevenueCatEntitlement(appUserId);
      const snapshot = getCustomerInfoSnapshot(customerInfo);
      set({
        ...snapshot,
        backendEntitled: backendEntitlement.entitled,
        backendSubscription: backendEntitlement.subscription,
        isLoading: false,
        isPremium: snapshot.isPremium || backendEntitlement.entitled,
      });
      return snapshot.isPremium || backendEntitlement.entitled;
    } catch (error) {
      set({
        error: isRevenueCatPurchaseCancelled(error) ? null : getRevenueCatErrorMessage(error),
        isLoading: false,
      });
      return false;
    }
  },

  restorePurchases: async () => {
    const { appUserId } = get();
    if (!appUserId || !isRevenueCatNativeAvailable()) {
      set({ error: "Restore requires an EAS Development Build or production build." });
      return false;
    }

    set({ error: null, isLoading: true });

    try {
      const customerInfo = await restoreRevenueCatPurchases();
      const backendEntitlement = await syncRevenueCatEntitlement(appUserId);
      const snapshot = getCustomerInfoSnapshot(customerInfo);
      const restored = snapshot.isPremium || backendEntitlement.entitled;
      set({
        ...snapshot,
        backendEntitled: backendEntitlement.entitled,
        backendSubscription: backendEntitlement.subscription,
        isLoading: false,
        isPremium: restored,
      });
      return restored;
    } catch (error) {
      set({ error: getRevenueCatErrorMessage(error), isLoading: false });
      return false;
    }
  },

  openManageSubscription: async () => {
    const opened = await openRevenueCatManagementUrl(get().customerInfo);
    if (!opened) {
      set({ error: "Subscription management URL is not available yet." });
    }
    return opened;
  },

  resetSubscription: async () => {
    clearRevenueCatCustomerInfoListener();
    await logOutRevenueCat();
    set({
      appUserId: null,
      backendEntitled: false,
      backendSubscription: null,
      customerInfo: null,
      currentOffering: null,
      error: null,
      expirationDate: null,
      isInitialized: false,
      isLoading: false,
      isNativeAvailable: isRevenueCatNativeAvailable(),
      isPremium: false,
      managementURL: null,
      willRenew: false,
    });
  },
}));
