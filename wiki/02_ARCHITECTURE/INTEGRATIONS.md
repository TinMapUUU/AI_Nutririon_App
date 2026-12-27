# Integrations

> 2026-10-05 · Status: PENDING_USER_TEST · Scope: RevenueCat entitlement, quota backend và quyền Premium UI cho mọi plan · Source: người dùng báo quota 300/60 nhưng màn hình khóa; client sửa theo backend entitlement, chờ AAB mới và account retest

> 2026-10-02 · Status: IN_PROGRESS · Scope: YouTube public metadata/thumbnail degradation and RevenueCat Android catalog mapping · Source: user production failure, live CDN/OpenAI probe and automated regression; redeploy/device UAT pending

## YouTube và RevenueCat provider boundary · 2026-10-02

- YouTube oEmbed/watch page có thể bị chặn theo IP máy chủ dù video công khai. Backend ưu tiên metadata có cấu trúc; riêng reason chống bot mới được chuyển sang thumbnail `i.ytimg.com` dựng từ video ID hợp lệ và phân tích bằng Vision. Private/deleted/unavailable thật không dùng fallback này.
- RevenueCat Android base-plan identifiers dùng dạng có dấu `:` và được map chính xác sang plan logic ở cả mobile/backend. Alias có default đã kiểm thử và vẫn cho phép mở rộng qua environment variable.
- Product Catalog không chứng minh Current Offering đã gắn đủ package. Dashboard Offering, Google Play base plan, localized price, purchase, restore và entitlement sync vẫn là provider/runtime gate trước khi đóng bug.

### Định danh entitlement đang hoạt động · 2026-10-05

Mobile và backend chấp nhận entitlement `premium` đã cấu hình hoặc một entitlement RevenueCat đang hoạt động có product identifier phân giải thành SKU/alias Premium đã biết. Cách này xử lý entitlement ID khác nhau mà không cấp quyền dựa trên Offering/giá; product ID chưa map vẫn fail closed. Vẫn cần artifact Play mới và kiểm tra lại bằng tài khoản thật.

RevenueCat Test Store và Google Play Production dùng môi trường/store context riêng; giao dịch Test Store không tự chứng minh entitlement Production. Trong app đã cài, backend `/payments/entitlement` và `/usage/summary` của cùng user cần phản ánh trạng thái Premium. Public direct-image URL hiện được tải an toàn và gửi tới Vision; URL website cần server truy cập được, còn trang chặn bot/login không thể được bảo đảm.

> 2026-10-01 · Status: VERIFIED · Scope: Supabase device-transfer magic-link redirect · Source: Android real-email callback runtime, current mobile source and official Supabase redirect/deep-link documentation

## Device-transfer email redirect · 2026-10-01

Android UAT ban đầu kết thúc tại `https://nutritionhealth.id.vn/#...`; source cho thấy mobile gửi redirect có query email không khớp URL exact. Sau exact-URL patch, email thật đã mở trực tiếp Mupy và root Linking nhận `type` cùng access/refresh token pair. Điều này runtime-xác nhận Supabase allow-list/template hiện bàn giao đúng `ainutrition://transfer-device`; email không còn nằm trong redirect.

App xử lý PKCE code, token hash và implicit token pair trên đúng app-owned route. Callback/session provider đã PASS; blocker hiện tại chuyển sang production backend `/auth/sync`, nơi bản deploy cũ làm rơi `amr`/`iat` sau live Supabase verification. Backend patch giữ live verification và bảo toàn hai claim với `sub` binding; cần deploy rồi tạo link mới để hoàn tất UAT.

> 2026-08-28 · Record: AUDIT · Scope: Supabase client key, Google OAuth provider boundary and API URL configuration · Source: current metadata scan, Git comparison and local tests

## Supabase Google OAuth boundary - 2026-08-28

> 2026-08-28 - Status: BLOCKED_BY_EXTERNAL_CONFIG - Scope: Google provider configuration, mobile callback and `/auth/sync` - Source: current source/config inspection and executed local tests

- Google authentication stays inside the existing Supabase Auth boundary: Google -> Supabase callback -> `ainutrition://auth/callback` -> mobile code exchange/session restore -> existing `/api/v1/auth/sync`.
- The mobile client supports the PKCE authorization-code query and the existing implicit token fragment fallback. `syncBackend(session)` remains the only backend account-sync path; the backend derives identity from the verified Supabase JWT and rejects UID/email mismatches without client-side merging.
- Android callback completion is lifecycle-safe: the `/auth/callback` route consumes initial and live Linking URLs, while browser results call the same idempotent completer. A repeated callback is not exchanged/synced twice; a backend outage preserves the established Supabase session for retry.
- Google Web OAuth client credentials belong in Supabase Provider settings. They must not be copied into `mobile/.env`, `EXPO_PUBLIC_*`, `app.json`, `eas.json` or React Native source. No dashboard mutation was performed.
- The app scheme/package are already present in `app.json`; this bounded TypeScript patch requires no native rebuild. Google provider/client setup and real Android dev-client execution are still required before release readiness.
- Current mobile `.env` and EAS preview/production Supabase client values use the `sb_publishable_` prefix. A legacy `service_role` JWT remains in Git history at the old `mobile/eas.json` values and requires owner-controlled revocation/rotation before release; no secret value is recorded here. See the [client-key audit](../06_REPORTS/v1_history/2026-08-28-supabase-key-google-config-audit.md).

## Google OAuth UX finalization - 2026-08-28

> 2026-08-28 - Status: PENDING_USER_TEST - Scope: account chooser, duplicate callback and logout boundary - Source: current mobile source, regression tests and local quality gates

- The provider request now includes `prompt=select_account` within the existing Supabase OAuth options. Mupy logout remains `supabase.auth.signOut()` plus local cleanup; no Google-global logout or cookie API is added.
- The shared callback completer checks current Supabase session truth for duplicate/already-consumed callbacks and keeps backend sync idempotent. The callback screen keeps `processing -> success|error` terminal ordering, ignores stale errors after success/navigation and does not fail on a null/unrelated initial URL. Provider errors and invalid callbacks still fail closed when no session exists.
- Mobile `test:v1` is 54/54 with TypeScript, i18n, theme and UI checks passing. Provider dashboard and Android dev-client UAT remain external gates; no native rebuild is required.

## Account deletion integration boundary · 2026-08-25

> 2026-08-25 · Status: PENDING_USER_TEST · Scope: Supabase Admin delete, public CORS and external subscription records · Source: current backend/web code and local tests

Supabase is the live-session authority for both account deletion and `/auth/sync`; deletion uses the server-only service key and accepts provider `404` as idempotent. PostgreSQL holds application data, while App Store/Google Play/RevenueCat records and subscription cancellation remain provider-owned. `nutritionhealth.id.vn` is an allowed source value in code/examples, but the existing Render `CORS_ORIGINS` environment must be changed manually before the public form can work.

> 2026-07-29 · Status: TRIAGED · Scope: integrations P0 Supabase/RevenueCat/OpenAI · Source: user-approved P0, current code/config/migrations/checks

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: Supabase email confirmation, resend and password recovery redirect · Source: current mobile implementation and executed local checks

## Dịch vụ ngoài

| Integration | Mục đích | Client/server boundary | Failure handling | Feature | Risk |
|---|---|---|---|---|---|
| Supabase Auth | Identity, session, email confirmation, password recovery and Google OAuth | Mobile sign-up/sign-in/resend/reset/update/Google callback; recovery uses `ainutrition://reset-password`, Google uses `ainutrition://auth/callback`; backend `security.py` verification unchanged | Unverified login routes to confirmation screen; invalid/expired links and Google callback errors show safe retry; backend invalid token remains `401`; backend sync failure preserves session | Auth/onboarding | Supabase Google provider/client, redirect allow-list and real Android/device UAT remain external gates; runtime not verified |
| RevenueCat | Native purchase/restore, subscriber sync, webhook | Mobile SDK → backend `/payments/sync`; RevenueCat → webhook | `403` app-user mismatch; `503` missing/unknown mapping/config; `502` upstream; webhook `401`; event idempotency | Subscription/payments/quota | Exact product mapping required; no fallback to guessed plan |
| OpenAI | Remote GPT-4o food scan and recipe AI | Backend only; mobile sends API request to backend | Scan maps AI exception to `502`; recipe routes refund reservation and return controlled `422` | AI scan/recipes | API key/availability/cost; no key values in wiki |
| Local `.pth` model | Local food/recipe identification before remote AI | Backend app state loads model; mobile only sees response | Unavailable/low confidence falls through to remote path; local scan usage cost is `0.0` but still reserves request quota | AI scan/recipes | Calibration and model availability not runtime verified |
| Stripe | Existing web checkout/webhook path | Backend `subscriptions.py` and Stripe secret boundary | Webhook signature validation; payment production state not checked in this sync | Web subscription | Parallel RevenueCat/Stripe states require reconciliation |
| Redis | Rate-limit counter/TTL cho AI routes | Backend `app.state.redis` và `backend/app/core/rate_limit.py` | Fail-open hiện hành khi operational error; RL-02 startup policy ngoài scope | AI resource control | Raw identity key, outage cost exposure và broader anti-automation là residual risks |

### Quota and payment boundary

- Backend remains the source of truth for entitlement and quota enforcement. `mobile/constants/quotaPolicy.generated.ts` is presentation metadata generated from `backend/app/policies/quota_manifest.py`.
- `GET /usage/summary` and `GET /payments/usage` expose quota state for the authenticated user; mobile must not infer premium from package title or missing expiry.
- RevenueCat product aliases are server configuration. Unknown entitled product fails closed with `503`; no product identifier is invented or silently mapped.
- Web/native checkout paths are distinct. Native purchase/restore requires a Development Build; Expo Go/device/production success is not asserted from static source.

### Supabase email recovery boundary

- Registration without a session routes to `verify-email`; resend uses Supabase signup confirmation and does not expose tokens.
- Password reset email redirects to the existing custom scheme route. The app accepts a recovery `code` or access/refresh token fragment, creates the Supabase recovery session, calls `updateUser({ password })`, then clears the local session.
- The reset route waits for initial/live Linking delivery or an already valid session; `PASSWORD_RECOVERY` stays outside normal `/auth/sync`. Callback completion is idempotent and performs a final `getSession()` truth check before showing an invalid-link error. No recovery code, token or password is logged.
- `ainutrition://reset-password` must be allowed in the Supabase project redirect configuration. This repository change does not prove email delivery, provider configuration or device handling.

### Supabase Google OAuth configuration boundary

- Google Cloud must authorize the exact Supabase callback URL (`https://oxqmvrwgtkclbmevuzob.supabase.co/auth/v1/callback`) for a Web OAuth client. `ainutrition://auth/callback` is the post-Supabase app redirect and must not be entered as Google's authorized redirect URI.
- Supabase Authentication > Providers > Google must be enabled with that Web client ID/secret. Authentication > URL Configuration must allow `ainutrition://auth/callback` while retaining email verification, password recovery and device-transfer redirects.
- OAuth consent must request only `openid`, `email` and `profile`. Testing-mode projects admit only configured test users; intended Play/dev-client testers must be added manually.
- Same-email linking is not inferred by the mobile client. The backend's existing `/auth/sync` contract rejects a different verified Supabase UID for an existing email (`Identity mismatch`) and does not merge accounts.

### Evidence boundary

- Code/config/migration evidence: `backend/app/core/security.py`, `backend/app/services/payment_service.py`, `backend/app/services/usage_service.py`, migrations `009` and `012`, `mobile/services/revenueCatService.ts`, `mobile/stores/subscriptionStore.ts`.
- Mobile contract checks for the auth change: `typecheck`, `i18n:check`, `theme:check` and `ui:check` PASS; `test:v1` is 54/54, including callback lifecycle and duplicate/session regressions. Backend was not changed in this UX patch.
- Provider/device integration and production runtime verification remain `UNKNOWN`; local tests do not prove Google account-picker, deep-link delivery or dashboard configuration.
