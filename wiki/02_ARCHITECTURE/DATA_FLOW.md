# Data flow

## Recipe localized content · 2026-08-21

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: migration `015` · Source: Alembic head, PostgreSQL cache inspection and emulator runtime

- `recipes.localized_recipe_texts` stores locale-keyed recipe bodies in JSONB. Missing VI/EN content is generated once on detail open; existing source text remains the fallback.

## V2 persistence · 2026-08-20

> 2026-08-20 · Status: IN_PROGRESS · Scope: migration `014` · Source: Alembic head and PostgreSQL schema inspection

- Nutrition JSON snapshots store only sourced values; fiber is snapshotted separately for free summaries.
- Cuisine, dietary and allergy preferences live in `user_profiles`, separately from `users.locale`.
- A partial unique index permits one non-revoked `user_device_sessions` row per user; transfer challenges expire after 15 minutes.

> 2026-07-29 · Status: TRIAGED · Scope: data P0+P1 effective schema and migrations 001–012 · Source: user-approved P0/P1, ordered Alembic migrations, current models/services/routes

> 2026-07-30 · Status: VERIFIED · Scope: P0 auth/sync identity-to-data boundary · Source: current services/models and automated regression evidence

> 2026-08-18 · Status: PENDING_USER_TEST · Scope: Recipe localized-name metadata and Profile recommendation/write separation · Source: migration 013, current models/routes and automated tests

## Entity và ownership

| Entity | Owner/key | Purpose | Migration/model evidence |
|---|---|---|---|
| `users` | Supabase UID | Identity mirror, verified flags, locale, age/gender and onboarding state | Base `001`; expanded `002`, `006`, `011`; `models/user.py` |
| `user_profiles` | Unique `user_id` | Measurements, target/deadline, activity detail and current calorie/macro goals | Base `001`; expanded `002`, `005`, `010`; `UserProfile` |
| `weight_goals` | `user_id`, active/history snapshots | Calculated BMR/TDEE/calorie/macros, feasibility and suggested target date | Migration `005`; `models/weight_goal.py` |
| `language_packs` | Unique `locale` | Optional active remote translations/versioning | Migration `011`; `LanguagePack` |
| `food_database_vn` / `foods` | PTH class / UUID | Vietnamese model reference plus normalized/custom food catalogue | Base `foods` in `001`; VN table/links in `002`; scan tracking in `004` |
| `food_logs` | `user_id` + time, food-or-recipe source | Snapshot calories/macros per diary event | Base `001`; totals in `002`; recipe relation/XOR in `007` |
| `ai_scans` | `user_id` + scanned time | Local/GPT result, confidence/model timing, VN mapping and confirmation | Base `001`; tracking fields/indexes in `002` |
| `recipes` | `user_id`, pinned/update order | Legacy label/text plus optional localized names and locale-keyed recipe bodies | Base `001`; compact schema `008`; names `013`; localized content `015` |
| `meal_plans` | `user_id` + week | JSON plan placeholder from initial schema | Migration `001`; model exists, no current API consumer identified |
| `subscriptions` | Unique `user_id` | RevenueCat/Stripe state, entitlement, product/store, period start/end, renewal/lifetime | Base `001`; normalized `002`; RevenueCat `009`; period start `012` |
| `revenuecat_events` | RevenueCat event `id` | Idempotency and payload audit for webhook | `RevenueCatEvent`, migration `009` |
| `usage_logs` | `users.id` + pool/action/time | Completed AI usage and estimated cost | `UsageLog`, migration `009` |
| `quota_reservations` | `users.id` + period/pool/status | Atomic in-flight quota reservation | `QuotaReservation`, migration `012` |

## Create/read/update/delete flow

### Identity, profile và weight goal

1. `/auth/sync` verifies the JWT and derives identity from its `sub`/`email`; it rejects body UID/email mismatch or email collision, then creates/updates only that JWT user and ensures one profile plus one Free subscription. No account merge is performed from client email.
2. `/auth/onboarding` and explicit `/profile/weight-goal` updates call `create_weight_goal_snapshot()`; `/profiles/me` never creates a snapshot implicitly.
3. `/profile/weight-goal/recommendation` calculates a read-only preview; mobile asks before replacement.
4. Before a new snapshot, previous active rows are deactivated and calculated values are copied to `user_profiles`.
5. `GET /profile/weight-goal/active` may rebuild a missing active snapshot when required inputs exist.

### Food, diary, scan và recipe

1. Food search combines `foods` and active `food_database_vn`, de-duplicating VN mappings.
2. A food diary row snapshots nutrients from food quantity. A recipe diary row references an owned recipe, uses `servings_logged`, snapshots recipe kcal and stores zero macro values because the final recipe schema has no macro columns.
3. AI scan stores model/result metadata in `ai_scans`; confirm resolves/creates a `foods` row and optionally creates a diary row.
4. Recipe AI returns a generated draft; only explicit CRUD save creates `recipes`. Pin/update/delete are user-owned operations; `/food-logs/from-recipe` links a saved recipe to diary.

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

- Ordered migration chain is linear: `001 → 002 → 003 → 004 → 005 → 006 → 007 → 008 → 009 → 010 → 011 → 012 → 013`.
- Migration `003` converts persisted timestamps across core tables to timezone-aware UTC. Diary daily reads translate the requested UTC+7 day to UTC; month aggregation uses `Asia/Ho_Chi_Minh`.
- `user_profiles.user_id` and `subscriptions.user_id` are unique. User-owned core rows generally cascade on user delete; `foods.created_by` and `food_logs.recipe_id` use `SET NULL`.
- `food_logs.ck_food_logs_source_xor` allows a food source, a recipe source, or the migration-defined fallback with both IDs null and `servings_logged` present.
- Final recipe DB shape comes from `008`; transient `recipe_ingredients` and per-macro columns introduced by `007` are removed. `ck_recipes_source` permits `url` or `image`.
- Policy source is single-owned by `QUOTA_POLICIES`; mobile presentation is generated into `mobile/constants/quotaPolicy.generated.ts` and is not enforcement.
- `recipe_create` and `recipe_optimize` share the `recipe_ai` pool, but V2 makes optimization Premium-only; generation retains the existing quota policy.
- Reset windows are explicit: Free scan is UTC day; Free recipe is UTC calendar month; premium monthly uses billing-cycle month; annual/lifetime use UTC calendar month.
- Reservation period has a database check `period_start < period_end`; amount must be positive. `UsageLog` is written only after completion.
- Phone uniqueness is implemented by migration `011` as a partial unique index for non-null phone values; language-pack locale is unique.
- Subscription product mapping is fail-closed. Do not infer premium from a localized product title or from missing expiry alone.
- Auth identity remains tied to the verified JWT subject/email; `/auth/sync` rejects generic `403 Identity mismatch` for body UID/email mismatch or collision and does not merge accounts. Phone/email values are normalized/masked at API boundaries; secrets are not persisted in these entities.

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

| Revision | Down | Effective upgrade intent | Current consequence |
|---|---|---|---|
| `001_initial_schema` | — | Creates users, profiles, foods/logs, recipes, subscriptions, scans and meal plans plus initial enums/indexes | Foundation only; several shapes are superseded below |
| `002_final_schema` | `001` | Normalizes enums, dates/profile goals, VN food DB, nutrient snapshots, scan metadata and recipe metadata | Establishes most catalogue/scan/profile types |
| `003_align_timestamp_timezones` | `002` | Converts core persisted timestamps to timezone-aware using UTC | Current models use `DateTime(timezone=True)` |
| `004_add_food_scan_tracking` | `003` | Adds `foods.scan_count`, `last_scanned` | Food resolution can record scan activity |
| `005_add_weight_goals` | `004` | Adds profile target date and `weight_goals` snapshots/indexes | Active/history calorie-goal model |
| `006_add_user_age` | `005` | Adds `users.age`, backfills from DOB | Calculator can use stored age or DOB fallback |
| `007_recipes_diary_integration` | `006` | Normalizes recipe nutrition/ingredients and links recipe-backed food logs with XOR check | Transitional recipe tables/columns; diary relation remains |
| `008_recipes_redo_profile_optimization` | `007` | Replaces transitional recipe detail with compact `label/pinned/source/kcal/recipe_text/note`; removes ingredient table/macros | Final current recipe persistence |
| `009_revenuecat_usage_limits` | `008` | Adds subscription statuses/store/product/period end, webhook events and completed usage logs | RevenueCat entitlement and usage accounting |
| `010_activity_habit_details` | `009` | Adds activity type, sessions/week, minutes/session and workout style | Detailed TDEE/activity inputs |
| `011_i18n_user_security` | `010` | Adds phone/verification/locale and `language_packs` | Identity security fields and remote i18n |
| `012_atomic_ai_quota_reservations` | `011` | Adds recipe action enum values, subscription period start and checked/indexed reservations | Concurrent check-and-reserve lifecycle |
| `013_recipe_localized_names` | `012` | Adds nullable original/localized/source metadata and AI/USER check | Backward-compatible locale-aware Recipe titles |

Repository schema intent and local PostgreSQL are at Alembic head `013`. Upgrade `012 → 013` and a Recipe ORM read were runtime verified; downgrade and production schema remain `UNKNOWN`.

## Nguồn legacy được bảo toàn

- [Legacy database reference](../_archive/legacy-2026-07-29/02-database.md) là historical schema source. Chuỗi migration `001`–`012` và data ownership hiện hành do trang này sở hữu.
