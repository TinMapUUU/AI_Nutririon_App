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

User upload ảnh, backend kiểm tra quota, gọi OpenAI Vision, lưu `ai_scans`. Khi confirm có thể tạo food/log.

### Bước chính

1. `mobile/app/(tabs)/scan.tsx` chọn/chụp ảnh bằng `expo-image-picker`.
2. `foodStore.scanImage` gửi multipart tới `POST /ai-scan/`.
3. Backend kiểm tra file, quota free/premium.
4. `ai_service.py` gọi GPT-4o và chuẩn hóa JSON.
5. Backend lưu `ai_scans` với `model_used`, `confidence`, `inference_time_ms`.
6. User confirm qua `POST /ai-scan/confirm`.

### Giai đoạn sau

File `.pth` nhận diện 54 món Việt nên tích hợp sau khi hoàn thiện `food_database_vn`, mapping class index và flow confirm scan.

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

Backend có Stripe checkout/webhook. Frontend hiện chỉ hiển thị subscription và thông báo payment chưa bật.

### Ghi chú

Stripe không phải lựa chọn thuận tiện nếu merchant account không hỗ trợ Việt Nam. Giai đoạn sau nên chọn RevenueCat cho mobile IAP hoặc cổng thanh toán Việt Nam cho web.
