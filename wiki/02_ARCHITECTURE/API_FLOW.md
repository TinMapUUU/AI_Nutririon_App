# API flow

> 2026-12-28 · Status: AUTOMATED_TESTED (Phase 4A++ Backend v2 Additive) · Scope: Gỡ mount `/api/v1/water-logs`, bỏ `water_ml`/`water_goal_ml` khỏi `GET /api/v1/nutrition/trends`, hợp nhất nguồn vi lượng trong `GET /api/v1/food-logs/daily` (AI Scan + USDA/VN DB/Recipe, thêm `micronutrient_covered_logs` & `micronutrient_sources`), thay `hydration_hero` bằng `nutrition_balance_3` (`150 XP`) trong `garden.py` và bổ sung `PATCH /api/v1/garden/theme` (kiểm tra quyền Premium `403 premium_required`) · Source: Docker Postgres 16 + Redis 7 (`249 passed, 3 skipped`)

## Hợp đồng Mupy v2 Phase 4A++ · 2026-12-28

- **`/api/v1/water-logs`:** Đã gỡ mount khỏi `app/api/router.py` (trả `404`). `TrendDayPoint` trên `GET /api/v1/nutrition/trends` chỉ còn `date`, `calories`, `calorie_goal`, `protein_g`, `carbs_g`, `fat_g`, `goal_hit`.
- **`GET /api/v1/food-logs/daily` (vi lượng hợp nhất):** Với từng `FoodLog`, ưu tiên vi chất đã xác minh từ `get_log_nutrients(log)` (USDA / VN DB / Recipe) quy đổi chuẩn về 11 khóa canonical (`vitamin_{a,c,d,e,b12}`, `calcium`, `iron`, `magnesium`, `potassium`, `zinc`, `phosphorus`); nếu không có thì fallback sang `AIScan.ai_result` (`ai_estimated`). Response bổ sung `micronutrient_covered_logs` và `micronutrient_sources`.
- **`GET /api/v1/garden/state` & `PATCH /api/v1/garden/theme`:** Mốc `nutrition_balance_3` (`150 XP`) thay `hydration_hero` (đếm ngày đạt ≥85% mục tiêu Protein hoặc ≥25 g Chất xơ; tổng XP tối đa giữ `550 XP` để Cấp 5 `500 XP` khả đạt). `PATCH /api/v1/garden/theme` nhận `{"theme": "classic" | "zen_bonsai" | "tropical_orchid"}` (`422` nếu sai tên, `403 {"error": "premium_required", "code": "premium_required"}` nếu Free chọn biome Premium).

> 2026-10-05 · Status: PENDING_USER_TEST · Scope: Entitlement backend ba plan và quét công thức từ direct image URL · Source: mobile 79/79, backend recipe/payment 16/16; production AAB/Render UAT pending

> 2026-10-02 · Status: IN_PROGRESS · Scope: Recipe URL metadata/vision fallback and RevenueCat sync mapping · Source: user production retest, backend 178/178, live thumbnail Vision and mobile 79/79; second deployment/device UAT pending

## YouTube URL và subscription product contract · 2026-10-02

```text
YouTube URL → canonical watch page → oEmbed/player/page metadata merge
→ playability OK: parse như hiện hành
→ playability lỗi + public title/description: degraded metadata fallback
→ lỗi chống bot + không có metadata: strict video ID → CDN thumbnail → GPT-4o Vision
→ private/deleted/unavailable hoặc ID sai: 422 YOUTUBE_UNAVAILABLE_ERROR

RevenueCat package product.identifier → exact known alias → logical premium plan
→ priceString hiển thị ở paywall → purchase/restore → backend sync cùng mapping
→ identifier lạ: fail closed
```

Hai flow giữ nguyên request/response schema. Vision chỉ nhận diện món từ thumbnail, không suy diễn transcript; mapping RevenueCat không biến package lạ thành gói mặc định.

## Fallback entitlement RevenueCat · 2026-10-05

```text
Entitlement đang hoạt động trong CustomerInfo/subscriber
→ ưu tiên entitlement "premium" đã cấu hình
→ nếu không có entitlement "premium", đối chiếu product ID của entitlement đang hoạt động với SKU/alias Premium đã biết
→ phân giải plan monthly/annual/lifetime và đồng bộ quota backend
→ product lạ hoặc không có entitlement hoạt động: không cấp Premium
```

Tải giá trên paywall vẫn độc lập với xác minh entitlement. Mobile và backend dùng chung hợp đồng product đã biết; chỉ tên entitlement bên ngoài không tự cấp quyền.

## Recipe URL website và ảnh trực tiếp · 2026-10-05

```text
URL public → xác thực scheme/host và từng redirect, giới hạn response body
→ Content-Type HTML: đọc JSON-LD/meta/text (YouTube thêm oEmbed/player/thumbnail fallback)
→ Content-Type image: kiểm chữ ký JPEG/PNG/WebP/GIF → data URL → GPT-4o Vision
→ private host, response quá lớn, image sai định dạng hoặc URL không truy cập được: controlled 422
```

## Quyền Premium trên mobile · 2026-10-05

Mobile mở feature theo backend `entitled=true` cùng subscription của user đã đăng nhập; không yêu cầu mobile phải tự map lại SKU trước khi tôn trọng quyền backend. Product mapping vẫn dùng cho plan display/sync; không entitlement thì các feature vẫn khóa.

> 2026-10-01 · Status: IN_PROGRESS · Scope: `/auth/sync` device-transfer completion · Source: Android callback runtime, backend source trace and 29 focused tests; production deploy pending

## Device-transfer sync contract · 2026-10-01

```text
Magic-link callback → Supabase token-pair session → POST /auth/sync
→ Supabase `/auth/v1/user` accepts the same bearer token
→ JWT `sub` must equal provider user ID
→ preserve `amr` + `iat` → compare OTP issuance with open challenge
→ revoke old device + activate current device → 200
```

Before deployment, production still returns `409 device_transfer_required` after the valid callback because the deployed remote verifier drops `amr`/`iat`. Missing proof remains fail-closed with the existing 409; identity mismatch becomes generic authentication failure. Request/response schema and error code do not change.

> 2026-09-11 · Status: PENDING_USER_TEST · Scope: batch food scan, quota reservation and idempotent diary save · Source: current code, focused tests and mobile quality gates

## Batch food scan contract · 2026-09-11

POST /api/v1/ai-scan/batch nhận multipart files gồm 1–5 ảnh. Backend validate upload trước, reserve quota nguyên tử theo số ảnh thực sự đủ điều kiện, rồi trả từng item theo image_index với status, scan_id, model_used, result hoặc error. Partial success không làm mất item thành công; retry một item chỉ gửi và tính một ảnh.

AI nutrition thiếu calories/macros không còn được mặc định về 0. Result thiếu hoặc calories_per_100g <= 0 trở thành nutrition_incomplete/ai_error và không được confirm. POST /ai-scan/confirm khóa scan row; scan đã có FoodLog trả lại log cũ, còn scan legacy đã confirmed nhưng chưa có log được phép tạo log thật một lần. Mobile chỉ mark saved sau response 201 và refresh daily summary/calendar.

> 2026-08-26 · Status: BLOCKED · Scope: auth/session, validation and production API flow · Source: current source, automated tests and HTTPS probes

## Auth, validation and production boundary · 2026-08-26

```text
Supabase session → refresh if needed → POST /auth/sync
  ├─ 401 verified by backend → clear local session and user-scoped caches
  └─ transient/network error → preserve Supabase session → show explicit Retry
```

`changePassword` gọi authenticated Supabase `updateUser`; recovery update password kết thúc bằng local sign-out/cache clear. AI scan và profile request/response values được Pydantic validate finite/range trước khi dùng. Native production resolver chỉ chấp nhận public HTTPS và không fallback localhost/private IP.

Production evidence hiện bất đối xứng: custom-domain health/CORS/deletion routes trả 200 sau cold start, nhưng configured direct Render hostname timeout 120 giây; chưa coi API production là verified.

## Account deletion API · 2026-08-25

> 2026-08-25 · Status: PENDING_USER_TEST · Scope: public request and authenticated deletion contracts · Source: routes/schemas/services and executed ASGI/local runtime tests

Public flow: browser reads one `mupy-api-base-url` meta setting → posts `{email}` → Redis applies 5/hour by hashed IP → PostgreSQL upserts `account_deletion_requests` → API returns the same `202` copy regardless of account existence. It never deletes from email input.

Hosting flow: FastAPI serves the packaged HTML directly for `GET/HEAD /delete-account` and `/delete-account.html`; neither route requires authentication or changes the `/api/v1` mount.

Authenticated flow: mobile interceptor sends Bearer token → backend verifies the live Supabase session and extracts `sub` → Redis user state is removed → user-owned PostgreSQL rows and matching provider-event/request rows are staged for deletion → Supabase Admin user is removed → DB commit succeeds → mobile clears user-scoped storage/stores and local session. No body `userId` controls deletion.

## Structured recommendation and Coach API · 2026-08-24

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: Premium next-meal/Coach contracts · Source: current route/schema/mobile caller and automated tests

- GET /api/v1/nutrition/recommendations/next-meal returns context summary, target, scored recommendations, reusable reason codes, adjustments, applied personalization, safety notices and confidence.
- POST /api/v1/nutrition/coach/chat accepts `message`, optional date/legacy session and `requestId`/`messageId`; authenticated JWT identity and Redis conversation are authoritative, so client `userId` is ignored.
- Response preserves legacy `result/session` and adds recommendations, applied constraints, quick replies, confidence and conditional disclaimer. Trace/prompt/context never serialize to mobile.
- `applied_constraints.label` is localized from known machine codes using the authenticated user's locale; unknown/custom profile text is returned unchanged.
- Duplicate completed request IDs replay the stored response; per-user excess returns explicit `429`, unavailable required Redis returns explicit `503`, and an in-flight duplicate may return retryable `409`.
- Legacy nutrition Coach/meal-suggestions retain response shapes behind the kill switch. Shadow V2 does not mutate conversation/idempotency state or change the user response.
- Từ BUG-2026-025, `meal_history` được xử lý deterministic từ Diary theo ngày/meal type và vẫn trả nguyên `CoachChatResponse`; các intent cần model dùng Pydantic Structured Outputs nên mobile không đổi contract.

## Recipe content localization · 2026-08-21

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: persisted VI/EN recipe content · Source: current API/mobile implementation, focused tests and Android emulator runtime

- `POST /recipes/{recipe_id}/localize` returns cached owned content or translates the missing locale once and persists it; quantities and step order must remain unchanged.
- Mobile keeps original content visible while localization runs and safely falls back when translation is unavailable.

## V2 nutrition and device contracts · 2026-08-20

> 2026-08-20 · Status: IN_PROGRESS · Scope: V2 nutrition, Premium insights and one-device session · Source: current code, local tests and Docker runtime

- Free `GET /food-logs/daily` returns calories, macros, fiber, goals and signed remaining values; protected micronutrient totals stay out of this response.
- Premium-only routes include `/nutrition/daily/micronutrients`, `/nutrition/coach`, `/nutrition/weekly-report`, `/nutrition/meal-suggestions`, food/recipe micronutrient panels and `/recipes/optimize`.
- Micronutrients preserve amount, unit, basis/source and coverage. Missing coverage is never interpreted as deficiency.
- Mobile sends `X-Device-ID`; a different device receives `409 device_transfer_required` and must present a fresh Supabase email-OTP JWT created after its challenge.

> 2026-07-29 · Status: TRIAGED · Scope: API P0+P1 current routes/deadline/recipes/quota · Source: user-approved P0/P1, current router decorators, schemas, services and mobile callers

> 2026-07-30 · Status: VERIFIED · Scope: P0 `/auth/sync` identity trust contract · Source: current route/service code and automated backend evidence

> 2026-08-03 · Status: VERIFIED · Scope: merged bounded RL-01/RL-03 AI rate-limit guard and regression contract · Source: merge `a4f7f9f`, current route dependencies, real Redis and user-provided hosted GitHub Actions results

> 2026-08-10 · Status: VERIFIED · Scope: AUTH-02 `/auth/sync` JWT identity and verification-claim boundary · Source: current route and executed auth/Docker regression tests

> 2026-08-10 · Status: IN_PROGRESS · Scope: SEC-01 non-payment error-response and logging boundary · Source: API/security source grep and executed focused/Docker tests

> 2026-08-18 · Status: PENDING_USER_TEST · Scope: V1 Recipe name localization and non-mutating calorie recommendation contracts · Source: current routes/schemas and focused tests

## Danh sách API

| API | Caller | Handler | Service | Data/provider | Response/error | Feature |
|---|---|---|---|---|---|---|
| `GET /health` | Health/operator | `main.health` | — | `ENVIRONMENT` | `{status, environment}`; outside `/api/v1` | Runtime probe |
| `POST /api/v1/auth/sync` | `authStore` | `auth.sync_user` | JWT `sub`/email/verification claims + `get_or_create_user` | Supabase, users/profile/subscription | `UserResponse`; `401` token, generic `403 Identity mismatch` for UID/email mismatch or collision | Auth/security |
| `POST /api/v1/auth/onboarding` | Onboarding | `auth.onboarding` | `complete_onboarding` → weight-goal snapshot | User/profile/goals | `UserResponse`; validation/calculation `422` | Onboarding |
| `GET /api/v1/auth/me` | Auth store | `auth.get_me` | current-user dependency | `users` | Current `UserResponse` | Auth |
| `GET/PUT /api/v1/profiles/me` | Profile/auth store | `profiles.py` | profile-only read/update | profile | `UserProfileResponse`; selected calorie/macros preserved | Profile |
| `POST /api/v1/profile/validate-deadline` | Exposed client helper | `validate_weight_goal_deadline` | `validate_deadline` | No write | Safety result with warning/suggestion | Weight goal |
| `POST /api/v1/profile/weight-goal/recommendation` | Profile | `preview_weight_goal_recommendation` | `calculate_weight_goal` | No write | Proposed calorie/macros/feasibility; validation `422` | Weight goal |
| `PUT /api/v1/profile/weight-goal` | Onboarding/Profile store | `update_weight_goal` | `create_weight_goal_snapshot` | profile + weight goals | `WeightGoalResponse`; invalid inputs `422` | Weight goal |
| `GET /api/v1/profile/weight-goal/active` | Auth/Profile store | `get_active_weight_goal` | read or rebuild snapshot | profile + weight goals | Active goal; `404` insufficient data | Weight goal |
| `GET /api/v1/profile/weight-goal/history` | Profile store | `get_weight_goal_history` | ordered history read | weight goals | List newest first | Weight goal |
| `GET /api/v1/foods/search` | Food store | `search_foods` | catalogue + VN merge | foods, `food_database_vn` | `q` 1–100, `limit` 1–50 | Food |
| `GET /api/v1/foods/barcode/{barcode}` / `/{food_id}` | Food UI | food lookup handlers | — | foods | `FoodResponse`; missing `404` | Food |
| `POST /api/v1/foods/` | Food store | `create_food` | — | foods + `created_by` | `201 FoodResponse` | Food |
| `GET /api/v1/food-logs/daily` | Dashboard/Diary | `get_daily_summary` | UTC+7 day window | logs/profile | Totals, goal and rows | Diary |
| `GET /api/v1/food-logs/dates-with-logs` | Diary calendar | `get_dates_with_logs` | Asia/Ho_Chi_Minh aggregation | logs/profile | `month=YYYY-MM`; invalid `422` | Diary |
| `POST /api/v1/food-logs` / `/from-recipe` | Food/recipe UI | create handlers | snapshot nutrient/kcal values | foods/recipes/logs | `201`; source missing `404`; positive quantity/servings schema | Diary |
| `DELETE /api/v1/food-logs/{log_id}` | Diary | `delete_food_log` | owned delete | food logs | `204`; missing/not-owned `404` | Diary |
| `POST /api/v1/ai-scan/test-local` | Diagnostic caller | `test_local_model` | local classifier only | app local model | No auth dependency at route; image/model errors | Scan diagnostic |
| `GET /api/v1/usage/summary` | Mobile `usageStore` | `usage.get_usage_summary` | `get_usage_status`, `resolve_plan_key` | `Subscription`, `UsageLog`, `QuotaReservation`, `QUOTA_POLICIES` | Per-pool `limit/used/remaining/reset_at`; current user only | AI quota |
| `GET /api/v1/payments/usage` | Mobile payment/usage UI | `payments.get_usage` | `get_usage_status` | Subscription + usage/reservation windows | `unit`, `reset_window`, `policy_version`, `plan_key` | Payment/quota |
| `GET /api/v1/payments/entitlement` | Subscription store | `payments.get_entitlement` | `is_entitled` | `subscriptions` | `entitled` + subscription snapshot | Payment |
| `POST /api/v1/payments/sync` | RevenueCat native store | `payments.sync_payment_entitlement` | `sync_revenuecat_subscriber` | RevenueCat REST → `Subscription` | `403` app-user mismatch; `503` config/product; `502` upstream | Payment |
| `POST /api/v1/payments/revenuecat/webhook` | RevenueCat | `payments.revenuecat_webhook` | `apply_revenuecat_event` | `revenuecat_events`, `subscriptions` | Secret check; `ok`/`duplicate`; unmapped purchase fails closed | Payment |
| `POST /api/v1/ai-scan/` | Mobile Scan | `ai_scan.scan_food` | `quota_reservation`, local PTH/OpenAI | `QuotaReservation`, `UsageLog`, `AIScan` | Structured `429` quota; `502` AI failure | AI scan |
| `POST /api/v1/ai-scan/batch` | Mobile Scan queue | `scan_food_batch` | atomic N-image reservation, local PTH/OpenAI per item | quota, scans | `201` ordered item statuses; max 5; insufficient quota `429` before AI | AI scan |
| `POST /api/v1/ai-scan/confirm` | Mobile Save All | `confirm_scan` | row lock, resolve/create food, idempotent log | scan/food/log | `201` IDs after DB flush; incomplete nutrition `422`; missing scan `404` | AI scan/diary |
| `POST /api/v1/recipes/generate-from-url` | Recipes | `generate_recipe_from_url` | safe URL fetch + OpenAI | URL metadata + quota | Generated draft; controlled `422`; structured `429` | Recipes |
| `POST /api/v1/recipes/identify-dish` | Recipes | `identify_dish_from_image` | local PTH or remote classify/identify | local/OpenAI + optional quota | Structured dish/category/reference; `422` non-food/ingredient | Recipes |
| `POST /api/v1/recipes/generate-from-image` | Recipes | `generate_recipe_from_image` | identify → lookup → generated draft | local/OpenAI + quota | Generated draft; `422` media/AI | Recipes |
| `POST /api/v1/recipes/generate-from-name` | Recipes | `generate_recipe_from_name` | lookup by name/reference | OpenAI + quota | Generated draft; mismatched nutrition reference ignored | Recipes |
| `POST /api/v1/recipes/optimize` | Recipes | `optimize_recipe` | profile context + OpenAI | profile/active goal + quota | Optimized text/kcal/ingredients/changes | Recipes |
| `GET/POST /api/v1/recipes` | Recipe library | list/create handlers | owned list/create | recipes | Locale-aware label/original/JSONB search; create `201` | Recipes |
| `POST /api/v1/recipes/{recipe_id}/localize` | Recipe detail | `localize_recipe_content` | owned cache-first translation | OpenAI + `localized_recipe_texts` | `{locale, recipe_text, cached}`; missing recipe `404`, translation failure `422` | Recipes/i18n |
| `GET/PUT/DELETE /api/v1/recipes/{recipe_id}` | Recipe editor | owned CRUD | `get_owned_recipe_or_404` | recipes | Read/update or `204`; missing/not-owned `404` | Recipes |
| `PATCH /api/v1/recipes/{recipe_id}/pin` | Recipe library | `pin_recipe` | owned update | recipes | Updated `RecipeResponse` | Recipes |
| `GET /api/v1/subscriptions/me` | Web/payment UI | `get_my_subscription` | subscription read | subscriptions | `SubscriptionResponse`; missing `404` | Web subscription |
| `POST /api/v1/subscriptions/checkout` | Web/payment UI | `create_checkout` | Stripe session | Stripe | `checkout_url`; config `503`, upstream `502` | Web subscription |
| `POST /api/v1/subscriptions/webhook/stripe` | Stripe | `stripe_webhook` | signature/event apply | Stripe + subscriptions | `{status:"ok"}`; invalid `400` | Web subscription |
| `GET /api/v1/languages` | Mobile i18n | `languages.list_languages` | — | Bundle + `language_packs` | Public endpoint; no current-user dependency | i18n |
| `GET /api/v1/languages/{locale}/translations` | Mobile i18n | `languages.get_language_translations` | — | Active `language_packs` | Public endpoint; `404` absent pack; cache header | i18n |

## Luồng chi tiết

### Deadline validation

`POST /api/v1/profile/validate-deadline` is Bearer-protected and has no database write.

| Contract | Fields/behavior |
|---|---|
| Request | `current_weight_kg`, `target_weight_kg`, `weekly_goal_kg`, `deadline_date`, `goal` |
| Response | `is_valid`, `min_weeks`, `actual_weeks`, `actual_weekly_rate`, `suggested_deadline`, `warning_level`, optional `warning_message` |
| Safety constants | Loss ceiling `1.0 kg/week`; gain ceiling `0.5 kg/week`; maintain/no delta returns safe |
| Result logic | Deadline earlier than computed minimum is `danger`; above safe speed may be `warning` up to 1.5× ceiling, otherwise `danger` |
| Persistence boundary | Endpoint does not persist. Onboarding/goal update separately run `calculate_weight_goal()`, clamp unsafe rate and store feasibility/suggestion |
| Mobile boundary | `mobile/lib/api.ts::validateDeadline()` exists, but current screens call local `validateTargetDeadline`/`validateProfileDeadline`; no current screen caller of the endpoint was found |

### Auth token verification

1. Mobile `apiClient` lấy Supabase session và gửi `Authorization: Bearer <access_token>`.
2. `verify_supabase_token()` đọc JWT header.
3. `HS256` + `SUPABASE_JWT_SECRET` được verify local trước.
4. `ES256`/`RS256` được verify bằng Supabase JWKS (`/auth/v1/.well-known/jwks.json`) với cache; key không hợp lệ có một lần refresh.
5. Nếu local/JWKS không thành công và có đủ `SUPABASE_URL` + `SUPABASE_SERVICE_KEY`, backend fallback đến `GET {SUPABASE_URL}/auth/v1/user`.
6. Payload phải có `sub`; local/asymmetric path kiểm tra audience `authenticated` và issuer phù hợp.
7. `/auth/sync` lấy account identity và verification flags từ verified JWT. Body `supabase_uid`/`email` chỉ được đối chiếu; body verification flags bị bỏ qua. `phone_verified=true` còn yêu cầu phone claim khớp số đã chuẩn hóa. Mismatch hoặc email collision trả generic `403 Identity mismatch`; service không merge account theo client email.

Đây là source-confirmed flow từ `backend/app/core/security.py`, `auth.py` và `auth_service.py`. Automated evidence của P0 nằm trong [TEST_MATRIX](../04_QUALITY/TEST_MATRIX.md); chỉ có ASGI/unit simulation, chưa có Supabase/production runtime verification.

### Quota reservation và API error flow

1. AI/recipe route resolve subscription và plan từ `product_id`; unknown entitled product trả `503`, không đoán plan.
2. `reserve_quota()` chọn pool/window theo policy, khóa advisory transaction ngắn, cộng `UsageLog` và reservations đang active, rồi tạo `QuotaReservation`.
3. Route gọi local PTH/OpenAI. Scan local hoàn tất với `credit_cost=0.0`; GPT scan và recipe actions ghi cost theo route.
4. Thành công gọi `complete_quota_reservation()` để ghi `UsageLog`; HTTP/AI/validation failure gọi refund.
5. Vượt quota trả `429` với `detail.code="ai_quota_exhausted"`, `feature`, `plan`, `limit`, `used`, `remaining`, `reset_at`. Mobile parse bằng `mobile/lib/quota.ts`, refresh `usageStore` và mở paywall theo platform.

FastAPI serializes this as:

```json
{
  "detail": {
    "code": "ai_quota_exhausted",
    "feature": "nutrition_scan|recipe_ai",
    "plan": "free|premium_monthly|premium_annual|premium_lifetime",
    "limit": 0,
    "used": 0,
    "remaining": 0,
    "reset_at": "UTC ISO-8601"
  }
}
```

`used` is capped at `limit`; `remaining` reports allowance still available when a multi-image request exceeds it. Unknown entitled product produces generic `503`, not this `429`.

### Recipe contracts

| Route | Input | Output/invariant | Quota behavior |
|---|---|---|---|
| `generate-from-url` | URL 8–2048 chars, locale | `RecipeGeneratedResponse`; server fetches only public HTTP(S), revalidates redirects, caps content and reports reliability | `recipe_create`; Free estimated 2 credits, premium 1 request |
| `identify-dish` | Multipart image + locale | Category/confidence/alternatives/image data; local match may include VN nutrition reference | Local match no reservation; Free remote 10 credits; premium preliminary identify does not consume a second recipe use |
| `generate-from-image` | Multipart image + locale | Local/remote identify followed by generated recipe; ingredient/non-food paths return controlled `422` | Local pipeline 2 credits or one premium request; remote 12 credits or one premium request |
| `generate-from-name` | Dish name, optional cuisine/nutrition reference, locale | Reference is used only when it matches the dish; returns generated recipe | 2 Free credits or one premium request |
| `optimize` | Non-empty text, non-negative kcal, positive servings, structured ingredients | Returns optimized text/kcal/ingredients/changes; context includes remaining macros and saved preferences | Premium entitlement required; then reserves one premium recipe request |
| Recipe CRUD | `RecipeCreate/Update`, pin boolean, owned ID | Stores legacy label plus optional original/localized names, AI/USER source, servings, kcal, text, note and pin | CRUD itself does not reserve AI quota; legacy metadata remains nullable |

All AI route HTTP/error exits refund a live reservation. `RecipeGeneratedResponse` is a draft; persistence happens only through `POST /recipes`.

### Payment sync và usage read

1. Native RevenueCat gửi app user ID của current user đến `/payments/sync`.
2. Backend đọc RevenueCat REST subscriber, map exact product/alias về `premium_monthly`, `premium_annual` hoặc `premium_lifetime`, cập nhật period/store/entitlement.
3. `/payments/entitlement`, `/payments/usage` và `/usage/summary` chỉ đọc subscription của current JWT user.
4. Webhook xác thực secret, lưu event idempotently và cập nhật subscription state; event duplicate trả `duplicate`.

### Evidence boundary

- `/languages` và `/languages/{locale}/translations` hiện không yêu cầu Bearer trong route; không giữ claim legacy `Auth: Có`.
- `/ai-scan/test-local` also has no current-user dependency and is documented as a diagnostic route, not a production recommendation.
- `/auth/sync` AUTH-02 được `AUTOMATED_TESTED`: auth 12 passed và Docker backend 53 passed, 1 skipped. Device/provider/production behavior vẫn ngoài phạm vi evidence này.

### SEC-01 non-payment error/log boundary

- Auth verification failures trả `401 authentication_failed`; current-user lookup giữ `404` nhưng trả `Tài khoản không tồn tại`.
- Unexpected AI/scan failures giữ status hiện hành và trả generic codes như `internal_error`, `prediction_unavailable`, `analysis_unavailable`.
- Recipe structured logs chỉ ghi `user_id_suffix` 8 ký tự; không ghi full UUID, label/dish name hoặc image/base64.
- Legacy Stripe/payment error responses và entitlement response identifiers không thay đổi trong scope này; SEC-01 vì vậy vẫn `IN_PROGRESS`.

### AI rate-limit guard (bounded RL-01/RL-03)

- Đúng sáu route AI được bảo vệ: `ai-scan/`, `ai-scan/confirm`, `recipes/generate-from-url`, `recipes/generate-from-image`, `recipes/generate-from-name`, `recipes/optimize`.
- Integration evidence xác nhận thứ tự `verified authentication → rate limiter → quota/provider/business`; request không xác thực bị chặn trước khi tạo Redis key, còn request đã xác thực vượt giới hạn trả 429 trước downstream work.
- Counter dùng Redis fixed-window key; `INCR` + `EXPIRE` là một transaction và expiry result phải hợp lệ. Redis operational error vẫn fail-open theo policy hiện hành.
- Redis client được chia sẻ qua app lifespan (`app.state.redis`) và đóng khi shutdown.
- Request vượt limit trả HTTP 429 với `Retry-After` và structured detail hiện hành; integration test xác nhận 429 xảy ra trước quota consumption.
- Patch đã `MERGED` tại `a4f7f9f`, verification `VERIFIED`, hosted GitHub Actions lint/test `PASSED`.
- Scope này không đóng toàn bộ rate limiting, raw identity key risk, account/device abuse, IP rotation hoặc AI cost exposure khi Redis outage.
- [RL-01/RL-03 closeout report](../06_REPORTS/v1_history/2026-08-03-rate-limit-rl01-rl03-closeout.md)

## Auth sync/network stabilization · 2026-08-27

- Mobile `/auth/sync` dùng centralized public API resolver, timeout 15 giây cho từng request và tối đa ba attempts. Chỉ network/timeout/5xx được retry với delay bounded; 401/403/4xx giữ nguyên để UI xử lý đúng trust boundary.
- Backend `/auth/sync` vẫn lấy identity/verification từ verified JWT, không nhận user ID quyết định từ client. Diagnostic markers chỉ chứa event, attempt, status/kind; không ghi JWT, email hay secret.
- Email verification, password recovery và Google callback dùng explicit redirect; parser xử lý PKCE query, implicit fragment và token-hash. Supabase allow-list/template vẫn cần dashboard UAT.

## Mupy v2 (Greenhouse) Additive Endpoints · 2026-12-27

> 2026-12-27 · Status: AUTOMATED_TESTED · Scope: 6 mở rộng Backend v2 tương thích ngược trên nhánh `develop-v2` · Source: `backend/app/api/v1/{food_logs,nutrition,water_logs,garden}.py`, `backend/app/core/timezone.py`, Alembic `020`–`021`, Docker pytest (`249 passed, 3 skipped`)

- **`PATCH /api/v1/food-logs/{log_id}`** (`user`+`device`): chỉnh `quantity_g` (food-backed), `servings_logged` (recipe-backed), `meal_type`, `note`, `logged_at`; bảo vệ `ck_food_logs_source_xor` (`422` nếu gửi sai loại nguồn).
- **`POST /api/v1/food-logs/from-recipe`**: sửa bug macro = 0; tính `protein/carbs/fat/fiber_total_g` từ cột macro mới trên `recipes` (fallback `nutrients_per_serving`, rồi `0.0` / `None` cho công thức cũ).
- **`GET /api/v1/nutrition/trends?from=&to=`** (`user`+`device`, `X-Timezone`): Free tier `≤ 7` ngày (`403 premium_required` nếu `> 7`), Premium `≤ 90` ngày; 1 truy vấn SQL gom nhóm theo ngày trả calories, macros, water và `goal_hit`.
- **`/api/v1/water-logs`** (`GET ?date=`, `POST` idempotent theo `client_request_id` trả `201`/`200`, `DELETE /{log_id}` `204`) — Free tier.
- **`/api/v1/garden/state`** & **`POST /api/v1/garden/claim-milestone`** (`user`+`device`, Free tier): tính streak, `hydration_bonus_days`, mở khóa thành tựu (`first_log`, `streak_3`, `streak_7`, `hydration_hero`), claim XP idempotent.
- **`GET /api/v1/nutrition/coach/history?limit=50`** (`premium`+`device`): đọc lịch sử hội thoại bền vững từ `coach_messages` (lưu song song ở `POST /nutrition/coach/chat` khi variant `v2`).
- **Header `X-Timezone` (IANA)**: kiểm tra qua `zoneinfo.available_timezones()`, fallback an toàn `Asia/Ho_Chi_Minh` khi thiếu hoặc không hợp lệ.

## Nguồn legacy được bảo toàn

- `legacy-2026-07-29/03-api.md` (Legacy API reference, Git history) được giữ để truy vết contract cũ. Route, schema và error contract hiện hành do trang này sở hữu.
