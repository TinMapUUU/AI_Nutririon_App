# Data flow

> 2026-07-29 · Status: TRIAGED · Scope: data P0 subscription/usage/quota · Source: user-approved P0, models/migrations/services

## Entity và ownership

| Entity | Owner/key | Purpose | Migration/model evidence |
|---|---|---|---|
| `subscriptions` | `users.id`, one subscription per user | RevenueCat/Stripe state, entitlement, product/store, period start/end, renewal/lifetime | `backend/app/models/subscription.py`, migration `009`, `012` |
| `revenuecat_events` | RevenueCat event `id` | Idempotency and payload audit for webhook | `RevenueCatEvent`, migration `009` |
| `usage_logs` | `users.id` + pool/action/time | Completed AI usage and estimated cost | `UsageLog`, migration `009` |
| `quota_reservations` | `users.id` + period/pool/status | Atomic in-flight quota reservation | `QuotaReservation`, migration `012` |
| `users` / `user_profiles` | Supabase UID | Identity mirror, profile and locale/security data | `User`, `UserProfile`, migration `011` |
| `ai_scans` / `recipes` | Current user | Scan history and recipe AI operations | `AIScan`, `Recipe`, route-level quota reservation |

## Create/read/update/delete flow

### Quota and usage lifecycle

1. AI/recipe endpoint resolves `Subscription` and a policy from `backend/app/policies/quota_manifest.py`.
2. `reserve_quota()` creates `quota_reservations` with `status=reserved`, policy plan key, period window, amount and expiry. PostgreSQL advisory transaction lock protects the check-and-reserve section.
3. Successful work changes the reservation to `completed` and inserts one `usage_logs` row. `credit_cost` is `0.0` for a matched local scan and route-specific for remote AI.
4. Exception or validation failure changes a live reservation to `refunded`. Expired reservations are refunded lazily during a later reservation check; no separate cleanup worker is identified.
5. Usage reads sum completed `usage_logs` plus non-expired `reserved` rows inside the authoritative window. `GET /usage/summary` and `GET /payments/usage` expose that read model.

### Subscription lifecycle

1. `/payments/sync` reads RevenueCat subscriber state after verifying the app-user ID equals the JWT user.
2. Exact product IDs/aliases map to a supported plan; unknown entitled products fail closed with `503`.
3. RevenueCat webhook stores an idempotency event and applies subscription state changes. Duplicate event IDs do not apply twice.
4. Entitlement is derived server-side by `is_entitled()` from status, expiry/lifetime and premium plan; mobile cannot self-grant quota.

## Validation và consistency

- Policy source is single-owned by `QUOTA_POLICIES`; mobile presentation is generated into `mobile/constants/quotaPolicy.generated.ts` and is not enforcement.
- `recipe_create` and `recipe_optimize` share the `recipe_ai` pool. Free uses `credit_cost`; premium plans use request count.
- Reset windows are explicit: Free scan is UTC day; Free recipe is UTC calendar month; premium monthly uses billing-cycle month; annual/lifetime use UTC calendar month.
- Reservation period has a database check `period_start < period_end`; amount must be positive. `UsageLog` is written only after completion.
- Subscription product mapping is fail-closed. Do not infer premium from a localized product title or from missing expiry alone.
- Auth identity remains tied to the JWT subject; `/auth/sync` rejects a body UID mismatch. Phone/email values are normalized/masked at API boundaries; secrets are not persisted in these entities.

## Retention/privacy

- `revenuecat_events.payload` is retained for webhook idempotency/audit; `usage_logs` stores cost metadata, not raw API keys or prompt contents.
- Diagnostic logs hash app-user IDs before logging. Do not copy `REVENUECAT_API_KEY`, Supabase keys, OpenAI keys or full `.env` into wiki.
- Retention period, deletion job and production database state are not defined by current code; mark as `UNKNOWN` until an accepted policy exists.

## Mapping đến API và feature

| API/feature | Data path | Verification boundary |
|---|---|---|
| `POST /ai-scan/` | `QuotaReservation` → local/GPT → `AIScan` + `UsageLog` | Static source confirmed; backend pytest blocked |
| Recipe AI endpoints | Shared `QuotaReservation(pool=recipe_ai)` → `UsageLog` | Static source confirmed; no dedicated recipe backend test |
| `/payments/sync`, webhook | RevenueCat → `Subscription` + `RevenueCatEvent` | Mapping/error tests exist but suite not collectable locally |
| `/usage/summary`, `/payments/usage` | `Subscription` + completed logs + live reservations | Route/schema/source confirmed |
| Mobile Profile/Scan/Recipes/Paywall | `usageStore` reads summary; `lib/quota.ts` parses 429; generated manifest renders allowance | Mobile checks pass; device/runtime/UAT not run |

### Migration evidence

- `backend/alembic/versions/009_revenuecat_usage_limits.py` adds RevenueCat fields, enum types, `revenuecat_events` and `usage_logs`.
- `backend/alembic/versions/012_atomic_ai_quota_reservations.py` adds reservation status enum, `current_period_start`, `quota_reservations` and indexes.
- This page records repository schema intent only; `alembic upgrade head` and live DB inspection were not run in this sync.
