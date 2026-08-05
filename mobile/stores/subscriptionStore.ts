import { create } from "zustand";
import type { CustomerInfo, PurchasesOffering } from "react-native-purchases";

import { getEntitlement, syncRevenueCatEntitlement } from "@/lib/api";
import {
  getPremiumPlanKey,
  isBackendPremiumProductAligned,
  resolvePremiumProductId,
  type PremiumPlanKey,
  type PremiumProductId,
} from "@/lib/payments";
import { getSubscriptionPurchaseState } from "@/lib/subscriptionPurchasePolicy";
import type { EntitlementResponse, Subscription } from "@/types/api";
import {
  clearRevenueCatCustomerInfoListener,
  configureRevenueCatForUser,
  getRevenueCatAppUserId,
  getRevenueCatCurrentOffering,
  getRevenueCatCustomerInfo,
  getRevenueCatEntitlement,
  getRevenueCatErrorMessage,
  getRevenueCatPackageForProductId,
  isRevenueCatNativeAvailable,
  isRevenueCatPurchaseCancelled,
  logOutRevenueCat,
  openRevenueCatManagementUrl,
  purchaseRevenueCatPackage,
  restoreRevenueCatPurchases,
  setRevenueCatCustomerInfoListener,
} from "@/services/revenueCatService";

const BACKEND_SYNC_RETRY_DELAYS_MS = [0, 2_000, 8_000, 30_000] as const;
const GENERIC_SUBSCRIPTION_ERROR =
  "Subscription service is temporarily unavailable. Please try again.";

type SubscriptionState = {
  appUserId: string | null;
  backendSyncPending: boolean;
  backendEntitled: boolean;
  backendSubscription: Subscription | null;
  currentPlanKey: PremiumPlanKey | null;
  currentPlanProductId: PremiumProductId | null;
  customerInfo: CustomerInfo | null;
  currentOffering: PurchasesOffering | null;
  error: string | null;
  expirationDate: string | null;
  hasActiveEntitlement: boolean;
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
  purchaseProduct: (productId: PremiumProductId) => Promise<PurchaseOutcome>;
  refreshCustomerInfo: () => Promise<void>;
  retryBackendSync: () => Promise<boolean>;
  resetSubscription: () => Promise<void>;
  restorePurchases: () => Promise<boolean>;
};

export type PurchaseOutcome =
  | "already_owned"
  | "blocked_active_subscription"
  | "blocked_unknown_state"
  | "cancelled"
  | "failed"
  | "purchased"
  | "sync_pending";

type CustomerInfoSnapshot = {
  customerInfo: CustomerInfo | null;
  currentPlanKey: PremiumPlanKey | null;
  currentPlanProductId: PremiumProductId | null;
  expirationDate: string | null;
  hasActiveEntitlement: boolean;
  isPremium: boolean;
  managementURL: string | null;
  willRenew: boolean;
};

type BackendEntitlementSnapshot = {
  entitled: boolean;
  hasActiveEntitlement: boolean;
  planKey: PremiumPlanKey | null;
  productId: PremiumProductId | null;
  subscription: Subscription | null;
};

type InitializationInFlight = {
  appUserId: string;
  generation: number;
  promise: Promise<void>;
};

function getCustomerInfoSnapshot(
  customerInfo: CustomerInfo | null,
): CustomerInfoSnapshot {
  const entitlement = getRevenueCatEntitlement(customerInfo);
  const currentPlanProductId =
    entitlement?.isActive === true
      ? resolvePremiumProductId(entitlement.productIdentifier)
      : null;

  return {
    customerInfo,
    currentPlanKey: getPremiumPlanKey(currentPlanProductId),
    currentPlanProductId,
    expirationDate:
      entitlement?.expirationDate ?? customerInfo?.latestExpirationDate ?? null,
    hasActiveEntitlement: Boolean(entitlement?.isActive),
    isPremium: Boolean(entitlement?.isActive && currentPlanProductId),
    managementURL: customerInfo?.managementURL ?? null,
    willRenew: entitlement?.willRenew ?? false,
  };
}

function getBackendEntitlementSnapshot(
  response: EntitlementResponse,
): BackendEntitlementSnapshot {
  const productId = response.entitled
    ? resolvePremiumProductId(response.subscription?.product_id)
    : null;
  const entitled = Boolean(response.entitled && response.subscription && productId);
  const invalidActiveSubscription = response.entitled && !entitled;

  return {
    entitled,
    hasActiveEntitlement: response.entitled,
    planKey: getPremiumPlanKey(productId),
    productId,
    subscription: invalidActiveSubscription ? null : response.subscription,
  };
}

function isBackendPlanAligned(
  customerSnapshot: CustomerInfoSnapshot,
  backendSnapshot: BackendEntitlementSnapshot,
): boolean {
  if (!backendSnapshot.entitled) {
    return false;
  }
  return isBackendPremiumProductAligned(
    customerSnapshot.currentPlanProductId,
    backendSnapshot.productId,
  );
}

async function fetchBackendEntitlement(): Promise<EntitlementResponse> {
  return getEntitlement();
}

function getSafeErrorMessage(error: unknown): string {
  return getRevenueCatErrorMessage(error) || GENERIC_SUBSCRIPTION_ERROR;
}

function getDiagnosticError(error: unknown): Record<string, unknown> {
  const record =
    error && typeof error === "object" ? (error as Record<string, unknown>) : {};
  return {
    code: record.code,
    message:
      error instanceof Error
        ? error.message
        : typeof record.message === "string"
          ? record.message
          : undefined,
    underlying_error:
      typeof record.underlyingErrorMessage === "string"
        ? record.underlyingErrorMessage
        : undefined,
    user_cancelled: record.userCancelled,
  };
}

function logSubscriptionEvent(
  event: string,
  details: Record<string, unknown> = {},
): void {
  if (__DEV__) {
    console.debug(`[Subscription] ${event}`, details);
  }
}

function logSubscriptionError(
  event: string,
  error: unknown,
  details: Record<string, unknown> = {},
): void {
  if (__DEV__) {
    console.error(`[Subscription] ${event}`, {
      ...details,
      ...getDiagnosticError(error),
    });
  }
}

function getAppUserIdLogSuffix(appUserId: string | null): string | null {
  return appUserId ? appUserId.slice(-6) : null;
}

export const useSubscriptionStore = create<SubscriptionState>((set, get) => {
  let lifecycleGeneration = 0;
  let initializationInFlight: InitializationInFlight | null = null;
  let backendSyncRunToken = 0;
  let backendSyncTimer: ReturnType<typeof setTimeout> | null = null;

  function isCurrentOperation(generation: number, appUserId: string): boolean {
    return (
      lifecycleGeneration === generation && get().appUserId === appUserId
    );
  }

  function cancelBackendSyncRetries(): void {
    backendSyncRunToken += 1;
    if (backendSyncTimer) {
      clearTimeout(backendSyncTimer);
      backendSyncTimer = null;
    }
  }

  function getBackendSnapshotFromState(): BackendEntitlementSnapshot {
    const state = get();
    const productId = state.backendEntitled
      ? resolvePremiumProductId(state.backendSubscription?.product_id)
      : null;
    return {
      entitled: Boolean(state.backendEntitled && productId),
      hasActiveEntitlement: state.backendEntitled,
      planKey: getPremiumPlanKey(productId),
      productId,
      subscription: state.backendSubscription,
    };
  }

  function applyCustomerInfoFromListener(
    customerInfo: CustomerInfo,
    generation: number,
    appUserId: string,
  ): void {
    if (!isCurrentOperation(generation, appUserId)) {
      return;
    }

    const customerSnapshot = getCustomerInfoSnapshot(customerInfo);
    const backendSnapshot = getBackendSnapshotFromState();
    const currentPlanProductId =
      customerSnapshot.currentPlanProductId ?? backendSnapshot.productId;
    const backendSyncPending =
      customerSnapshot.isPremium &&
      !isBackendPlanAligned(customerSnapshot, backendSnapshot);

    set({
      ...customerSnapshot,
      backendSyncPending,
      currentPlanKey: getPremiumPlanKey(currentPlanProductId),
      currentPlanProductId,
      isPremium: customerSnapshot.isPremium || backendSnapshot.entitled,
    });

    if (backendSyncPending) {
      void get().retryBackendSync();
    }
  }

  async function performBackendSyncAttempt(
    appUserId: string,
    generation: number,
    runToken: number,
    attemptIndex: number,
  ): Promise<boolean> {
    if (
      runToken !== backendSyncRunToken ||
      !isCurrentOperation(generation, appUserId)
    ) {
      return false;
    }

    logSubscriptionEvent("backend_sync_started", {
      app_user_id_suffix: getAppUserIdLogSuffix(appUserId),
      attempt: attemptIndex + 1,
    });

    try {
      const response = await syncRevenueCatEntitlement(appUserId);
      if (
        runToken !== backendSyncRunToken ||
        !isCurrentOperation(generation, appUserId)
      ) {
        return false;
      }

      const backendSnapshot = getBackendEntitlementSnapshot(response);
      const customerSnapshot = getCustomerInfoSnapshot(get().customerInfo);
      const backendPlanAligned = isBackendPlanAligned(
        customerSnapshot,
        backendSnapshot,
      );
      if (!backendPlanAligned) {
        set((state) => {
          const latestCustomerSnapshot = getCustomerInfoSnapshot(
            state.customerInfo,
          );
          const currentPlanProductId =
            latestCustomerSnapshot.currentPlanProductId ??
            backendSnapshot.productId;
          return {
            backendEntitled: backendSnapshot.entitled,
            backendSubscription: backendSnapshot.subscription,
            backendSyncPending: true,
            currentPlanKey: getPremiumPlanKey(currentPlanProductId),
            currentPlanProductId,
            isPremium:
              latestCustomerSnapshot.isPremium || backendSnapshot.entitled,
          };
        });
        logSubscriptionEvent("backend_sync_rejected", {
          app_user_id_suffix: getAppUserIdLogSuffix(appUserId),
          attempt: attemptIndex + 1,
          entitled: response.entitled,
          expected_product: customerSnapshot.currentPlanProductId,
          mapped_product: backendSnapshot.productId,
          product_identifier_mapped: Boolean(backendSnapshot.productId),
        });
        return false;
      }

      const currentPlanProductId =
        customerSnapshot.currentPlanProductId ?? backendSnapshot.productId;
      set({
        backendEntitled: true,
        backendSubscription: backendSnapshot.subscription,
        backendSyncPending: false,
        currentPlanKey: getPremiumPlanKey(currentPlanProductId),
        currentPlanProductId,
        error: null,
        isPremium: true,
      });
      logSubscriptionEvent("backend_sync_completed", {
        app_user_id_suffix: getAppUserIdLogSuffix(appUserId),
        attempt: attemptIndex + 1,
      });
      return true;
    } catch (error) {
      if (
        runToken === backendSyncRunToken &&
        isCurrentOperation(generation, appUserId)
      ) {
        set({ backendSyncPending: true });
      }
      logSubscriptionError("backend_sync_failed", error, {
        app_user_id_suffix: getAppUserIdLogSuffix(appUserId),
        attempt: attemptIndex + 1,
      });
      return false;
    }
  }

  function scheduleBackendSyncAttempt(
    appUserId: string,
    generation: number,
    runToken: number,
    startedAt: number,
    attemptIndex: number,
  ): void {
    if (
      attemptIndex >= BACKEND_SYNC_RETRY_DELAYS_MS.length ||
      runToken !== backendSyncRunToken ||
      !isCurrentOperation(generation, appUserId)
    ) {
      return;
    }

    const targetDelay = BACKEND_SYNC_RETRY_DELAYS_MS[attemptIndex] ?? 0;
    const elapsed = Date.now() - startedAt;
    backendSyncTimer = setTimeout(() => {
      backendSyncTimer = null;
      void performBackendSyncAttempt(
        appUserId,
        generation,
        runToken,
        attemptIndex,
      ).then((synced) => {
        if (
          synced ||
          runToken !== backendSyncRunToken ||
          !isCurrentOperation(generation, appUserId)
        ) {
          return;
        }
        scheduleBackendSyncAttempt(
          appUserId,
          generation,
          runToken,
          startedAt,
          attemptIndex + 1,
        );
      });
    }, Math.max(0, targetDelay - elapsed));
  }

  async function startBackendSync(): Promise<boolean> {
    const { appUserId, customerInfo } = get();
    const customerSnapshot = getCustomerInfoSnapshot(customerInfo);
    if (!appUserId || !customerSnapshot.isPremium) {
      return false;
    }

    cancelBackendSyncRetries();
    const generation = lifecycleGeneration;
    const runToken = backendSyncRunToken;
    const startedAt = Date.now();
    set({ backendSyncPending: true, error: null });

    const synced = await performBackendSyncAttempt(
      appUserId,
      generation,
      runToken,
      0,
    );
    if (
      !synced &&
      runToken === backendSyncRunToken &&
      isCurrentOperation(generation, appUserId)
    ) {
      scheduleBackendSyncAttempt(
        appUserId,
        generation,
        runToken,
        startedAt,
        1,
      );
    }
    return synced;
  }

  return {
    appUserId: null,
    backendSyncPending: false,
    backendEntitled: false,
    backendSubscription: null,
    currentPlanKey: null,
    currentPlanProductId: null,
    customerInfo: null,
    currentOffering: null,
    error: null,
    expirationDate: null,
    hasActiveEntitlement: false,
    isInitialized: false,
    isLoading: false,
    isNativeAvailable: isRevenueCatNativeAvailable(),
    isPremium: false,
    managementURL: null,
    willRenew: false,

    clearError: () => set({ error: null }),

    initializeSubscription: async (rawAppUserId) => {
      const appUserId = rawAppUserId.trim();
      if (!appUserId) {
        set({ error: GENERIC_SUBSCRIPTION_ERROR });
        return;
      }

      if (
        initializationInFlight?.appUserId === appUserId &&
        initializationInFlight.generation === lifecycleGeneration
      ) {
        return initializationInFlight.promise;
      }

      const previousState = get();
      const nativeReinitializationRequired =
        isRevenueCatNativeAvailable() && !previousState.customerInfo;
      if (
        previousState.isInitialized &&
        previousState.appUserId === appUserId &&
        !nativeReinitializationRequired
      ) {
        if (previousState.backendSyncPending) {
          void startBackendSync();
        }
        return;
      }

      const userChanged = previousState.appUserId !== appUserId;
      if (userChanged) {
        lifecycleGeneration += 1;
        cancelBackendSyncRetries();
        clearRevenueCatCustomerInfoListener();
        set({
          appUserId,
          backendSyncPending: false,
          backendEntitled: false,
          backendSubscription: null,
          currentPlanKey: null,
          currentPlanProductId: null,
          customerInfo: null,
          currentOffering: null,
          error: null,
          expirationDate: null,
          hasActiveEntitlement: false,
          isInitialized: false,
          isLoading: true,
          isNativeAvailable: isRevenueCatNativeAvailable(),
          isPremium: false,
          managementURL: null,
          willRenew: false,
        });
      } else {
        set({
          error: null,
          isLoading: true,
          isNativeAvailable: isRevenueCatNativeAvailable(),
        });
      }

      const generation = lifecycleGeneration;
      const nativeAvailable = isRevenueCatNativeAvailable();
      const initializationPromise = (async () => {
        const revenueCatPromise = nativeAvailable
          ? (async () => {
              const customerInfo = await configureRevenueCatForUser(appUserId);
              let offering: PurchasesOffering | null = null;
              try {
                offering = await getRevenueCatCurrentOffering();
              } catch (error) {
                logSubscriptionError("offering_load_failed", error);
              }
              return { customerInfo, offering };
            })()
          : Promise.resolve({
              customerInfo: null as CustomerInfo | null,
              offering: null as PurchasesOffering | null,
            });

        const [revenueCatResult, backendResult] = await Promise.allSettled([
          revenueCatPromise,
          fetchBackendEntitlement(),
        ]);
        if (!isCurrentOperation(generation, appUserId)) {
          return;
        }

        if (revenueCatResult.status === "rejected") {
          logSubscriptionError(
            "revenuecat_initialization_failed",
            revenueCatResult.reason,
            { app_user_id_suffix: getAppUserIdLogSuffix(appUserId) },
          );
        }
        if (backendResult.status === "rejected") {
          logSubscriptionError(
            "backend_entitlement_fetch_failed",
            backendResult.reason,
            { app_user_id_suffix: getAppUserIdLogSuffix(appUserId) },
          );
        }

        const customerSnapshot =
          revenueCatResult.status === "fulfilled"
            ? getCustomerInfoSnapshot(revenueCatResult.value.customerInfo)
            : getCustomerInfoSnapshot(null);
        const backendSnapshot =
          backendResult.status === "fulfilled"
            ? getBackendEntitlementSnapshot(backendResult.value)
            : {
                entitled: false,
                hasActiveEntitlement: false,
                planKey: null,
                productId: null,
                subscription: null,
              };
        const currentPlanProductId =
          customerSnapshot.currentPlanProductId ?? backendSnapshot.productId;
        const backendSyncPending =
          customerSnapshot.isPremium &&
          !isBackendPlanAligned(customerSnapshot, backendSnapshot);
        const activePlanUnknown =
          (customerSnapshot.hasActiveEntitlement && !customerSnapshot.isPremium) ||
          (backendSnapshot.hasActiveEntitlement && !backendSnapshot.entitled);
        const inactiveStateMissingEvidence =
          !customerSnapshot.hasActiveEntitlement &&
          !backendSnapshot.hasActiveEntitlement &&
          (backendResult.status === "rejected" ||
            (nativeAvailable && revenueCatResult.status === "rejected"));
        const subscriptionStateUnknown =
          activePlanUnknown || inactiveStateMissingEvidence;
        const verificationError =
          revenueCatResult.status === "rejected"
            ? revenueCatResult.reason
            : backendResult.status === "rejected"
              ? backendResult.reason
              : GENERIC_SUBSCRIPTION_ERROR;

        set({
          ...customerSnapshot,
          appUserId,
          backendEntitled: backendSnapshot.entitled,
          backendSubscription: backendSnapshot.subscription,
          backendSyncPending,
          currentOffering:
            revenueCatResult.status === "fulfilled"
              ? revenueCatResult.value.offering
              : null,
          currentPlanKey: getPremiumPlanKey(currentPlanProductId),
          currentPlanProductId,
          error: subscriptionStateUnknown
            ? getSafeErrorMessage(verificationError)
            : null,
          isInitialized: true,
          isLoading: false,
          isNativeAvailable: nativeAvailable,
          isPremium: customerSnapshot.isPremium || backendSnapshot.entitled,
        });

        if (nativeAvailable && revenueCatResult.status === "fulfilled") {
          setRevenueCatCustomerInfoListener((nextCustomerInfo) => {
            applyCustomerInfoFromListener(
              nextCustomerInfo,
              generation,
              appUserId,
            );
          });
        }

        logSubscriptionEvent("hydration_completed", {
          app_user_id_suffix: getAppUserIdLogSuffix(
            await getRevenueCatAppUserId().catch(() => null),
          ),
          backend_entitled: backendSnapshot.entitled,
          backend_sync_pending: backendSyncPending,
          current_plan: currentPlanProductId,
          revenuecat_entitled: customerSnapshot.isPremium,
        });

        if (backendSyncPending) {
          void startBackendSync();
        }
      })();

      initializationInFlight = {
        appUserId,
        generation,
        promise: initializationPromise,
      };
      try {
        await initializationPromise;
      } finally {
        if (initializationInFlight?.promise === initializationPromise) {
          initializationInFlight = null;
        }
      }
    },

    refreshCustomerInfo: async () => {
      const stateBeforeRefresh = get();
      const appUserId = stateBeforeRefresh.appUserId;
      if (!appUserId) {
        return;
      }

      const generation = lifecycleGeneration;
      set({ error: null, isLoading: true });
      const [revenueCatResult, backendResult] = await Promise.allSettled([
        isRevenueCatNativeAvailable()
          ? getRevenueCatCustomerInfo()
          : Promise.resolve(null),
        fetchBackendEntitlement(),
      ]);
      if (!isCurrentOperation(generation, appUserId)) {
        return;
      }

      if (revenueCatResult.status === "rejected") {
        logSubscriptionError(
          "customer_info_refresh_failed",
          revenueCatResult.reason,
        );
      }
      if (backendResult.status === "rejected") {
        logSubscriptionError(
          "backend_entitlement_refresh_failed",
          backendResult.reason,
        );
      }

      const customerSnapshot =
        revenueCatResult.status === "fulfilled"
          ? getCustomerInfoSnapshot(revenueCatResult.value)
          : getCustomerInfoSnapshot(stateBeforeRefresh.customerInfo);
      const backendSnapshot =
        backendResult.status === "fulfilled"
          ? getBackendEntitlementSnapshot(backendResult.value)
          : {
              entitled: stateBeforeRefresh.backendEntitled,
              hasActiveEntitlement: stateBeforeRefresh.backendEntitled,
              planKey: getPremiumPlanKey(
                resolvePremiumProductId(
                  stateBeforeRefresh.backendSubscription?.product_id,
                ),
              ),
              productId: resolvePremiumProductId(
                stateBeforeRefresh.backendSubscription?.product_id,
              ),
              subscription: stateBeforeRefresh.backendSubscription,
            };
      const currentPlanProductId =
        customerSnapshot.currentPlanProductId ?? backendSnapshot.productId;
      const backendSyncPending =
        customerSnapshot.isPremium &&
        !isBackendPlanAligned(customerSnapshot, backendSnapshot);
      const activePlanUnknown =
        (customerSnapshot.hasActiveEntitlement && !customerSnapshot.isPremium) ||
        (backendSnapshot.hasActiveEntitlement && !backendSnapshot.entitled);
      const inactiveStateMissingEvidence =
        !customerSnapshot.hasActiveEntitlement &&
        !backendSnapshot.hasActiveEntitlement &&
        (backendResult.status === "rejected" ||
          (isRevenueCatNativeAvailable() && revenueCatResult.status === "rejected"));
      const subscriptionStateUnknown =
        activePlanUnknown || inactiveStateMissingEvidence;
      const verificationError =
        revenueCatResult.status === "rejected"
          ? revenueCatResult.reason
          : backendResult.status === "rejected"
            ? backendResult.reason
            : GENERIC_SUBSCRIPTION_ERROR;

      set({
        ...customerSnapshot,
        backendEntitled: backendSnapshot.entitled,
        backendSubscription: backendSnapshot.subscription,
        backendSyncPending,
        currentPlanKey: getPremiumPlanKey(currentPlanProductId),
        currentPlanProductId,
        error: subscriptionStateUnknown
          ? getSafeErrorMessage(verificationError)
          : null,
        isLoading: false,
        isPremium: customerSnapshot.isPremium || backendSnapshot.entitled,
      });

      if (backendSyncPending) {
        void startBackendSync();
      }
    },

    loadOfferings: async () => {
      const { appUserId } = get();
      if (!appUserId || !isRevenueCatNativeAvailable()) {
        return null;
      }

      const generation = lifecycleGeneration;
      set({ error: null, isLoading: true });
      try {
        const offering = await getRevenueCatCurrentOffering();
        if (isCurrentOperation(generation, appUserId)) {
          set({ currentOffering: offering, isLoading: false });
        }
        return offering;
      } catch (error) {
        logSubscriptionError("offering_load_failed", error);
        if (isCurrentOperation(generation, appUserId)) {
          set({ error: getSafeErrorMessage(error), isLoading: false });
        }
        return null;
      }
    },

    purchaseProduct: async (productId) => {
      const initialState = get();
      const { appUserId } = initialState;
      if (!appUserId || !isRevenueCatNativeAvailable()) {
        set({ error: GENERIC_SUBSCRIPTION_ERROR });
        return "failed";
      }

      const purchaseState = getSubscriptionPurchaseState(initialState);
      if (purchaseState === "active") {
        logSubscriptionEvent("purchase_blocked_active_subscription", {
          current_product: initialState.currentPlanProductId,
          requested_product: productId,
        });
        return initialState.currentPlanProductId === productId
          ? "already_owned"
          : "blocked_active_subscription";
      }

      if (purchaseState === "unknown") {
        logSubscriptionEvent("purchase_blocked_unknown_state", {
          initialized: initialState.isInitialized,
          loading: initialState.isLoading,
          requested_product: productId,
        });
        return "blocked_unknown_state";
      }

      const generation = lifecycleGeneration;
      set({ error: null, isLoading: true });
      const offering = get().currentOffering ?? (await get().loadOfferings());
      if (!isCurrentOperation(generation, appUserId)) {
        return "failed";
      }

      const packageToPurchase = getRevenueCatPackageForProductId(
        offering,
        productId,
      );
      if (!packageToPurchase) {
        logSubscriptionEvent("purchase_package_not_mapped", {
          requested_product: productId,
        });
        set({ error: GENERIC_SUBSCRIPTION_ERROR, isLoading: false });
        return "failed";
      }

      let existingCustomerInfo = get().customerInfo;
      try {
        existingCustomerInfo =
          (await getRevenueCatCustomerInfo()) ?? existingCustomerInfo;
      } catch (error) {
        logSubscriptionError("customer_info_before_purchase_failed", error, {
          product_identifier: packageToPurchase.product.identifier,
        });
        if (isCurrentOperation(generation, appUserId)) {
          set({ error: getSafeErrorMessage(error), isLoading: false });
        }
        return "failed";
      }

      const existingSnapshot = getCustomerInfoSnapshot(existingCustomerInfo);
      if (existingSnapshot.hasActiveEntitlement) {
        if (isCurrentOperation(generation, appUserId)) {
          set({
            ...existingSnapshot,
            error: existingSnapshot.isPremium
              ? null
              : GENERIC_SUBSCRIPTION_ERROR,
            isLoading: false,
          });
        }
        logSubscriptionEvent("purchase_blocked_active_subscription", {
          current_product: existingSnapshot.currentPlanProductId,
          requested_product: productId,
        });
        return existingSnapshot.currentPlanProductId === productId
          ? "already_owned"
          : "blocked_active_subscription";
      }

      logSubscriptionEvent("purchase_started", {
        package_identifier: packageToPurchase.identifier,
        product_identifier: packageToPurchase.product.identifier,
      });

      try {
        const customerInfo = await purchaseRevenueCatPackage(packageToPurchase);
        const customerSnapshot = getCustomerInfoSnapshot(customerInfo);
        if (!customerSnapshot.isPremium) {
          logSubscriptionEvent("purchase_entitlement_not_mapped", {
            active_entitlement_keys: Object.keys(
              customerInfo.entitlements.active,
            ),
            product_identifier:
              getRevenueCatEntitlement(customerInfo)?.productIdentifier ?? null,
          });
          if (isCurrentOperation(generation, appUserId)) {
            set({ error: GENERIC_SUBSCRIPTION_ERROR, isLoading: false });
          }
          return "failed";
        }

        if (!isCurrentOperation(generation, appUserId)) {
          return "purchased";
        }

        set({
          ...customerSnapshot,
          backendSyncPending: true,
          currentPlanKey: customerSnapshot.currentPlanKey,
          currentPlanProductId: customerSnapshot.currentPlanProductId,
          error: null,
          isLoading: false,
          isPremium: true,
        });
        logSubscriptionEvent("purchase_local_state_committed", {
          current_plan: customerSnapshot.currentPlanProductId,
        });
        void startBackendSync();
        return "purchased";
      } catch (error) {
        const cancelled = isRevenueCatPurchaseCancelled(error);
        if (!cancelled) {
          logSubscriptionError("purchase_failed", error, {
            package_identifier: packageToPurchase.identifier,
            product_identifier: packageToPurchase.product.identifier,
          });
        }
        if (isCurrentOperation(generation, appUserId)) {
          set({
            error: cancelled ? null : getSafeErrorMessage(error),
            isLoading: false,
          });
        }
        return cancelled ? "cancelled" : "failed";
      }
    },

    retryBackendSync: async () => startBackendSync(),

    restorePurchases: async () => {
      const { appUserId } = get();
      if (!appUserId || !isRevenueCatNativeAvailable()) {
        set({ error: GENERIC_SUBSCRIPTION_ERROR });
        return false;
      }

      const generation = lifecycleGeneration;
      set({ error: null, isLoading: true });
      try {
        const customerInfo = await restoreRevenueCatPurchases();
        const customerSnapshot = getCustomerInfoSnapshot(customerInfo);
        if (!isCurrentOperation(generation, appUserId)) {
          return false;
        }

        const backendSnapshot = getBackendSnapshotFromState();
        const currentPlanProductId =
          customerSnapshot.currentPlanProductId ?? backendSnapshot.productId;
        set({
          ...customerSnapshot,
          backendSyncPending: customerSnapshot.isPremium,
          currentPlanKey: getPremiumPlanKey(currentPlanProductId),
          currentPlanProductId,
          error: null,
          isLoading: false,
          isPremium: customerSnapshot.isPremium || backendSnapshot.entitled,
        });

        if (customerSnapshot.isPremium) {
          void startBackendSync();
        }
        return customerSnapshot.isPremium || backendSnapshot.entitled;
      } catch (error) {
        logSubscriptionError("restore_failed", error);
        if (isCurrentOperation(generation, appUserId)) {
          set({ error: getSafeErrorMessage(error), isLoading: false });
        }
        return false;
      }
    },

    openManageSubscription: async () => {
      const opened = await openRevenueCatManagementUrl(get().customerInfo);
      if (!opened) {
        set({ error: GENERIC_SUBSCRIPTION_ERROR });
      }
      return opened;
    },

    resetSubscription: async () => {
      lifecycleGeneration += 1;
      initializationInFlight = null;
      cancelBackendSyncRetries();
      clearRevenueCatCustomerInfoListener();
      set({
        appUserId: null,
        backendSyncPending: false,
        backendEntitled: false,
        backendSubscription: null,
        currentPlanKey: null,
        currentPlanProductId: null,
        customerInfo: null,
        currentOffering: null,
        error: null,
        expirationDate: null,
        hasActiveEntitlement: false,
        isInitialized: false,
        isLoading: false,
        isNativeAvailable: isRevenueCatNativeAvailable(),
        isPremium: false,
        managementURL: null,
        willRenew: false,
      });

      try {
        await logOutRevenueCat();
      } catch (error) {
        logSubscriptionError("revenuecat_logout_failed", error);
      }
    },
  };
});
