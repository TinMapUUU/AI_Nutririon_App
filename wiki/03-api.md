# Tham chiếu API

## Base URL

| Môi trường | Base URL |
|---|---|
| Backend local | `http://localhost:8000` |
| API v1 | `http://localhost:8000/api/v1` |
| Mobile default | `EXPO_PUBLIC_API_URL` hoặc `http://localhost:8000/api/v1` |

## Xác thực

Mobile đăng nhập qua Supabase ở `mobile/stores/authStore.ts`. Axios interceptor trong `mobile/lib/api.ts` lấy `supabase.auth.getSession()` và gửi `Authorization: Bearer <access_token>`.

Backend verify token trong `backend/app/core/security.py` bằng `SUPABASE_JWT_SECRET`, thuật toán HS256, audience `authenticated`. Các endpoint cần auth dùng `get_current_user`; nếu user chưa có trong PostgreSQL cần gọi `POST /auth/sync` trước.

## Endpoint theo nhóm

| Phương thức | Đường dẫn | Xác thực | Mô tả | Tóm tắt request body | Tóm tắt response |
|---|---|---:|---|---|---|
| GET | `/health` | Không | Health check | Không | `{status, environment}` |
| POST | `/api/v1/auth/sync` | Có | Verify token và sync Supabase user vào PostgreSQL | `supabase_uid`, `email`, `name`; UID phải khớp token `sub` | `UserResponse` kèm profile |
| POST | `/api/v1/auth/onboarding` | Có | Cập nhật user/profile và tính calorie goal | `name`, optional `dob`, `gender`, `height_cm`, `weight_kg`, `goal`, `activity_level` | `UserResponse` |
| GET | `/api/v1/auth/me` | Có | Lấy current user | Không | `UserResponse` |
| GET | `/api/v1/profiles/me` | Có | Lấy profile | Không | `UserProfileResponse`; 404 nếu chưa có |
| PUT | `/api/v1/profiles/me` | Có | Upsert profile fields | Profile fields nullable | `UserProfileResponse` |
| GET | `/api/v1/foods/search?q=&limit=` | Có | Search food theo `name` hoặc `name_vi` | Query `q` 1-100 ký tự, `limit` 1-50 | `FoodSearchResult[]` |
| GET | `/api/v1/foods/barcode/{barcode}` | Có | Lookup food theo barcode | Path barcode | `FoodResponse`; 404 nếu không có |
| GET | `/api/v1/foods/{food_id}` | Có | Lấy food theo id | Path food id | `FoodResponse`; 404 nếu không có |
| POST | `/api/v1/foods/` | Có | Tạo food mới | `FoodCreate`, default `source=user_created` | `FoodResponse` |
| GET | `/api/v1/food-logs/daily?log_date=` | Có | Lấy daily summary và logs | Query `log_date`, mặc định hôm nay | Tổng calo/macro, goal, `logs[]` |
| POST | `/api/v1/food-logs/` | Có | Tạo food log thủ công | `food_id`, `quantity_g > 0`, `meal_type`, optional `logged_at`, `note` | `FoodLogResponse` kèm food |
| DELETE | `/api/v1/food-logs/{log_id}` | Có | Xóa log của current user | Path log id | 204 no content |
| POST | `/api/v1/ai-scan/` | Có | Upload ảnh và nhận diện dinh dưỡng | Multipart `file`; jpeg/png/webp/heic, tối đa 10MB | `AIScanResponse` gồm `scan_id`, result, daily limit |
| POST | `/api/v1/ai-scan/confirm` | Có | Confirm scan, tạo food AI nếu cần, tùy chọn tạo log | `scan_id`, optional `food_id`, `quantity_g`, `meal_type`, `create_log` | `{message, food_id}` |
| GET | `/api/v1/recipes/?q=&limit=&offset=` | Có | List recipes của current user | Query optional | `RecipeResponse[]` |
| POST | `/api/v1/recipes/` | Có | Tạo recipe | `title`, optional description/instructions/ingredients/times/public | `RecipeResponse` |
| GET | `/api/v1/recipes/{recipe_id}` | Có | Lấy recipe của user hoặc public | Path recipe id | `RecipeResponse` |
| PUT | `/api/v1/recipes/{recipe_id}` | Có | Update recipe thuộc current user | `RecipeCreate` fields | `RecipeResponse` |
| DELETE | `/api/v1/recipes/{recipe_id}` | Có | Xóa recipe thuộc current user | Path recipe id | 204 no content |
| GET | `/api/v1/subscriptions/me` | Có | Lấy subscription | Không | `SubscriptionResponse`; 404 nếu không có |
| POST | `/api/v1/subscriptions/checkout` | Có | Tạo Stripe checkout URL | `plan`, `success_url`, `cancel_url` | `{checkout_url}` hoặc 503 nếu Stripe chưa config |
| POST | `/api/v1/subscriptions/webhook/stripe` | Không | Stripe webhook | Raw payload + `stripe-signature` header | `{status:"ok"}` |

## Định dạng lỗi chung

FastAPI trả lỗi chuẩn dạng:

```json
{"detail": "message"}
```

Mobile gom lỗi qua `getApiErrorMessage` trong `mobile/lib/api.ts`, ưu tiên `response.data.detail`, sau đó `message`.

## Giới hạn request

Không có rate limiter tổng quát. Riêng AI scan có quota theo ngày:

| Nhóm user | Giới hạn |
|---|---|
| Free | `AI_SCAN_DAILY_FREE_LIMIT`, mặc định 5 scan/ngày |
| Premium/Family active | Không giới hạn thực tế; response trả `daily_scans_limit=999` |

Vượt free limit trả HTTP 429 từ `backend/app/api/v1/ai_scan.py`.
