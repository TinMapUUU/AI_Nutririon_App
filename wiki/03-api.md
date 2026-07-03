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
| PUT | `/api/v1/profiles/me` | Có | Upsert profile fields trực tiếp |
| GET | `/api/v1/foods/search?q=&limit=` | Có | Search hợp nhất trong `foods` và `food_database_vn` |
| GET | `/api/v1/foods/barcode/{barcode}` | Có | Lookup barcode |
| GET | `/api/v1/foods/{food_id}` | Có | Lấy food |
| POST | `/api/v1/foods/` | Có | Tạo food user/custom |
| GET | `/api/v1/food-logs/daily?date=` | Có | Daily summary theo ngày; SUM trực tiếp các cột computed trong `food_logs` |
| POST | `/api/v1/food-logs` | Có | Tạo food log thủ công; backend tự compute và lưu nutrition totals |
| DELETE | `/api/v1/food-logs/{log_id}` | Có | Xóa log của current user |
| POST | `/api/v1/ai-scan/` | Có | Upload ảnh và nhận diện dinh dưỡng |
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

Frontend Profile hiện tái dùng endpoint này để cập nhật hồ sơ:

```json
{
  "name": "minh",
  "height_cm": 175,
  "weight_kg": 63,
  "target_weight_kg": 70,
  "weekly_goal_kg": 0.3,
  "goal": "gain_muscle",
  "activity_level": "active"
}
```

Response là `UserResponse` kèm `profile`.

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

## Lỗi chung

FastAPI trả lỗi dạng:

```json
{"detail": "message"}
```

Mobile gom lỗi qua `getApiErrorMessage` trong `mobile/lib/api.ts`.

## Quota

AI scan có quota free theo `AI_SCAN_DAILY_FREE_LIMIT`.

| User | Giới hạn |
|---|---|
| Free | Mặc định 5 scan/ngày |
| Premium/Family active | Không giới hạn thực tế; response dùng giới hạn cao |

Vượt quota trả HTTP 429.
