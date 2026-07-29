# Frontend

> 2026-07-29 · Status: TRIAGED · Scope: frontend P0 quota/payment/usage · Source: user-approved P0, current mobile code and executed checks

## Screens và entry points

| Entry/screen | P0 responsibility | API/state boundary |
|---|---|---|
| `mobile/app/(tabs)/profile.tsx` | Hiển thị current plan và quota progress; refresh usage khi focus/retry | `useUsageStore`, `GET /usage/summary`, `subscriptionStore` |
| `mobile/app/(tabs)/scan.tsx` | Upload scan, parse structured quota error, refresh usage và route paywall | `getAIQuotaExhaustedDetail`, `PaywallModal` web hoặc `/paywall` native |
| `mobile/app/(tabs)/recipes.tsx` | Generate/identify/optimize, parse quota error, refresh usage và route paywall | Shared `recipe_ai` pool; `useUsageStore` |
| `mobile/app/paywall.tsx` | Render current product, store price/intro và policy allowance; purchase/restore | RevenueCat store + generated `quotaPolicy` |
| `mobile/app/_layout.tsx`, `mobile/app/(tabs)/_layout.tsx` | Auth/onboarding/tab guards | Supabase session + backend user state |

## Component/module

| Module | Responsibility | Source |
|---|---|---|
| `mobile/stores/usageStore.ts` | Load/cache `UsageSummaryResponse`, silent refresh và expose loading/error | `refreshUsage()` |
| `mobile/lib/quota.ts` | Parse structured `ai_quota_exhausted`, format reset date và identify premium plan | Client error/presentation helper |
| `mobile/constants/quotaPolicy.generated.ts` | Presentation manifest generated từ backend; không phải enforcement | `policy_version = "2026-07-29"` |
| `mobile/stores/subscriptionStore.ts` | RevenueCat init, current offering, purchase/restore, backend sync và safe error logging | Native payment orchestration |
| `mobile/lib/api.ts` | Bearer token + `Accept-Language`; API base URL resolution including native URL | Axios interceptor |

## State và biến quan trọng

| State | Meaning | Source/consumer |
|---|---|---|
| `usageSummary.plan` | Effective plan returned by backend | Profile/Paywall |
| `usageSummary.quotas.nutrition_scan` | Scan request count/remaining/reset | Profile/Scan |
| `usageSummary.quotas.recipe_ai` | Shared recipe allowance/remaining/reset | Profile/Recipes |
| `usageStore.isLoading`, `usageStore.error` | Loading/retry state, not entitlement proof | Profile/Paywall |
| `subscriptionStore.currentPlanProductId` | Canonical current RevenueCat product | Paywall selected card/current badge |
| `quotaPolicy.plans` | Presentation limits/reset semantics | Paywall copy only; backend remains source of truth |

## Navigation

- Native Scan/Recipes quota exhaustion opens `/paywall`; web Scan keeps `PaywallModal` and directs to Profile/checkout behavior.
- Profile and Paywall can retry `refreshUsage`; purchase/restore refreshes usage after backend sync.
- Settings remains a hidden tab route and is unrelated to quota enforcement.

## Error/loading/empty states

- `getAIQuotaExhaustedDetail()` reads structured `detail.code`, `feature`, `plan`, `limit`, `used`, `remaining`, `reset_at`; UI does not rely on a legacy string message.
- Scan/Recipes show a paywall/upgrade action on `429 ai_quota_exhausted`, refresh usage after an action and keep non-quota errors separate.
- Paywall suppresses raw RevenueCat/backend exception text and shows localized safe copy.
- Profile renders loading skeleton, retry action and an error state when usage summary cannot load.
- No device purchase/restore/cancellation result is claimed here; that evidence remains `UNKNOWN`.

## Mapping đến API, feature và test

| UI area | Backend contract | Evidence |
|---|---|---|
| Profile quota panel | `GET /api/v1/usage/summary` | Source + `npm.cmd run ui:check`; no device runtime |
| Scan quota | `POST /api/v1/ai-scan/` structured 429 | Source + `ui:check`; `backend/tests/test_ai_scan.py` is empty |
| Recipes quota | recipe AI routes, shared pool | Source + `ui:check`; no dedicated backend recipe test |
| Paywall plan/allowance | generated manifest + RevenueCat offering | `subscription:check`, `quota:check`; purchase/restore device test pending |
| API language/auth headers | `mobile/lib/api.ts` | `npm.cmd run typecheck`, `i18n:check` |

Các check pass ở trên là automated/static checks chạy trong phiên sync; không chuyển thành `VERIFIED`, UAT hoặc production evidence.
