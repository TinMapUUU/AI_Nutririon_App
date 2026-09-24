import { useEffect, useMemo, useRef, useState } from "react";
import {
  Alert,
  Linking,
  Platform,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  useWindowDimensions,
  View,
} from "react-native";
import { SafeAreaView } from "react-native-safe-area-context";
import { useRouter } from "expo-router";
import { Check, Crown, Sparkles, X } from "lucide-react-native";
import { useTranslation } from "react-i18next";
import type { PurchasesPackage } from "react-native-purchases";

import { Button } from "@/components/ui/Button";
import { quotaPolicy } from "@/constants/quotaPolicy.generated";
import { colors, lineHeights, radius, spacing, typography } from "@/constants/theme";
import { openRevenueCatCheckout, type PremiumProductId } from "@/lib/payments";
import { getSubscriptionPurchaseState } from "@/lib/subscriptionPurchasePolicy";
import {
  getRevenueCatPackageForProductId,
  isRevenueCatExpoGoPreview,
  isRevenueCatNativeAvailable,
} from "@/services/revenueCatService";
import { useAuthStore } from "@/stores/authStore";
import { useSubscriptionStore } from "@/stores/subscriptionStore";
import { useUsageStore } from "@/stores/usageStore";

type PlanKey = "annual" | "monthly" | "lifetime";

type PaywallPlan = {
  key: PlanKey;
  productId: PremiumProductId;
  badgeKey?: "popular" | "earlySupporter";
};

type PaywallDetail = {
  id: string;
  text: string;
};

const PAYWALL_PLANS: PaywallPlan[] = [
  {
    key: "annual",
    productId: "premium_annual",
    badgeKey: "popular",
  },
  {
    key: "monthly",
    productId: "premium_monthly",
  },
  {
    key: "lifetime",
    productId: "premium_lifetime",
    badgeKey: "earlySupporter",
  },
];

const TERMS_OF_USE_URL = process.env.EXPO_PUBLIC_TERMS_OF_USE_URL?.trim();
const PRIVACY_POLICY_URL = process.env.EXPO_PUBLIC_PRIVACY_POLICY_URL?.trim();

type StoreDisplayData = {
  introPrice: string | null;
  monthlyEquivalent: string | null;
  price: string | null;
  revenueCatPackage: PurchasesPackage | null;
};

function getPackageDisplayPrice(revenueCatPackage: PurchasesPackage | null): string | null {
  return revenueCatPackage?.product.priceString || null;
}

function getPackageCurrencyCode(revenueCatPackage: PurchasesPackage | null): string | null {
  return revenueCatPackage?.product.currencyCode || null;
}

function getPackageNumericPrice(revenueCatPackage: PurchasesPackage | null): number | null {
  const price = revenueCatPackage?.product.price;
  return typeof price === "number" && Number.isFinite(price) ? price : null;
}

function formatAnnualMonthlyEquivalent(
  revenueCatPackage: PurchasesPackage | null,
  locale: string,
): string | null {
  const numericPrice = getPackageNumericPrice(revenueCatPackage);
  const currencyCode = getPackageCurrencyCode(revenueCatPackage);
  if (numericPrice === null || !currencyCode) {
    return null;
  }

  try {
    return new Intl.NumberFormat(locale, {
      currency: currencyCode,
      maximumFractionDigits: currencyCode === "VND" ? 0 : 2,
      style: "currency",
    }).format(numericPrice / 12);
  } catch {
    return null;
  }
}

function getStoreDisplayData(
  revenueCatPackage: PurchasesPackage | null,
  locale: string,
  isAnnual: boolean,
): StoreDisplayData {
  const product = revenueCatPackage?.product;
  return {
    introPrice:
      product?.introPrice?.priceString ??
      product?.defaultOption?.introPhase?.price.formatted ??
      null,
    monthlyEquivalent: isAnnual
      ? formatAnnualMonthlyEquivalent(revenueCatPackage, locale)
      : null,
    price: getPackageDisplayPrice(revenueCatPackage),
    revenueCatPackage,
  };
}

function formatSubscriptionDate(value: string, locale: string): string | null {
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) {
    return null;
  }
  return new Intl.DateTimeFormat(locale, { dateStyle: "medium" }).format(date);
}

export default function PaywallScreen() {
  const router = useRouter();
  const { fontScale, width } = useWindowDimensions();
  const { i18n, t } = useTranslation("payments");
  const backendUserId = useAuthStore((state) => state.backendUser?.id);
  const {
    backendSyncPending,
    clearError,
    currentOffering,
    currentPlanProductId,
    error: subscriptionError,
    expirationDate,
    initializeSubscription,
    isInitialized,
    isLoading,
    isPremium,
    loadOfferings,
    openManageSubscription,
    purchaseProduct,
    refreshCustomerInfo,
    retryBackendSync,
    restorePurchases,
    willRenew,
  } = useSubscriptionStore();
  const {
    error: usageError,
    isLoading: usageLoading,
    refreshUsage,
    summary: usageSummary,
  } = useUsageStore();
  const [selectedProductId, setSelectedProductId] =
    useState<PremiumProductId>("premium_annual");
  const [isPurchasing, setIsPurchasing] = useState(false);
  const [isRestoring, setIsRestoring] = useState(false);
  const [offeringUnavailable, setOfferingUnavailable] = useState(false);
  const [showPlanComparison, setShowPlanComparison] = useState(false);
  const purchaseLockRef = useRef(false);
  const restoreLockRef = useRef(false);

  const isExpoGoPreview = isRevenueCatExpoGoPreview();
  const nativeAvailable = isRevenueCatNativeAvailable();
  const isWide = width >= 900;
  const isCompact = width < 380 || fontScale > 1.2;
  const isBusy = isPurchasing || isRestoring;
  const selectedIsCurrent = currentPlanProductId === selectedProductId;
  const subscriptionPurchaseState = getSubscriptionPurchaseState({
    error: subscriptionError,
    isInitialized,
    isLoading,
    isPremium,
  });
  const subscriptionStateUnknown = subscriptionPurchaseState === "unknown";
  const purchaseActionsLocked = subscriptionPurchaseState !== "eligible";

  useEffect(() => {
    if (!backendUserId || Platform.OS === "web" || !nativeAvailable) {
      return;
    }

    let active = true;
    void (async () => {
      await initializeSubscription(backendUserId);
      const existingOffering = useSubscriptionStore.getState().currentOffering;
      const offering = existingOffering ?? (await loadOfferings());
      if (active) {
        setOfferingUnavailable(offering === null);
      }
    })();

    return () => {
      active = false;
    };
  }, [backendUserId, initializeSubscription, loadOfferings, nativeAvailable]);

  useEffect(() => {
    if (currentPlanProductId) {
      setSelectedProductId(currentPlanProductId);
    }
  }, [currentPlanProductId]);

  useEffect(() => {
    if (!backendUserId || !isPremium || usageSummary || usageLoading) {
      return;
    }
    void refreshUsage();
  }, [backendUserId, isPremium, refreshUsage, usageLoading, usageSummary]);

  useEffect(() => {
    if (!__DEV__ || !currentOffering) {
      return;
    }

    for (const packageItem of currentOffering.availablePackages) {
      console.debug("[RevenueCat Test Store package]", {
        currencyCode: packageItem.product.currencyCode,
        numericPrice: packageItem.product.price,
        packageIdentifier: packageItem.identifier,
        priceString: packageItem.product.priceString,
        productIdentifier: packageItem.product.identifier,
        storeMode: "test_store",
      });
    }
  }, [currentOffering]);

  const productCards = useMemo(
    () =>
      PAYWALL_PLANS.map((plan) => ({
        ...plan,
        store: getStoreDisplayData(
          getRevenueCatPackageForProductId(currentOffering, plan.productId),
          i18n.resolvedLanguage ?? i18n.language ?? "vi",
          plan.key === "annual",
        ),
      })),
    [currentOffering, i18n.language, i18n.resolvedLanguage],
  );

  const selectedProduct =
    productCards.find((product) => product.productId === selectedProductId) ?? productCards[0]!;
  const selectedStorePrice = selectedProduct.store.price;
  const selectedIntroPrice = selectedProduct.store.introPrice;
  const selectedCycle = t(`paywall.packages.${selectedProduct.key}.billingCycle`);
  const selectedQuota = quotaPolicy.plans[selectedProduct.productId].pools;
  const currentPlan = PAYWALL_PLANS.find(
    (plan) => plan.productId === currentPlanProductId,
  );
  const currentPlanLabel = currentPlan
    ? t(`paywall.packages.${currentPlan.key}.title`)
    : t("paywall.premiumPlan");
  const formattedExpirationDate = expirationDate
    ? formatSubscriptionDate(
        expirationDate,
        i18n.resolvedLanguage ?? i18n.language ?? "vi",
      )
    : null;
  const activeLifecycleMessage =
    currentPlan?.key === "lifetime"
      ? t("paywall.lifetimeActiveMessage")
      : formattedExpirationDate
        ? willRenew
          ? t("paywall.renewsOn", { date: formattedExpirationDate })
          : t("paywall.expiresOnWarning", { date: formattedExpirationDate })
        : null;

  const selectedDetails = useMemo(() => {
    const details: PaywallDetail[] = [
      {
        id: "foodScans",
        text: t("paywall.foodScansPerMonth", {
          scanLimit: selectedQuota.nutrition_scan.limit,
        }),
      },
      {
        id: "recipeUses",
        text: t("paywall.recipeUsesPerMonth", {
          recipeUses: selectedQuota.recipe_ai.limit,
        }),
      },
    ];

    if (selectedProduct.key === "lifetime") {
      details.push({ id: "lifetimeQuota", text: t("paywall.lifetimeQuotaNote") });
      details.push(
        selectedStorePrice
          ? { id: "oneTimePrice", text: t("paywall.details.oneTimePrice", { price: selectedStorePrice }) }
          : { id: "priceUnavailable", text: t("paywall.priceUnavailable") },
      );
      return details;
    }

    if (selectedIntroPrice && selectedStorePrice) {
      details.push({
        id: "introPricing",
        text: t("paywall.details.introPricing", {
          introPrice: selectedIntroPrice,
          price: selectedStorePrice,
          cycle: selectedCycle,
        }),
      });
    } else if (selectedStorePrice) {
      details.push({
        id: "standardPricing",
        text: t("paywall.details.standardPricing", {
          price: selectedStorePrice,
          cycle: selectedCycle,
        }),
      });
    } else {
      details.push({ id: "priceUnavailable", text: t("paywall.priceUnavailable") });
    }
    details.push({ id: "autoRenew", text: t("paywall.details.autoRenew") });
    return details;
  }, [
    selectedCycle,
    selectedIntroPrice,
    selectedProduct.key,
    selectedQuota.nutrition_scan.limit,
    selectedQuota.recipe_ai.limit,
    selectedStorePrice,
    t,
  ]);

  const disclosure = useMemo(() => {
    if (selectedProduct.key === "lifetime") {
      return selectedStorePrice
        ? t("paywall.lifetimeBillingNote", { price: selectedStorePrice })
        : t("paywall.disclosures.pricePending");
    }

    if (selectedIntroPrice && selectedStorePrice) {
      return t("paywall.disclosures.recurringIntro", {
        introPrice: selectedIntroPrice,
        price: selectedStorePrice,
        cycle: selectedCycle,
      });
    }

    return selectedStorePrice
      ? selectedProduct.key === "annual"
        ? t("paywall.annualBillingNote", { price: selectedStorePrice })
        : t("paywall.autoRenewNote")
      : t("paywall.disclosures.pricePending");
  }, [selectedCycle, selectedIntroPrice, selectedProduct.key, selectedStorePrice, t]);

  const purchaseCta = isPremium
    ? t("paywall.managePlan")
    : subscriptionStateUnknown
    ? t("paywall.verifyingPlan")
    : selectedStorePrice
    ? selectedProduct.key === "monthly"
      ? t("paywall.subscribeMonthly", { price: selectedStorePrice })
      : selectedProduct.key === "annual"
      ? t("paywall.subscribeAnnual", { price: selectedStorePrice })
      : t("paywall.unlockLifetime")
    : t("paywall.priceUnavailable");

  async function retryOfferings() {
    if (!backendUserId || !nativeAvailable || isLoading) {
      return;
    }

    setOfferingUnavailable(false);
    clearError();
    const offering = await loadOfferings();
    setOfferingUnavailable(offering === null);
  }

  async function handleSubscribe() {
    if (purchaseLockRef.current || isPurchasing) {
      return;
    }

    if (isPremium) {
      await handleManageSubscription();
      return;
    }

    if (subscriptionStateUnknown) {
      Alert.alert(
        t("paywall.verificationUnavailableTitle"),
        t("paywall.verificationUnavailableMessage"),
      );
      return;
    }

    if (Platform.OS === "web") {
      if (!backendUserId) {
        Alert.alert(
          t("paywall.loginRequiredTitle"),
          t("paywall.loginRequiredMessage"),
        );
        return;
      }

      purchaseLockRef.current = true;
      setIsPurchasing(true);
      try {
        const opened = await openRevenueCatCheckout(selectedProductId, backendUserId);
        if (!opened) {
          Alert.alert(
            t("paywall.checkoutMissingTitle"),
            t("paywall.checkoutMissingMessage"),
          );
          return;
        }
        await refreshCustomerInfo();
        void refreshUsage({ silent: true });
      } catch {
        Alert.alert(
          t("paywall.purchaseErrorTitle"),
          t("paywall.purchaseErrorMessage"),
        );
      } finally {
        purchaseLockRef.current = false;
        setIsPurchasing(false);
      }
      return;
    }

    if (isExpoGoPreview || !nativeAvailable) {
      Alert.alert(
        t("paywall.developmentBuildRequiredTitle"),
        t("paywall.developmentBuildRequiredMessage"),
      );
      return;
    }

    if (!backendUserId) {
      Alert.alert(
        t("paywall.loginRequiredTitle"),
        t("paywall.loginRequiredMessage"),
      );
      return;
    }

    if (!selectedProduct.store.revenueCatPackage) {
      Alert.alert(
        t("paywall.noOfferingTitle"),
        t("paywall.noOfferingMessage"),
      );
      return;
    }

    purchaseLockRef.current = true;
    setIsPurchasing(true);
    clearError();
    try {
      await initializeSubscription(backendUserId);
      const outcome = await purchaseProduct(selectedProductId);
      if (outcome === "cancelled") {
        return;
      }
      if (outcome === "failed") {
        const purchaseError = useSubscriptionStore.getState().error;
        if (purchaseError) {
          Alert.alert(
            t("paywall.purchaseErrorTitle"),
            t("paywall.purchaseErrorMessage"),
          );
        }
        return;
      }

      if (outcome === "already_owned") {
        await refreshCustomerInfo();
        Alert.alert(
          t("paywall.activeSubscriptionTitle"),
          t("paywall.manageSubscriptionHint"),
        );
        return;
      }

      if (outcome === "blocked_active_subscription") {
        await refreshCustomerInfo();
        Alert.alert(
          t("paywall.activeSubscriptionTitle"),
          t("paywall.manageSubscriptionHint"),
        );
        return;
      }

      if (outcome === "blocked_unknown_state") {
        Alert.alert(
          t("paywall.verificationUnavailableTitle"),
          t("paywall.verificationUnavailableMessage"),
        );
        return;
      }

      if (outcome === "sync_pending") {
        void refreshUsage({ silent: true });
        return;
      }

      void refreshUsage({ silent: true });
      Alert.alert(
        t("paywall.purchaseSuccessTitle"),
        t("paywall.purchaseSuccessMessage"),
        [{ text: t("actions.close", { ns: "common" }), onPress: closePaywall }],
      );
    } catch {
      Alert.alert(
        t("paywall.purchaseErrorTitle"),
        t("paywall.purchaseErrorMessage"),
      );
    } finally {
      purchaseLockRef.current = false;
      setIsPurchasing(false);
    }
  }

  function closePaywall() {
    if (__DEV__) {
      console.debug("[RevenueCat] paywall_close_started");
    }
    router.back();
    if (__DEV__) {
      console.debug("[RevenueCat] paywall_close_completed");
    }
  }

  async function handleManageSubscription() {
    const opened = await openManageSubscription();
    if (!opened) {
      Alert.alert(
        t("paywall.manageUnavailableTitle"),
        t("paywall.manageUnavailableMessage"),
      );
    }
  }

  async function retrySubscriptionVerification() {
    if (!backendUserId || isLoading) {
      return;
    }

    clearError();
    if (!isInitialized) {
      await initializeSubscription(backendUserId);
      return;
    }
    await refreshCustomerInfo();
  }

  async function handleRestore() {
    if (restoreLockRef.current || isRestoring) {
      return;
    }

    if (isExpoGoPreview || !nativeAvailable) {
      Alert.alert(
        t("paywall.developmentBuildRequiredTitle"),
        t("paywall.restoreDevelopmentBuildMessage"),
      );
      return;
    }

    if (!backendUserId) {
      Alert.alert(
        t("paywall.loginRequiredTitle"),
        t("paywall.loginRequiredMessage"),
      );
      return;
    }

    restoreLockRef.current = true;
    setIsRestoring(true);
    clearError();
    try {
      await initializeSubscription(backendUserId);
      const restored = await restorePurchases();
      const restoreError = useSubscriptionStore.getState().error;
      if (!restored && restoreError) {
        Alert.alert(
          t("paywall.restoreErrorTitle"),
          t("paywall.restoreErrorMessage"),
        );
        return;
      }
      await refreshCustomerInfo();
      void refreshUsage({ silent: true });
      Alert.alert(
        restored
          ? t("paywall.restoreSuccessTitle")
          : t("paywall.restoreEmptyTitle"),
        restored
          ? t("paywall.restoreSuccessMessage")
          : t("paywall.restoreEmptyMessage"),
      );
    } catch {
      Alert.alert(
        t("paywall.restoreErrorTitle"),
        t("paywall.restoreErrorMessage"),
      );
    } finally {
      restoreLockRef.current = false;
      setIsRestoring(false);
    }
  }

  async function openLegalLink(url: string | undefined) {
    if (!url) {
      Alert.alert(
        t("paywall.legalLinkMissingTitle"),
        t("paywall.legalLinkMissingMessage"),
      );
      return;
    }

    try {
      const canOpen = await Linking.canOpenURL(url);
      if (!canOpen) {
        throw new Error("Unsupported legal URL");
      }
      await Linking.openURL(url);
    } catch {
      Alert.alert(
        t("paywall.legalLinkErrorTitle"),
        t("paywall.legalLinkErrorMessage"),
      );
    }
  }

  const showPackageSkeleton = nativeAvailable && isLoading && !currentOffering;
  const selectedPackageUnavailable =
    nativeAvailable && !selectedProduct.store.revenueCatPackage;

  const currentProduct =
    productCards.find((product) => product.productId === currentPlanProductId) ??
    selectedProduct;
  const locale = i18n.resolvedLanguage ?? i18n.language ?? "vi";
  const isEnglish = locale.startsWith("en");
  const usageResetLabel = usageSummary?.reset_at
    ? formatSubscriptionDate(usageSummary.reset_at, locale)
    : null;
  const comparePlansLabel = isEnglish ? "Compare plans" : "So sánh các gói";
  const hideComparisonLabel = isEnglish ? "Hide plan comparison" : "Ẩn so sánh gói";

  const planChooser = (
    <>
      <View style={styles.hero}>
        <View style={styles.heroIcon}>
          <Sparkles color={colors.lavenderText} size={24} />
        </View>
        <Text maxFontSizeMultiplier={1.5} style={styles.heroTitle}>{t("paywall.choosePlan")}</Text>
        <Text style={styles.heroSubtitle}>{t("paywall.nativeSubtitle")}</Text>
      </View>

      <View>
        <Text style={styles.sectionTitle}>{t("paywall.choosePlan")}</Text>
        {showPackageSkeleton ? (
          <View style={[styles.productList, isWide ? styles.productListWide : null]}>
            {PAYWALL_PLANS.map((plan) => (
              <View
                key={plan.productId}
                style={[styles.packageSkeleton, isWide ? styles.productCardWide : null]}
              />
            ))}
          </View>
        ) : (
          <View style={[styles.productList, isWide ? styles.productListWide : null]}>
            {productCards.map((product) => {
              const selected = product.productId === selectedProductId;
              const current = product.productId === currentPlanProductId;
              return (
                <Pressable
                  accessibilityRole="radio"
                  accessibilityState={{
                    checked: selected,
                    disabled: purchaseActionsLocked,
                  }}
                  disabled={purchaseActionsLocked}
                  key={product.productId}
                  onPress={() => setSelectedProductId(product.productId)}
                  style={[
                    styles.productCard,
                    isCompact ? styles.productCardCompact : null,
                    isWide ? styles.productCardWide : null,
                    current ? styles.productCardCurrent : null,
                    selected ? styles.productCardSelected : null,
                  ]}
                >
                  <View style={styles.productHeader}>
                    <View style={styles.productTitleWrap}>
                      <Text maxFontSizeMultiplier={1.5} style={styles.productTitle}>
                        {t(`paywall.packages.${product.key}.title`)}
                      </Text>
                      <View style={styles.badgeRow}>
                        {product.badgeKey ? (
                          <Text style={styles.badge}>
                            {t(`paywall.badges.${product.badgeKey}`)}
                          </Text>
                        ) : null}
                        {current ? (
                          <Text style={styles.currentBadge}>
                            {t("paywall.currentPlanBadge")}
                          </Text>
                        ) : null}
                      </View>
                    </View>
                    <View style={[styles.radio, selected ? styles.radioSelected : null]}>
                      {selected ? <Check color={colors.ctaText} size={14} /> : null}
                    </View>
                  </View>
                  <Text maxFontSizeMultiplier={1.4} style={styles.price}>
                    {product.store.price ?? t("paywall.priceUnavailable")}
                  </Text>
                  <Text style={styles.billingCycle}>
                    {t(`paywall.packages.${product.key}.billingCycle`)}
                  </Text>
                  {product.key === "annual" && product.store.monthlyEquivalent ? (
                    <Text style={styles.monthlyEquivalent}>
                      {t("paywall.monthlyEquivalent", {
                        price: product.store.monthlyEquivalent,
                      })}
                    </Text>
                  ) : null}
                </Pressable>
              );
            })}
          </View>
        )}
      </View>

      <View style={styles.detailPane}>
        <View style={styles.detailHeading}>
          <Sparkles color={colors.accentLavender} size={20} />
          <Text style={styles.detailTitle}>{t("paywall.monthlyAiAllowance")}</Text>
        </View>
        {selectedDetails.map((detail) => (
          <View key={`${selectedProduct.key}-${detail.id}`} style={styles.detailRow}>
            <View style={styles.detailDot} />
            <Text style={styles.detailText}>{detail.text}</Text>
          </View>
        ))}
      </View>

      <View style={styles.benefits}>
        <Text style={styles.sectionTitle}>{t("paywall.featureSection.title")}</Text>
        {([
          "adFree",
          "foodScan",
          "recipeAi",
          "advancedDiary",
        ] as const).map((id) => (
          <View key={`feature-${id}`} style={styles.benefitRow}>
            <Check color={colors.primaryCTA} size={18} />
            <Text style={styles.benefitText}>
              {t(`paywall.featureSection.features.${id}.title`)}
            </Text>
          </View>
        ))}
      </View>
    </>
  );

  return (
    <SafeAreaView style={styles.screen}>
      <View style={styles.header}>
        <View style={styles.titleRow}>
          <View style={styles.iconWrap}>
            <Crown color={colors.lavenderText} size={24} />
          </View>
          <View style={styles.titleCopy}>
            <Text maxFontSizeMultiplier={1.5} style={styles.title}>{t("paywall.nativeTitle")}</Text>
            <Text style={styles.subtitle}>{t("paywall.nativeSubtitle")}</Text>
          </View>
        </View>
        <Pressable
          accessibilityLabel={t("actions.close", { ns: "common" })}
          accessibilityRole="button"
          onPress={closePaywall}
          style={styles.closeButton}
        >
          <X color={colors.text} size={20} />
        </Pressable>
      </View>

      <ScrollView
        contentContainerStyle={[styles.content, isCompact ? styles.contentCompact : null]}
        showsVerticalScrollIndicator={false}
      >
        {__DEV__ ? (
          <View style={styles.testNotice}>
            <Text style={styles.testBadge}>{t("paywall.testBadge")}</Text>
            <Text style={styles.testText}>{t("paywall.testNote")}</Text>
          </View>
        ) : null}

        {isExpoGoPreview ? (
          <View style={styles.previewNotice}>
            <Text style={styles.previewTitle}>{t("paywall.previewTitle")}</Text>
            <Text style={styles.previewText}>{t("paywall.previewText")}</Text>
          </View>
        ) : null}

        {isPremium ? (
          <>
            <View style={styles.currentPlanCard}>
              <View style={styles.currentPlanHeader}>
                <View style={styles.currentPlanCopy}>
                  <Text style={styles.currentPlanEyebrow}>{t("paywall.currentPlanBadge")}</Text>
                  <Text style={styles.currentPlanTitle}>{currentPlanLabel}</Text>
                </View>
                <View style={styles.currentPlanCheck}>
                  <Check color={colors.ctaText} size={22} />
                </View>
              </View>

              <View style={styles.badgeRow}>
                {currentProduct.badgeKey ? (
                  <Text style={styles.badge}>
                    {t(`paywall.badges.${currentProduct.badgeKey}`)}
                  </Text>
                ) : null}
                <Text style={styles.currentBadge}>{t("paywall.currentPlanBadge")}</Text>
              </View>

              <Text style={styles.currentPlanPrice}>
                {currentProduct.store.price ?? t("paywall.priceUnavailable")}
              </Text>
              <Text style={styles.billingCycle}>
                {t(`paywall.packages.${currentProduct.key}.billingCycle`)}
              </Text>
              {activeLifecycleMessage ? (
                <Text style={styles.currentPlanLifecycle}>{activeLifecycleMessage}</Text>
              ) : null}
            </View>

            <View style={styles.manageUsageCard}>
              <View style={styles.detailHeading}>
                <Sparkles color={colors.accentLavender} size={20} />
                <Text style={styles.detailTitle}>{t("paywall.monthlyAiAllowance")}</Text>
              </View>

              {!usageSummary && usageLoading ? (
                <View style={styles.manageUsageSkeleton}>
                  <View style={styles.manageUsageSkeletonLine} />
                  <View style={styles.manageUsageSkeletonLine} />
                </View>
              ) : usageSummary ? (
                <>
                  <QuotaUsageProgress
                    label={isEnglish ? "Food scans" : "Quét món ăn"}
                    limit={usageSummary.quotas.nutrition_scan.limit}
                    used={usageSummary.quotas.nutrition_scan.used}
                  />
                  <QuotaUsageProgress
                    label={isEnglish ? "AI recipes" : "Công thức AI"}
                    limit={usageSummary.quotas.recipe_ai.limit}
                    used={usageSummary.quotas.recipe_ai.used}
                  />
                  {usageResetLabel ? (
                    <Text style={styles.usageResetText}>
                      {isEnglish ? `Resets on ${usageResetLabel}` : `Làm mới vào ${usageResetLabel}`}
                    </Text>
                  ) : null}
                </>
              ) : (
                <Pressable accessibilityRole="button" onPress={() => void refreshUsage()}>
                  <Text style={styles.syncRetry}>
                    {usageError ?? (isEnglish ? "Reload AI usage" : "Tải lại lượt AI")}
                  </Text>
                </Pressable>
              )}
            </View>

            <View style={styles.lifecycleCard}>
              <Text style={styles.lifecycleTitle}>{currentPlanLabel}</Text>
              {activeLifecycleMessage ? (
                <Text style={styles.lifecycleText}>{activeLifecycleMessage}</Text>
              ) : null}
              <Text style={styles.lifecycleText}>{t("paywall.manageSubscriptionHint")}</Text>
            </View>

            {backendSyncPending ? (
              <View style={styles.syncBanner}>
                <Text style={styles.syncText}>{t("paywall.syncingPlan")}</Text>
                <Pressable
                  accessibilityRole="button"
                  onPress={() => {
                    void retryBackendSync().then((synced) => {
                      if (synced) {
                        void refreshUsage({ silent: true });
                      }
                    });
                  }}
                >
                  <Text style={styles.syncRetry}>{t("paywall.retrySync")}</Text>
                </Pressable>
              </View>
            ) : null}

            {showPlanComparison ? planChooser : null}
          </>
        ) : (
          <>
            {subscriptionStateUnknown ? (
              <View style={styles.syncBanner}>
                <Text style={styles.syncText}>{t("paywall.verifyingPlanMessage")}</Text>
                <Pressable
                  accessibilityRole="button"
                  disabled={isLoading}
                  onPress={() => void retrySubscriptionVerification()}
                >
                  <Text style={styles.syncRetry}>{t("paywall.retryVerification")}</Text>
                </Pressable>
              </View>
            ) : null}

            {planChooser}

            {offeringUnavailable && nativeAvailable ? (
              <View style={styles.offeringError}>
                <Text style={styles.offeringErrorTitle}>{t("paywall.noOfferingTitle")}</Text>
                <Text style={styles.offeringErrorText}>{t("paywall.noOfferingMessage")}</Text>
                <Pressable
                  accessibilityRole="button"
                  disabled={isLoading}
                  onPress={() => void retryOfferings()}
                >
                  <Text style={styles.retryText}>{t("paywall.retry")}</Text>
                </Pressable>
              </View>
            ) : null}
          </>
        )}
        <View style={styles.footer}>
        {isPremium ? (
          <>
            <Button
              onPress={() => setShowPlanComparison((current) => !current)}
              title={showPlanComparison ? hideComparisonLabel : comparePlansLabel}
              variant="secondary"
            />
            <Button
              disabled={isBusy}
              onPress={() => void handleManageSubscription()}
              title={t("paywall.managePlan")}
            />
          </>
        ) : (
          <Button
            disabled={
              isBusy ||
              subscriptionStateUnknown ||
              selectedIsCurrent ||
              selectedPackageUnavailable ||
              showPackageSkeleton
            }
            loading={isPurchasing}
            onPress={() => void handleSubscribe()}
            title={purchaseCta}
          />
        )}

        {!purchaseActionsLocked ? (
          <>
            <Text style={styles.disclosure}>{disclosure}</Text>
            <Text style={styles.agreement}>{t("paywall.agreementPrefix")}</Text>
          </>
        ) : null}

        <View style={styles.legalAgreementLinks}>
          <Pressable
            accessibilityRole="link"
            onPress={() => void openLegalLink(TERMS_OF_USE_URL)}
          >
            <Text style={styles.footerLink}>{t("paywall.terms")}</Text>
          </Pressable>
          <Text style={styles.agreement}>{t("paywall.agreementConnector")}</Text>
          <Pressable
            accessibilityRole="link"
            onPress={() => void openLegalLink(PRIVACY_POLICY_URL)}
          >
            <Text style={styles.footerLink}>{t("paywall.privacy")}</Text>
          </Pressable>
          <Text style={styles.agreement}>.</Text>
        </View>

        <View style={styles.footerLinks}>
          <Pressable
            accessibilityRole="button"
            disabled={isBusy}
            onPress={() => void handleRestore()}
          >
            <Text style={[styles.footerLink, isBusy ? styles.footerLinkDisabled : null]}>
              {isRestoring ? t("paywall.restoring") : t("paywall.restore")}
            </Text>
          </Pressable>
        </View>
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}

function QuotaUsageProgress({
  label,
  limit,
  used,
}: {
  label: string;
  limit: number;
  used: number;
}) {
  const safeLimit = Math.max(0, limit);
  const safeUsed = Math.min(Math.max(0, used), safeLimit);
  const ratio = safeLimit > 0 ? safeUsed / safeLimit : 0;

  return (
    <View style={styles.manageUsageRow}>
      <View style={styles.manageUsageHeader}>
        <Text style={styles.manageUsageLabel}>{label}</Text>
        <Text style={styles.manageUsageValue}>{safeUsed}/{safeLimit}</Text>
      </View>
      <View
        accessibilityRole="progressbar"
        accessibilityValue={{ min: 0, max: safeLimit, now: safeUsed }}
        style={styles.manageUsageTrack}
      >
        <View style={[styles.manageUsageFill, { width: `${ratio * 100}%` }]} />
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: {
    backgroundColor: colors.background,
    flex: 1,
  },
  header: {
    alignItems: "center",
    backgroundColor: colors.surface,
    borderBottomColor: colors.border,
    borderBottomWidth: 1,
    flexDirection: "row",
    justifyContent: "space-between",
    paddingHorizontal: spacing.lg,
    paddingVertical: spacing.md,
  },
  titleRow: {
    alignItems: "center",
    flex: 1,
    flexDirection: "row",
    gap: spacing.md,
  },
  iconWrap: {
    alignItems: "center",
    backgroundColor: colors.accentLavender,
    borderRadius: radius.pill,
    height: 44,
    justifyContent: "center",
    width: 44,
  },
  titleCopy: {
    flex: 1,
  },
  title: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
  },
  subtitle: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
    lineHeight: 18,
    marginTop: spacing.xs,
  },
  closeButton: {
    alignItems: "center",
    backgroundColor: colors.surfaceMuted,
    borderRadius: radius.pill,
    height: 44,
    justifyContent: "center",
    marginLeft: spacing.sm,
    width: 44,
  },
  content: {
    alignSelf: "center",
    gap: spacing.lg,
    maxWidth: 960,
    padding: spacing.lg,
    paddingBottom: spacing.xxl,
    width: "100%",
  },
  contentCompact: {
    paddingHorizontal: spacing.md,
  },
  testNotice: {
    alignItems: "center",
    backgroundColor: colors.warningBackground,
    borderColor: colors.warningText,
    borderRadius: radius.md,
    borderWidth: 1,
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.sm,
    padding: spacing.md,
  },
  testBadge: {
    backgroundColor: colors.accent,
    borderRadius: radius.pill,
    color: colors.surface,
    fontSize: typography.caption,
    fontWeight: "900",
    paddingHorizontal: spacing.sm,
    paddingVertical: spacing.xs,
  },
  testText: {
    color: colors.text,
    flex: 1,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  previewNotice: {
    backgroundColor: colors.surfaceMuted,
    borderColor: colors.border,
    borderRadius: radius.md,
    borderWidth: 1,
    gap: spacing.xs,
    padding: spacing.md,
  },
  previewTitle: {
    color: colors.primaryDark,
    fontSize: typography.body,
    fontWeight: "900",
  },
  previewText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
    lineHeight: 18,
  },
  hero: {
    alignItems: "center",
    gap: spacing.sm,
    paddingHorizontal: spacing.lg,
    paddingVertical: spacing.md,
  },
  heroIcon: {
    alignItems: "center",
    backgroundColor: colors.accentLavender,
    borderRadius: radius.pill,
    height: 52,
    justifyContent: "center",
    width: 52,
  },
  heroTitle: {
    color: colors.primaryCTA,
    fontSize: typography.title,
    fontWeight: "900",
    textAlign: "center",
  },
  heroSubtitle: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 22,
    maxWidth: 420,
    textAlign: "center",
  },
  benefits: {
    backgroundColor: colors.surface,
    borderColor: colors.border,
    borderRadius: radius.md,
    borderWidth: 1,
    gap: spacing.md,
    padding: spacing.lg,
  },
  sectionTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
    marginBottom: spacing.md,
  },
  benefitRow: {
    alignItems: "center",
    flexDirection: "row",
    gap: spacing.sm,
  },
  benefitText: {
    color: colors.text,
    flex: 1,
    fontSize: typography.body,
    fontWeight: "700",
  },
  featureCopy: {
    flex: 1,
    gap: spacing.xs,
  },
  featureTitle: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  featureDescription: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  paidPlanNote: {
    borderTopColor: colors.border,
    borderTopWidth: 1,
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
    lineHeight: 18,
    paddingTop: spacing.md,
  },
  productList: {
    gap: spacing.md,
  },
  productListWide: {
    flexDirection: "row",
  },
  productCard: {
    backgroundColor: colors.surface,
    borderColor: colors.border,
    borderRadius: radius.md,
    borderWidth: 1,
    gap: spacing.xs,
    minHeight: 156,
    padding: spacing.lg,
  },
  productCardCompact: {
    padding: spacing.md,
  },
  productCardWide: {
    flex: 1,
    minWidth: 0,
  },
  productCardSelected: {
    backgroundColor: colors.surface,
    borderColor: colors.primaryCTA,
    borderWidth: 2,
  },
  productCardCurrent: {
    borderColor: colors.primaryCTA,
  },
  productHeader: {
    alignItems: "flex-start",
    flexDirection: "row",
    gap: spacing.sm,
    justifyContent: "space-between",
  },
  productTitleWrap: {
    alignItems: "flex-start",
    flex: 1,
    gap: spacing.sm,
  },
  badgeRow: {
    alignItems: "center",
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.sm,
  },
  productTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  badge: {
    backgroundColor: colors.accentLavender,
    borderRadius: radius.pill,
    color: colors.lavenderText,
    fontSize: typography.caption,
    flexShrink: 1,
    fontWeight: "900",
    maxWidth: "100%",
    paddingHorizontal: spacing.sm,
    paddingVertical: spacing.xs,
  },
  currentBadge: {
    backgroundColor: colors.surfaceMuted,
    borderRadius: radius.pill,
    color: colors.primaryCTA,
    flexShrink: 1,
    fontSize: typography.caption,
    fontWeight: "900",
    maxWidth: "100%",
    paddingHorizontal: spacing.sm,
    paddingVertical: spacing.xs,
  },
  radio: {
    alignItems: "center",
    borderColor: colors.border,
    borderRadius: radius.pill,
    borderWidth: 1,
    height: 24,
    justifyContent: "center",
    width: 24,
  },
  radioSelected: {
    backgroundColor: colors.primaryCTA,
    borderColor: colors.primaryCTA,
  },
  price: {
    color: colors.text,
    flexShrink: 1,
    fontSize: typography.heading,
    fontWeight: "900",
    marginTop: spacing.sm,
  },
  billingCycle: {
    color: colors.textMuted,
    fontSize: typography.caption,
    fontWeight: "700",
  },
  monthlyEquivalent: {
    color: colors.primaryDark,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  packageSkeleton: {
    backgroundColor: colors.surfaceMuted,
    borderRadius: radius.md,
    height: 156,
  },
  offeringError: {
    backgroundColor: colors.surface,
    borderColor: colors.error,
    borderRadius: radius.md,
    borderWidth: 1,
    gap: spacing.xs,
    padding: spacing.md,
  },
  offeringErrorTitle: {
    color: colors.danger,
    fontSize: typography.body,
    fontWeight: "900",
  },
  offeringErrorText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  retryText: {
    color: colors.primaryDark,
    fontSize: typography.body,
    fontWeight: "900",
    marginTop: spacing.xs,
  },
  detailPane: {
    backgroundColor: colors.surface,
    borderColor: colors.border,
    borderRadius: radius.md,
    borderWidth: 1,
    gap: spacing.md,
    minHeight: 230,
    padding: spacing.lg,
  },
  detailHeading: {
    alignItems: "center",
    flexDirection: "row",
    gap: spacing.sm,
  },
  detailTitle: {
    color: colors.text,
    flex: 1,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  detailRow: {
    alignItems: "flex-start",
    flexDirection: "row",
    gap: spacing.sm,
  },
  detailDot: {
    backgroundColor: colors.accentLavender,
    borderRadius: radius.pill,
    height: 7,
    marginTop: 7,
    width: 7,
  },
  detailText: {
    color: colors.text,
    flex: 1,
    fontSize: typography.body,
    lineHeight: 22,
  },
  currentPlanCard: {
    backgroundColor: colors.surface,
    borderColor: colors.primaryCTA,
    borderRadius: radius.lg,
    borderWidth: 1,
    gap: spacing.md,
    padding: spacing.xl,
  },
  currentPlanHeader: {
    alignItems: "flex-start",
    flexDirection: "row",
    gap: spacing.md,
    justifyContent: "space-between",
  },
  currentPlanCopy: {
    flex: 1,
    gap: spacing.xs,
  },
  currentPlanEyebrow: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "900",
    textTransform: "uppercase",
  },
  currentPlanTitle: {
    color: colors.text,
    fontSize: typography.heading,
    fontWeight: "900",
  },
  currentPlanCheck: {
    alignItems: "center",
    backgroundColor: colors.primaryCTA,
    borderRadius: radius.pill,
    height: 44,
    justifyContent: "center",
    width: 44,
  },
  currentPlanPrice: {
    color: colors.text,
    fontSize: typography.title,
    fontWeight: "900",
  },
  currentPlanLifecycle: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  manageUsageCard: {
    backgroundColor: colors.surface,
    borderColor: colors.border,
    borderRadius: radius.lg,
    borderWidth: 1,
    gap: spacing.lg,
    padding: spacing.lg,
  },
  manageUsageRow: {
    gap: spacing.sm,
  },
  manageUsageHeader: {
    alignItems: "center",
    flexDirection: "row",
    gap: spacing.md,
    justifyContent: "space-between",
  },
  manageUsageLabel: {
    color: colors.text,
    flex: 1,
    fontSize: typography.body,
    fontWeight: "900",
  },
  manageUsageValue: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  manageUsageTrack: {
    backgroundColor: colors.surfaceMuted,
    borderRadius: radius.pill,
    height: 8,
    overflow: "hidden",
  },
  manageUsageFill: {
    backgroundColor: colors.primaryCTA,
    borderRadius: radius.pill,
    height: "100%",
  },
  manageUsageSkeleton: {
    gap: spacing.md,
  },
  manageUsageSkeletonLine: {
    backgroundColor: colors.surfaceMuted,
    borderRadius: radius.pill,
    height: 22,
  },
  usageResetText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  lifecycleCard: {
    backgroundColor: colors.surfaceMuted,
    borderColor: colors.border,
    borderRadius: radius.lg,
    borderWidth: 1,
    gap: spacing.sm,
    padding: spacing.lg,
  },
  lifecycleTitle: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  lifecycleText: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 18,
  },
  syncBanner: {
    alignItems: "center",
    backgroundColor: colors.warningBackground,
    borderColor: colors.warningText,
    borderRadius: radius.md,
    borderWidth: 1,
    flexDirection: "row",
    gap: spacing.md,
    justifyContent: "space-between",
    padding: spacing.md,
  },
  syncText: {
    color: colors.text,
    flex: 1,
    fontSize: typography.caption,
    fontWeight: "700",
    lineHeight: 18,
  },
  syncRetry: {
    color: colors.primaryDark,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  footer: {
    backgroundColor: colors.surface,
    borderTopColor: colors.border,
    borderTopWidth: 1,
    gap: spacing.sm,
    padding: spacing.lg,
  },
  disclosure: {
    color: colors.textMuted,
    fontSize: typography.legal,
    lineHeight: lineHeights.legal,
    textAlign: "center",
  },
  agreement: {
    color: colors.textMuted,
    fontSize: typography.legal,
    lineHeight: lineHeights.legal,
    textAlign: "center",
  },
  legalAgreementLinks: {
    alignItems: "center",
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.xs,
    justifyContent: "center",
  },
  footerLinks: {
    alignItems: "center",
    flexDirection: "row",
    flexWrap: "wrap",
    gap: spacing.sm,
    justifyContent: "center",
  },
  footerLink: {
    color: colors.primaryDark,
    fontSize: typography.legal,
    fontWeight: "800",
    lineHeight: lineHeights.legal,
  },
  footerLinkDisabled: {
    opacity: 0.5,
  },
  footerSeparator: {
    color: colors.border,
    fontSize: typography.legal,
  },
});
