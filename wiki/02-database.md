# Database schema

## Tổng quan

PostgreSQL 16 là database nghiệp vụ chính. Supabase chỉ quản lý identity; sau login frontend phải gọi backend sync để tạo/mirror user trong bảng `users`.

Migration hiện tại:

| Revision | File | Vai trò |
|---|---|---|
| `001` | `backend/alembic/versions/001_initial_schema.py` | Schema nền ban đầu |
| `002` | `backend/alembic/versions/002_final_schema.py` | Schema v2: VN food DB, macro totals, profile goals, scan metadata |
| `003` | `backend/alembic/versions/003_align_timestamp_timezones.py` | Chuẩn hóa timestamp sang timezone-aware |
| `004` | `backend/alembic/versions/004_add_food_scan_tracking.py` | Thêm `foods.scan_count` và `foods.last_scanned` để tích lũy scan |

Lệnh:

```powershell
cd backend
alembic upgrade head
alembic check
```

## Bảng chính

| Table | Mô tả |
|---|---|
| `users` | Mirror Supabase user; PK là Supabase UID UUID |
| `user_profiles` | Hồ sơ dinh dưỡng 1-1 với user |
| `subscriptions` | Plan free/premium/family 1-1 với user |
| `food_database_vn` | DB món Việt dùng cho class `.pth` và nutrition chuẩn; 54 món đã được seed từ `backend/data/vn_food_nutrition.csv` |
| `foods` | Food catalog dùng cho log/scan/manual |
| `food_logs` | Nhật ký bữa ăn theo user |
| `ai_scans` | Lịch sử scan ảnh và metadata model |
| `recipes` | Recipe cá nhân hoặc public |
| `meal_plans` | Meal plan theo tuần, hiện chưa có API |

## Cột quan trọng

| Table | Cột quan trọng |
|---|---|
| `users` | `id`, `email`, `name`, `avatar_url`, `dob`, `gender`, `onboarding_completed`, timestamps |
| `user_profiles` | `height_cm`, `weight_kg`, `target_weight_kg`, `weekly_goal_kg`, `goal`, `activity_level`, `daily_*_goal` |
| `subscriptions` | `plan`, `status`, `trial_ends_at`, `expires_at`, Stripe/RevenueCat ids |
| `food_database_vn` | `name_vi`, `name_en`, `pth_class_index`, `pth_class_name`, nutrition, `image_vector` |
| `foods` | `name`, `name_vi`, `cuisine_type`, nutrition per 100g, `serving_size_g`, `source`, `vn_food_id`, `scan_count`, `last_scanned`, `created_by` |
| `food_logs` | `quantity_g`, `meal_type`, `calories_total`, `protein_total_g`, `carbs_total_g`, `fat_total_g`, `logged_at` |
| `ai_scans` | `model_used`, `confidence`, `inference_time_ms`, `ai_result`, `vn_food_id`, `confirmed_food_id` |
| `recipes` | `title`, `ingredients`, `nutrition_per_serving`, `cuisine_type`, `tags`, `is_public` |
| `meal_plans` | `week_start`, `plan_data`, `ai_generated` |

## Quan hệ

| Quan hệ | Kiểu | Ghi chú |
|---|---|---|
| `users` -> `user_profiles` | 1-1 | Cascade delete |
| `users` -> `subscriptions` | 1-1 | Tạo free subscription khi sync user |
| `users` -> `food_logs` | 1-n | Cascade delete |
| `foods` -> `food_logs` | 1-n | Log cần food tồn tại |
| `food_database_vn` -> `foods.vn_food_id` | 1-n optional | Nối món VN chuẩn với food catalog |
| `food_database_vn` -> `ai_scans.vn_food_id` | 1-n optional | Dùng cho local `.pth` về sau |
| `users` -> `recipes` | 1-n | User sở hữu recipe |
| `users` -> `ai_scans` | 1-n | Đếm quota scan theo ngày |
| `users` -> `meal_plans` | 1-n | Giai đoạn sau |

## Enum

| Enum DB | Giá trị |
|---|---|
| `gender` | `male`, `female`, `other` |
| `user_goal` | `lose_weight`, `maintain`, `gain_muscle` |
| `activity_level` | `sedentary`, `light`, `moderate`, `active`, `very_active` |
| `food_source` | `usda`, `custom`, `ai_generated`, `user_created`, `vn_database` |
| `cuisine_type` | `vietnamese`, `asian`, `international` |
| `meal_type` | `breakfast`, `lunch`, `dinner`, `snack` |
| `subscription_plan` | `free`, `premium`, `family` |
| `subscription_status` | `active`, `cancelled`, `expired`, `trial` |
| `scan_model` | `local_pth`, `gpt4o` |

## Index đáng chú ý

| Index | Mục đích |
|---|---|
| `ix_users_email` | Tìm user theo email |
| `ix_user_profiles_user_id` | Lấy profile hiện tại |
| `ix_food_vn_class_index`, `ix_food_vn_name_vi` | Mapping món Việt và search tên Việt |
| `ix_foods_name`, `ix_foods_name_vi`, `ix_foods_source`, `ix_foods_barcode` | Search/lookup food |
| `ix_food_logs_user_date` | Daily summary theo user/ngày |
| `ix_ai_scans_user_date` | Đếm scan quota theo user/ngày |
| `ix_recipes_user_id`, `ix_recipes_is_public` | List recipe cá nhân/public |

## Lưu ý drift

- `food_logs` đã lưu sẵn macro totals; không nên tính lại từ `foods` ở client nếu API đã trả total.
- `food_database_vn` đã seed 54 món bằng `backend/scripts/seed_vn_foods.py`; script upsert theo `pth_class_index` để không tạo bản ghi trùng.
- `003` làm timestamp timezone-aware; nếu pgAdmin hiện `timestamp without time zone` thì có thể đang mở DB/connection cũ.
- `004` bổ sung scan tracking cho `foods`; `POST /ai-scan/confirm` tăng `scan_count` và cập nhật `last_scanned` khi tái dùng hoặc tạo food từ scan.
- Docker DB đúng là `localhost:5433/ai_nutrition`.
