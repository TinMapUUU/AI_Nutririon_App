# Frontend

> 2026-07-29 · Status: TRIAGED · Scope: frontend P0+P1 current screens/state/flows · Source: user-approved P0/P1, current Expo routes, stores, API/types and recorded checks

> 2026-08-05 · Status: IN_PROGRESS · Scope: subscription lifecycle MVP mitigation · Source: current mobile implementation, owner decision and executed local checks

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: Supabase email verification and forgot/reset password UI · Source: current mobile implementation and executed TypeScript/i18n checks

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: Expo Go iOS LAN/API development connectivity · Source: current mobile scripts/config and executed LAN connectivity checks

## Screens và entry points

| Entry/screen | Responsibility | API/state boundary |
|---|---|---|
| `mobile/app/_layout.tsx` | Wait for i18n/auth, initialize subscription and guard login/onboarding/tabs | `authStore`, `subscriptionStore`, Expo Router segments |
| `mobile/app/(auth)/login.tsx`, `register.tsx`, `verify-email.tsx` | Supabase email/password, Google, phone validation, unverified-email guard and confirmation resend | `authStore`; backend sync happens only after a normal verified session |
| `mobile/app/(auth)/forgot-password.tsx`, `reset-password.tsx` | Send reset email, establish recovery session from deep link, update password and sign out locally | Supabase `resetPasswordForEmail`, callback code/token, `updateUser` |
| `mobile/app/(auth)/onboarding.tsx` | Multi-step identity/body/activity/goal/deadline form and result review | Local deadline helper → `/auth/onboarding` → active goal |
| `mobile/app/(tabs)/index.tsx` | Current-day dashboard, calories/macros, recent diary entries and shortcuts | `foodStore.dailySummary`, current profile |
| `mobile/app/(tabs)/diary.tsx` | Day/month selection, calendar indicators, grouped logs and deletion | `/food-logs/daily`, `/dates-with-logs`, delete |
| `mobile/app/(tabs)/profile.tsx` | Hiển thị current plan/quota; active hoặc unknown subscription chuyển về safe paywall thay vì web checkout | `useUsageStore`, `GET /usage/summary`, `subscriptionStore` |
| `mobile/app/(tabs)/scan.tsx` | Upload scan, parse structured quota error, refresh usage và route paywall | `getAIQuotaExhaustedDetail`, `PaywallModal` web hoặc `/paywall` native |
| `mobile/app/(tabs)/recipes.tsx` | Generate/identify/optimize, parse quota error, refresh usage và route paywall | Shared `recipe_ai` pool; `useUsageStore` |
| `mobile/app/(tabs)/settings.tsx` | Language, policy links and sign-out | `authStore.setLocale/signOut`, i18n |
| `mobile/app/paywall.tsx` | Render current product/lifecycle, lock active/unknown purchase, manage plan, purchase/restore khi eligible | RevenueCat store + generated `quotaPolicy` |
| `mobile/app/(tabs)/_layout.tsx` | Tab-level auth/onboarding guard and visible/hidden tab configuration | Supabase session + backend user state |

## Component/module

| Module | Responsibility | Source |
|---|---|---|
| `mobile/stores/authStore.ts` | Session/backend user, email confirmation resend, password recovery, active/history goals, onboarding/profile updates and locale | Supabase + auth/profile APIs |
| `mobile/stores/foodStore.ts` | Daily/calendar cache, food search/log mutations, scan state and saved recipe list | Food/diary/scan/recipe APIs |
| `mobile/stores/usageStore.ts` | Load/cache `UsageSummaryResponse`, silent refresh và expose loading/error | `refreshUsage()` |
| `mobile/lib/quota.ts` | Parse structured `ai_quota_exhausted`, format reset date và identify premium plan | Client error/presentation helper |
| `mobile/lib/subscriptionPurchasePolicy.ts` | Chuẩn hóa purchase state `active`/`eligible`/`unknown` để fail closed nhất quán | Paywall, Profile, subscription store |
| `mobile/constants/quotaPolicy.generated.ts` | Presentation manifest generated từ backend; không phải enforcement | `policy_version = "2026-07-29"` |
| `mobile/stores/subscriptionStore.ts` | RevenueCat init, current offering, fail-closed repurchase guard, purchase/restore, backend sync và safe error logging | Native payment orchestration |
| `mobile/lib/api.ts`, `mobile/types/api.ts` | Typed API calls, Bearer + `Accept-Language`, base URL and normalized errors | Axios interceptor/contracts |
| `mobile/lib/i18n.ts` | Bundled resources, remote pack loading and persisted language | i18next + `secureStorage` |

## State và biến quan trọng

| State | Meaning | Source/consumer |
|---|---|---|
| `authStore.session`, `backendUser`, `isOnboarded` | Auth/navigation source for root guard | Root/auth layouts |
| `authStore.activeWeightGoal`, `weightGoalHistory` | Current calculated goal and immutable snapshots | Onboarding/Profile |
| `foodStore.selectedDate`, `dailySummary`, `datesWithLogs` | Diary date/cache state | Dashboard/Diary/Scan confirm |
| `foodStore.scanResult`, `recipes` | Current scan draft and saved recipe collection | Scan/Recipes |
| `usageSummary.plan` | Effective plan returned by backend | Profile/Paywall |
| `usageSummary.quotas.nutrition_scan` | Scan request count/remaining/reset | Profile/Scan |
| `usageSummary.quotas.recipe_ai` | Shared recipe allowance/remaining/reset | Profile/Recipes |
| `usageStore.isLoading`, `usageStore.error` | Loading/retry state, not entitlement proof | Profile/Paywall |
| `subscriptionStore.currentPlanProductId` | Canonical current RevenueCat product | Paywall selected card/current badge |
| `subscriptionStore.isPremium`, `willRenew`, `expirationDate` | Active entitlement và recurring/Lifetime lifecycle copy | Paywall purchase lock, renewal/expiration warning |
| `quotaPolicy.plans` | Presentation limits/reset semantics | Paywall copy only; backend remains source of truth |

## Navigation

- No session allows Login/Register, email verification and password-recovery entry routes. Recovery session stays on Reset Password; other sessions without completed backend profile go to Onboarding, and onboarded auth routes redirect to tabs.
- Main tabs own Dashboard, Diary, Scan, Recipes and Profile. Settings is hidden from tab bar but reachable from Profile; Paywall is a root modal route.
- Native Scan/Recipes quota exhaustion opens `/paywall`; web Scan keeps `PaywallModal` and directs to Profile/checkout behavior.
- Profile and Paywall can retry `refreshUsage`; purchase/restore refreshes usage after backend sync.
- Settings remains a hidden tab route and is unrelated to quota enforcement.

## Error/loading/empty states

- Development entry `npm start` chạy Expo Go Metro ở LAN mode; `start:clear` giữ cùng target/mode khi cần xóa Metro cache. Physical iOS/Android dùng `EXPO_PUBLIC_API_URL_NATIVE` với LAN IP của máy, không dùng `localhost` hoặc Android-only `10.0.2.2`.
- API base URL prefers `EXPO_PUBLIC_API_URL_NATIVE` or detected Expo LAN host on native; web/default falls back to `EXPO_PUBLIC_API_URL` or localhost.
- `getApiErrorMessage()` normalizes nested FastAPI/Axios errors and distinguishes network failures; stale/cancelled diary requests do not replace newer state.
- `getAIQuotaExhaustedDetail()` reads structured `detail.code`, `feature`, `plan`, `limit`, `used`, `remaining`, `reset_at`; UI does not rely on a legacy string message.
- Scan/Recipes show a paywall/upgrade action on `429 ai_quota_exhausted`, refresh usage after an action and keep non-quota errors separate.
- Paywall suppresses raw RevenueCat/backend exception text and shows localized safe copy.
- Active Premium không còn CTA switch-plan: package selection bị khóa và CTA chuyển sang `Quản lý gói`. Unknown/uninitialized/error state fail closed với retry verification.
- Recurring Premium hiển thị renewal date hoặc expiration warning theo `willRenew`; Lifetime hiển thị copy riêng và không có expiration warning.
- Profile renders loading skeleton, retry action and an error state when usage summary cannot load.
- No device purchase/restore/cancellation result is claimed here; that evidence remains `UNKNOWN`.

## Deadline và weight-goal UI

- Onboarding `validateTargetDeadline()` categorizes safe/warning/danger. Danger blocks progression; warning requires explicit risk acceptance; maintain skips target/deadline requirements.
- Profile `validateProfileDeadline()` blocks saving a danger deadline and can apply a suggested date.
- Both are local UI helpers. Although `mobile/lib/api.ts` defines `validateDeadline()`, current screen source does not call it.
- Save paths call `/auth/onboarding`, `/profile/weight-goal` or `/profiles/me`; backend recalculation is authoritative and returned goal values replace local drafts.

## Mapping đến API, feature và test

| UI area | Backend contract | Evidence |
|---|---|---|
| Root/Auth/Onboarding | Supabase confirmation/resend/recovery + `/auth/sync`, `/auth/onboarding`, active goal | `typecheck`/`i18n:check` PASS; real email, provider redirect and device deep-link UAT pending |
| Dashboard/Diary | food search and `/food-logs/*` daily/calendar/mutations | Source inspection; empty `test_foods.py` remains no coverage |
| Profile goal/deadline | `/profiles/me`, `/profile/weight-goal*`; exposed deadline endpoint not currently called | Source inspection |
| Profile quota panel | `GET /api/v1/usage/summary` | Source + `npm.cmd run ui:check`; no device runtime |
| Scan quota | `POST /api/v1/ai-scan/` structured 429 | Source + `ui:check`; `backend/tests/test_ai_scan.py` is empty |
| Recipes quota | recipe AI routes, shared pool | Source + `ui:check`; no dedicated backend recipe test |
| Paywall plan/allowance/lifecycle | generated manifest + RevenueCat offering/customer state | `typecheck`, `i18n:check`, `subscription:check`, `ui:check` PASS; Development Build purchase/restore/guard UAT pending |
| API language/auth headers | `mobile/lib/api.ts` | `npm.cmd run typecheck`, `i18n:check` |
| Expo Go development connectivity | Metro LAN + backend `/health` qua native API URL | `api:check:device`, `typecheck` PASS; iPhone UAT pending |

Các PASS nêu trên là P0 automated/static evidence đã ghi trong Test Matrix. P1 chỉ source-inspected và không chuyển thành `VERIFIED`, UAT hoặc production evidence.
