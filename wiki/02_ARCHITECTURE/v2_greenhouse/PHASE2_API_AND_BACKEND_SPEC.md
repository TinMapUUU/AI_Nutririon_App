# PHASE 2 — API CONTRACT & ADDITIVE BACKEND V2 SPEC

> **Ngày đặc tả:** 2026-12-27  
> **Nhánh Git:** `develop-v2`  
> **Phạm vi:** Tài liệu hóa **toàn bộ 44 endpoints `/api/v1/*`** đang mount thực tế trong `backend/app/api/router.py` và đặc tả chi tiết **6 mở rộng Backend v2 theo hướng additive (tương thích ngược 100%)** cho `mobile_flutter/`. **Chưa sửa code backend hoặc migration nào trong Phase 2.**  
> **Phát hiện quan trọng từ kiểm tra ORM:** Bảng `recipes` hiện **KHÔNG có** các cột `protein_g`, `carbs_g`, `fat_g`, `fiber_g` — vì vậy fix bug `from-recipe` macro = 0 phải bổ sung cột (hoặc đọc `nutrients_per_serving`) trong **Alembic `020`**.

---

## 1. Quy ước toàn cục đã xác minh trên Backend (`head = 019`)

- **Mount prefix**: `backend/app/main.py` gắn `api_router` tại `/api/v1` (**14 router**, **44 endpoint**).
- **Router chưa mount**: `backend/app/api/v1/activity.py` (`POST /bmr`, `POST /calculate`) tồn tại trên đĩa nhưng **không** được đưa vào `api/router.py`.
- **Non-`/api/v1` routes**: `GET /health`, `GET|HEAD /delete-account(.html)`, `GET|HEAD /`, `/verify-email(.html)`, `/auth/callback`, `/reset-password`.
- **Kiểu khóa & Timestamp chuẩn DB**:
  - PK & `user_id` FK của mọi bảng thuộc user dùng **`postgresql.UUID(as_uuid=False)`** (`Mapped[str]`), `ForeignKey("users.id", ondelete="CASCADE")` *(ngoại lệ: `food_database_vn.id` là `Integer`, `revenuecat_events.id` là `String(255)`)*.
  - Tất cả timestamp dùng **`DateTime(timezone=True)`**.
- **Guard tự động**: Mọi route có `user` (`get_current_user`) hoặc `premium` (`get_premium_user`) đều kiểm tra **cả** `Authorization: Bearer <supabase_jwt>` **và** `X-Device-ID` khớp `UserDeviceSession` active (`uq_user_device_sessions_one_active`).
- **Quy tắc bắt buộc cho bảng user mới**: Toàn bộ bảng mới (`water_logs`, `user_streaks`, `garden_state`, `user_achievements`, `coach_messages`) **bắt buộc** có `ForeignKey("users.id", ondelete="CASCADE")` để `DELETE /api/v1/account` xóa sạch tự động.

---

## 2. Danh mục đầy đủ 44 endpoint `/api/v1/*` hiện hành

| Method | Path | Guard | Headers chính | Request chính | Response chính | Lỗi / Rate limit nổi bật |
|---|---|---|---|---|---|---|
| `POST` | `/account/delete-request` | `public` | — | JSON (`extra=forbid`): `email` | `202` `{message}` | RL 5/giờ/IP (fail-closed `503 rate_limit_unavailable`, `429`) |
| `DELETE` | `/account` | `remote-jwt` *(không cần `X-Device-ID`)* | `Authorization` | — | `200` `{message}` | `401`, `503 account_deletion_unavailable` (Redis down), `502 account_deletion_failed` |
| `POST` | `/auth/sync` | `remote-jwt` + **req device** | `Authorization`, **`X-Device-ID`**, `X-Device-Label?` | JSON: `supabase_uid`, `email`, `name`, `phone?`, `locale?` | `200` `UserResponse` (`phone` masked) | `401`, `403 Identity mismatch`, `400 X-Device-ID is required`, `409 device_transfer_required` (kèm `challenge_id`) |
| `POST` | `/auth/onboarding` | `user`+`device` | `Authorization`, `X-Device-ID` | JSON: profile/body/goal/activity habit fields | `200` `UserResponse` | `422` plain string *(catch `UnderageWeightLossError` như `ValueError`!)* |
| `GET` | `/auth/me` | `user`+`device` | `Authorization`, `X-Device-ID` | — | `200` `UserResponse` | `401`, `404`, `409` |
| `POST` | `/profile/weight-goal/recommendation` | `user`+`device` | `Authorization`, `X-Device-ID` | JSON `WeightGoalRequest` | `200` `WeightGoalRecommendationResponse` | `422 {"code": "UNDER_18_WEIGHT_LOSS", "message": ...}` |
| `POST` | `/profile/validate-deadline` | `user`+`device` | `Authorization`, `X-Device-ID` | JSON: `current_weight_kg`, `target_weight_kg`, `weekly_goal_kg`, `deadline_date`, `goal` | `200` `DeadlineValidationResponse` | `422` |
| `PUT` | `/profile/weight-goal` | `user`+`device` | `Authorization`, `X-Device-ID` | JSON `WeightGoalRequest` | `200` `WeightGoalResponse` | `422 {"code": "UNDER_18_WEIGHT_LOSS", ...}` |
| `GET` | `/profile/weight-goal/active` | `user`+`device` | `Authorization`, `X-Device-ID` | — | `200` `WeightGoalResponse` | `404`, `422 UNDER_18_WEIGHT_LOSS` |
| `GET` | `/profile/weight-goal/history` | `user`+`device` | `Authorization`, `X-Device-ID` | — | `200` `list[WeightGoalResponse]` | `401`, `409` |
| `GET` | `/profiles/me` | `user`+`device` | `Authorization`, `X-Device-ID` | — | `200` `UserProfileResponse` | `404` |
| `PUT` | `/profiles/me` | `user`+`device` | `Authorization`, `X-Device-ID` | JSON `UserProfileUpdate` (`ad_free_scans_used` monotonic `max`) | `200` `UserProfileResponse` | `422` |
| `GET` | `/foods/search` | `user`+`device` | `Authorization`, `X-Device-ID` | Query: `q` (`1..100`), `limit` (`1..50`) | `200` `list[FoodSearchResult]` (VN rows: `id="vn-{id}"`) | `401`, `409` |
| `GET` | `/foods/barcode/{barcode}` | `user`+`device` | `Authorization`, `X-Device-ID` | Path: `barcode` | `200` `FoodResponse` *(Flutter sẽ gọi qua `mobile_scanner`)* | `404` |
| `GET` | `/foods/{food_id}` | `user`+`device` | `Authorization`, `X-Device-ID` | Path: `food_id` | `200` `FoodResponse` | `404` |
| `POST` | `/foods/` | `user`+`device` | `Authorization`, `X-Device-ID` | JSON `FoodCreate` | `201` `FoodResponse` | Route chỉ nhận `/` |
| `GET` | `/food-logs/daily` | `user`+`device` | `Authorization`, `X-Device-ID` | Query: `date?` (`YYYY-MM-DD`) | `200` `DailySummary` (totals, goals, remaining, micronutrients, `logs[]`) | Hardcoded `UTC+7` *(sửa ở mục #6)* |
| `GET` | `/food-logs/dates-with-logs` | `user`+`device` | `Authorization`, `X-Device-ID` | Query: `month` (`YYYY-MM`) | `200` `DatesWithLogsResponse` | Hardcoded SQL `Asia/Ho_Chi_Minh` *(sửa ở mục #6)* |
| `POST` | `/food-logs` (`/`) | `user`+`device` | `Authorization`, `X-Device-ID` | JSON `FoodLogCreate`: `food_id`, `quantity_g>0`, `meal_type`, `logged_at?`, `note?` | `201` `FoodLogResponse` | `404` |
| `POST` | `/food-logs/from-recipe` | `user`+`device` | `Authorization`, `X-Device-ID` | JSON: `recipe_id`, `servings_logged>0`, `meal_type`, `logged_at?`, `note?` | `201` `FoodLogResponse` | **BUG `food_logs.py:279-282`: gán cứng macro=0** *(sửa ở mục #1)* |
| `DELETE` | `/food-logs/{log_id}` | `user`+`device` | `Authorization`, `X-Device-ID` | Path: `log_id` | `204` | `404` |
| `POST` | `/recipes/generate-from-url` | `user`+`device` | `Authorization`, `X-Device-ID`, `Accept-Language` | JSON: `url`, `locale` | `200` `RecipeGeneratedResponse` | RL 5/m; Quota `recipe_ai` (2 credits); `422`, `429 ai_quota_exhausted` |
| `POST` | `/recipes/identify-dish` | `user`+`device` | `Authorization`, `X-Device-ID`, `Accept-Language` | Multipart: `file`, `locale` | `200` `IdentifyDishResponse` | Quota: local=0, Free GPT-4o=10, Premium=0; `422` |
| `POST` | `/recipes/generate-from-image` | `user`+`device` | `Authorization`, `X-Device-ID`, `Accept-Language` | Multipart: `file`, `locale` | `200` `RecipeGeneratedResponse` | RL 5/m; Quota: local=2, GPT-4o=12; `422`, `429` |
| `POST` | `/recipes/generate-from-name` | `user`+`device` | `Authorization`, `X-Device-ID`, `Accept-Language` | JSON: `dish_name`, `dish_name_vi?`, `dish_name_en?`, `cuisine?`, `nutrition_reference?`, `locale` | `200` `RecipeGeneratedResponse` | RL 5/m; Quota: 2 credits; `422`, `429` |
| `POST` | `/recipes/optimize` | **`premium`**+`device` | `Authorization`, `X-Device-ID`, `Accept-Language` | JSON: `recipe_text`, `kcal`, `servings`, `ingredients[]`, `locale` | `200` `RecipeOptimizeResponse` | RL 5/m; Quota: 2; `403 premium_required`, `422` |
| `GET` | `/recipes` (`/`) | `user`+`device` | `Authorization`, `X-Device-ID`, `Accept-Language` | Query: `q?` | `200` `list[RecipeResponse]` | `401`, `409` |
| `POST` | `/recipes` (`/`) | `user`+`device` | `Authorization`, `X-Device-ID` | JSON `RecipeCreate` | `201` `RecipeResponse` | `422` |
| `GET` | `/recipes/{recipe_id}` | `user`+`device` | `Authorization`, `X-Device-ID` | Path: `recipe_id` | `200` `RecipeResponse` | `404` |
| `POST` | `/recipes/{recipe_id}/localize` | `user`+`device` | `Authorization`, `X-Device-ID` | JSON: `locale` (`vi\|en`) | `200` `{locale, recipe_text, cached}` | RL 5/m; không trừ AI quota |
| `PUT` | `/recipes/{recipe_id}` | `user`+`device` | `Authorization`, `X-Device-ID` | JSON `RecipeUpdate` | `200` `RecipeResponse` | `404` |
| `PATCH` | `/recipes/{recipe_id}/pin` | `user`+`device` | `Authorization`, `X-Device-ID` | JSON `{pinned: bool}` | `200` `RecipeResponse` | `404` |
| `DELETE` | `/recipes/{recipe_id}` | `user`+`device` | `Authorization`, `X-Device-ID` | Path: `recipe_id` | `204` | `404` |
| `POST` | `/ai-scan/test-local` | `public` (`dev-only`) | — | Multipart: `file` | `200` prediction dict | `404` ngoài `development` |
| `POST` | `/ai-scan/` | `user`+`device` | `Authorization`, `X-Device-ID`, `Accept-Language` | Multipart: `file` (≤10MB), `locale` | `201` `AIScanResponse` | RL 10/m; Quota `nutrition_scan` (1 req); `415/400/413/422/429/502/504` |
| `POST` | `/ai-scan/batch` | `user`+`device` | `Authorization`, `X-Device-ID`, `Accept-Language` | Multipart: `files[]` (`1..5`), `locale` | `201` `BatchScanResponse` | RL 10/m; Quota `len(valid_files)`; `422 invalid_batch_size`, `429` |
| `POST` | `/ai-scan/confirm` | `user`+`device` | `Authorization`, `X-Device-ID` | JSON: `scan_id`, `food_id?`, `quantity_g>0`, `meal_type`, `logged_at?`, `create_log=true` | `201` `{food_id, food_log_id, logged_at, message}` | Idempotent; RL 20/m; `404/400/422` |
| `GET` | `/subscriptions/me` | `user`+`device` | `Authorization`, `X-Device-ID` | — | `200` `SubscriptionResponse` | `404` |
| `POST` | `/subscriptions/checkout` | `user`+`device` | `Authorization`, `X-Device-ID` | JSON: `plan`, `success_url`, `cancel_url` | `200` `{checkout_url}` | `503`, `502` (Stripe legacy) |
| `POST` | `/subscriptions/webhook/stripe` | `webhook-sig` | `stripe-signature` | Raw webhook | `200` `{"status": "ok"}` | `400` |
| `GET` | `/payments/entitlement` | `user`+`device` | `Authorization`, `X-Device-ID` | — | `200` `{entitled, subscription?}` | `401`, `409` |
| `GET` | `/payments/usage` | `user`+`device` | `Authorization`, `X-Device-ID` | — | `200` `{pools: [...]}` | `503` unmapped product |
| `POST` | `/payments/sync` | `user`+`device` | `Authorization`, `X-Device-ID` | JSON `{revenueCatAppUserId}` | `200` `{entitled, subscription?}` | `403`, **`503` fail-closed**, `502` |
| `POST` | `/payments/revenuecat/webhook` | `webhook-secret` | `Authorization` | JSON `{event: {...}}` | `200` `{"status": "ok"\|"duplicate"}` | `503`, `401`, `422` |
| `GET` | `/usage/summary` | `user`+`device` | `Authorization`, `X-Device-ID` | — | `200` `{plan, is_premium, reset_at, quotas}` | `503` unmapped product |
| `GET` | `/languages` (`/`) | `public` | — | — | `200` `list[{locale, name, bundled}]` | — |
| `GET` | `/languages/{locale}/translations` | `public` | — | Path: `locale` | `200` `dict` (`Cache-Control: max-age=3600`) | `404` |
| `GET` | `/nutrition/recommendations/next-meal` | **`premium`**+`device` | `Authorization`, `X-Device-ID` | Query: `date?` | `200` `RecommendationResult` | `403 premium_required` |
| `POST` | `/nutrition/coach/chat` | **`premium`**+`device` | `Authorization`, `X-Device-ID`, `Accept-Language` | JSON: `message` (`1..500`), `date?`, `session?`, **`request_id?`** *(body alias, KHÔNG phải header)* | `200` `CoachChatResponse` | RL 10/m (fail-closed V2); `403`, `409 coach_request_in_progress`, `503 coach_state_unavailable` |
| `GET` | `/nutrition/foods/{food_id}/micronutrients` | **`premium`**+`device` | `Authorization`, `X-Device-ID` | Path: `food_id` | `200` `MicronutrientPanel` | `403`, `404` |
| `GET` | `/nutrition/recipes/{recipe_id}/micronutrients` | **`premium`**+`device` | `Authorization`, `X-Device-ID` | Path: `recipe_id` | `200` `MicronutrientPanel` | `403`, `404` |
| `GET` | `/nutrition/daily/micronutrients` | **`premium`**+`device` | `Authorization`, `X-Device-ID` | Query: `date?` | `200` `DailyMicronutrients` | `403` |
| `GET` | `/nutrition/coach` | **`premium`**+`device` | `Authorization`, `X-Device-ID` | Query: `date?` | `200` `CoachInsight` | `403` |
| `GET` | `/nutrition/weekly-report` | **`premium`**+`device` | `Authorization`, `X-Device-ID` | Query: `week_start?` | `200` `WeeklyNutritionReport` | `403` |
| `GET` | `/nutrition/meal-suggestions` | **`premium`**+`device` | `Authorization`, `X-Device-ID` | Query: `date?` | `200` `PersonalizedMealSuggestions` | `403` |
| `GET` | `/app/version-check` | `public` | — | — | `200` `{min_version, latest_version, update_url_android, enabled}` | — |

### Bất biến Error Payload quan trọng
- **Quota exhausted (chính xác là `"ai_quota_exhausted"`, không phải `"QUOTA_EXHAUSTED"`):**
  `429 {"detail": {"code": "ai_quota_exhausted", "feature": "nutrition_scan"|"recipe_ai", "plan": "...", "limit": int, "used": int, "remaining": int, "reset_at": "YYYY-MM-DDTHH:MM:SSZ"}}`
- **Device transfer:**
  `409 {"detail": {"error": "device_transfer_required", "message": "...", "challenge_id"?: "<uuid>"}}`
- **Premium required:**
  `403 {"detail": {"error": "premium_required", "message": "Tinh nang nay can goi Premium"}}`
- **Coach request in progress:**
  `409 {"detail": {"code": "coach_request_in_progress", "message": "..."}}` kèm header `Retry-After: 1`
- **Quota Policy (`POLICY_VERSION = "2026-07-29"`):**
  - `free`: `nutrition_scan = 5 / utc_day`, `recipe_ai = 60 credits / utc_calendar_month`.
  - `premium_monthly`: `nutrition_scan = 300 / billing_cycle_month`, `recipe_ai = 30 / billing_cycle_month`.
  - `premium_annual` & `premium_lifetime`: `nutrition_scan = 300 / utc_calendar_month`, `recipe_ai = 30 / utc_calendar_month`.

---

## 3. Đặc tả chi tiết 6 mở rộng Backend Additive (v2 — tương thích ngược 100%)

### #1 — Sửa bug `POST /api/v1/food-logs/from-recipe` macro = 0 (`food_logs.py:278-282`)
- **Nguyên nhân gốc đã xác minh:** ORM `Recipe` (`backend/app/models/recipe.py`) hiện chỉ có `kcal` và `nutrients_per_serving` (`JSONB` nullable, chưa được `RecipeCreate`/`apply_recipe_body()` ghi dữ liệu macro).
- **Thiết kế sửa (trong Alembic `020`):**
  1. Thêm 4 cột nullable `Float` trên bảng `recipes`: `protein_g`, `carbs_g`, `fat_g`, `fiber_g`.
  2. Bổ sung 4 trường optional (`>= 0`) vào `RecipeCreate`, `RecipeUpdate`, `RecipeGeneratedResponse`, `RecipeResponse` và cập nhật prompt sinh công thức AI trả kèm macro ước tính trên 1 khẩu phần.
  3. Tại `POST /api/v1/food-logs/from-recipe`:
     - Giữ nguyên ràng buộc **`ck_food_logs_source_xor`** (`food_id=None`, `recipe_id=recipe.id`, `quantity_g=0.0`, `servings_logged=body.servings_logged`).
     - Ưu tiên lấy `recipe.{protein,carbs,fat,fiber}_g * multiplier`; nếu `None`, fallback đọc khóa tương ứng từ `recipe.nutrients_per_serving`; chỉ rơi về `0.0` (hoặc `None` cho `fiber_total_g`) với công thức cũ không có dữ liệu macro.

### #2 — Thêm `PATCH /api/v1/food-logs/{log_id}` (Edit Food Log)
- **Schema `FoodLogUpdate`** (mọi field đều optional, `extra="forbid"`):
  - `quantity_g: float | None` (`gt=0`)
  - `servings_logged: float | None` (`gt=0`)
  - `meal_type: MealType | None`
  - `note: str | None` (`max_length=500`)
  - `logged_at: datetime | None`
- **Logic server (bắt buộc kiểm tra `user_id == current_user.id`):**
  - Load `FoodLog` kèm `selectinload(FoodLog.food), selectinload(FoodLog.recipe)`. Không tìm thấy ⇒ `404`.
  - **Không được vi phạm `ck_food_logs_source_xor`**: không cho phép đổi `quantity_g` trên recipe log hoặc `servings_logged` trên food log (`422`).
  - *Food-backed log* (`food_id != None`) khi đổi `quantity_g`: tính lại `calories_total`, `protein_total_g`, `carbs_total_g`, `fat_total_g`, `fiber_total_g`, `nutrients_snapshot` từ `log.food` (hoặc tỷ lệ `new_qty / old_qty` nếu `log.food` không còn).
  - *Recipe-backed / orphaned recipe log* (`food_id == None`) khi đổi `servings_logged`: scale theo `new_servings / old_servings` (hoặc từ `log.recipe` nếu có).
  - Response: `200 FoodLogResponse`.

### #3 — Thêm `GET /api/v1/nutrition/trends?from=YYYY-MM-DD&to=YYYY-MM-DD`
- **Guard (đúng quyết định Free/Premium `DEC-2026-004`):** Dùng **`get_current_user`** (KHÔNG khóa cứng bằng `get_premium_user`):
  - Validate `from <= to`.
  - Nếu **Free tier** yêu cầu `(to - from).days + 1 > 7` ⇒ trả `403 {"detail": {"error": "premium_required", "message": "Trend > 7 ngày cần gói Premium"}}`.
  - **Premium tier** cho phép tối đa `90` ngày/request (`422` nếu vượt).
- **Truy vấn tối ưu (diệt hoàn toàn N+1 của `NutritionHeatmap.tsx`):** 1 query gom nhóm theo ngày local (`X-Timezone`) dùng index `ix_food_logs_user_date (user_id, logged_at)` + 1 query `water_logs`.
- **Response `200`:**
  ```json
  {
    "from": "2026-12-21",
    "to": "2026-12-27",
    "timezone": "Asia/Ho_Chi_Minh",
    "days": [
      {
        "date": "2026-12-21",
        "calories": 1850.0,
        "calorie_goal": 2000,
        "protein_g": 110.5,
        "carbs_g": 210.0,
        "fat_g": 62.0,
        "water_ml": 1750,
        "water_goal_ml": 2000,
        "goal_hit": true
      }
    ]
  }
  ```

### #4 — Water Tracking (**Alembic `020`**, `down_revision = "019"`)
*(Gộp thêm 4 cột macro `recipes` và `daily_water_goal_ml` trên `user_profiles` trong cùng revision `020`.)*
- **`user_profiles`**: thêm `daily_water_goal_ml` (`Integer`, nullable, default server `2000`).
- **Bảng `water_logs`** (export trong `app/models/__init__.py`):
  - `id`: `UUID(as_uuid=False)` PK
  - `user_id`: `UUID(as_uuid=False)` FK `users.id` **`ON DELETE CASCADE`**, NOT NULL, index `(user_id, logged_at)`
  - `amount_ml`: `Integer` NOT NULL (`CheckConstraint amount_ml > 0 AND amount_ml <= 5000`)
  - `logged_at`: `DateTime(timezone=True)` NOT NULL
  - `client_request_id`: `String(64)` nullable (chống gửi trùng từ Drift offline queue)
  - Partial unique index: `uq_water_logs_user_client_req` trên `(user_id, client_request_id) WHERE client_request_id IS NOT NULL`
  - `created_at`: `DateTime(timezone=True)` NOT NULL
- **Endpoints (`user` + `device` — Free tier):**
  - `GET /api/v1/water-logs?date=YYYY-MM-DD`: `{date, total_ml, goal_ml, logs[]}`
  - `POST /api/v1/water-logs`: `{amount_ml, logged_at?, client_request_id?}` → `201` (nếu trùng `client_request_id` ⇒ trả bản ghi hiện có idempotent `200`)
  - `DELETE /api/v1/water-logs/{log_id}` → `204`

### #5 — Virtual Garden, Streaks, Achievements & Persistent Coach History (**Alembic `021`**, `down_revision = "020"`)
Tất cả 4 bảng dùng `UUID(as_uuid=False)` PK, `user_id` FK `users.id` **`ON DELETE CASCADE`**, `DateTime(timezone=True)`, export trong `app/models/__init__.py`:
1. **`user_streaks`**: `user_id` UNIQUE, `current_streak` (`Integer` def 0), `longest_streak` (`Integer` def 0), `last_qualified_date` (`Date` nullable), `updated_at`.
2. **`garden_state`**: `user_id` UNIQUE, `growth_stage` (`Integer` def 1), `xp_points` (`Integer` def 0), `hydration_bonus_days` (`Integer` def 0), `active_theme` (`String(32)` def `"classic"`), `updated_at`.
3. **`user_achievements`**: `user_id`, `achievement_code` (`String(64)`), `unlocked_at`, `claimed_at` (nullable); UNIQUE `(user_id, achievement_code)`.
4. **`coach_messages`**: `id` PK, `user_id` indexed `(user_id, created_at)`, `request_id` (`String(64)` nullable), `role` (`String(16)`: `"user"|"assistant"`), `content` (`Text`), `metadata_json` (`JSONB` nullable — lưu `quick_replies`, `confidence`, `disclaimer_required`), `created_at`.
- **Endpoints:**
  - `GET /api/v1/garden/state` (`user`+`device` — **Free tier**): trả streak, stage, XP, trạng thái cây, danh sách achievement.
  - `POST /api/v1/garden/claim-milestone` (`user`+`device` — **Free tier**): `{achievement_code}` → đánh dấu `claimed_at` idempotent.
  - `GET /api/v1/nutrition/coach/history?limit=50` (**`premium`**+`device`): đọc lịch sử hội thoại bền vững (vượt giới hạn Redis TTL `3600s`; `POST /coach/chat` ghi song song vào DB + Redis).

### #6 — Hỗ trợ Header `X-Timezone` (IANA)
- Tạo helper dùng chung `resolve_request_timezone(x_timezone: str | None) -> tuple[str, ZoneInfo]`:
  - Kiểm tra chặt chẽ `x_timezone in zoneinfo.available_timezones()` trước khi truyền vào PostgreSQL `func.timezone(tz_name, ...)`.
  - Thiếu hoặc không hợp lệ ⇒ fallback an toàn `("Asia/Ho_Chi_Minh", ZoneInfo("Asia/Ho_Chi_Minh"))` (tương thích ngược 100%).
- Thay thế hardcode `UTC+7` / `"Asia/Ho_Chi_Minh"` và `date.today()` tại đúng **3 khu vực đã xác minh**:
  1. `backend/app/api/v1/food_logs.py:24,71-75,185`
  2. `backend/app/services/nutrition_service.py:12,16-18`
  3. `backend/app/api/v1/nutrition.py:54,159,177,192,198,222`

---

## 4. Kế hoạch kiểm chứng khi triển khai Backend Phase 2B (Docker Postgres + Redis)

1. Test migration roundtrip trên `ai_nutrition_test`: `alembic upgrade head` (`019 → 020 → 021`), `alembic downgrade 019`, `alembic upgrade head`.
2. Điền thực sự file rỗng **`backend/tests/test_foods.py`** (0 byte) phủ `foods`, `food_logs` (`POST`, `PATCH`, `from-recipe` macro > 0, `DELETE`, `ck_food_logs_source_xor`).
3. Thêm bộ test mới: `test_water_logs.py` (gồm idempotency `client_request_id`), `test_nutrition_trends.py` (Free ≤ 7 ngày vs `403` > 7 ngày, Premium 30–90 ngày), `test_garden.py`, `test_timezone.py` (`X-Timezone` invalid fallback & `America/New_York` / `Asia/Tokyo`), và test `DELETE /api/v1/account` xác nhận cascade xóa sạch toàn bộ bảng mới.
4. Chạy lại toàn bộ `pytest tests/ -v --tb=short` và `ruff check backend/app --select E,F,W --ignore E501` xanh 100%.
