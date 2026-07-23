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
import { Check, Crown, X } from "lucide-react-native";
import { useTranslation } from "react-i18next";
import type { PurchasesPackage } from "react-native-purchases";

import { Button } from "@/components/ui/Button";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { openRevenueCatCheckout, type PremiumProductId } from "@/lib/payments";
import {
  getRevenueCatPackageForProductId,
  isRevenueCatExpoGoPreview,
  isRevenueCatNativeAvailable,
} from "@/services/revenueCatService";
import { useAuthStore } from "@/stores/authStore";
import { useSubscriptionStore } from "@/stores/subscriptionStore";

type PlanKey = "annual" | "monthly" | "lifetime";

type PaywallPlan = {
  key: PlanKey;
  productId: PremiumProductId;
  creditsPerMonth: number;
  bonusCredits?: number;
  badgeKey?: "popular" | "earlySupporter";
};

// UI policy metadata only; enforcement must come from backend/RevenueCat.
const PAYWALL_PLANS: PaywallPlan[] = [
  {
    key: "annual",
    productId: "premium_annual",
    creditsPerMonth: 100,
    bonusCredits: 100,
    badgeKey: "popular",
  },
  {
    key: "monthly",
    productId: "premium_monthly",
    creditsPerMonth: 100,
  },
  {
    key: "lifetime",
    productId: "premium_lifetime",
    creditsPerMonth: 60,
    bonusCredits: 300,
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

function getStoreDisplayData(revenueCatPackage: PurchasesPackage | null): StoreDisplayData {
  const product = revenueCatPackage?.product;
  return {
    introPrice:
      product?.introPrice?.priceString ??
      product?.defaultOption?.introPhase?.price.formatted ??
      null,
    monthlyEquivalent: product?.pricePerMonthString ?? null,
    price: product?.priceString ?? null,
    revenueCatPackage,
  };
}

export default function PaywallScreen() {
  const router = useRouter();
  const { width } = useWindowDimensions();
  const { t } = useTranslation(["common", "payments"]);
  const backendUserId = useAuthStore((state) => state.backendUser?.id);
  const {
    clearError,
    currentOffering,
    initializeSubscription,
    isLoading,
    loadOfferings,
    purchaseProduct,
    refreshCustomerInfo,
    restorePurchases,
  } = useSubscriptionStore();
  const [selectedProductId, setSelectedProductId] =
    useState<PremiumProductId>("premium_annual");
  const [isPurchasing, setIsPurchasing] = useState(false);
  const [isRestoring, setIsRestoring] = useState(false);
  const [offeringUnavailable, setOfferingUnavailable] = useState(false);
  const purchaseLockRef = useRef(false);
  const restoreLockRef = useRef(false);

  const isExpoGoPreview = isRevenueCatExpoGoPreview();
  const nativeAvailable = isRevenueCatNativeAvailable();
  const isWide = width >= 900;
  const isBusy = isPurchasing || isRestoring;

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

  const productCards = useMemo(
    () =>
      PAYWALL_PLANS.map((plan) => ({
        ...plan,
        store: getStoreDisplayData(
          getRevenueCatPackageForProductId(currentOffering, plan.productId),
        ),
      })),
    [currentOffering],
  );

  const selectedProduct =
    productCards.find((product) => product.productId === selectedProductId) ?? productCards[0]!;
  const selectedStorePrice = selectedProduct.store.price;
  const selectedIntroPrice = selectedProduct.store.introPrice;
  const selectedCycle = t(`payments:paywall.packages.${selectedProduct.key}.billingCycle`);

  const selectedDetails = useMemo(() => {
    const details: string[] = [];

    if (selectedProduct.key === "lifetime") {
      details.push(t("payments:paywall.details.lifetimeAccess"));
    }

    details.push(
      t("payments:paywall.details.creditsRefresh", {
        count: selectedProduct.creditsPerMonth,
      }),
    );

    if (selectedProduct.bonusCredits) {
      details.push(
        t("payments:paywall.details.bonusCredits", {
          count: selectedProduct.bonusCredits,
        }),
      );
      details.push(t("payments:paywall.details.bonusNoExpiry"));
    } else {
      details.push(t("payments:paywall.details.noDefaultBonus"));
    }

    if (selectedProduct.key === "lifetime") {
      details.push(
        selectedStorePrice
          ? t("payments:paywall.details.oneTimePrice", { price: selectedStorePrice })
          : t("payments:paywall.priceUnavailable"),
      );
      details.push(t("payments:paywall.details.noAutoRenew"));
      return details;
    }

    if (selectedIntroPrice && selectedStorePrice) {
      details.push(
        t("payments:paywall.details.introPricing", {
          introPrice: selectedIntroPrice,
          price: selectedStorePrice,
          cycle: selectedCycle,
        }),
      );
    } else if (selectedStorePrice) {
      details.push(
        t("payments:paywall.details.standardPricing", {
          price: selectedStorePrice,
          cycle: selectedCycle,
        }),
      );
    } else {
      details.push(t("payments:paywall.priceUnavailable"));
    }

    details.push(t("payments:paywall.details.autoRenew"));
    return details;
  }, [selectedCycle, selectedIntroPrice, selectedProduct, selectedStorePrice, t]);

  const disclosure = useMemo(() => {
    if (selectedProduct.key === "lifetime") {
      return selectedStorePrice
        ? t("payments:paywall.disclosures.lifetime", { price: selectedStorePrice })
        : t("payments:paywall.disclosures.pricePending");
    }

    if (selectedIntroPrice && selectedStorePrice) {
      return t("payments:paywall.disclosures.recurringIntro", {
        introPrice: selectedIntroPrice,
        price: selectedStorePrice,
        cycle: selectedCycle,
      });
    }

    return selectedStorePrice
      ? t("payments:paywall.disclosures.recurringStandard", {
          price: selectedStorePrice,
          cycle: selectedCycle,
        })
      : t("payments:paywall.disclosures.pricePending");
  }, [selectedCycle, selectedIntroPrice, selectedProduct.key, selectedStorePrice, t]);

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

    if (Platform.OS === "web") {
      if (!backendUserId) {
        Alert.alert(
          t("payments:paywall.loginRequiredTitle"),
          t("payments:paywall.loginRequiredMessage"),
        );
        return;
      }

      purchaseLockRef.current = true;
      setIsPurchasing(true);
      try {
        const opened = await openRevenueCatCheckout(selectedProductId, backendUserId);
        if (!opened) {
          Alert.alert(
            t("payments:paywall.checkoutMissingTitle"),
            t("payments:paywall.checkoutMissingMessage"),
          );
          return;
        }
        await refreshCustomerInfo();
      } catch {
        Alert.alert(
          t("payments:paywall.purchaseErrorTitle"),
          t("payments:paywall.purchaseErrorMessage"),
        );
      } finally {
        purchaseLockRef.current = false;
        setIsPurchasing(false);
      }
      return;
    }

    if (isExpoGoPreview || !nativeAvailable) {
      Alert.alert(
        t("payments:paywall.developmentBuildRequiredTitle"),
        t("payments:paywall.developmentBuildRequiredMessage"),
      );
      return;
    }

    if (!backendUserId) {
      Alert.alert(
        t("payments:paywall.loginRequiredTitle"),
        t("payments:paywall.loginRequiredMessage"),
      );
      return;
    }

    if (!selectedProduct.store.revenueCatPackage) {
      Alert.alert(
        t("payments:paywall.noOfferingTitle"),
        t("payments:paywall.noOfferingMessage"),
      );
      return;
    }

    purchaseLockRef.current = true;
    setIsPurchasing(true);
    clearError();
    try {
      await initializeSubscription(backendUserId);
      const purchased = await purchaseProduct(selectedProductId);
      if (!purchased) {
        const purchaseError = useSubscriptionStore.getState().error;
        if (purchaseError) {
          Alert.alert(
            t("payments:paywall.purchaseErrorTitle"),
            t("payments:paywall.purchaseErrorMessage"),
          );
        }
        return;
      }

      await refreshCustomerInfo();
      Alert.alert(
        t("payments:paywall.purchaseSuccessTitle"),
        t("payments:paywall.purchaseSuccessMessage"),
        [{ text: t("common:actions.close"), onPress: () => router.back() }],
      );
    } catch {
      Alert.alert(
        t("payments:paywall.purchaseErrorTitle"),
        t("payments:paywall.purchaseErrorMessage"),
      );
    } finally {
      purchaseLockRef.current = false;
      setIsPurchasing(false);
    }
  }

  async function handleRestore() {
    if (restoreLockRef.current || isRestoring) {
      return;
    }

    if (isExpoGoPreview || !nativeAvailable) {
      Alert.alert(
        t("payments:paywall.developmentBuildRequiredTitle"),
        t("payments:paywall.restoreDevelopmentBuildMessage"),
      );
      return;
    }

    if (!backendUserId) {
      Alert.alert(
        t("payments:paywall.loginRequiredTitle"),
        t("payments:paywall.loginRequiredMessage"),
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
          t("payments:paywall.restoreErrorTitle"),
          t("payments:paywall.restoreErrorMessage"),
        );
        return;
      }
      await refreshCustomerInfo();
      Alert.alert(
        restored
          ? t("payments:paywall.restoreSuccessTitle")
          : t("payments:paywall.restoreEmptyTitle"),
        restored
          ? t("payments:paywall.restoreSuccessMessage")
          : t("payments:paywall.restoreEmptyMessage"),
      );
    } catch {
      Alert.alert(
        t("payments:paywall.restoreErrorTitle"),
        t("payments:paywall.restoreErrorMessage"),
      );
    } finally {
      restoreLockRef.current = false;
      setIsRestoring(false);
    }
  }

  async function openLegalLink(url: string | undefined) {
    if (!url) {
      Alert.alert(
        t("payments:paywall.legalLinkMissingTitle"),
        t("payments:paywall.legalLinkMissingMessage"),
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
        t("payments:paywall.legalLinkErrorTitle"),
        t("payments:paywall.legalLinkErrorMessage"),
      );
    }
  }

  const showPackageSkeleton = nativeAvailable && isLoading && !currentOffering;
  const selectedPackageUnavailable =
    nativeAvailable && !selectedProduct.store.revenueCatPackage;

  return (
    <SafeAreaView style={styles.screen}>
      <View style={styles.header}>
        <View style={styles.titleRow}>
          <View style={styles.iconWrap}>
            <Crown color={colors.primary} size={24} />
          </View>
          <View style={styles.titleCopy}>
            <Text style={styles.title}>{t("payments:paywall.nativeTitle")}</Text>
            <Text style={styles.subtitle}>{t("payments:paywall.nativeSubtitle")}</Text>
          </View>
        </View>
        <Pressable
          accessibilityLabel={t("common:actions.close")}
          accessibilityRole="button"
          onPress={() => router.back()}
          style={styles.closeButton}
        >
          <X color={colors.text} size={20} />
        </Pressable>
      </View>

      <ScrollView contentContainerStyle={styles.content}>
        {__DEV__ ? (
          <View style={styles.testNotice}>
            <Text style={styles.testBadge}>{t("payments:paywall.testBadge")}</Text>
            <Text style={styles.testText}>{t("payments:paywall.testNote")}</Text>
          </View>
        ) : null}

        {isExpoGoPreview ? (
          <View style={styles.previewNotice}>
            <Text style={styles.previewTitle}>{t("payments:paywall.previewTitle")}</Text>
            <Text style={styles.previewText}>{t("payments:paywall.previewText")}</Text>
          </View>
        ) : null}

        <View style={styles.benefits}>
          <Text style={styles.sectionTitle}>{t("payments:paywall.benefitsTitle")}</Text>
          {[
            "nutritionAnalysis",
            "recipeGeneration",
            "recipeOptimization",
            "advancedDiary",
            "adFree",
          ].map((key) => (
            <View key={key} style={styles.benefitRow}>
              <Check color={colors.primary} size={18} />
              <Text style={styles.benefitText}>{t(`payments:paywall.benefits.${key}`)}</Text>
            </View>
          ))}
          <Text style={styles.paidPlanNote}>{t("payments:paywall.paidPlanNote")}</Text>
        </View>

        <View>
          <Text style={styles.sectionTitle}>{t("payments:paywall.choosePlan")}</Text>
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
                return (
                  <Pressable
                    accessibilityRole="radio"
                    accessibilityState={{ checked: selected }}
                    key={product.productId}
                    onPress={() => setSelectedProductId(product.productId)}
                    style={[
                      styles.productCard,
                      isWide ? styles.productCardWide : null,
                      selected ? styles.productCardSelected : null,
                    ]}
                  >
                    <View style={styles.productHeader}>
                      <View style={styles.productTitleWrap}>
                        <Text style={styles.productTitle}>
                          {t(`payments:paywall.packages.${product.key}.title`)}
                        </Text>
                        {product.badgeKey ? (
                          <Text style={styles.badge}>
                            {t(`payments:paywall.badges.${product.badgeKey}`)}
                          </Text>
                        ) : null}
                      </View>
                      <View style={[styles.radio, selected ? styles.radioSelected : null]}>
                        {selected ? <Check color={colors.surface} size={14} /> : null}
                      </View>
                    </View>
                    <Text style={styles.price}>
                      {product.store.price ?? t("payments:paywall.priceUnavailable")}
                    </Text>
                    <Text style={styles.billingCycle}>
                      {t(`payments:paywall.packages.${product.key}.billingCycle`)}
                    </Text>
                    {product.key === "annual" && product.store.monthlyEquivalent ? (
                      <Text style={styles.monthlyEquivalent}>
                        {t("payments:paywall.monthlyEquivalent", {
                          price: product.store.monthlyEquivalent,
                        })}
                      </Text>
                    ) : null}
                    <Text style={styles.credits}>
                      {t("payments:paywall.creditsPerMonth", {
                        count: product.creditsPerMonth,
                      })}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
          )}
        </View>

        {offeringUnavailable && nativeAvailable ? (
          <View style={styles.offeringError}>
            <Text style={styles.offeringErrorTitle}>{t("payments:paywall.noOfferingTitle")}</Text>
            <Text style={styles.offeringErrorText}>{t("payments:paywall.noOfferingMessage")}</Text>
            <Pressable
              accessibilityRole="button"
              disabled={isLoading}
              onPress={() => void retryOfferings()}
            >
              <Text style={styles.retryText}>{t("payments:paywall.retry")}</Text>
            </Pressable>
          </View>
        ) : null}

        <View style={styles.detailPane}>
          <Text style={styles.detailTitle}>
            {t("payments:paywall.detailTitle", {
              plan: t(`payments:paywall.packages.${selectedProduct.key}.title`),
            })}
          </Text>
          {selectedDetails.map((detail) => (
            <View key={detail} style={styles.detailRow}>
              <View style={styles.detailDot} />
              <Text style={styles.detailText}>{detail}</Text>
            </View>
          ))}
        </View>
      </ScrollView>

      <View style={styles.footer}>
        <Button
          disabled={isBusy || selectedPackageUnavailable || showPackageSkeleton}
          loading={isPurchasing}
          onPress={() => void handleSubscribe()}
          title={t(`payments:paywall.cta.${selectedProduct.key}`)}
        />
        <Text style={styles.disclosure}>{disclosure}</Text>
        <View style={styles.footerLinks}>
          <Pressable
            accessibilityRole="button"
            disabled={isBusy}
            onPress={() => void handleRestore()}
          >
            <Text style={[styles.footerLink, isBusy ? styles.footerLinkDisabled : null]}>
              {isRestoring ? t("payments:paywall.restoring") : t("payments:paywall.restore")}
            </Text>
          </Pressable>
          <Text style={styles.footerSeparator}>|</Text>
          <Pressable
            accessibilityRole="link"
            onPress={() => void openLegalLink(TERMS_OF_USE_URL)}
          >
            <Text style={styles.footerLink}>{t("payments:paywall.terms")}</Text>
          </Pressable>
          <Text style={styles.footerSeparator}>|</Text>
          <Pressable
            accessibilityRole="link"
            onPress={() => void openLegalLink(PRIVACY_POLICY_URL)}
          >
            <Text style={styles.footerLink}>{t("payments:paywall.privacy")}</Text>
          </Pressable>
        </View>
      </View>
    </SafeAreaView>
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
    backgroundColor: colors.surfaceMuted,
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
    gap: spacing.lg,
    padding: spacing.lg,
    paddingBottom: spacing.xxl,
  },
  testNotice: {
    alignItems: "center",
    backgroundColor: "#FFF7E6",
    borderColor: "#F8D08A",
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
  productCardWide: {
    flex: 1,
    minWidth: 0,
  },
  productCardSelected: {
    backgroundColor: colors.surfaceMuted,
    borderColor: colors.primary,
    borderWidth: 2,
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
  productTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  badge: {
    backgroundColor: colors.primary,
    borderRadius: radius.pill,
    color: colors.surface,
    fontSize: typography.caption,
    fontWeight: "900",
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
    backgroundColor: colors.primary,
    borderColor: colors.primary,
  },
  price: {
    color: colors.text,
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
  credits: {
    color: colors.primaryDark,
    fontSize: typography.body,
    fontWeight: "900",
    marginTop: spacing.sm,
  },
  packageSkeleton: {
    backgroundColor: colors.surfaceMuted,
    borderRadius: radius.md,
    height: 156,
  },
  offeringError: {
    backgroundColor: "#FFF1F1",
    borderColor: "#F5B8B8",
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
  detailTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  detailRow: {
    alignItems: "flex-start",
    flexDirection: "row",
    gap: spacing.sm,
  },
  detailDot: {
    backgroundColor: colors.text,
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
  footer: {
    backgroundColor: colors.surface,
    borderTopColor: colors.border,
    borderTopWidth: 1,
    gap: spacing.sm,
    padding: spacing.lg,
  },
  disclosure: {
    color: colors.textMuted,
    fontSize: typography.caption,
    lineHeight: 17,
    textAlign: "center",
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
    fontSize: typography.caption,
    fontWeight: "800",
  },
  footerLinkDisabled: {
    opacity: 0.5,
  },
  footerSeparator: {
    color: colors.border,
    fontSize: typography.caption,
  },
});
