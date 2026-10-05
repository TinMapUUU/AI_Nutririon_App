export type PremiumProductId =
  | "premium_monthly"
  | "premium_annual"
  | "premium_lifetime";

export type PremiumPlanKey = "monthly" | "annual" | "lifetime";

export type PremiumProductAliasConfig = Partial<
  Record<PremiumProductId, string | readonly string[] | null | undefined>
>;

export type RevenueCatPremiumEntitlement = {
  isActive: boolean;
  productIdentifier: string;
};

export const PREMIUM_PRODUCT_IDS = [
  "premium_monthly",
  "premium_annual",
  "premium_lifetime",
] as const satisfies readonly PremiumProductId[];

const PREMIUM_ENTITLEMENT_PRODUCT_PRIORITY: readonly PremiumProductId[] = [
  "premium_lifetime",
  "premium_annual",
  "premium_monthly",
];

const DEFAULT_PRODUCT_ALIASES: Record<PremiumProductId, readonly string[]> = {
  premium_monthly: ["mupy_premium:monthly"],
  premium_annual: ["mupy_premium:annual"],
  premium_lifetime: ["mupy_premium_lifetime"],
};

const PLAN_KEY_BY_PRODUCT_ID: Record<PremiumProductId, PremiumPlanKey> = {
  premium_monthly: "monthly",
  premium_annual: "annual",
  premium_lifetime: "lifetime",
};

function parseAliases(
  productId: PremiumProductId,
  configuredAliases: PremiumProductAliasConfig[PremiumProductId],
): string[] {
  const configured = Array.isArray(configuredAliases)
    ? configuredAliases.flatMap((alias) => alias.split(","))
    : typeof configuredAliases === "string"
      ? configuredAliases.split(",")
      : [];

  return [
    productId,
    ...DEFAULT_PRODUCT_ALIASES[productId],
    ...configured.map((alias) => alias.trim()).filter(Boolean),
  ];
}

export function createPremiumProductResolver(config: PremiumProductAliasConfig = {}) {
  const productByIdentifier = new Map<string, PremiumProductId>();
  const ambiguousIdentifiers = new Set<string>();
  const identifiersByProduct = new Map<PremiumProductId, readonly string[]>();

  for (const productId of PREMIUM_PRODUCT_IDS) {
    const identifiers = [...new Set(parseAliases(productId, config[productId]))];
    identifiersByProduct.set(productId, identifiers);

    for (const identifier of identifiers) {
      const existingProductId = productByIdentifier.get(identifier);
      if (existingProductId && existingProductId !== productId) {
        ambiguousIdentifiers.add(identifier);
        productByIdentifier.delete(identifier);
        continue;
      }
      if (!ambiguousIdentifiers.has(identifier)) {
        productByIdentifier.set(identifier, productId);
      }
    }
  }

  return {
    getConfiguredProductIdentifiers(productId: PremiumProductId): readonly string[] {
      return identifiersByProduct.get(productId) ?? [productId];
    },
    resolve(identifier: string | null | undefined): PremiumProductId | null {
      const normalizedIdentifier = identifier?.trim();
      if (!normalizedIdentifier || ambiguousIdentifiers.has(normalizedIdentifier)) {
        return null;
      }
      return productByIdentifier.get(normalizedIdentifier) ?? null;
    },
  };
}

const configuredResolver = createPremiumProductResolver({
  premium_monthly:
    process.env.EXPO_PUBLIC_REVENUECAT_MONTHLY_PRODUCT_ALIASES,
  premium_annual:
    process.env.EXPO_PUBLIC_REVENUECAT_ANNUAL_PRODUCT_ALIASES,
  premium_lifetime:
    process.env.EXPO_PUBLIC_REVENUECAT_LIFETIME_PRODUCT_ALIASES,
});

export function resolvePremiumProductId(
  identifier: string | null | undefined,
): PremiumProductId | null {
  return configuredResolver.resolve(identifier);
}

export function findPremiumEntitlement<T extends RevenueCatPremiumEntitlement>(
  activeEntitlements: Record<string, T>,
  preferredEntitlementId: string,
): T | null {
  const preferredEntitlement = activeEntitlements[preferredEntitlementId];
  if (preferredEntitlement?.isActive) {
    return preferredEntitlement;
  }

  const mappedActiveEntitlement = PREMIUM_ENTITLEMENT_PRODUCT_PRIORITY
    .map((productId) =>
      Object.values(activeEntitlements).find(
        (entitlement) =>
          entitlement.isActive &&
          resolvePremiumProductId(entitlement.productIdentifier) === productId,
      ),
    )
    .find((entitlement) => entitlement !== undefined);
  return mappedActiveEntitlement ?? null;
}

export function getConfiguredProductIdentifiers(
  productId: PremiumProductId,
): readonly string[] {
  return configuredResolver.getConfiguredProductIdentifiers(productId);
}

export function getPremiumPlanKey(
  productId: PremiumProductId | null | undefined,
): PremiumPlanKey | null {
  return productId ? PLAN_KEY_BY_PRODUCT_ID[productId] : null;
}

export function isBackendPremiumProductAligned(
  activeRevenueCatProductId: PremiumProductId | null,
  backendProductId: PremiumProductId | null,
): boolean {
  return Boolean(
    backendProductId &&
      (!activeRevenueCatProductId ||
        activeRevenueCatProductId === backendProductId),
  );
}
