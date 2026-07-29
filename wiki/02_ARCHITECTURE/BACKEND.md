# Backend

> 2026-07-29 · Status: TRIAGED · Scope: backend P0 quota/payment/usage/auth · Source: user-approved P0, current code/config/migrations/tests

## Services và responsibilities

| Module | Trách nhiệm P0 | Evidence |
|---|---|---|
| `backend/app/core/security.py` | Verify Supabase token theo HS256 local, ES256/RS256 JWKS, rồi remote fallback khi cần | `verify_supabase_token`, `verify_supabase_token_with_jwks`, `verify_supabase_token_remotely` |
| `backend/app/services/payment_service.py` | RevenueCat REST sync, product-plan mapping, entitlement và webhook state | `PRODUCT_PLAN_MAPPING`, `sync_revenuecat_subscriber`, `apply_revenuecat_event` |
| `backend/app/services/usage_service.py` | Resolve plan, quota windows, atomic reservation, complete/refund và usage status | `QUOTA_POLICIES`, `reserve_quota`, `complete_quota_reservation`, `refund_quota_reservation` |
| `backend/app/policies/quota_manifest.py` | Canonical quota policy dùng chung cho backend và generated mobile manifest | `POLICY_VERSION = "2026-07-29"` |
| `backend/app/api/v1/usage.py` | Trả quota summary của current user | `GET /api/v1/usage/summary` |
| `backend/app/api/v1/payments.py` | Entitlement, usage metadata, RevenueCat sync/webhook | `GET /payments/entitlement`, `GET /payments/usage`, `POST /payments/sync` |
| `backend/app/api/v1/ai_scan.py` | Reservation trước AI scan; complete với cost local `0.0` hoặc GPT `10.0`; refund khi lỗi | `quota_reservation`, `complete_quota_reservation` |
| `backend/app/api/v1/recipes.py` | Reservation cho recipe create/identify/optimize và shared `recipe_ai` pool | `UsageActionType.RECIPE_CREATE`, `RECIPE_OPTIMIZE`, `IDENTIFY_DISH` |

## Endpoints

| Method | Path | Auth | Handler/service | Response/error contract |
|---|---|---|---|---|
| `GET` | `/api/v1/usage/summary` | Bearer | `usage.get_usage_summary` → `get_usage_status` | `plan`, `is_premium`, mỗi pool có `limit`, `used`, `remaining`, `reset_at` |
| `GET` | `/api/v1/payments/usage` | Bearer | `payments.get_usage` → `get_usage_status` | Pool metadata gồm `unit`, `reset_window`, `policy_version`, `plan_key` |
| `GET` | `/api/v1/payments/entitlement` | Bearer | `payments.get_entitlement` | Backend entitlement từ `Subscription`; không suy ra từ client |
| `POST` | `/api/v1/payments/sync` | Bearer | `sync_payment_entitlement` → RevenueCat REST | `403` nếu `revenueCatAppUserId` khác current user; cấu hình `503`; upstream `502` |
| `POST` | `/api/v1/payments/revenuecat/webhook` | Webhook secret | `revenuecat_webhook` → `apply_revenuecat_event` | `401` secret sai; `ok` hoặc `duplicate`; product không map thì fail closed |
| `POST` | `/api/v1/ai-scan/` | Bearer | `ai_scan.scan_food` → `quota_reservation` | `429` structured quota error; AI failure `502`; reservation được refund khi exception |
| `POST` | `/api/v1/recipes/generate-from-url` | Bearer | `recipes.generate_recipe_from_url` | Reservation `recipe_create`; lỗi URL/AI hoàn quota |
| `POST` | `/api/v1/recipes/identify-dish` | Bearer | `recipes.identify_dish_from_image` | Local PTH không reserve; Free remote reserve credit; lỗi hoàn quota |
| `POST` | `/api/v1/recipes/generate-from-name` | Bearer | `recipes.generate_recipe_from_name` | Shared `recipe_ai`, action `recipe_create` |
| `POST` | `/api/v1/recipes/optimize` | Bearer | `recipes.optimize_recipe` | Shared `recipe_ai`, action `recipe_optimize`; lỗi hoàn quota |

## Business rules

- `resolve_plan_key()` lấy `Subscription.product_id` qua `PRODUCT_PLAN_MAPPING`. Entitled product chưa map sẽ log diagnostic đã hash app-user ID và trả `503 Usage limits are temporarily unavailable`; không fallback âm thầm về quota premium/free.
- `QUOTA_POLICIES` là nguồn enforcement:

  | Plan | `nutrition_scan` | `recipe_ai` |
  |---|---|---|
  | `free` | 5 request, `utc_day` | 60 `credit_cost`, `utc_calendar_month` |
  | `premium_monthly` | 300 request, `billing_cycle_month` | 30 request, `billing_cycle_month` |
  | `premium_annual` | 300 request, `utc_calendar_month` | 30 request, `utc_calendar_month` |
  | `premium_lifetime` | 300 request, `utc_calendar_month` | 30 request, `utc_calendar_month` |

- `recipe_create` và `recipe_optimize` dùng chung pool `recipe_ai`; Free tính theo credit cost, premium tính theo request count.
- `reserve_quota()` lấy PostgreSQL advisory transaction lock theo user/pool/window, expire reservation cũ, kiểm tra usage + active reservations rồi insert `QuotaReservation`. AI call nằm ngoài lock ngắn.
- `complete_quota_reservation()` chuyển `reserved → completed` và ghi `UsageLog`; lỗi/HTTP exception dùng `refund_quota_reservation()`. Reservation hết hạn không được complete.
- `is_entitled()` chỉ coi subscription active/trial/grace-period hoặc lifetime hợp lệ là entitled; expired/billing issue/cancelled không cấp premium entitlement.
- `POST /payments/sync` bắt buộc `revenueCatAppUserId == current_user.id`; webhook yêu cầu `REVENUECAT_WEBHOOK_SECRET` và idempotency theo `RevenueCatEvent.id`.

## Configuration

- `backend/app/core/config.py` hiện có `SUPABASE_JWT_SECRET`, `SUPABASE_SERVICE_KEY`, `REVENUECAT_API_KEY`, `REVENUECAT_WEBHOOK_SECRET` và các RevenueCat product alias settings. Không còn `AI_SCAN_FREE_LIMIT_ENABLED` hoặc `AI_SCAN_DAILY_FREE_LIMIT`.
- `LOCAL_MODEL_CONFIDENCE_THRESHOLD` và `AI_SCAN_OPENAI_FALLBACK_ENABLED` chỉ điều khiển đường local/GPT; quota enforcement do `quota_manifest.py`/`usage_service.py`.
- Không ghi secret/token/key value vào wiki. Runtime configuration và live DB state chưa được xác minh trong phiên này.

## Jobs/workers

- Không thấy worker/scheduler riêng cho quota hoặc payment trong `backend/`, `docker-compose.yml` hay CI. Reservation hết hạn được xử lý lazy trong flow reservation; đây là risk vận hành cần theo dõi, không phải bằng chứng có background cleanup.

## Mapping đến data, integration và test

- Data: `backend/app/models/payment.py` (`RevenueCatEvent`, `UsageLog`, `QuotaReservation`), `backend/app/models/subscription.py`, migrations `009_revenuecat_usage_limits.py` và `012_atomic_ai_quota_reservations.py`.
- Integrations: Supabase Auth (`security.py`), RevenueCat REST/webhook (`payment_service.py`, `payments.py`), OpenAI/local PTH trong scan/recipes.
- Backend evidence: `backend/tests/test_usage_service.py`, `backend/tests/test_payments.py`, `backend/tests/test_auth.py` có test source nhưng suite hiện `BLOCKED` trước collection vì local dependencies thiếu; xem [TEST_MATRIX](../04_QUALITY/TEST_MATRIX.md).
- Mobile contract evidence: `npm.cmd run typecheck`, `i18n:check`, `ui:check`, `subscription:check`, `quota:check` đã pass trong phiên sync; đây là automated/static checks, không phải device/UAT evidence.
