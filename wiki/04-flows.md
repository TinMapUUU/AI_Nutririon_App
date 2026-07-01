# Luồng nghiệp vụ

## Auth Flow

### Mô tả

Supabase xử lý đăng ký/đăng nhập; backend chỉ verify JWT và mirror user vào PostgreSQL. Mobile phải sync backend sau khi có Supabase session.

### Các bước

1. `mobile/stores/authStore.ts::signIn` hoặc `signUp` gọi Supabase email/password; `signInWithGoogle` dùng OAuth qua `expo-web-browser`.
2. Khi có session, `authStore.syncBackend` gọi `POST /api/v1/auth/sync` với `supabase_uid`, `email`, `name`.
3. `backend/app/api/v1/auth.py::sync_user` verify Bearer token bằng `verify_supabase_token`, lấy `sub`, kiểm tra trùng `supabase_uid`.
4. `backend/app/services/auth_service.py::get_or_create_user` tạo `users`, `user_profiles`, `subscriptions` plan free nếu user chưa tồn tại.
5. `mobile/app/_layout.tsx` điều hướng: chưa session -> login; có user nhưng chưa onboarding -> onboarding; xong -> tabs.

### Sơ đồ

```mermaid
sequenceDiagram
  participant M as Mobile
  participant S as Supabase
  participant B as FastAPI
  participant D as PostgreSQL
  M->>S: signIn/signUp/OAuth
  S-->>M: session + access_token
  M->>B: POST /auth/sync + Bearer token
  B->>B: verify JWT, compare sub with supabase_uid
  B->>D: get/create user, profile, free subscription
  B-->>M: UserResponse
```

### Trường hợp biên / Ràng buộc nghiệp vụ

| Case | Xử lý |
|---|---|
| `SUPABASE_JWT_SECRET` thiếu | `verify_supabase_token` raise ValueError, API trả 401 |
| UID body khác token `sub` | `POST /auth/sync` trả 403 `UID mismatch` |
| Gọi endpoint auth-required trước sync | `get_current_user` trả 404 `User not found` |
| Mobile thiếu Supabase env | `authStore.initialize` set lỗi `Missing Supabase environment variables.` |

### File liên quan

`mobile/stores/authStore.ts`, `mobile/lib/supabase.ts`, `mobile/lib/api.ts`, `mobile/app/_layout.tsx`, `backend/app/api/v1/auth.py`, `backend/app/core/security.py`, `backend/app/core/dependencies.py`, `backend/app/services/auth_service.py`.

## AI Scan Flow

### Mô tả

User chọn/chụp ảnh, backend kiểm tra quota và định dạng, gọi GPT-4o Vision, lưu scan thô. Khi user confirm, backend tạo `foods` AI-generated nếu chưa chọn food có sẵn và có thể tạo `food_logs`.

### Các bước

1. `mobile/app/(tabs)/scan.tsx::pickImage` xin quyền camera/library và lấy ảnh bằng `expo-image-picker`.
2. `mobile/stores/foodStore.ts::scanImage` tạo `FormData` và gọi `POST /api/v1/ai-scan/`.
3. `backend/app/api/v1/ai_scan.py::scan_food` kiểm tra content type `jpeg/png/webp/heic`, size tối đa 10MB.
4. `scan_food` gọi `_is_premium` và `_get_daily_scan_count`; free user vượt `AI_SCAN_DAILY_FREE_LIMIT` nhận HTTP 429.
5. `backend/app/services/ai_service.py::encode_image_to_base64` tạo data URL; `analyze_food_image` gọi `gpt-4o` với `response_format=json_object`.
6. `scan_food` lưu `AIScan` gồm `image_url` rút gọn 100 ký tự và `ai_result` JSONB, trả `AIScanResponse`.
7. `scan.tsx::handleConfirm` gọi `foodStore.confirmScan`.
8. `backend/app/api/v1/ai_scan.py::confirm_scan` kiểm tra scan thuộc user, tạo `Food` source `AI_GENERATED` nếu không có `food_id`, đánh dấu confirmed, tạo `FoodLog` nếu `create_log=true`.

### Sơ đồ

```mermaid
sequenceDiagram
  participant M as Mobile Scan tab
  participant B as FastAPI ai_scan
  participant O as OpenAI GPT-4o
  participant D as PostgreSQL
  M->>B: POST /ai-scan/ multipart image
  B->>D: count scans today + check subscription
  B->>O: analyze image
  O-->>B: JSON nutrition result
  B->>D: insert ai_scans
  B-->>M: scan_id + result
  M->>B: POST /ai-scan/confirm
  B->>D: create food if needed, mark scan, create food_log
```

### Trường hợp biên / Ràng buộc nghiệp vụ

| Case | Xử lý |
|---|---|
| Format không hỗ trợ | HTTP 415 |
| Ảnh > 10MB | HTTP 413 |
| Free quota đã hết | HTTP 429 |
| OpenAI lỗi hoặc thiếu key | HTTP 502 |
| Confirm scan không thuộc user | HTTP 404 |
| `meal_type` không nằm trong enum | `MealType(body.meal_type)` raise lỗi validation/runtime |

### File liên quan

`mobile/app/(tabs)/scan.tsx`, `mobile/stores/foodStore.ts`, `backend/app/api/v1/ai_scan.py`, `backend/app/services/ai_service.py`, `backend/app/models/ai_scan.py`, `backend/app/models/food.py`, `backend/app/models/food_log.py`.

## Subscription Flow

### Mô tả

Backend hỗ trợ Stripe checkout/webhook cho web. Mobile hiện hiển thị subscription nhưng nút upgrade chỉ báo payment chưa bật, khuyến nghị RevenueCat/mobile IAP hoặc provider Việt Nam.

### Các bước

1. Client gọi `POST /api/v1/subscriptions/checkout` với plan và URL success/cancel.
2. `backend/app/api/v1/subscriptions.py::create_checkout` gọi `create_checkout_session`.
3. `backend/app/services/subscription_service.py::create_checkout_session` chọn Stripe price ID theo `premium/family`, tạo Checkout Session mode subscription, gắn metadata `user_id`, `plan`.
4. Stripe gọi `POST /api/v1/subscriptions/webhook/stripe` với raw payload và `stripe-signature`.
5. `handle_stripe_webhook` verify signature; với `checkout.session.completed`, `_activate_subscription` set `plan`, `status=active`, `stripe_subscription_id`, `stripe_customer_id`.
6. Với `customer.subscription.deleted/updated`, `_update_subscription_status` chuyển canceled/unpaid về `plan=free`, `status=cancelled`, hoặc giữ active.
7. AI scan dùng `_is_premium` để mở khóa unlimited cho `premium/family` active.

### Trường hợp biên / Ràng buộc nghiệp vụ

| Case | Xử lý |
|---|---|
| Thiếu `STRIPE_SECRET_KEY` | Checkout trả 503 |
| Thiếu price ID theo plan | Checkout trả 503 |
| Signature webhook sai | Webhook trả 400 |
| Webhook cho subscription không tìm thấy | Bỏ qua, không tạo mới |
| Mobile IAP | RevenueCat env có sẵn nhưng chưa triển khai handler |

### File liên quan

`backend/app/api/v1/subscriptions.py`, `backend/app/services/subscription_service.py`, `backend/app/models/subscription.py`, `backend/app/api/v1/ai_scan.py`, `mobile/app/(tabs)/profile.tsx`.

## Food Logging Flow

### Mô tả

Food log có thể đến từ manual search, AI scan confirm hoặc tạo food riêng. Daily summary tính calo/macro theo `quantity_g / 100 * nutrition_per_100g`.

### Các bước

1. Manual: `mobile/app/(tabs)/diary.tsx::handleSearch` gọi `foodStore.searchFoods`.
2. `backend/app/api/v1/foods.py::search_foods` search `Food.name` hoặc `Food.name_vi`, limit 1-50.
3. User chọn food; `diary.tsx::addFood` gọi `POST /food-logs/`.
4. `backend/app/api/v1/food_logs.py::create_food_log` kiểm tra `food_id` tồn tại, tạo `FoodLog` với `logged_at` provided hoặc `utcnow`.
5. AI: `confirm_scan` tạo log khi `create_log=true`.
6. Dashboard/Diary gọi `GET /food-logs/daily`; `get_daily_summary` load logs kèm food, cộng calories/protein/carbs/fat và lấy `profile.daily_calorie_goal`.
7. Delete: `DELETE /food-logs/{log_id}` chỉ xóa log thuộc current user.

### Trường hợp biên / Ràng buộc nghiệp vụ

| Case | Xử lý |
|---|---|
| `quantity_g <= 0` khi tạo manual log | Pydantic `Field(gt=0)` reject request |
| `food_id` không tồn tại | HTTP 404 |
| Xóa log không thuộc user | HTTP 404 |
| Daily summary không có profile | `calorie_goal=null` |
| Search query rỗng trên mobile | Không gọi API |

### File liên quan

`mobile/app/(tabs)/diary.tsx`, `mobile/app/(tabs)/index.tsx`, `mobile/stores/foodStore.ts`, `backend/app/api/v1/foods.py`, `backend/app/api/v1/food_logs.py`, `backend/app/models/food_log.py`.

## Onboarding Flow

### Mô tả

Onboarding lưu profile cá nhân và tính `daily_calorie_goal`. Mobile xem user đã onboard khi profile có đủ height, weight, goal, activity level và calorie goal.

### Các bước

1. `mobile/app/_layout.tsx` phát hiện `isOnboarded=false` thì chuyển đến `/(auth)/onboarding`.
2. `mobile/app/(auth)/onboarding.tsx` thu thập name, gender, height, weight, goal, activity level.
3. `mobile/stores/authStore.ts::completeOnboarding` gọi `POST /api/v1/auth/onboarding`.
4. `backend/app/api/v1/auth.py::onboarding` lấy current user rồi gọi `complete_onboarding`.
5. `backend/app/services/auth_service.py::complete_onboarding` cập nhật `users` và `user_profiles`.
6. Nếu có `weight_kg`, `height_cm`, `goal`, service tính calorie goal bằng BMR/TDEE rồi lưu `profile.daily_calorie_goal`.

### Trường hợp biên / Ràng buộc nghiệp vụ

| Case | Xử lý |
|---|---|
| Mobile validate sơ bộ | Name >= 2, height > 80, weight > 25 |
| BMR hiện dùng tuổi cố định 30 và công thức nam | Chưa sử dụng `dob`/`gender` để tính chính xác |
| Thiếu một trong weight/height/goal | Không tính `daily_calorie_goal`; user vẫn có thể chưa được xem là onboarded |
| Profile chưa tồn tại | Service tạo mới profile |

### File liên quan

`mobile/app/(auth)/onboarding.tsx`, `mobile/stores/authStore.ts`, `backend/app/api/v1/auth.py`, `backend/app/services/auth_service.py`, `backend/app/models/user.py`.
