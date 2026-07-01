# Database schema

## Danh sách bảng và mô tả ngắn

| Table | Mô tả |
|---|---|
| `users` | Mirror user từ Supabase Auth; id chính là Supabase UID |
| `user_profiles` | Hồ sơ dinh dưỡng 1-1 với user |
| `foods` | Food catalog: món seed/custom/user/AI generated |
| `food_logs` | Nhật ký món ăn theo user, ngày, meal type |
| `recipes` | Công thức cá nhân hoặc public |
| `subscriptions` | Trạng thái plan free/premium/family theo user |
| `ai_scans` | Kết quả AI scan ảnh và trạng thái confirm |
| `meal_plans` | Meal plan theo tuần, JSONB, hiện chưa có API |

## Cột quan trọng của từng bảng

| Table | Cột quan trọng |
|---|---|
| `users` | `id` UUID string PK, `email` unique/index, `name`, `dob`, `gender`, timestamps |
| `user_profiles` | `user_id` unique FK, `height_cm`, `weight_kg`, `goal`, `activity_level`, `daily_calorie_goal` |
| `foods` | `name`, `name_vi`, `calories_per_100g`, `protein_g`, `carbs_g`, `fat_g`, `barcode`, `source`, `is_verified` |
| `food_logs` | `user_id`, `food_id`, `quantity_g`, `meal_type`, `logged_at`, `note` |
| `recipes` | `user_id`, `title`, `ingredients` JSONB, `nutrition_per_serving` JSONB, `is_public` |
| `subscriptions` | `user_id` unique, `plan`, `status`, `revenuecat_id`, `stripe_customer_id`, `stripe_subscription_id`, `expires_at` |
| `ai_scans` | `user_id`, `image_url`, `ai_result` JSONB, `confirmed_food_id`, `is_confirmed`, `scanned_at` |
| `meal_plans` | `user_id`, `week_start`, `plan_data` JSONB, `ai_generated` |

## Quan hệ giữa bảng

| Quan hệ | Kiểu | Ghi chú |
|---|---|---|
| `users` -> `user_profiles` | 1-1 | `user_profiles.user_id` unique, cascade delete |
| `users` -> `subscriptions` | 1-1 | `subscriptions.user_id` unique, cascade delete |
| `users` -> `food_logs` | 1-n | Cascade delete theo FK |
| `foods` -> `food_logs` | 1-n | Không cascade; log cần food tồn tại |
| `users` -> `recipes` | 1-n | Cascade delete theo FK |
| `users` -> `ai_scans` | 1-n | Cascade delete theo FK |
| `foods` -> `ai_scans.confirmed_food_id` | 1-n optional | Set khi user confirm scan |
| `users` -> `meal_plans` | 1-n | Cascade delete theo FK |

## Index đáng chú ý

| Index | Mục đích |
|---|---|
| `ix_users_email` | Tìm user theo email |
| `ix_user_profiles_user_id` | Lấy profile hiện tại |
| `ix_foods_name` | Search theo tên |
| `ix_foods_barcode` | Lookup barcode |
| `ix_food_logs_user_id` | Lọc logs theo user |
| `ix_food_logs_logged_at` | Lọc daily summary theo ngày |
| `ix_recipes_user_id` | List recipes theo user |
| `ix_subscriptions_user_id` | Kiểm tra subscription/premium |
| `ix_ai_scans_user_id`, `ix_ai_scans_scanned_at` | Đếm scan theo user/ngày |
| `ix_meal_plans_user_id` | Lấy meal plan theo user |

## Kiểu enum

| Enum | Giá trị | File |
|---|---|---|
| `Gender` | `male`, `female`, `other` | `backend/app/models/user.py` |
| `FoodSource` | `usda`, `custom`, `ai_generated`, `user_created` | `backend/app/models/food.py` |
| `MealType` | `breakfast`, `lunch`, `dinner`, `snack` | `backend/app/models/food_log.py` |
| `SubscriptionPlan` | `free`, `premium`, `family` | `backend/app/models/subscription.py` |
| `SubscriptionStatus` | `active`, `cancelled`, `expired`, `trial` | `backend/app/models/subscription.py` |

## Công cụ migration và lệnh chạy

Alembic async được cấu hình trong `backend/alembic/env.py`; URL lấy từ `settings.DATABASE_URL`. Migration hiện có: `backend/alembic/versions/001_initial_schema.py`.

```bash
cd backend
alembic upgrade head
alembic revision --autogenerate -m "describe change"
```

Khi thêm/sửa model, cần import model trong `backend/app/models/__init__.py` và đảm bảo `backend/alembic/env.py` load module đó.
