# Frontend

## Recipe locale rendering · 2026-08-21

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: VI/EN recipe detail content · Source: current mobile code, automated checks and Android emulator runtime

- Recipe detail renders cached content for the active locale. If missing, it remains viewable with original text while fetching once, then replaces modal-local state immediately and caches the response in the list.

## V2 mobile surfaces · 2026-08-20

> 2026-08-20 · Status: PENDING_USER_TEST · Scope: Diary, Scan, Recipe, preferences and Premium insights · Source: current TypeScript and automated checks

- Diary expands meal/day macros, fiber, goals and remaining values; free users see a locked Premium preview.
- Scan and Recipe use neutral Lavender-bordered micronutrient panels without unapproved nutrient colors.
- `/preferences` separates cuisine/diet/allergy from language; `/nutrition-insights` shows grounded Coach output and weekly reporting.
- `/transfer-device` continues the email-link flow for one-device enforcement.

> 2026-07-29 · Status: TRIAGED · Scope: frontend P0+P1 current screens/state/flows · Source: user-approved P0/P1, current Expo routes, stores, API/types and recorded checks

> 2026-08-05 · Status: IN_PROGRESS · Scope: subscription lifecycle MVP mitigation · Source: current mobile implementation, owner decision and executed local checks

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: Supabase email verification and forgot/reset password UI · Source: current mobile implementation and executed TypeScript/i18n checks

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: Expo Go iOS LAN/API development connectivity · Source: current mobile scripts/config and executed LAN connectivity checks

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: mobile design-system rollout and global light/dark theme · Source: current Expo implementation, local contract checks and Android resource compilation

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: Daily Overview card redesign (270° arc progress gauge, weekday strip T2–T6, macro bars for Protein/Carb/Fat) · Source: current Expo implementation, TypeScript static checks

> 2026-08-16 · Status: PENDING_USER_TEST · Scope: Settings root Stack navigation and native Back behavior · Source: current Expo Router tree and executed TypeScript/iOS bundle checks

> 2026-08-18 · Status: PENDING_USER_TEST · Scope: V1 Recipe accordion/localization, Home truth states and Profile confirmation · Source: current implementation and local automated checks

## Screens và entry points

| Entry/screen | Responsibility | API/state boundary |
|---|---|---|
| `mobile/app/_layout.tsx` | Wait for i18n/auth, initialize subscription and guard login/onboarding/tabs | `authStore`, `subscriptionStore`, Expo Router segments |
| `mobile/app/(auth)/login.tsx`, `register.tsx`, `verify-email.tsx` | Supabase email/password, Google, phone validation, unverified-email guard and confirmation resend | `authStore`; backend sync happens only after a normal verified session |
| `mobile/app/(auth)/forgot-password.tsx`, `reset-password.tsx` | Send reset email, establish recovery session from deep link, update password and sign out locally | Supabase `resetPasswordForEmail`, callback code/token, `updateUser` |
| `mobile/app/(auth)/onboarding.tsx` | Multi-step identity/body/activity/goal/deadline form and result review | Local deadline helper → `/auth/onboarding` → active goal |
| `mobile/app/(tabs)/index.tsx` | Daypart greeting, signed calorie state, macro grams/targets, three real actions, meals and cache/error/skeleton states | `foodStore.dailySummary`, current profile |
| `mobile/app/(tabs)/diary.tsx` | Meal journal with calendar action, meal sections, food cards, daily summary and Add Food bottom sheet | `/food-logs/daily`, `/dates-with-logs`, search/create/delete |
| `mobile/app/(tabs)/profile.tsx` | Profile/goal editing with read-only recommendation confirmation plus current plan/quota | profile/weight-goal APIs, usage/subscription stores |
| `mobile/app/(tabs)/scan.tsx` | Empty scan, hero result sheet and saved-success states; preserves quota/paywall/confirm behavior | `getAIQuotaExhaustedDetail`, `PaywallModal` web hoặc `/paywall` native |
| `mobile/app/(tabs)/recipes.tsx` | Recipe list/detail, locale-aware title/body cache, create/confirm/optimize/save/pin | Recipe API, `foodStore`, `localized_recipe_texts` |
| `mobile/app/settings.tsx` | Root Stack child for language, global light/dark appearance, policy links and sign-out | `authStore.setLocale/signOut`, `themeStore`, i18n |
| `mobile/app/paywall.tsx` | Render current product/lifecycle, lock active/unknown purchase, manage plan, purchase/restore khi eligible | RevenueCat store + generated `quotaPolicy` |
| `mobile/app/(tabs)/_layout.tsx` | Tab-level auth/onboarding guard and five canonical visible tabs | Supabase session + backend user state |

## Component/module

| Module | Responsibility | Source |
|---|---|---|
| `mobile/stores/authStore.ts` | Session/backend user, email confirmation resend, password recovery, active/history goals, onboarding/profile updates and locale | Supabase + auth/profile APIs |
| `mobile/stores/foodStore.ts` | Daily/calendar cache, food search/log mutations, scan state and saved recipe list | Food/diary/scan/recipe APIs |
| `mobile/stores/usageStore.ts` | Load/cache `UsageSummaryResponse`, silent refresh và expose loading/error | `refreshUsage()` |
| `mobile/stores/themeStore.ts`, `mobile/constants/theme.ts` | Persist global light/dark mode and expose adaptive Teal–Coral–Lavender semantic tokens on iOS, Android and web | `secureStorage`, React Native `Appearance`, native color resources |
| `mobile/lib/quota.ts` | Parse structured `ai_quota_exhausted`, format reset date và identify premium plan | Client error/presentation helper |
| `mobile/lib/subscriptionPurchasePolicy.ts` | Chuẩn hóa purchase state `active`/`eligible`/`unknown` để fail closed nhất quán | Paywall, Profile, subscription store |
| `mobile/constants/quotaPolicy.generated.ts` | Presentation manifest generated từ backend; không phải enforcement | `policy_version = "2026-07-29"` |
| `mobile/stores/subscriptionStore.ts` | RevenueCat init, current offering, fail-closed repurchase guard, purchase/restore, backend sync và safe error logging | Native payment orchestration |
| `mobile/lib/api.ts`, `mobile/types/api.ts` | Typed API calls, Bearer + `Accept-Language`, base URL and normalized errors | Axios interceptor/contracts |
| `mobile/lib/home.ts`, `mobile/lib/recipe.ts` | Pure calorie/cache/daypart and recipe name/step/accordion rules | Home/Recipe screens and Node tests |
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
- Main tabs follow the fixed order Home → Diary → Scan → Recipe → Profile. Settings is a root Stack child reached from Profile; Paywall is a root modal route.
- Native Scan/Recipes quota exhaustion opens `/paywall`; web Scan keeps `PaywallModal` and directs to Profile/checkout behavior.
- Profile and Paywall can retry `refreshUsage`; purchase/restore refreshes usage after backend sync.
- Settings uses `/settings`, native Back/swipe-back and safe-area padding; it remains unrelated to quota enforcement.
- Root tab screens do not render a fake Back action; sub/detail screens use Back, while modal sheets retain their close interaction.

## Theme và localization baseline

- Vietnamese is the first-run default and fallback language; a previously saved explicit language remains authoritative.
- Settings persists `light` or `dark` globally. Root layout waits for theme initialization and synchronizes status-bar appearance before rendering application routes.
- Light and dark semantic tokens are centralized in `mobile/constants/theme.ts`; Android mirrors them in `values/colors.xml` and `values-night/colors.xml`.
- Android adaptive colors resolve the app resource first and a built-in/native resource second, preventing a newer Metro bundle from crashing an older installed development binary before it is rebuilt.
- Small teal copy and filled controls use `primaryCTA`; AI/Premium surfaces use Lavender with contrast-safe text. Device visual/UAT evidence is still pending.

## Layout baseline

- The owner screenshots define component hierarchy and spacing, not only palette. Implemented states are Home, Add Food sheet, Diary, Scan empty/result/success, Recipe list/create/dish confirmation/detail.
- Screen content is constrained to a phone-first column; dashboard metrics use a two-column grid, food/recipe records use large white cards, and primary actions remain full-width or floating where shown in the reference.
- API payloads, quota reservation/refund, paywall routing, scan confirmation, diary mutations and recipe persistence are unchanged. Pixel comparison on authenticated light/dark device screens remains pending.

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
- Profile first calls the read-only recommendation endpoint. Keeping the current goal writes `/profiles/me`; only explicit acceptance calls `/profile/weight-goal` and replaces the selected target.

## Mapping đến API, feature và test

| UI area | Backend contract | Evidence |
|---|---|---|
| Root/Auth/Onboarding | Supabase confirmation/resend/recovery + `/auth/sync`, `/auth/onboarding`, active goal | `typecheck`/`i18n:check` PASS; real email, provider redirect and device deep-link UAT pending |
| Dashboard/Diary | `/food-logs/*` with same-day cache rule and pure calorie-state tests | `test:v1`, typecheck; device visual UAT pending |
| Profile goal/deadline | `/profiles/me`, recommendation preview, explicit `/profile/weight-goal` | Backend focused tests + typecheck; device alert UAT pending |
| Profile quota panel | `GET /api/v1/usage/summary` | Source + `npm.cmd run ui:check`; no device runtime |
| Scan quota | `POST /api/v1/ai-scan/` structured 429 | Source + `ui:check`; `backend/tests/test_ai_scan.py` is empty |
| Recipes V1 | localized metadata, stable step accordion and shared pool | Backend recipe tests + mobile `test:v1`; device/restart UAT pending |
| Paywall plan/allowance/lifecycle | generated manifest + RevenueCat offering/customer state | `typecheck`, `i18n:check`, `subscription:check`, `ui:check` PASS; Development Build purchase/restore/guard UAT pending |
| API language/auth headers | `mobile/lib/api.ts` | `npm.cmd run typecheck`, `i18n:check` |
| Expo Go development connectivity | Metro LAN + backend `/health` qua native API URL | `api:check:device`, `typecheck` PASS; iPhone UAT pending |
| Global mobile theme/navigation | No backend contract change | `typecheck`, `i18n:check`, `ui:check`, `subscription:check`, `quota:check` PASS; Android `:app:processDebugResources` PASS; device visual UAT pending |

Các PASS nêu trên là P0 automated/static evidence đã ghi trong Test Matrix. P1 chỉ source-inspected và không chuyển thành `VERIFIED`, UAT hoặc production evidence.
