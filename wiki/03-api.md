# Tham chiếu API

## Base URL

| Môi trường | Base URL |
|---|---|
| Backend local | `http://localhost:8000` |
| API v1 | `http://localhost:8000/api/v1` |
| Frontend env | `EXPO_PUBLIC_API_URL` |

## Xác thực

Frontend đăng nhập qua Supabase trong `mobile/stores/authStore.ts`. Axios interceptor ở `mobile/lib/api.ts` lấy access token từ `supabase.auth.getSession()` và gửi:

```text
Authorization: Bearer <access_token>
```

Backend verify token trong `backend/app/core/security.py` bằng cách gọi:

```text
GET {SUPABASE_URL}/auth/v1/user
apikey: SUPABASE_SERVICE_KEY
Authorization: Bearer <access_token>
```

Sau khi Supabase login thành công, frontend gọi `POST /api/v1/auth/sync` để tạo/mirror user vào PostgreSQL.

## Endpoint theo nhóm

| Method | Path | Auth | Mô tả |
|---|---|---:|---|
| GET | `/health` | Không | Health check |
| POST | `/api/v1/auth/sync` | Có | Sync Supabase user sang PostgreSQL, tạo profile và free subscription nếu mới |
| POST | `/api/v1/auth/onboarding` | Có | Cập nhật user/profile, set `onboarding_completed`, tính calorie/macro goal |
| GET | `/api/v1/auth/me` | Có | Lấy current backend user |
| GET | `/api/v1/profiles/me` | Có | Lấy profile hiện tại |
| PUT | `/api/v1/profiles/me` | Có | Upsert profile fields; nhận `age` để cập nhật tuổi và tính lại active weight goal nếu đủ dữ liệu |
| PUT | `/api/v1/profile/weight-goal` | Có | Tính lại mục tiêu cân nặng, calorie và macro; tạo snapshot active mới |
| GET | `/api/v1/profile/weight-goal/active` | Có | Lấy snapshot mục tiêu cân nặng đang active |
| GET | `/api/v1/profile/weight-goal/history` | Có | Lấy lịch sử snapshot mục tiêu cân nặng, mới nhất trước |
| GET | `/api/v1/foods/search?q=&limit=` | Có | Search hợp nhất trong `foods` và `food_database_vn` |
| GET | `/api/v1/foods/barcode/{barcode}` | Có | Lookup barcode |
| GET | `/api/v1/foods/{food_id}` | Có | Lấy food |
| POST | `/api/v1/foods/` | Có | Tạo food user/custom |
| GET | `/api/v1/food-logs/daily?date=` | Có | Daily summary theo ngày; SUM trực tiếp các cột computed trong `food_logs` |
| GET | `/api/v1/food-logs/dates-with-logs?month=` | Có | Danh sách ngày trong tháng có ít nhất một `food_log`, kèm calories/goal/ratio, tính theo timezone Việt Nam UTC+7 |
| POST | `/api/v1/food-logs` | Có | Tạo food log thủ công; backend tự compute và lưu nutrition totals |
| DELETE | `/api/v1/food-logs/{log_id}` | Có | Xóa log của current user |
| POST | `/api/v1/ai-scan/` | Có | Upload ảnh, thử local `.pth` trước, fallback GPT-4o/mock và nhận diện dinh dưỡng |
| POST | `/api/v1/ai-scan/confirm` | Có | Confirm scan, tạo food/log nếu cần |
| GET | `/api/v1/recipes/?q=&limit=&offset=` | Có | List recipes |
| POST | `/api/v1/recipes/` | Có | Tạo recipe |
| GET | `/api/v1/recipes/{recipe_id}` | Có | Lấy recipe owned/public |
| PUT | `/api/v1/recipes/{recipe_id}` | Có | Update recipe của current user |
| DELETE | `/api/v1/recipes/{recipe_id}` | Có | Xóa recipe |
| GET | `/api/v1/subscriptions/me` | Có | Lấy subscription |
| POST | `/api/v1/subscriptions/checkout` | Có | Tạo Stripe checkout URL |
| POST | `/api/v1/subscriptions/webhook/stripe` | Không | Stripe webhook, verify signature |

## Request/response đáng chú ý

### `POST /auth/sync`

Body:

```json
{
  "supabase_uid": "uuid",
  "email": "user@example.com",
  "name": "User"
}
```

Ràng buộc: `supabase_uid` phải khớp với user id lấy từ Supabase token.

### `POST /auth/onboarding`

Onboarding gửi thông tin cơ bản, mục tiêu và mức vận động. Backend cập nhật `users`, tạo/cập nhật `user_profiles`, set `onboarding_completed=true`, deactivate `weight_goals` cũ rồi tạo snapshot active mới:

```json
{
  "name": "minh",
  "age": 28,
  "gender": "male",
  "height_cm": 175,
  "weight_kg": 63,
  "target_weight_kg": 70,
  "target_date": "2026-10-01",
  "weekly_goal_kg": 0.3,
  "goal": "gain_muscle",
  "activity_level": "active"
}
```

Response là `UserResponse` kèm `profile` đã sync `daily_calorie_goal`, `daily_protein_goal_g`, `daily_carbs_goal_g`, `daily_fat_goal_g`. Nếu thiếu `age`, `gender`, `height_cm`, `weight_kg`, `goal` hoặc `activity_level`, API trả HTTP 422.

### `PUT /profiles/me`

Endpoint này vẫn upsert các field trong `user_profiles`; riêng `age` được lưu vào `users.age`. Khi `age` thay đổi và profile đã đủ `height_cm`, `weight_kg`, `goal`, `activity_level`, backend tự tạo lại active `weight_goals` snapshot để lần gọi `GET /profile/weight-goal/active` kế tiếp trả BMR/TDEE/calorie/macro mới.

Request sửa tuổi:

```json
{
  "age": 29
}
```

Response vẫn là `UserProfileResponse`; mobile cập nhật `backendUser.age` trong store từ request đã lưu thành công.

### `PUT /profile/weight-goal`

Profile dùng endpoint này để sửa lại mục tiêu sau onboarding. Backend dùng Mifflin-St Jeor để tính BMR, nhân activity factor ra TDEE, clamp tốc độ giảm/tăng cân an toàn, rồi lưu snapshot mới vào `weight_goals`.

Request:

```json
{
  "height_cm": 175,
  "weight_kg": 63,
  "target_weight_kg": 70,
  "target_date": "2026-10-01",
  "weekly_goal_kg": 0.3,
  "goal": "gain_muscle",
  "activity_level": "active"
}
```

Response:

```json
{
  "id": "uuid",
  "user_id": "uuid",
  "current_weight_kg": 63.0,
  "target_weight_kg": 70.0,
  "target_date": "2026-10-01",
  "goal": "gain_muscle",
  "activity_level": "active",
  "weekly_rate_kg": 0.3,
  "bmr": 1580.0,
  "tdee": 2725.5,
  "daily_calorie_goal": 3055,
  "protein_g": 139,
  "fat_g": 85,
  "carb_g": 434,
  "is_feasible": true,
  "suggested_target_date": null,
  "is_active": true,
  "calculated_at": "2026-07-07T08:30:00Z"
}
```

Nếu `target_date` hoặc `weekly_goal_kg` yêu cầu tốc độ vượt ngưỡng an toàn, backend vẫn lưu nhưng trả `is_feasible=false`, clamp `weekly_rate_kg` về mức an toàn và set `suggested_target_date`.

### `GET /profile/weight-goal/active`

Trả snapshot `WeightGoalResponse` đang active của current user. Nếu chưa có snapshot, trả HTTP 404 `Active weight goal not found`.

### `GET /profile/weight-goal/history`

Trả mảng `WeightGoalResponse[]` của current user, order theo `calculated_at DESC`.

### `GET /foods/search?q=<chuỗi>&limit=20`

Endpoint tìm đồng thời trong:

| Bảng | Điều kiện |
|---|---|
| `foods` | `name ILIKE`, `name_vi ILIKE` |
| `food_database_vn` | `name_vi ILIKE`, `name_en ILIKE`, `is_active=true` |

Kết quả được gộp và dedup theo `vn_food_id`. Thứ tự ưu tiên:

1. `foods.source = "vn_database"`
2. Các record `foods` còn lại
3. Record chỉ có trong `food_database_vn`

`limit` mặc định 20, tối đa 50. Response mỗi item:

```json
{
  "id": "uuid-or-vn-123",
  "name": "Beef pho",
  "name_vi": "Phở bò",
  "calories_per_100g": 180.0,
  "protein_g": 12.0,
  "carbs_g": 24.0,
  "fat_g": 4.0,
  "serving_size_g": 350.0,
  "source": "vn_database"
}
```

Nếu item chỉ tồn tại trong `food_database_vn`, `id` có dạng `vn-{id}` và `source` là `food_database_vn`.

Nếu `food_database_vn` chưa có dữ liệu hoặc không có kết quả khớp, endpoint trả `[]` bình thường và không xem đó là lỗi.

### `GET /food-logs/daily?date=YYYY-MM-DD`

Endpoint trả tổng dinh dưỡng trong ngày của current user. Backend không tính lại nutrition từ `foods`; tổng ngày được SUM trực tiếp từ các cột đã computed trong `food_logs`: `calories_total`, `protein_total_g`, `carbs_total_g`, `fat_total_g`.

`date=YYYY-MM-DD` được hiểu theo ngày Việt Nam UTC+7. Backend convert ranh giới ngày local sang UTC trước khi query `food_logs.logged_at`, tránh lỗi log lưu buổi tối theo UTC bị rơi sang ngày trước và không hiện trên Home/Diary.

Response:

```json
{
  "date": "2026-07-03",
  "total_calories": 520.0,
  "total_protein_g": 35.0,
  "total_carbs_g": 55.0,
  "total_fat_g": 14.0,
  "calorie_goal": 2200,
  "logs": [
    {
      "id": "uuid",
      "food_id": "uuid",
      "quantity_g": 150,
      "meal_type": "lunch",
      "calories_total": 520.0,
      "protein_total_g": 35.0,
      "carbs_total_g": 55.0,
      "fat_total_g": 14.0,
      "food": {
        "id": "uuid",
        "name": "Chicken rice",
        "name_vi": "Com ga"
      }
    }
  ]
}
```

### `GET /food-logs/dates-with-logs?month=YYYY-MM`

Endpoint trả các ngày có ít nhất một log của current user trong tháng đã chọn, dùng ngày local Việt Nam khi nhóm log:

```json
{
  "dates": [
    {
      "date": "2026-07-03",
      "total_calories": 1850.0,
      "calorie_goal": 2000,
      "ratio": 0.925
    }
  ]
}
```

Backend lấy ngày bằng `DATE(logged_at AT TIME ZONE 'Asia/Ho_Chi_Minh')`, lọc tháng bằng `DATE_TRUNC('month', logged_at AT TIME ZONE 'Asia/Ho_Chi_Minh')`, `SUM(calories_total)` theo ngày và tính `ratio = total_calories / user_profiles.daily_calorie_goal`. Mobile dùng `ratio` để đánh dot lịch: `<0.80` thiếu, `0.80-1.10` vừa đủ, `>1.10` quá lượng.

### `POST /food-logs`

Request body:

```json
{
  "food_id": "uuid",
  "quantity_g": 150,
  "meal_type": "lunch",
  "logged_at": "2026-07-03T08:30:00Z"
}
```

Backend query `foods` theo `food_id`, lấy `calories_per_100g`, `protein_g`, `carbs_g`, `fat_g`, rồi compute và lưu vào `food_logs`:

```text
calories_total = calories_per_100g * quantity_g / 100
protein_total_g = protein_g * quantity_g / 100
carbs_total_g = carbs_g * quantity_g / 100
fat_total_g = fat_g * quantity_g / 100
```

Response trả `FoodLogResponse` đã insert, gồm đủ 4 computed fields và `food` để UI hiển thị `food.name` / `food.name_vi`. Nếu `food_id` không tồn tại, API trả HTTP 404 `Food not found`.

### `POST /ai-scan/`

Request multipart:

```text
file=<image/jpeg|image/png|image/webp|image/heic>
```

Backend chạy hybrid routing. Quota free scan chỉ được kiểm tra khi `AI_SCAN_FREE_LIMIT_ENABLED=true`:

1. Đếm `ai_scans` của current user trong ngày.
2. Nếu `AI_SCAN_FREE_LIMIT_ENABLED=true` và user free đã đạt `AI_SCAN_DAILY_FREE_LIMIT`, API trả HTTP 429 và không chạy local model/GPT.
3. Thử `app.state.local_model.predict(image_bytes)` nếu local `.pth` model đã load.
4. Nếu confidence `>= LOCAL_MODEL_CONFIDENCE_THRESHOLD`, map `pth_class_index` sang `food_database_vn`, trả nutrition từ DB và lưu `model_used="local_pth"`.
5. Nếu local model chưa load, lỗi, confidence thấp, hoặc thiếu mapping DB, fallback GPT-4o.
6. Trong `ENVIRONMENT=development`, GPT-4o fallback trả mock result và không gọi OpenAI thật.

Response:

```json
{
  "scan_id": "uuid",
  "image_url": "data:image/png;base64,...",
  "model_used": "local_pth",
  "vn_food_id": 42,
  "result": {
    "food_name": "Phở",
    "food_name_vi": "Phở",
    "confidence": 0.82,
    "estimated_quantity_g": 350.0,
    "calories_per_100g": 180.0,
    "protein_g": 12.0,
    "carbs_g": 24.0,
    "fat_g": 4.0,
    "alternatives": []
  },
  "scanned_at": "2026-07-03T08:30:00Z",
  "daily_scans_used": 1,
  "daily_scans_limit": 999
}
```

Khi fallback GPT-4o/mock, `model_used="gpt4o"` và `vn_food_id=null`.

Free-user quota error chỉ xuất hiện khi `AI_SCAN_FREE_LIMIT_ENABLED=true`:

```json
{
  "detail": "Đã đạt giới hạn 5 lần scan/ngày. Nâng cấp Premium để scan không giới hạn.",
  "scans_used": 5,
  "scans_limit": 5,
  "upgrade_url": "/subscription"
}
```

### `POST /ai-scan/confirm`

Request body:

```json
{
  "scan_id": "uuid",
  "food_id": null,
  "quantity_g": 150,
  "meal_type": "lunch",
  "logged_at": "2026-07-04T12:00:00.000Z",
  "create_log": true
}
```

Backend xử lý:

1. Lấy `ai_scans` theo `scan_id` và current user.
2. Nếu request có `food_id`, backend dùng food đó.
3. Nếu `food_id=null` và scan có `vn_food_id`, backend tìm `foods.vn_food_id`; nếu chưa có thì tạo `foods` từ `food_database_vn` với `source="vn_database"`, `is_verified=true`.
4. Nếu `food_id=null` và scan là GPT-4o/mock, backend tìm food trùng tên bằng ILIKE; nếu chưa có thì tạo `foods` với `source="ai_generated"`, `is_verified=false`.
5. Khi tạo hoặc tái dùng food từ scan, backend cập nhật `scan_count` và `last_scanned`.
6. Backend cập nhật `ai_scans.confirmed_food_id`, `is_confirmed=true`.
7. Nếu request có `logged_at`, backend dùng thời điểm đó cho `food_logs.logged_at`; nếu không có thì dùng thời điểm confirm.
8. Nếu `create_log=true`, backend tạo `food_logs` và compute `calories_total`, `protein_total_g`, `carbs_total_g`, `fat_total_g` từ nutrition per 100g của food.

Response:

```json
{
  "food_id": "uuid",
  "food_log_id": "uuid-or-null",
  "logged_at": "2026-07-04T12:00:00+00:00",
  "message": "Đã xác nhận và lưu vào nhật ký"
}
```

## Lỗi chung

FastAPI trả lỗi dạng:

```json
{"detail": "message"}
```

Mobile gom lỗi qua `getApiErrorMessage` trong `mobile/lib/api.ts`.

## Quota

AI scan quota hiện tạm thời tắt mặc định bằng `AI_SCAN_FREE_LIMIT_ENABLED=false` để tiện demo/dev và test local `.pth`.

| Trạng thái | Cấu hình | Hành vi |
|---|---|
| Không cần limit | `AI_SCAN_FREE_LIMIT_ENABLED=false` | Không trả HTTP 429; response dùng `daily_scans_limit=999` |
| Cần limit free | `AI_SCAN_FREE_LIMIT_ENABLED=true` và `AI_SCAN_DAILY_FREE_LIMIT=5` | Free user bị chặn sau 5 scan/ngày |
| Premium/Family active | `subscriptions.plan` là `premium` hoặc `family` | Không bị chặn; response dùng `daily_scans_limit=999` |

Khi cần bật limit:

```env
AI_SCAN_FREE_LIMIT_ENABLED=true
AI_SCAN_DAILY_FREE_LIMIT=5
```

Khi không cần limit:

```env
AI_SCAN_FREE_LIMIT_ENABLED=false
```

Sau khi đổi `backend/.env`, restart backend để config được load lại.

Nếu bật limit, vượt quota trả HTTP 429 trước khi chạy inference:

```json
{
  "detail": "Đã đạt giới hạn 5 lần scan/ngày. Nâng cấp Premium để scan không giới hạn.",
  "scans_used": 5,
  "scans_limit": 5,
  "upgrade_url": "/subscription"
}
```
