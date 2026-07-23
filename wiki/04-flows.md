# Luồng nghiệp vụ

## Auth và sync user

### Mô tả

Supabase xử lý đăng ký/đăng nhập. Backend verify token bằng Supabase Auth endpoint rồi mirror user vào PostgreSQL.

### Bước chính

1. `mobile/app/(auth)/login.tsx` hoặc `register.tsx` gọi `authStore.signIn/signUp`.
2. `mobile/stores/authStore.ts` gọi Supabase Auth.
3. Khi có session, `syncBackend` gọi `POST /api/v1/auth/sync`.
4. `backend/app/api/v1/auth.py::sync_user` verify Bearer token qua `verify_supabase_token`.
5. `backend/app/services/auth_service.py::get_or_create_user` tạo đủ `users`, `user_profiles`, `subscriptions` nếu user mới.
6. `mobile/app/_layout.tsx` và `mobile/app/(tabs)/_layout.tsx` điều hướng theo session/onboarding.

```mermaid
sequenceDiagram
  participant F as Frontend
  participant S as Supabase Auth
  participant B as FastAPI
  participant D as PostgreSQL
  F->>S: signIn/signUp
  S-->>F: session + access token
  F->>B: POST /auth/sync + Bearer token
  B->>S: GET /auth/v1/user
  S-->>B: user id/email
  B->>D: get/create users, profile, subscription
  B-->>F: UserResponse
```

### Edge cases

| Case | Xử lý |
|---|---|
| Supabase public env sai | Frontend báo lỗi cấu hình hoặc `Invalid API key` |
| `SUPABASE_SERVICE_KEY` sai/thiếu | Backend trả 401 khi verify token |
| UID body khác token | `POST /auth/sync` trả 403 |
| User chưa sync mà gọi endpoint auth-required | `get_current_user` trả 404 |

## Onboarding và cập nhật Profile

### Mô tả

Onboarding lần đầu và Profile edit đều cập nhật thông tin cá nhân, mục tiêu, vận động. Backend tính lại calorie/macro goal và set `onboarding_completed=True`.

### Bước chính

1. User chưa đủ profile bị chuyển tới `mobile/app/(auth)/onboarding.tsx`.
2. User đã vào app có thể chỉnh trong `mobile/app/(tabs)/profile.tsx`.
3. Cả hai gọi `authStore.completeOnboarding`.
4. Store gọi `POST /api/v1/auth/onboarding`.
5. `complete_onboarding` cập nhật `users`, `user_profiles`, target weight, weekly goal, macro goals.
6. Frontend nhận `UserResponse` mới và refresh UI.

### File liên quan

`mobile/app/(auth)/onboarding.tsx`, `mobile/app/(tabs)/profile.tsx`, `mobile/stores/authStore.ts`, `backend/app/api/v1/auth.py`, `backend/app/services/auth_service.py`.

## Home Dashboard

### Mô tả

Home hiện là web dashboard panel, không còn layout mobile card kéo rộng. Dữ liệu chính đến từ daily summary và backend profile.

### Panel hiện có

| Panel | Nguồn dữ liệu |
|---|---|
| Calories còn lại | `dailySummary.total_calories`, `profile.daily_calorie_goal` |
| Calories đã nạp | `dailySummary.total_calories` |
| Bữa ăn hôm nay | `dailySummary.logs.length` |
| Mục tiêu ngày | `dailySummary.calorie_goal` hoặc `profile.daily_calorie_goal` |
| Macro progress | `dailySummary.total_*`, `profile.daily_*_goal` |
| AI coach summary | Logic frontend tạm thời dựa trên calories/meal count |
| Tiến độ cân nặng | `profile.weight_kg`, `profile.target_weight_kg`, `weekly_goal_kg` |
| Gợi ý món ăn | Tạm hardcode frontend; sẽ nối DB/AI sau |

### Bước chính

1. `mobile/app/(tabs)/index.tsx` gọi `foodStore.fetchDailySummary`.
2. `mobile/stores/foodStore.ts` gọi `GET /food-logs/daily`.
3. Home kết hợp `dailySummary` và `authStore.backendUser.profile`.
4. User có thể đi nhanh tới Scan hoặc Diary.

## Food Logging

### Mô tả

Diary/Scan tạo `food_logs`; Home đọc daily summary để hiển thị tổng ngày.

### Bước chính

1. Manual: `diary.tsx` search food qua `/foods/search`.
2. User thêm log qua `POST /food-logs/`.
3. Backend tính `calories_total`, `protein_total_g`, `carbs_total_g`, `fat_total_g` và lưu vào `food_logs`.
4. Daily summary đọc logs trong ngày và cộng totals.
5. Delete log qua `DELETE /food-logs/{log_id}`.

### Edge cases

| Case | Xử lý |
|---|---|
| Query search rỗng | Mobile không gọi API |
| `quantity_g <= 0` | Pydantic reject |
| `food_id` không tồn tại | HTTP 404 |
| Delete log không thuộc user | HTTP 404 |

## AI Scan

### Mô tả

User upload ảnh, backend kiểm tra quota, thử local `.pth` classifier trước, fallback GPT-4o nếu model chưa load hoặc confidence thấp. Khi confirm có thể tạo food/log.

### Bước chính

1. `mobile/app/(tabs)/scan.tsx` chọn/chụp ảnh bằng `expo-image-picker`.
2. `foodStore.scanImage` gửi multipart tới `POST /ai-scan/`; trên web, asset URI được convert sang `Blob/File` để backend nhận đúng `UploadFile`.
3. Backend kiểm tra file, quota free/premium.
4. `backend/app/api/v1/ai_scan.py` đọc `app.state.local_model`; nếu model đã load thì gọi `LocalModelService.predict(image_bytes)`.
5. Nếu local confidence `>= LOCAL_MODEL_CONFIDENCE_THRESHOLD`, backend tra `food_database_vn` theo `pth_class_index`, map nutrition sang `AIScanResult`, lưu `model_used="local_pth"` và `vn_food_id`.
6. Nếu local model chưa load, lỗi, thiếu DB mapping, hoặc confidence thấp, backend fallback sang `analyze_food_image`.
7. Trong `ENVIRONMENT=development`, `ai_service.py` trả GPT-4o mock result và log `DEV MODE: GPT-4o mock response — không gọi API thật`; production mới gọi OpenAI thật.
8. Backend lưu `ai_scans` với `model_used`, `confidence`, `inference_time_ms`, `vn_food_id` nếu có.
9. User confirm qua `POST /ai-scan/confirm`, frontend gửi thêm `logged_at` theo ngày hiện tại để log vào đúng ngày Diary.
10. Sau confirm thành công, `foodStore.confirmScan` clear scan result và refresh daily summary theo `logged_at`.

### Confirm scan và tích lũy DB

1. Backend lấy `ai_scans` theo `scan_id` và current user.
2. Nếu UI gửi `food_id`, backend dùng food có sẵn.
3. Nếu không có `food_id` nhưng scan có `vn_food_id`, backend tái dùng `foods.vn_food_id`; nếu chưa có thì tạo food từ `food_database_vn` với `source="vn_database"` và `is_verified=true`.
4. Nếu scan không có `vn_food_id`, backend dùng `ai_result` GPT-4o/mock, tìm food trùng tên bằng ILIKE; nếu chưa có thì tạo food `source="ai_generated"`, `is_verified=false`.
5. Food tạo/tái dùng từ scan được tăng `scan_count` và cập nhật `last_scanned`.
6. Backend set `ai_scans.confirmed_food_id`, `is_confirmed=true`.
7. Nếu `create_log=true`, backend tạo `food_logs` với macro totals computed từ `foods` và quantity user nhập.
8. `GET /food-logs/daily?date=YYYY-MM-DD` gom log theo ranh giới ngày Việt Nam UTC+7, nên Home/Diary hiển thị đúng các log vừa lưu.
9. Home và Diary refetch daily summary khi tab được focus, tránh hiển thị dữ liệu cũ sau khi scan/confirm.

### Edge cases

| Case | Xử lý |
|---|---|
| Local model chưa load trong Docker image cũ | Fallback GPT-4o; development dùng mock, không gọi API thật |
| Local confidence thấp hơn threshold | Fallback GPT-4o/mock |
| Local class index không có trong `food_database_vn` | Fallback GPT-4o/mock |
| Production thiếu `OPENAI_API_KEY` khi cần fallback | Backend trả lỗi AI analysis failed |
| User confirm lại cùng scan nhiều lần | Food được tái dùng; nếu `create_log=true` có thể tạo thêm log mới theo quantity gửi lên |
| Backend trả Pydantic validation error dạng object/array | API/Scan UI chuẩn hóa thành string message trước khi render |
| Log được lưu UTC nhưng UI xem theo ngày Việt Nam | Daily summary dùng timezone UTC+7 để query theo ngày local |

### Kết quả test C1-9 ngày 2026-07-06

Môi trường test: Docker backend/db đang chạy, `ENVIRONMENT=development`, local `.pth` load OK, `food_database_vn` có 54 món, `LOCAL_MODEL_CONFIDENCE_THRESHOLD=0.99`, `AI_SCAN_FREE_LIMIT_ENABLED=false`, `AI_SCAN_OPENAI_FALLBACK_ENABLED=true`.

| Hạng mục | Kết quả thực tế |
|---|---|
| Local raw inference | `/ai-scan/test-local` với ảnh phở trả top-1 `pho`, confidence `0.2929`, `inference_time_ms=721`, round-trip `1233ms` |
| Local warm average | 5 lần predict trực tiếp trên ảnh phở: `[187, 171, 218, 227, 167]ms`, trung bình `194ms` |
| Flow chính local | Không đạt với ảnh phở test vì confidence `0.2929 < 0.99`; nếu gọi `/ai-scan/` sẽ fallback |
| DB scan history | `ai_scans`: `local_pth=7` bản ghi, avg `474.14ms`; `gpt4o=11` bản ghi, avg `2980.64ms`; confirmed `8/18` |
| Fallback mock dev | Không đúng config hiện tại: `AI_SCAN_OPENAI_FALLBACK_ENABLED=true` nên fallback sẽ gọi OpenAI thật, không trả `Mock Food (dev mode)` |
| Free limit/paywall | Không test được 429 vì `AI_SCAN_FREE_LIMIT_ENABLED=false`; DB đã có free user scan `6` lần trong ngày mà không bị chặn |
| Database food/log | `foods.source='ai_generated'` có dữ liệu; `food_logs` gần nhất có đủ `calories_total`, `protein_total_g`, `carbs_total_g`, `fat_total_g` |

Edge case phát hiện: threshold `0.99` quá cao so với ảnh ngoài dataset; kể cả ảnh phở được local model đoán đúng class vẫn fallback. Nếu muốn ưu tiên tiết kiệm token bằng local model, cần hạ threshold hoặc đánh giá lại calibration/confidence của model.

## Profile và Settings

### Mô tả

Profile tập trung chỉnh mục tiêu dinh dưỡng. Settings tách riêng cho account/app/logout.

### Bước chính

1. `profile.tsx` load subscription qua `GET /subscriptions/me`.
2. User chỉnh height, weight, target, weekly goal, goal, activity.
3. Save gọi `POST /auth/onboarding`.
4. Settings mở từ Profile qua route `/(tabs)/settings`.
5. Settings có app options, account security info, logout.

## Subscription

### Mô tả

Mobile dùng RevenueCat cho native IAP và giữ web checkout hiện có. `/paywall` là route duy nhất cho Monthly, Annual và Lifetime; card chỉ chọn gói, còn detail/CTA dùng chung. Annual được chọn mặc định.

### Native purchase

```mermaid
sequenceDiagram
  participant U as User
  participant P as /paywall
  participant S as subscriptionStore
  participant RC as RevenueCat
  participant API as /payments/sync
  U->>P: Chọn package
  U->>P: Bấm shared CTA
  alt Expo Go
    P-->>U: Alert cần Development Build
  else Development Build
    P->>S: purchaseProduct(selectedProductId)
    S->>RC: Purchases.purchasePackage(package)
    RC-->>S: CustomerInfo
    S->>API: Sync RevenueCat app user
    API-->>S: Entitlement/subscription
    S-->>P: Premium active
    P-->>U: Thành công và đóng paywall
  end
```

- `mobile/services/revenueCatService.ts` dùng `isRevenueCatExpoGoPreview()` để tách Expo Go khỏi Development Build.
- Giá card lấy từ `Current Offering -> StoreProduct.priceString`; khi không có package data, UI dùng copy trung tính thay vì giá giả.
- Intro price chỉ xuất hiện khi package có `introPrice` hoặc Android `introPhase`.
- `subscriptionStore` xử lý user cancellation yên lặng, chặn lỗi raw khỏi UI và sync backend sau purchase/restore.
- Restore chỉ gọi RevenueCat restore và backend sync; mobile không tự cấp bonus credit.

### Entry point và web

- Profile native, Scan/Recipes native khi chạm quota đều mở `/paywall`; Expo Go vẫn xem/chọn được package và chỉ cảnh báo khi bấm CTA.
- Profile web giữ checkout URL theo product. Scan web tiếp tục dùng `PaywallModal`, sau đó điều hướng Profile; không cấu hình RevenueCat Web Billing trong phase này.
- `__DEV__` hiển thị badge giao dịch thử nghiệm. Terms/Privacy dùng URL từ env và báo thân thiện nếu chưa cấu hình.

### Giới hạn kiểm thử

Typecheck, i18n check và web bundle đã pass. Purchase/restore/cancellation end-to-end vẫn cần Development Build trên thiết bị; không được coi Expo Go là bằng chứng purchase thành công.
