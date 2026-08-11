# Module workflows

> 2026-07-29 · Status: TRIAGED · Scope: P1 cross-layer module workflows · Source: user-approved P1, current mobile/backend/API/models

> 2026-08-03 · Status: VERIFIED · Scope: merged six-route AI rate-limit ordering · Source: merge `a4f7f9f`, current route dependencies and real-Redis integration evidence

> 2026-08-05 · Status: IN_PROGRESS · Scope: subscription lifecycle MVP mitigation · Source: owner decision, current mobile implementation and executed local checks

> 2026-08-10 · Status: VERIFIED · Scope: AUTH-02 `/auth/sync` JWT trust boundary · Source: current backend patch and executed auth/Docker regression tests

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: mobile email verification and password recovery workflow · Source: current mobile implementation and executed TypeScript/i18n checks

## Mapping module

| Module | Entry | Biến/state | Function/service | Điều hướng/caller | API/data | Feature |
|---|---|---|---|---|---|---|
| Auth/session | `mobile/app/_layout.tsx`, `(auth)/*` | `session`, recovery session, `backendUser`, `initialized`, `isOnboarded` | `signIn/signUp/resendSignUpConfirmation/requestPasswordReset/preparePasswordRecovery/updatePassword/syncBackend` | Root guard → login/verify/reset/onboarding/tabs | Supabase email/recovery; unchanged `/auth/sync`, `/auth/onboarding`, `/auth/me`; users/profile/subscription | Auth/onboarding |
| Onboarding/deadline | `(auth)/onboarding.tsx` | target weight/date, weekly rate, risk acceptance, activity info | local `validateTargetDeadline`; `completeOnboarding`; `create_weight_goal_snapshot`; `calculate_weight_goal` | Multi-step onboarding → result → tabs | `/auth/onboarding`; `user_profiles`, `weight_goals` | Initial nutrition goal |
| Profile/weight goal | `(tabs)/profile.tsx` | `activeWeightGoal`, history, draft deadline/activity/measurements | local `validateProfileDeadline`; `updateWeightGoal`; `updateProfileMeasurement`; calorie calculator | Profile edit/retry/paywall/settings | `/profile/weight-goal*`, `/profiles/me`; `weight_goals`, profile | Goal maintenance |
| Food/diary | Dashboard, Diary, Scan confirm | selected date, daily summary, calendar dates, cached requests | `foodStore.fetchDailySummary/fetchDatesWithLogs/createFoodLog/deleteFoodLog` | Dashboard/Diary/Scan | `/foods/*`, `/food-logs/*`; foods/logs/profile calorie goal | Nutrition diary |
| AI scan | `(tabs)/scan.tsx` | image, `scanResult`, quantity/meal/date, quota detail | `scanImage`, `_scan_food_impl`, local model/OpenAI, `quota_reservation`, `confirmScan` | Scan → confirm → diary or paywall | `/ai-scan/`, `/ai-scan/confirm`; scans/foods/logs/usage | Food recognition |
| Recipe AI/library | `(tabs)/recipes.tsx` | source draft, identified dish, generated/optimized recipe, saved recipes | URL/image/name generators, optimize, CRUD/pin, `logFromRecipe` | Recipes → editor/save/log/paywall | `/recipes/*`, `/food-logs/from-recipe`; recipes/logs/usage | Recipe workflow |
| Subscription/quota | Root, Paywall, Profile, Scan/Recipes | customer info, backend entitlement, current product, `isPremium`, `willRenew`, expiration, usage summary | `subscriptionStore`, `usageStore`, RevenueCat service, payment/usage services | Verified free → purchase; active → manage; unknown → retry; restore riêng; quota exhaustion → paywall | `/payments/*`, `/usage/summary`; subscription/events/logs/reservations | Payment/quota |
| Localization | Root, Settings, API interceptor | current locale/resources | `waitForI18nReady`, `setAppLanguage`, `Accept-Language`, language routes | Settings changes locale; every API request carries language | `/languages`, translations; `users.locale`, `language_packs` | i18n |

## Cross-layer invariants

- Mobile store state is presentation/cache state; backend JWT identity, entitlement and quota are authoritative.
- Unverified email never reaches backend sync. Password recovery events skip backend sync, remain on Reset Password, update through Supabase and clear the local recovery session before returning to Login.
- Deadline UI currently uses local validators. `mobile/lib/api.ts::validateDeadline()` exposes `/profile/validate-deadline`, but no screen caller is present; create/update paths still recalculate on backend.
- Food and recipe mutations refresh their primary state; calendar dots, usage and provider sync may retry independently.
- Subscription purchase fail closed khi state active hoặc unknown; store re-check active RevenueCat entitlement trước external purchase call. MVP không hỗ trợ switch-plan, không thay đổi restore/backend/quota contract.
- Recipe create/optimize and nutrition scan reserve quota before external work, then complete or refund through `usage_service.py`.
- RL-01/RL-03 bảo vệ đúng sáu AI routes theo thứ tự đã xác minh `verified authentication → rate limiter → quota/provider/business`; shared Redis lifecycle, counter/TTL atomicity và fail-open behavior đều `VERIFIED`. Multidimensional anti-automation vẫn là residual boundary.
- Source inspection confirms wiring only. No row represents UAT, Success or production verification.

## Nguồn legacy được bảo toàn

- [Legacy module reference](../_archive/legacy-2026-07-29/05-modules.md) giữ mapping module cũ để truy vết.
- [D1 redo recipes historical spec](../_archive/legacy-2026-07-29/08-d1-redo-recipes-spec.md) giữ target/checklist theo thời điểm; không phải accepted Decision, Success hoặc UAT. Workflow hiện hành do trang này và [API Flow](../02_ARCHITECTURE/API_FLOW.md) sở hữu.
