# API flow

> 2026-07-29 · Status: TRIAGED · Scope: API P0 quota/payment/usage/auth · Source: user-approved P0, current routes/schemas/services/tests

## Danh sách API

| API | Caller | Handler | Service | Data/provider | Response/error | Feature |
|---|---|---|---|---|---|---|
| `GET /api/v1/usage/summary` | Mobile `usageStore` | `usage.get_usage_summary` | `get_usage_status`, `resolve_plan_key` | `Subscription`, `UsageLog`, `QuotaReservation`, `QUOTA_POLICIES` | Per-pool `limit/used/remaining/reset_at`; current user only | AI quota |
| `GET /api/v1/payments/usage` | Mobile payment/usage UI | `payments.get_usage` | `get_usage_status` | Subscription + usage/reservation windows | `unit`, `reset_window`, `policy_version`, `plan_key` | Payment/quota |
| `GET /api/v1/payments/entitlement` | Subscription store | `payments.get_entitlement` | `is_entitled` | `subscriptions` | `entitled` + subscription snapshot | Payment |
| `POST /api/v1/payments/sync` | RevenueCat native store | `payments.sync_payment_entitlement` | `sync_revenuecat_subscriber` | RevenueCat REST → `Subscription` | `403` app-user mismatch; `503` config/product; `502` upstream | Payment |
| `POST /api/v1/payments/revenuecat/webhook` | RevenueCat | `payments.revenuecat_webhook` | `apply_revenuecat_event` | `revenuecat_events`, `subscriptions` | Secret check; `ok`/`duplicate`; unmapped purchase fails closed | Payment |
| `POST /api/v1/ai-scan/` | Mobile Scan | `ai_scan.scan_food` | `quota_reservation`, local PTH/OpenAI | `QuotaReservation`, `UsageLog`, `AIScan` | Structured `429` quota; `502` AI failure | AI scan |
| `POST /api/v1/recipes/*` AI endpoints | Mobile Recipes | `recipes.py` routes | `usage_service` + OpenAI/local lookup | `QuotaReservation`, `UsageLog`, recipe data | Shared `recipe_ai`; failures refund reservation | Recipes |
| `GET /api/v1/languages` | Mobile i18n | `languages.list_languages` | — | Bundle + `language_packs` | Public endpoint; no current-user dependency | i18n |
| `GET /api/v1/languages/{locale}/translations` | Mobile i18n | `languages.get_language_translations` | — | Active `language_packs` | Public endpoint; `404` absent pack; cache header | i18n |

## Luồng chi tiết

### Auth token verification

1. Mobile `apiClient` lấy Supabase session và gửi `Authorization: Bearer <access_token>`.
2. `verify_supabase_token()` đọc JWT header.
3. `HS256` + `SUPABASE_JWT_SECRET` được verify local trước.
4. `ES256`/`RS256` được verify bằng Supabase JWKS (`/auth/v1/.well-known/jwks.json`) với cache; key không hợp lệ có một lần refresh.
5. Nếu local/JWKS không thành công và có đủ `SUPABASE_URL` + `SUPABASE_SERVICE_KEY`, backend fallback đến `GET {SUPABASE_URL}/auth/v1/user`.
6. Payload phải có `sub`; local/asymmetric path kiểm tra audience `authenticated` và issuer phù hợp. `/auth/sync` tiếp tục yêu cầu body `supabase_uid` khớp token subject.

Đây là source-confirmed flow từ `backend/app/core/security.py`; chưa có runtime/production verification trong phiên này.

### Quota reservation và API error flow

1. AI/recipe route resolve subscription và plan từ `product_id`; unknown entitled product trả `503`, không đoán plan.
2. `reserve_quota()` chọn pool/window theo policy, khóa advisory transaction ngắn, cộng `UsageLog` và reservations đang active, rồi tạo `QuotaReservation`.
3. Route gọi local PTH/OpenAI. Scan local hoàn tất với `credit_cost=0.0`; GPT scan và recipe actions ghi cost theo route.
4. Thành công gọi `complete_quota_reservation()` để ghi `UsageLog`; HTTP/AI/validation failure gọi refund.
5. Vượt quota trả `429` với `detail.code="ai_quota_exhausted"`, `feature`, `plan`, `limit`, `used`, `remaining`, `reset_at`. Mobile parse bằng `mobile/lib/quota.ts`, refresh `usageStore` và mở paywall theo platform.

### Payment sync và usage read

1. Native RevenueCat gửi app user ID của current user đến `/payments/sync`.
2. Backend đọc RevenueCat REST subscriber, map exact product/alias về `premium_monthly`, `premium_annual` hoặc `premium_lifetime`, cập nhật period/store/entitlement.
3. `/payments/entitlement`, `/payments/usage` và `/usage/summary` chỉ đọc subscription của current JWT user.
4. Webhook xác thực secret, lưu event idempotently và cập nhật subscription state; event duplicate trả `duplicate`.

### Evidence boundary

- `/languages` và `/languages/{locale}/translations` hiện không yêu cầu Bearer trong route; không giữ claim legacy `Auth: Có`.
- API contract được xác nhận bằng route/schema/source inspection. Backend pytest hiện `BLOCKED` trước collection vì local environment thiếu dependencies; device purchase/restore và production behavior vẫn `UNKNOWN`.
