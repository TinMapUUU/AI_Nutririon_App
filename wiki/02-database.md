# Database schema

## Cập nhật 011 - i18n và bảo mật user

Migration `backend/alembic/versions/011_i18n_user_security.py` bổ sung dữ liệu phục vụ đăng ký SĐT, trạng thái xác thực và đa ngôn ngữ:

- `users`: thêm `phone` nullable unique, `phone_verified`, `email_verified`, `locale` mặc định `vi`.
- `language_packs`: lưu language pack động cho admin thêm ngôn ngữ ngoài bundle (`locale`, `name`, `translations` JSONB, `is_active`, `version`, `updated_at`).
- Index mới: `ix_users_phone_unique` cho SĐT khác null và `ix_language_packs_locale` cho lookup language pack.

## Tổng quan

PostgreSQL 16 là database nghiệp vụ chính. Supabase chỉ quản lý identity; sau login frontend phải gọi backend sync để tạo/mirror user trong bảng `users`.

Migration hiện tại:

| Revision | File | Vai trò |
|---|---|---|
| `001` | `backend/alembic/versions/001_initial_schema.py` | Schema nền ban đầu |
| `002` | `backend/alembic/versions/002_final_schema.py` | Schema v2: VN food DB, macro totals, profile goals, scan metadata |
| `003` | `backend/alembic/versions/003_align_timestamp_timezones.py` | Chuẩn hóa timestamp sang timezone-aware |
| `004` | `backend/alembic/versions/004_add_food_scan_tracking.py` | Thêm `foods.scan_count` và `foods.last_scanned` để tích lũy scan |
| `005` | `backend/alembic/versions/005_add_weight_goals.py` | Thêm `user_profiles.target_date` và bảng `weight_goals` lưu snapshot calorie/macro mỗi lần tính |
| `006` | `backend/alembic/versions/006_add_user_age.py` | Thêm `users.age`, backfill từ `dob` nếu có, để BMR/TDEE dùng tuổi trực tiếp |
| `007` | `backend/alembic/versions/007_recipes_diary_integration.py` | Chuẩn hóa recipe có ingredient riêng, thêm `food_logs.recipe_id`/`servings_logged` để log recipe vào Diary |
| `008` | `backend/alembic/versions/008_recipes_redo_profile_optimization.py` | Redo Recipes: dùng `label`, `recipe_text`, `kcal`, `source`, `pinned`; bỏ cột macro/ingredient cũ và bảng `recipe_ingredients` |
| `010` | `backend/alembic/versions/010_activity_habit_details.py` | Thêm chi tiết thói quen vận động trên `user_profiles` để tính TDEE theo buổi/tuần, phút/buổi và kiểu tập |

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
| `weight_goals` | Lịch sử snapshot mục tiêu cân nặng, BMR/TDEE, calorie và macro theo user |
| `subscriptions` | Plan free/premium/family 1-1 với user |
| `food_database_vn` | DB món Việt dùng cho class `.pth` và nutrition chuẩn; 54 món đã được seed từ `backend/data/vn_food_nutrition.csv` |
| `foods` | Food catalog dùng cho log/scan/manual |
| `food_logs` | Nhật ký bữa ăn theo user; nguồn có thể là food hoặc recipe |
| `ai_scans` | Lịch sử scan ảnh và metadata model |
| `recipes` | Recipe cá nhân được tạo từ URL/ảnh hoặc chỉnh sửa trong modal, lưu nội dung tự do trong `recipe_text` |
| `meal_plans` | Meal plan theo tuần, hiện chưa có API |

## Cột quan trọng

| Table | Cột quan trọng |
|---|---|
| `users` | `id`, `email`, `name`, `avatar_url`, `dob`, `age`, `gender`, `onboarding_completed`, timestamps |
| `user_profiles` | `height_cm`, `weight_kg`, `target_weight_kg`, `target_date`, `weekly_goal_kg`, `goal`, `activity_level`, `activity_type`, `sessions_per_week`, `minutes_per_session`, `workout_style`, `daily_*_goal` |
| `weight_goals` | `current_weight_kg`, `target_weight_kg`, `target_date`, `goal`, `activity_level`, `weekly_rate_kg`, `bmr`, `tdee`, `daily_calorie_goal`, `protein_g`, `fat_g`, `carb_g`, `is_feasible`, `suggested_target_date`, `is_active`, `calculated_at` |
| `subscriptions` | `plan`, `status`, `trial_ends_at`, `expires_at`, Stripe/RevenueCat ids |
| `food_database_vn` | `name_vi`, `name_en`, `pth_class_index`, `pth_class_name`, nutrition, `image_vector` |
| `foods` | `name`, `name_vi`, `cuisine_type`, nutrition per 100g, `serving_size_g`, `source`, `vn_food_id`, `scan_count`, `last_scanned`, `created_by` |
| `food_logs` | `food_id` nullable, `recipe_id` nullable, `quantity_g`, `servings_logged`, `meal_type`, `calories_total`, `protein_total_g`, `carbs_total_g`, `fat_total_g`, `logged_at` |
| `ai_scans` | `model_used`, `confidence`, `inference_time_ms`, `ai_result`, `vn_food_id`, `confirmed_food_id` |
| `recipes` | `label`, `pinned`, `source`, `image_url`, `cook_time_minutes`, `servings`, `kcal`, `recipe_text`, `note`, timestamps |
| `meal_plans` | `week_start`, `plan_data`, `ai_generated` |

## Quan hệ

| Quan hệ | Kiểu | Ghi chú |
|---|---|---|
| `users` -> `user_profiles` | 1-1 | Cascade delete |
| `users` -> `weight_goals` | 1-n | Cascade delete; chỉ một record đang active theo service |
| `users` -> `subscriptions` | 1-1 | Tạo free subscription khi sync user |
| `users` -> `food_logs` | 1-n | Cascade delete |
| `foods` -> `food_logs` | 1-n optional | Food log thường có `food_id`; recipe log để `food_id=NULL` |
| `food_database_vn` -> `foods.vn_food_id` | 1-n optional | Nối món VN chuẩn với food catalog |
| `food_database_vn` -> `ai_scans.vn_food_id` | 1-n optional | Dùng cho local `.pth` về sau |
| `users` -> `recipes` | 1-n | User sở hữu recipe |
| `recipes` -> `food_logs` | 1-n optional | `food_logs.recipe_id` dùng `ON DELETE SET NULL`, log cũ vẫn giữ calories khi recipe bị xóa |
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
| `ix_food_logs_recipe_id` | Lookup recipe logs và hỗ trợ `ON DELETE SET NULL` |
| `ix_ai_scans_user_date` | Đếm scan quota theo user/ngày |
| `ix_weight_goals_user_active`, `ix_weight_goals_user_calculated_at` | Lấy mục tiêu active và lịch sử mục tiêu mới nhất trước |
| `ix_recipes_user_id`, `ix_recipes_user_pinned_updated` | List recipe theo user, ưu tiên recipe ghim và recipe mới cập nhật |

## Lưu ý drift

- `food_logs` đã lưu sẵn macro totals; không nên tính lại từ `foods` ở client nếu API đã trả total.
- `food_database_vn` đã seed 54 món bằng `backend/scripts/seed_vn_foods.py`; script upsert theo `pth_class_index` để không tạo bản ghi trùng.
- `003` làm timestamp timezone-aware; nếu pgAdmin hiện `timestamp without time zone` thì có thể đang mở DB/connection cũ.
- `004` bổ sung scan tracking cho `foods`; `POST /ai-scan/confirm` tăng `scan_count` và cập nhật `last_scanned` khi tái dùng hoặc tạo food từ scan.
- `005` không tạo enum mới; `weight_goals.goal` và `weight_goals.activity_level` tái dùng enum Postgres `user_goal` và `activity_level`.
- `006` giữ `dob` để tương thích dữ liệu cũ nhưng onboarding/profile mới dùng `age`; khi đổi tuổi, active weight goal được tính lại để BMR/TDEE/macro đổi theo.
- `007` cho phép `food_logs` lưu source là food hoặc recipe; sau khi xóa recipe, DB set `recipe_id=NULL` nhưng log vẫn còn computed totals để Diary hiển thị fallback "Recipe da xoa".
- `008` chuyển Recipes sang text tự do: nguyên liệu và bước nấu nằm chung trong `recipe_text`; `kcal` là calories cho một recipe/serving hiển thị, còn macro recipe không còn lưu riêng.
- Docker DB đúng là `localhost:5433/ai_nutrition`.
