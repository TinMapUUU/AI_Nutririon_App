# Integrations

> 2026-07-29 · Status: TRIAGED · Scope: integrations P0 Supabase/RevenueCat/OpenAI · Source: user-approved P0, current code/config/migrations/checks

## Dịch vụ ngoài

| Integration | Mục đích | Client/server boundary | Failure handling | Feature | Risk |
|---|---|---|---|---|---|
| Supabase Auth | Identity, session và token source | Mobile Supabase client; backend `security.py` verifies token | HS256 local nếu secret có; ES256/RS256 JWKS; remote `/auth/v1/user` fallback; invalid token `401` at API boundary | Auth/onboarding | Wrong issuer/audience/JWKS/service configuration; runtime not verified |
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

### Evidence boundary

- Code/config/migration evidence: `backend/app/core/security.py`, `backend/app/services/payment_service.py`, `backend/app/services/usage_service.py`, migrations `009` and `012`, `mobile/services/revenueCatService.ts`, `mobile/stores/subscriptionStore.ts`.
- Mobile contract checks passed in this sync: `typecheck`, `i18n:check`, `ui:check`, `subscription:check`, `quota:check`.
- Backend pytest collection is `BLOCKED` by missing local dependencies; integration/runtime/provider verification remains `UNKNOWN`.
