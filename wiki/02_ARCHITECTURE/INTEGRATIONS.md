# Integrations

## Account deletion integration boundary · 2026-08-25

> 2026-08-25 · Status: PENDING_USER_TEST · Scope: Supabase Admin delete, public CORS and external subscription records · Source: current backend/web code and local tests

Supabase is the live-session authority for both account deletion and `/auth/sync`; deletion uses the server-only service key and accepts provider `404` as idempotent. PostgreSQL holds application data, while App Store/Google Play/RevenueCat records and subscription cancellation remain provider-owned. `nutritionhealth.id.vn` is an allowed source value in code/examples, but the existing Render `CORS_ORIGINS` environment must be changed manually before the public form can work.

> 2026-07-29 · Status: TRIAGED · Scope: integrations P0 Supabase/RevenueCat/OpenAI · Source: user-approved P0, current code/config/migrations/checks

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: Supabase email confirmation, resend and password recovery redirect · Source: current mobile implementation and executed local checks

## Dịch vụ ngoài

| Integration | Mục đích | Client/server boundary | Failure handling | Feature | Risk |
|---|---|---|---|---|---|
| Supabase Auth | Identity, session, email confirmation and password recovery | Mobile sign-up/sign-in/resend/reset/update; recovery callback uses `ainutrition://reset-password`; backend `security.py` verification unchanged | Unverified login routes to confirmation screen; invalid/expired recovery link shows safe retry; backend invalid token remains `401` | Auth/onboarding | Supabase redirect allow-list and real email/device deep link require provider UAT; runtime not verified |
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
- `ainutrition://reset-password` must be allowed in the Supabase project redirect configuration. This repository change does not prove email delivery, provider configuration or device handling.

### Evidence boundary

- Code/config/migration evidence: `backend/app/core/security.py`, `backend/app/services/payment_service.py`, `backend/app/services/usage_service.py`, migrations `009` and `012`, `mobile/services/revenueCatService.ts`, `mobile/stores/subscriptionStore.ts`.
- Mobile contract checks for the auth change: `typecheck` and `i18n:check` PASS. Prior `ui:check`, `subscription:check` and `quota:check` evidence is retained but was not rerun for this bounded change.
- Backend pytest collection is `BLOCKED` by missing local dependencies; integration/runtime/provider verification remains `UNKNOWN`.
