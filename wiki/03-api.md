# Tham chiếu API

## Base URL

| Môi trường | Base URL |
|---|---|
| Backend local | `http://localhost:8000` |
| API v1 | `http://localhost:8000/api/v1` |
| Frontend env | `EXPO_PUBLIC_API_URL` |

## i18n và ngôn ngữ

Frontend gửi thêm header:

```text
Accept-Language: vi|en|ja|ko|zh|th
```

Các endpoint AI gọi GPT-4o đọc header này để yêu cầu output cùng ngôn ngữ: `/ai-scan/`, `/recipes/generate-from-url`, `/recipes/generate-from-image`, `/recipes/generate-from-name`, `/recipes/identify-dish`, `/recipes/optimize`.

Endpoint language pack:

| Method | Path | Auth | Mô tả |
|---|---|---:|---|
| GET | `/api/v1/languages` | Có | Trả ngôn ngữ bundle `vi/en` và language pack active trong DB |
| GET | `/api/v1/languages/{locale}/translations` | Có | Trả JSON translations của locale; response có `Cache-Control: max-age=3600` |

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
| GET | `/api/v1/languages` | Có | Danh sách ngôn ngữ khả dụng |
| GET | `/api/v1/languages/{locale}/translations` | Có | JSON translations của language pack active |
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
| POST | `/api/v1/food-logs/from-recipe` | Có | Log recipe vào Diary theo số serving; backend nhân nutrition per serving |
| DELETE | `/api/v1/food-logs/{log_id}` | Có | Xóa log của current user |
| POST | `/api/v1/ai-scan/` | Có | Upload ảnh, thử local `.pth` trước, fallback GPT-4o/mock và nhận diện dinh dưỡng |
| POST | `/api/v1/ai-scan/confirm` | Có | Confirm scan, tạo food/log nếu cần |
| GET | `/api/v1/recipes?q=` | Có | List recipe cá nhân của current user, filter theo `label`, sort `pinned DESC, updated_at DESC` |
| POST | `/api/v1/recipes/generate-from-url` | Có | Gọi GPT-4o để trích công thức từ URL |
| POST | `/api/v1/recipes/identify-dish` | Có | Upload ảnh, phân loại food/not_food/ingredient và nhận diện tên món để mobile bắt buộc user xác nhận |
| POST | `/api/v1/recipes/generate-from-image` | Có | Endpoint cũ tương thích: upload ảnh, nhận diện tên món rồi lookup công thức chuẩn |
| POST | `/api/v1/recipes/generate-from-name` | Có | Tạo công thức chuẩn từ tên món do user xác nhận/sửa |
| POST | `/api/v1/recipes/optimize` | Có | Tối ưu `recipe_text` theo profile và active weight goal |
| POST | `/api/v1/recipes` | Có | Lưu recipe đã review vào DB |
| GET | `/api/v1/recipes/{recipe_id}` | Có | Lấy recipe của current user |
| PUT | `/api/v1/recipes/{recipe_id}` | Có | Full update recipe của owner |
| PATCH | `/api/v1/recipes/{recipe_id}/pin` | Có | Owner toggle ghim recipe |
| DELETE | `/api/v1/recipes/{recipe_id}` | Có | Xóa recipe; log cũ được giữ nhờ `ON DELETE SET NULL` |
| GET | `/api/v1/subscriptions/me` | Có | Lấy subscription |
| POST | `/api/v1/subscriptions/checkout` | Có | Tạo Stripe checkout URL |
| POST | `/api/v1/subscriptions/webhook/stripe` | Không | Stripe webhook, verify signature |
| GET | `/api/v1/payments/entitlement` | Có | Trả entitlement hiện tại từ subscription PostgreSQL |
| POST | `/api/v1/payments/sync` | Có | Đọc RevenueCat subscriber và đồng bộ subscription; `revenueCatAppUserId` phải bằng current user ID |
| POST | `/api/v1/payments/revenuecat/webhook` | RevenueCat secret | Nhận event RevenueCat, xử lý idempotent và trả `ok`/`duplicate` |

## Request/response đáng chú ý

### RevenueCat entitlement và sync

`GET /payments/entitlement` trả trạng thái backend hiện tại:

```json
{
  "entitled": true,
  "subscription": {
    "product_id": "premium_annual",
    "plan": "premium",
    "status": "active"
  }
}
```

Sau native purchase hoặc restore thành công, `subscriptionStore` gọi:

```http
POST /api/v1/payments/sync
Content-Type: application/json

{"revenueCatAppUserId":"<current_user.id>"}
```

Backend từ chối `403` nếu app user ID không khớp user đang đăng nhập; lỗi cấu hình RevenueCat trả `503`, lỗi upstream sync trả `502`. Mobile không hiển thị raw exception từ các lỗi này trên paywall.

### `POST /auth/sync`

Body:

```json
{
  "supabase_uid": "uuid",
  "email": "user@example.com",
  "name": "User",
  "phone": "0901234567",
  "phone_verified": false,
  "email_verified": true,
  "locale": "vi"
}
```

`phone` bắt đầu bằng `0` hoặc `+84`; backend bỏ khoảng trắng/dấu gạch và validate trước khi lưu. Response `UserResponse` trả `phone` dạng masked, kèm `phone_verified`, `email_verified`, `locale`.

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

Ngoài các field profile, endpoint nhận `locale` để lưu vào `users.locale`; Settings gọi field này khi user đổi ngôn ngữ.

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
      "recipe_id": null,
      "quantity_g": 150,
      "servings_logged": null,
      "meal_type": "lunch",
      "calories_total": 520.0,
      "protein_total_g": 35.0,
      "carbs_total_g": 55.0,
      "fat_total_g": 14.0,
      "food": {
        "id": "uuid",
        "name": "Chicken rice",
        "name_vi": "Com ga"
      },
      "recipe": null
    },
    {
      "id": "uuid",
      "food_id": null,
      "recipe_id": "uuid",
      "quantity_g": 0,
      "servings_logged": 1.5,
      "meal_type": "dinner",
      "calories_total": 450.0,
      "protein_total_g": 30.0,
      "carbs_total_g": 45.0,
      "fat_total_g": 15.0,
      "food": null,
      "recipe": {
        "id": "uuid",
        "name": "Uc ga meal prep",
        "image_url": null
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

Response trả `FoodLogResponse` đã insert, gồm đủ 4 computed fields, `food` khác null và `recipe=null`. Nếu `food_id` không tồn tại, API trả HTTP 404 `Food not found`.

### `POST /food-logs/from-recipe`

Endpoint riêng để log recipe theo serving, không thay đổi flow `POST /food-logs` cũ.

Request body:

```json
{
  "recipe_id": "uuid",
  "servings_logged": 1.5,
  "meal_type": "dinner",
  "logged_at": "2026-07-03T12:00:00Z",
  "note": "optional"
}
```

Backend chỉ cho log recipe thuộc current user. Schema recipe mới chỉ lưu `kcal`, nên log recipe nhân calories theo serving và đặt macro recipe bằng 0:

```text
calories_total = recipe.kcal * servings_logged
protein_total_g = 0
carbs_total_g = 0
fat_total_g = 0
```

Response là `FoodLogResponse` với `food_id=null`, `food=null`, `recipe_id` có giá trị và `recipe` là summary `{ id, label, name, image_url }`. Nếu recipe đã bị xóa sau khi log, daily summary vẫn trả log cũ với calories giữ nguyên nhưng `recipe=null`, `food=null`; mobile hiển thị fallback "Recipe da xoa".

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

### `/recipes`

Recipe là dữ liệu cá nhân của current user. Nội dung nguyên liệu và bước nấu nằm chung trong `recipe_text`; `source` là `url` hoặc `image`. Backend chỉ trả/lưu recipe thuộc owner hiện tại.

Generate từ URL:

```json
{
  "url": "https://youtube.com/..."
}
```

Backend tự tải URL trước khi gọi GPT-4o: validate chỉ cho `http/https` public, chặn private/localhost IP, follow redirect giới hạn, trích JSON-LD `Recipe`, meta title/description/image, text trang rút gọn, YouTube oEmbed cho link YouTube/Shorts và caption TikTok cho `vm.tiktok.com`, `vt.tiktok.com`, `m.tiktok.com`, `www.tiktok.com/@user/video/{id}`. Link TikTok được resolve redirect, strip tracking params ở URL PC và trả lỗi rõ cho video đã xóa, private hoặc unavailable.

`POST /recipes/generate-from-url` trả HTTP 200:

```json
{
  "label": "Ức gà áp chảo",
  "image_url": "https://example.com/image.jpg",
  "cook_time_minutes": 25,
  "servings": 2,
  "kcal": 420,
  "recipe_text": "Nguyên liệu...\n\nCách làm...",
  "source_reliability": "high"
}
```

`source_reliability` cho biết mức tin cậy của nguồn generate:

| Giá trị | Khi dùng |
|---|---|
| `high` | Web có JSON-LD `Recipe` hoặc YouTube có metadata/description đủ rõ |
| `medium` | Web có nội dung/meta nhưng không có structured recipe |
| `low` | TikTok chỉ đọc được caption hoặc generate từ ảnh |

Nếu URL không chứa recipe, trả HTTP 422:

```json
{"detail": "Không nhận diện được công thức từ đường dẫn này. Thử link khác."}
```

Generate từ ảnh dùng pipeline D1.7: ảnh chỉ dùng để nhận diện loại thực phẩm và gợi ý tên món, mobile luôn dừng ở màn xác nhận tên món trước khi gọi lookup công thức. Nhánh URL không đổi.

`POST /recipes/identify-dish` nhận multipart field `file`:

1. Food classifier bằng GPT-4o Vision: `meal`, `drink`, `ingredient`, `snack`, `not_food`.
2. Identify tên món/đồ uống bằng GPT-4o Vision: `dish_name`, `dish_name_en`, `cuisine`, `category`, `confidence`, `alternatives`.
3. Trả `image_data_url` để mobile dùng ảnh upload làm bìa màn confirm/review.

Response:

```json
{
  "dish_name": "Phở bò",
  "dish_name_en": "Beef pho",
  "cuisine": "vietnamese",
  "category": "meal",
  "alternatives": [],
  "confidence": 0.92,
  "image_data_url": "data:image/jpeg;base64,..."
}
```

Nếu ảnh là nguyên liệu thô, API trả HTTP 422 để frontend hiện nút tìm công thức theo nguyên liệu:

```json
{
  "detail": {
    "detail": "Đây là nguyên liệu chưa chế biến.",
    "suggestion": "Bạn có muốn tìm công thức dùng cà chua không?",
    "dish_name": "cà chua"
  }
}
```

Nếu ảnh không phải thực phẩm hoặc confidence classifier `<0.5`, trả HTTP 422:

```json
{"detail": "Không nhận diện được món ăn trong ảnh. Thử ảnh khác."}
```

`POST /recipes/generate-from-image` vẫn tồn tại cho tương thích code cũ, nhưng mobile D1.7 không gọi trực tiếp nữa.

`POST /recipes/generate-from-name` tạo công thức chuẩn từ tên món:

```json
{
  "dish_name": "Canh chua cá",
  "cuisine": "vietnamese"
}
```

Response là `RecipeGeneratedResponse`; prompt khóa tên món user xác nhận, không tự đổi sang biến thể khác hoặc tự thêm nguyên liệu biến thể không có trong tên.
Với `generate-from-name`, response có thêm `ingredients` để popup review nhóm nguyên liệu:

```json
{
  "label": "Canh chua cá",
  "ingredients": [
    { "name": "Cá", "amount": "300", "unit": "g", "is_required": true },
    { "name": "Me chua", "amount": "50", "unit": "g", "is_required": true },
    { "name": "Đậu bắp", "amount": "100", "unit": "g", "is_required": false }
  ],
  "recipe_text": "Nguyên liệu...\n\nCách làm..."
}
```

`is_required=true` là nguyên liệu cốt lõi; `is_required=false` là nguyên liệu làm phong phú hơn, thiếu vẫn ra đúng món. Field này không bắt buộc với client cũ; nếu thiếu, mobile xem nguyên liệu là nhóm chính.

Optimize theo hồ sơ:

```json
{
  "recipe_text": "Nguyên liệu...\n\nCách làm...",
  "kcal": 420
}
```

Backend lấy `user_profiles` và active `weight_goals`, build prompt động rồi gọi GPT-4o. Profile gần trống vẫn được gửi với phần dữ liệu hiện có, không block. Response:

```json
{
  "recipe_text": "Công thức đã tối ưu...",
  "kcal": 360,
  "changes": [
    "Giảm lượng dầu để hạ kcal.",
    "Tăng rau để no lâu hơn."
  ]
}
```

Nếu không tối ưu được, trả:

```json
{"detail": "Không thể tối ưu công thức lúc này."}
```

Create/update body:

```json
{
  "label": "Ức gà áp chảo",
  "image_url": "https://example.com/image.jpg",
  "cook_time_minutes": 25,
  "servings": 2,
  "kcal": 420,
  "recipe_text": "Nguyên liệu...\n\nCách làm...",
  "note": "Ít cay",
  "source": "url",
  "pinned": false
}
```

Response:

```json
{
  "id": "uuid",
  "user_id": "uuid",
  "label": "Ức gà áp chảo",
  "name": "Ức gà áp chảo",
  "pinned": false,
  "source": "url",
  "image_url": "https://example.com/image.jpg",
  "cook_time_minutes": 25,
  "servings": 2,
  "kcal": 420,
  "recipe_text": "Nguyên liệu...\n\nCách làm...",
  "note": "Ít cay",
  "created_at": "2026-07-07T12:00:00Z",
  "updated_at": "2026-07-07T12:00:00Z"
}
```

`PATCH /recipes/{recipe_id}/pin` body `{ "pinned": true }`, chỉ owner được pin. `GET /recipes?q=` lọc theo `Recipe.label ILIKE`, chỉ trả current user và luôn đưa recipe ghim lên đầu. `DELETE /recipes/{recipe_id}` xóa recipe nhưng không xóa Diary logs đã tạo từ recipe.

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
