# Backend

> 2027-01-01 · Status: AUTOMATED_TESTED + LIVE_DEMO_VERIFIED (Stage A Multi-Item AI Food Scan) · Scope: Nâng cấp `AIScanResult` thêm `items: list[AIScanDetectedItem]` (tối đa 8 món, kèm `count`, `unit_label`/`unit_label_vi`, `fiber_g`, 11 vi lượng `null`-safe, tọa độ `anchor_x`/`anchor_y`), nâng `gpt-4o` `max_tokens=2200` & `detail: high`, tự cộng tổng có trọng số cho cả dĩa; mở rộng `POST /api/v1/ai-scan/confirm` thêm `selected_items` (tạo từng dòng `FoodLog` riêng kèm `fiber_total_g`/`nutrients_snapshot`, **chặn Free bằng `403 premium_required` ở phía server**); giữ tương thích ngược 100% · Source: `compileall`, `pytest` kèm Redis thật (`256 passed, 3 skipped`, `15.39s`), demo thật `gpt-4o` trên 4 ảnh iPhone (`5` món / `3` món / `3` món / `8` miếng)

## Multi-Item Plate Breakdown & Đếm số lượng (Stage A) · 2027-01-01

- **Schemas (`backend/app/schemas/ai_scan.py`):** Thêm `AIScanDetectedItem` (`item_id`, `count` `1..50`, `unit_label`/`unit_label_vi`, `estimated_quantity_g` là tổng gram của cả `count` đơn vị, `fiber_g`, `vitamins`/`minerals`, `anchor_x`/`anchor_y`), thêm `fiber_g` & `items` (tối đa `8`) vào `AIScanResult`, thêm `selected_items: list[ConfirmScanItemInput]` vào `ConfirmScanRequest`. Tách helper `_validate_micronutrient_dict` dùng chung.
- **OpenAI Vision (`backend/app/services/ai_service.py`):** Dùng `detail: "high"` và `max_tokens=2200`. Khi `gpt-4o` trả mảng `items`, backend clamp `anchor_x`/`anchor_y` về `[0.06, 0.94]`, tách pin nếu khoảng cách `< 0.065`, và tự tính tổng có trọng số vào các field top-level (đảm bảo tổng dĩa luôn khớp tổng các món con, giữ nguyên `null` cho vi lượng không chắc chắn). Vẫn hỗ trợ JSON phẳng cũ cho unit tests.
- **Confirm & Premium Gate (`backend/app/api/v1/ai_scan.py`):** Bổ sung lưu `fiber_g` + `nutrients_per_100` (`g|mg|ug`, `source: "ai_generated"`) vào `Food` và `fiber_total_g` + `nutrients_snapshot` vào `FoodLog`. Khi truyền `selected_items`, backend bắt buộc kiểm tra `resolve_effective_plan(db, user_id).is_premium` (`403 premium_required` nếu Free), xác thực `item_id` thuộc kết quả quét (`422 invalid_scan_item`), ghi 1 `FoodLog` riêng cho mỗi món (kèm `note = "{count} {unit_label_vi}"`), và trả `food_ids`, `food_log_ids`, `items_logged`.
- **Kiểm chứng thực tế trên 4 ảnh iPhone thật tối `2026-12-31` (`gpt-4o` live):**
  - Ảnh hỗn hợp (trước: `1` món *"Gỏi cuốn"*) → **`5 món`** (`Gỏi cuốn 2 cuốn`, `Khoai tây chiên 3 miếng`, `Gà rán sốt cay 1 miếng`, `Salad mì Ý 1 phần`, `Bánh tart trứng 1 cái`, `824 kcal`, `9.67s`).
  - Ảnh đĩa 3 món (trước: `1` món *"Gà rán"*) → **`3 món`** (`Miếng gà chiên xù 2 miếng`, `Mì Ý sốt kem 1 phần`, `Bánh mè chiên 2 cái`, `882 kcal`, `7.82s`).
  - Ảnh tráng miệng (trước: `1` món *"Bánh trứng"*) → **`3 món`** (`Bánh trứng 1 cái`, `Dưa hấu 3 lát`, `Xoài chín 5 lát`, `382 kcal`, `7.86s`).
  - Ảnh gà sốt Hàn Quốc → **`1 món`** đếm đúng **`8 miếng`** (`400 g`, `1120 kcal`, `4.86s`).

> 2027-01-01 · Status: AUTOMATED_TESTED + DOCKER_VERIFIED (Phase 6 Hardening) · Scope: Thêm `SQL_ECHO: bool = False` trong `config.py` / `database.py` (chặn dump ảnh base64 >1MB và PII/email ra stdout logs kể cả ở `development`); đăng ký exception handler `QuotaReservationExpiredError → HTTP 408 {"detail": "quota_reservation_expired"}` trong `main.py` tránh rò rỉ stack trace 500 khi laptop sleep/treo mạng; bổ sung 2 unit test tại `test_startup.py` · Source: Docker recreate, `compileall`, `pytest` kèm Redis thật (`253 passed, 3 skipped`, `16.46s`), `SQL_ECHO_SILENT_OK`, `/health` local & LAN `200 OK`

## Phase 6 — Tắt SQL Echo mặc định & Chuẩn hóa lỗi Quota hết hạn · 2027-01-01

- **`SQL_ECHO` mặc định `False`:** Thêm `SQL_ECHO: bool = False` tại `backend/app/core/config.py`, đổi `echo=settings.ENVIRONMENT == "development"` sang `echo=settings.SQL_ECHO` tại `backend/app/core/database.py`, và ghi rõ trong `backend/.env.example`. Chặn hoàn toàn việc SQLAlchemy in hàng trăm KB base64 ảnh món ăn hoặc email/PII ra log Docker/Render.
- **Exception handler `QuotaReservationExpiredError`:** Đăng ký `@app.exception_handler(QuotaReservationExpiredError)` tại `backend/app/main.py` trả `408 {"detail": "quota_reservation_expired"}` thay vì raw ASGI 500 traceback khi phiếu giữ quota hết hạn (ví dụ laptop sleep giữa chừng lúc test LAN).
- **Kiểm chứng:** `docker compose up -d --force-recreate backend`, `compileall` PASS, `pytest` kèm Redis thật **`253 passed, 3 skipped` (`16.46s`)**, `SQL_ECHO_SILENT_OK`, `/health` `200 OK` trên `127.0.0.1:8000` và `192.168.1.3:8000`.

> 2026-12-31 · Status: AUTOMATED_TESTED + DOCKER_VERIFIED · Scope: Gỡ hoàn toàn PyTorch (`torch==2.3.1`, `torchvision==0.18.1`), 2 bản trùng `vn_food_classifier.pth` (~45 MB mỗi bản), `LocalModelService`, `POST /api/v1/ai-scan/test-local`, và toàn bộ nhánh tham vấn `food_database_vn` (`54` món Việt) / model local trong **cả 2 luồng quét ảnh** (`ai_scan.py` & `recipes.py`); chuyển AI Food Scan và Recipe Image Scan gọi thẳng **OpenAI Vision (`gpt-4o`)**; giữ nguyên `ScanModel.LOCAL_PTH`, cột/field `vn_food_id` & `nutrition_reference` (`None`), và bảng `FoodDatabaseVN` cho tìm kiếm thủ công Food Diary (`GET /foods/search`) & gợi ý AI Coach (`recommendation_engine.py`) · Source: Docker rebuild (`2.14GB → 765MB`, RAM idle `436.6MiB → 147.6MiB`), `NO_TORCH_OK`, `compileall`, `pytest` kèm Redis thật (`251 passed, 3 skipped`, `14.57s`)

## AI Food Scan OpenAI Vision-Only & Tối ưu Docker Image · 2026-12-31

- **Đã gỡ bỏ:**
  - `torch==2.3.1`, `torchvision==0.18.1` khỏi `backend/requirements.txt` và `backend/Dockerfile`, xóa 2 bản trùng `backend/model/vn_food_classifier.pth` & `backend/models/vn_food_classifier.pth` (thêm `model/`, `models/`, `*.pth` vào `.dockerignore`), xóa `backend/app/services/local_model_service.py`, bỏ warmup nền trong `backend/app/main.py`.
  - Trong `backend/app/api/v1/ai_scan.py`: gỡ `_build_local_scan_result`, `_try_local_model_scan`, `POST /api/v1/ai-scan/test-local`, `_get_or_create_food_from_vn_database`, nhánh `if scan.vn_food_id:` trong `_resolve_confirmed_food()`, và các import thừa (`CuisineType`, `FoodDatabaseVN`, `settings`).
  - Trong `backend/app/api/v1/recipes.py`: gỡ `build_recipe_nutrition_reference`, `recipe_reference_matches_dish`, `try_identify_recipe_with_local_model`, khối prompt `food_database_vn` trong `lookup_recipe_from_name()`, nhánh local model ở `POST /recipes/identify-dish` & `POST /recipes/generate-from-image`, xử lý `body.nutrition_reference` ở `POST /recipes/generate-from-name` (`matched_local_model=False`), và các import thừa (`asyncio`, `FoodDatabaseVN`, `RecipeNutritionReference`).
- **Tương thích ngược an toàn:** Giữ `LOCAL_MODEL_CONFIDENCE_THRESHOLD` trong `backend/app/core/config.py` (no-op) để biến môi trường cũ trong `.env`/Render không gây lỗi Pydantic; giữ enum `ScanModel.LOCAL_PTH`, cột/field tùy chọn `vn_food_id` & `nutrition_reference` (luôn trả `None`), tham số `matched_local_model` trên `complete_quota_reservation`. Bảng `FoodDatabaseVN` (`54` món Việt) vẫn được giữ riêng cho **tìm kiếm thủ công Food Diary** (`GET /foods/search`) và **AI Coach recommendation engine** (`recommendation_engine.py`).
- **Hiệu quả đo thực tế trên container `ai-nutrition-app-backend-1`:**
  - Dung lượng Docker image: **`2.14GB` → `765MB`** (giảm ~**64.3%**).
  - RAM khi chạy idle: **`436.6MiB` → `147.6MiB`** (giảm ~**66.2%**, dư dả cho gói Render Starter `512 MB RAM`).
  - Xác nhận không có `torch`/`torchvision` trong image (`NO_TORCH_OK`); `http://127.0.0.1:8000/health` và `http://192.168.1.3:8000/health` trả `200 OK`.

> 2026-10-05 · Status: PENDING_USER_TEST · Scope: Đồng bộ entitlement cho ba gói và tạo công thức từ URL ảnh · Source: user report, fallback subscriber theo SKU, direct image Vision và focused tests; Render production retest pending

> 2026-10-02 · Status: IN_PROGRESS · Scope: BUG-2026-030 YouTube metadata/thumbnail vision fallback và BUG-2026-031 RevenueCat product aliases · Source: user production retest failure, current patch, live thumbnail/Vision probe and full backend suite 178/178; second deploy/UAT pending

## YouTube extraction và RevenueCat mapping · 2026-10-02

`fetch_url_content` hợp nhất oEmbed, `ytInitialPlayerResponse` và metadata Open Graph/Twitter. Khi trang bị chặn theo egress nhưng còn title/description công khai, backend tiếp tục bằng metadata. Nếu YouTube trả đúng dấu hiệu chống bot và không còn metadata, backend dựng thumbnail CDN từ video ID 11 ký tự rồi gửi ảnh cho GPT-4o Vision; text trong thumbnail được coi là dữ liệu không tin cậy. Private/deleted/unavailable thật, ID sai và lỗi không thuộc chống bot vẫn fail closed bằng `YOUTUBE_UNAVAILABLE_ERROR`. Warning chỉ ghi reason/status kỹ thuật, không ghi URL hoặc nội dung trang.

Payment sync nhận thêm ba Android store identifier đã quan sát: `mupy_premium:monthly`, `mupy_premium:annual`, `mupy_premium_lifetime`. Chúng map về ba plan logic hiện hành; ID lạ vẫn bị từ chối. Không đổi API schema, entitlement hay database.

### Fallback entitlement RevenueCat đang hoạt động · 2026-10-05

`POST /payments/sync` ưu tiên entitlement logic `premium` đã cấu hình. Nếu không có, hệ thống có thể phân giải entitlement khác có product identifier đã map tới SKU Premium được hỗ trợ; plan, cờ lifetime và quy tắc hết hạn đã map vẫn là nguồn quyết định. Product lạ tiếp tục fail closed; giá thanh toán không phải bằng chứng cấp quyền.

URL công khai trả ảnh JPEG/PNG/WebP/GIF được xác thực chữ ký nội dung và giới hạn kích thước trước khi chuyển ảnh qua data URL cho Vision. Redirect vẫn được validate lại như URL public; unsupported image hoặc private/unavailable URL bị từ chối. Trang HTML thường tiếp tục trích structured recipe, metadata và text.

> 2026-10-01 · Status: IN_PROGRESS · Scope: device-transfer proof through live Supabase verification · Source: Android real-email runtime, current backend patch and 29 focused tests; production deploy pending

## Device-transfer token proof · 2026-10-01

`POST /auth/sync` tiếp tục xác minh access token trực tiếp qua Supabase `/auth/v1/user`, nên session hết hạn/thu hồi vẫn fail closed. Sau khi provider chấp nhận chính token đó, backend giải mã hai claim bổ sung `amr` và `iat`, bắt buộc JWT `sub` khớp user ID từ provider, rồi mới chuyển chúng vào `register_or_transfer_device`. Claim thiếu, sai kiểu hoặc identity lệch không thể hoàn tất challenge.

Trước patch, remote verifier chỉ dựng lại identity/confirmation fields từ user response và làm rơi `amr`/`iat`; vì vậy `_is_email_otp_after_challenge` luôn false dù magic link hợp lệ. Patch không thay đổi API response, database schema, TTL 15 phút hay one-active-device policy. Production chưa deploy nên end-to-end vẫn `IN_PROGRESS`.

> 2026-09-11 · Status: PENDING_USER_TEST · Scope: batch AI scan validation, quota and diary persistence · Source: current backend code and automated tests

## Batch AI scan và diary persistence · 2026-09-11

- Batch route giới hạn 5 file, giữ thứ tự bằng image_index và phân loại success, not_recognized, upload_error, ai_error, timeout, backend_error.
- Reservation request_count=N được tạo trước AI; nếu quota thiếu thì không ảnh nào được gửi. Completion tạo N usage log nên chính sách Free 5/ngày và quota Premium hiện có không đổi.
- Parser bắt buộc calories, protein, carbs và fat phải có số hợp lệ; calories phải dương. Scan legacy không đạt contract bị chặn trước FoodLog.
- Confirm dùng SELECT ... FOR UPDATE và AIScan.is_confirmed để chống double-save; response success chỉ được tạo sau FoodLog flush. AI food chưa verified được cập nhật bằng nutrition hợp lệ mới để không tái dùng record 0 kcal cũ.

> 2026-08-26 · Status: BLOCKED · Scope: auth, validation, AI scan and deletion production boundary · Source: current backend patch and Docker Compose regression

## Closed Testing hardening · 2026-08-26

- Supabase remote token verification trả identity/confirmation claims từ provider response; client vẫn không quyết định verified state.
- AI scan schema reject non-finite/negative confidence, quantity, macro và micronutrient values; disabled AI provider fail closed, không sinh mock food.
- Profile/weight-goal schema reject invalid numeric values và giữ `weekly_goal_kg = 0` hợp lệ cho maintain.
- Account deletion architecture không đổi: public request chỉ enqueue generic response; authenticated `DELETE /account` lấy user từ JWT/session. Migration head vẫn là 017.

Verification: Docker Compose PostgreSQL + isolated real Redis đạt `136 passed, 2 skipped`. Production migration/provider operations chưa thực hiện.

## Account deletion · 2026-08-25

> 2026-08-25 · Status: PENDING_USER_TEST · Scope: request queue, authenticated hard delete, Supabase/Redis/PostgreSQL cleanup · Source: current code, migration 017 and local Docker tests

- `POST /api/v1/account/delete-request` accepts only email, upserts a `pending` request without checking `users`, returns one generic `202` response and uses fail-closed Redis IP-hash limiting at 5/hour.
- `DELETE /api/v1/account` accepts no deletion identity from the client. It remotely verifies the Supabase session, derives `sub`, purges user Redis state, deletes JWT-owned DB data and Supabase Auth, and exposes only generic failures.
- `/auth/sync` now requires live remote Supabase verification so a stale JWT cannot recreate a deleted user mirror.
- `backend/app/main.py` serves the existing deletion form as HTML for `GET/HEAD /delete-account` and `/delete-account.html`; `pathlib.Path` resolves the packaged `app/static/delete-account.html` independently of the process working directory.
- CORS source/default includes `https://nutritionhealth.id.vn`; Render's environment value must still be updated and redeployed.
- Repository migration head is `019`, directly after `018` and `017`. Production migration was not run.

## Render backend compatibility · 2026-08-25

> 2026-08-25 · Status: PENDING_USER_TEST · Scope: Docker startup, Render port contract and async PostgreSQL URL · Source: current patch, local Docker image/runtime, focused config test and Alembic offline execution

- Docker starts Uvicorn through `sh -c` plus `exec`, binds `0.0.0.0` and reads `${PORT:-8000}`. Local containers returned `/health` HTTP 200 on fallback port `8000` and injected port `8765`.
- `Settings.DATABASE_URL` remains environment-owned and normalizes only `postgres://` or `postgresql://` to `postgresql+asyncpg://`; an existing asyncpg URL is unchanged.
- Alembic reuses the normalized setting and doubles `%` only when placing the URL into `ConfigParser`. Offline SQL generation completed through migration `016` with percent-encoded credentials; no production database migration was run.
- `docker-compose.yml` remains unchanged and continues to override the image command with local port `8000`. Production Render build/runtime and rollback evidence remain pending.

## Recommendation Engine + AI Coach · 2026-08-24

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: deterministic recommendations, conversational Coach V2 and recipe safety · Source: current services/routes, 24-case Coach suite and Docker Compose runtime

- recommendation_engine.py builds a next-meal target from Profile, today's diary and seven-day history, hydrates 24 curated candidates from food_database_vn, applies hard safety first, then ranks 3–5 results with config weights 35/25/20/10/10; snack intent excludes main meals.
- personalization_service.py normalizes preset/free text, fails closed for unresolved allergy/diet constraints, and reuses ingredient checks after recipe optimization. The model can only select IDs from the deterministic safe set; server reconstructs client recommendations.
- scientific_rules_service.py loads RDA/AI/UL and health considerations from versioned JSON. Only a published UL may produce above_ul; exceeding RDA/AI alone is not labeled dangerous.
- food_database_vn lacks sodium/micronutrients, so Health Fit remains neutral when measurements are unavailable and the response discloses that limitation.
- coach_service.py orchestrates authoritative context selection, configurable AIProvider, at most three deduplicated 2-second tools, 20-second total provider budget, safety retry/fallback and redacted versioned traces. Redis owns conversation TTL and idempotency; Core Context always wins over conflicting tool fields.
- `/nutrition/coach/chat` uses authenticated Premium identity, per-user fail-closed rate limiting and `legacy`/`shadow`/`v2` variants. Provider technical failure uses the deterministic minimum-safety response; repeated safety failure never falls back to legacy.

### Meal-history grounding và Structured Outputs · 2026-09-11

- Câu hỏi quá khứ như “Trưa nay tôi đã ăn món gì?” dùng intent `meal_history`; server đọc trực tiếp `food_logs` của JWT user trong ngày được chọn và lọc `meal_type`, không nhờ model suy đoán dữ kiện.
- `getRecentMealsSummary` gửi model chỉ giữ aggregate tối thiểu như cũ; reader lịch sử nội bộ mới trả tên, ngày/giờ local, meal type và quantity cho deterministic response, không nhận client user ID và không gửi chi tiết này sang provider.
- OpenAI Coach parse thẳng `CoachModelResponse` bằng Pydantic Structured Outputs. Failure hội thoại chung trả thông báo kỹ thuật trung tính, không ghép câu “không có lựa chọn xác minh”.

> 2026-07-29 · Status: TRIAGED · Scope: backend P0+P1 current services/routes/config · Source: user-approved P0/P1, current code/config/migrations/tests

> 2026-07-30 · Status: VERIFIED · Scope: P0 auth/sync service trust boundary · Source: current backend code, regression tests and compile check

> 2026-08-03 · Status: VERIFIED · Scope: merged bounded RL-01/RL-03 Redis rate-limit remediation · Source: merge `a4f7f9f`, current master, real-Redis suite and user-provided hosted GitHub Actions results

> 2026-08-10 · Status: VERIFIED · Scope: AUTH-02 `/auth/sync` verified JWT trust boundary · Source: current backend patch, focused auth tests and Docker Compose full suite

> 2026-08-10 · Status: IN_PROGRESS · Scope: bounded SEC-01 non-payment error/log minimization · Source: current API/core source and executed security/Docker tests

> 2026-08-18 · Status: PENDING_USER_TEST · Scope: Recipe localization persistence and explicit calorie-goal replacement · Source: current backend implementation and local tests

## Services và responsibilities

| Module | Trách nhiệm | Evidence |
|---|---|---|
| `backend/app/core/security.py` | Verify Supabase token theo HS256 local, ES256/RS256 JWKS, rồi remote fallback khi cần | `verify_supabase_token`, `verify_supabase_token_with_jwks`, `verify_supabase_token_remotely` |
| `backend/app/services/auth_service.py` | Create/update user by identity and verification state extracted by the route from verified JWT, reject email conflicts, ensure defaults | `get_or_create_user`, `complete_onboarding`; legacy `_merge_stale_email_user` is currently unused |
| `backend/app/services/calorie_calculator.py` | Deadline safety, BMR/TDEE, activity multiplier, weekly-rate clamp, calorie/macro calculation | `validate_deadline`, `calculate_weight_goal`, `estimate_tdee_change` |
| `backend/app/services/weight_goal_service.py` | Build/deactivate goal snapshots and mirror current calculated goals to profile | `create_weight_goal_snapshot`, `deactivate_active_weight_goals` |
| `backend/app/api/v1/foods.py`, `food_logs.py` | Authenticated catalogue search/creation and UTC+7 daily/month diary CRUD | Route handlers + Pydantic schemas |
| `backend/app/api/v1/recipes.py` | Safe URL ingestion, image/name generation, optimize and owned recipe CRUD | URL validation/fetch, generated schemas, CRUD handlers |
| `backend/app/services/ai_service.py`, `local_model_service.py` | GPT food analysis and optional local `.pth` classification | `analyze_food_image`, `LocalModelService` |
| `backend/app/services/subscription_service.py` | Stripe web checkout/webhook update path | `create_checkout_session`, `handle_stripe_webhook` |
| `backend/app/services/payment_service.py` | RevenueCat REST sync, product-plan mapping, entitlement và webhook state | `PRODUCT_PLAN_MAPPING`, `sync_revenuecat_subscriber`, `apply_revenuecat_event` |
| `backend/app/services/usage_service.py` | Resolve plan, quota windows, atomic reservation, complete/refund và usage status | `QUOTA_POLICIES`, `reserve_quota`, `complete_quota_reservation`, `refund_quota_reservation` |
| `backend/app/policies/quota_manifest.py` | Canonical quota policy dùng chung cho backend và generated mobile manifest | `POLICY_VERSION = "2026-07-29"` |
| `backend/app/api/v1/usage.py` | Trả quota summary của current user | `GET /api/v1/usage/summary` |
| `backend/app/api/v1/payments.py` | Entitlement, usage metadata, RevenueCat sync/webhook | `GET /payments/entitlement`, `GET /payments/usage`, `POST /payments/sync` |
| `backend/app/api/v1/ai_scan.py` | Reservation trước AI scan; complete với cost local `0.0` hoặc GPT `10.0`; refund khi lỗi | `quota_reservation`, `complete_quota_reservation` |
| `backend/app/api/v1/recipes.py` | Reservation cho recipe create/identify/optimize và shared `recipe_ai` pool | `UsageActionType.RECIPE_CREATE`, `RECIPE_OPTIMIZE`, `IDENTIFY_DISH` |
| `backend/app/api/v1/languages.py` | Bundled language discovery and active database translation packs | `list_languages`, `get_language_translations` |
| `backend/app/main.py` | App lifespan, shared Redis client create/close, local-model load, CORS, API mount and health route | `lifespan`, `app.state.redis`, `FastAPI`, `/health` |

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
| `POST` | `/api/v1/profile/validate-deadline` | Bearer | `profile.validate_weight_goal_deadline` | Read-only safety result; no persistence |
| `POST` | `/api/v1/profile/weight-goal/recommendation` | Bearer | `profile.preview_weight_goal_recommendation` | Read-only calorie/macro recommendation; no write |
| `PUT/GET` | `/api/v1/profile/weight-goal*` | Bearer | `profile.py` + weight-goal service | Snapshot/update/active/history; invalid calculation `422` |
| `GET/PUT` | `/api/v1/profiles/me` | Bearer | `profiles.py` | Profile read/update; never replaces calorie/macro goal implicitly |
| `GET/POST` | `/api/v1/foods/*`, `/food-logs/*` | Bearer | food/diary handlers | Search/catalogue, UTC+7 summary/calendar, food/recipe logs |
| `POST/GET/PUT/PATCH/DELETE` | `/api/v1/recipes/*` | Bearer | `recipes.py` | Generated draft contracts plus owned recipe library |
| `GET/POST` | `/api/v1/subscriptions/*` | Mixed | `subscriptions.py` | Stripe web read/checkout/webhook |
| `GET` | `/api/v1/languages*` | Public | `languages.py` | Bundled options/active remote pack; missing pack `404` |

## AI rate-limit boundary (RL-01/RL-03)

- `backend/app/core/rate_limit.py` tạo key fixed-window theo verified user identity, endpoint key và bucket; `INCR` và `EXPIRE` chạy trong cùng Redis transaction.
- Kết quả expiry được kiểm tra để counter mới không tồn tại với TTL không hợp lệ. Legacy key `TTL=-1` được repair khi có request; không có startup cleanup trong scope này.
- Đúng sáu route được bảo vệ: `/api/v1/ai-scan/`, `/api/v1/ai-scan/confirm`, `generate-from-url`, `generate-from-image`, `generate-from-name`, `optimize`. Integration evidence xác nhận thứ tự `verified authentication → rate limiter → quota/provider/business`.
- Limiter dùng shared Redis client do app lifespan tạo và đóng qua `app.state.redis`; không tạo client riêng theo request.
- Redis failure vẫn fail-open theo policy hiện hành và đã được xác minh. Đây là bounded state-integrity/regression remediation, không phải xác nhận toàn bộ rate limiting hoặc anti-automation.
- Implementation đã `MERGED` tại `a4f7f9f`; verification `VERIFIED`; hosted GitHub Actions lint và backend tests `PASSED`.
- Evidence chi tiết nằm trong [RL-01/RL-03 closeout](../06_REPORTS/v1_history/2026-08-03-rate-limit-rl01-rl03-closeout.md) và [Test Matrix](../04_QUALITY/TEST_MATRIX.md).

## Business rules

- Deadline validation has two layers: mobile evaluates local helpers and backend exposes the authoritative result. Profile writes preserve the selected target; only explicit `/profile/weight-goal` writes a new snapshot after confirmation.
- Generated and persisted Recipe contracts carry optional original/localized names and `AI|USER` source. Legacy rows remain readable without source guessing.
- `create_weight_goal_snapshot()` requires age, gender, positive height/weight, goal and activity. It deactivates prior active goals, clamps unsafe weekly rate, stores feasibility/suggested date and mirrors calorie/macros into `user_profiles`.
- Food-log nutrients are snapshots. Food entries scale per-100g values; recipe entries scale saved per-serving kcal and currently store zero protein/carbs/fat because final recipe persistence has no macro fields.
- Recipe URL fetch accepts public HTTP(S) only, rejects private/loopback/link-local/multicast/reserved/unspecified addresses on initial URL and redirects, caps response bytes/text and returns controlled `422` errors.
- Generated recipe responses are drafts. Only explicit recipe CRUD writes `recipes`; all owned CRUD filters by `current_user.id`.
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

- Full code-confirmed backend/mobile env-name inventory and run commands are owned by [Project Overview](../01_PROJECT/OVERVIEW.md).
- `backend/app/core/config.py` hiện có `SUPABASE_JWT_SECRET`, `SUPABASE_SERVICE_KEY`, `REVENUECAT_API_KEY`, `REVENUECAT_WEBHOOK_SECRET` và các RevenueCat product alias settings. Không còn `AI_SCAN_FREE_LIMIT_ENABLED` hoặc `AI_SCAN_DAILY_FREE_LIMIT`.
- `LOCAL_MODEL_CONFIDENCE_THRESHOLD` và `AI_SCAN_OPENAI_FALLBACK_ENABLED` chỉ điều khiển đường local/GPT; quota enforcement do `quota_manifest.py`/`usage_service.py`.
- Không ghi secret/token/key value vào wiki. Repository migration head là `019`; migration mới chỉ chạy local, còn production configuration/schema vẫn `UNKNOWN`.

## Jobs/workers

- Không thấy worker/scheduler riêng cho quota hoặc payment trong `backend/`, `docker-compose.yml` hay CI. Reservation hết hạn được xử lý lazy trong flow reservation; đây là risk vận hành cần theo dõi, không phải bằng chứng có background cleanup.

## Mapping đến data, integration và test

- Data: current models map the ordered Alembic chain `001`–`019`; effective tables/constraints and per-revision effects are owned by [DATA_FLOW](DATA_FLOW.md).
- Integrations: Supabase Auth (`security.py`), RevenueCat REST/webhook (`payment_service.py`, `payments.py`), OpenAI/local PTH trong scan/recipes.
- Backend evidence: AUTH-02 focused auth suite `12 passed`; Docker Compose full backend suite với real Redis `53 passed, 1 skipped`; xem [TEST_MATRIX](../04_QUALITY/TEST_MATRIX.md). Đây là automated container evidence, chưa phải Supabase production evidence.
- SEC-01 bounded evidence: auth/AI errors được sanitize tại API boundary; recipe logs dùng 8-character user suffix và bỏ content labels. Focused security/auth `16 passed`; Docker backend `57 passed, 1 skipped`. Payment/Stripe, entitlement schema và production logging config ngoài scope.
- Mobile contract evidence: `npm.cmd run typecheck`, `i18n:check`, `ui:check`, `subscription:check`, `quota:check` đã pass trong phiên sync; đây là automated/static checks, không phải device/UAT evidence.
- P1 additions are `CODE_CONFIRMED` by source inspection. No migration, backend test, provider request or runtime flow was executed for P1.

## Production startup stabilization · 2026-08-27

- `app.main.lifespan` khởi tạo Redis/provider rồi tạo task background cho `LocalModelService.ensure_loaded()`, phát `APP_STARTUP_READY` và yield ngay; shutdown hủy task an toàn trước khi đóng dependency.
- `ensure_loaded()` có `asyncio.Lock`, one-shot attempt và chạy Torch `load()` ngoài event loop; AI scan/recipe chạy prediction qua `asyncio.to_thread`. Khi model không khả dụng, route giữ fail-closed hiện hành.
- `/health` không phụ thuộc model/OpenAI/DB business. Local runtime chứng minh startup complete trước warm-up success; production Render chưa deploy/probe ổn định.
