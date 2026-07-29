> 2026-07-29 · Status: TRIAGED · Scope: legacy wiki page · Source: current repository review

# Database schema

## Cáº­p nháº­t 011 - i18n vÃ  báº£o máº­t user

Migration `backend/alembic/versions/011_i18n_user_security.py` bá»• sung dá»¯ liá»‡u phá»¥c vá»¥ Ä‘Äƒng kÃ½ SÄT, tráº¡ng thÃ¡i xÃ¡c thá»±c vÃ  Ä‘a ngÃ´n ngá»¯:

- `users`: thÃªm `phone` nullable unique, `phone_verified`, `email_verified`, `locale` máº·c Ä‘á»‹nh `vi`.
- `language_packs`: lÆ°u language pack Ä‘á»™ng cho admin thÃªm ngÃ´n ngá»¯ ngoÃ i bundle (`locale`, `name`, `translations` JSONB, `is_active`, `version`, `updated_at`).
- Index má»›i: `ix_users_phone_unique` cho SÄT khÃ¡c null vÃ  `ix_language_packs_locale` cho lookup language pack.

## Tá»•ng quan

PostgreSQL 16 lÃ  database nghiá»‡p vá»¥ chÃ­nh. Supabase chá»‰ quáº£n lÃ½ identity; sau login frontend pháº£i gá»i backend sync Ä‘á»ƒ táº¡o/mirror user trong báº£ng `users`.

Migration hiá»‡n táº¡i:

| Revision | File | Vai trÃ² |
|---|---|---|
| `001` | `backend/alembic/versions/001_initial_schema.py` | Schema ná»n ban Ä‘áº§u |
| `002` | `backend/alembic/versions/002_final_schema.py` | Schema v2: VN food DB, macro totals, profile goals, scan metadata |
| `003` | `backend/alembic/versions/003_align_timestamp_timezones.py` | Chuáº©n hÃ³a timestamp sang timezone-aware |
| `004` | `backend/alembic/versions/004_add_food_scan_tracking.py` | ThÃªm `foods.scan_count` vÃ  `foods.last_scanned` Ä‘á»ƒ tÃ­ch lÅ©y scan |
| `005` | `backend/alembic/versions/005_add_weight_goals.py` | ThÃªm `user_profiles.target_date` vÃ  báº£ng `weight_goals` lÆ°u snapshot calorie/macro má»—i láº§n tÃ­nh |
| `006` | `backend/alembic/versions/006_add_user_age.py` | ThÃªm `users.age`, backfill tá»« `dob` náº¿u cÃ³, Ä‘á»ƒ BMR/TDEE dÃ¹ng tuá»•i trá»±c tiáº¿p |
| `007` | `backend/alembic/versions/007_recipes_diary_integration.py` | Chuáº©n hÃ³a recipe cÃ³ ingredient riÃªng, thÃªm `food_logs.recipe_id`/`servings_logged` Ä‘á»ƒ log recipe vÃ o Diary |
| `008` | `backend/alembic/versions/008_recipes_redo_profile_optimization.py` | Redo Recipes: dÃ¹ng `label`, `recipe_text`, `kcal`, `source`, `pinned`; bá» cá»™t macro/ingredient cÅ© vÃ  báº£ng `recipe_ingredients` |
| `010` | `backend/alembic/versions/010_activity_habit_details.py` | ThÃªm chi tiáº¿t thÃ³i quen váº­n Ä‘á»™ng trÃªn `user_profiles` Ä‘á»ƒ tÃ­nh TDEE theo buá»•i/tuáº§n, phÃºt/buá»•i vÃ  kiá»ƒu táº­p |

Lá»‡nh:

```powershell
cd backend
alembic upgrade head
alembic check
```

## Báº£ng chÃ­nh

| Table | MÃ´ táº£ |
|---|---|
| `users` | Mirror Supabase user; PK lÃ  Supabase UID UUID |
| `user_profiles` | Há»“ sÆ¡ dinh dÆ°á»¡ng 1-1 vá»›i user |
| `weight_goals` | Lá»‹ch sá»­ snapshot má»¥c tiÃªu cÃ¢n náº·ng, BMR/TDEE, calorie vÃ  macro theo user |
| `subscriptions` | Plan free/premium/family 1-1 vá»›i user |
| `food_database_vn` | DB mÃ³n Viá»‡t dÃ¹ng cho class `.pth` vÃ  nutrition chuáº©n; 54 mÃ³n Ä‘Ã£ Ä‘Æ°á»£c seed tá»« `backend/data/vn_food_nutrition.csv` |
| `foods` | Food catalog dÃ¹ng cho log/scan/manual |
| `food_logs` | Nháº­t kÃ½ bá»¯a Äƒn theo user; nguá»“n cÃ³ thá»ƒ lÃ  food hoáº·c recipe |
| `ai_scans` | Lá»‹ch sá»­ scan áº£nh vÃ  metadata model |
| `recipes` | Recipe cÃ¡ nhÃ¢n Ä‘Æ°á»£c táº¡o tá»« URL/áº£nh hoáº·c chá»‰nh sá»­a trong modal, lÆ°u ná»™i dung tá»± do trong `recipe_text` |
| `meal_plans` | Meal plan theo tuáº§n, hiá»‡n chÆ°a cÃ³ API |

## Cá»™t quan trá»ng

| Table | Cá»™t quan trá»ng |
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

## Quan há»‡

| Quan há»‡ | Kiá»ƒu | Ghi chÃº |
|---|---|---|
| `users` -> `user_profiles` | 1-1 | Cascade delete |
| `users` -> `weight_goals` | 1-n | Cascade delete; chá»‰ má»™t record Ä‘ang active theo service |
| `users` -> `subscriptions` | 1-1 | Táº¡o free subscription khi sync user |
| `users` -> `food_logs` | 1-n | Cascade delete |
| `foods` -> `food_logs` | 1-n optional | Food log thÆ°á»ng cÃ³ `food_id`; recipe log Ä‘á»ƒ `food_id=NULL` |
| `food_database_vn` -> `foods.vn_food_id` | 1-n optional | Ná»‘i mÃ³n VN chuáº©n vá»›i food catalog |
| `food_database_vn` -> `ai_scans.vn_food_id` | 1-n optional | DÃ¹ng cho local `.pth` vá» sau |
| `users` -> `recipes` | 1-n | User sá»Ÿ há»¯u recipe |
| `recipes` -> `food_logs` | 1-n optional | `food_logs.recipe_id` dÃ¹ng `ON DELETE SET NULL`, log cÅ© váº«n giá»¯ calories khi recipe bá»‹ xÃ³a |
| `users` -> `ai_scans` | 1-n | Äáº¿m quota scan theo ngÃ y |
| `users` -> `meal_plans` | 1-n | Giai Ä‘oáº¡n sau |

## Enum

| Enum DB | GiÃ¡ trá»‹ |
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

## Index Ä‘Ã¡ng chÃº Ã½

| Index | Má»¥c Ä‘Ã­ch |
|---|---|
| `ix_users_email` | TÃ¬m user theo email |
| `ix_user_profiles_user_id` | Láº¥y profile hiá»‡n táº¡i |
| `ix_food_vn_class_index`, `ix_food_vn_name_vi` | Mapping mÃ³n Viá»‡t vÃ  search tÃªn Viá»‡t |
| `ix_foods_name`, `ix_foods_name_vi`, `ix_foods_source`, `ix_foods_barcode` | Search/lookup food |
| `ix_food_logs_user_date` | Daily summary theo user/ngÃ y |
| `ix_food_logs_recipe_id` | Lookup recipe logs vÃ  há»— trá»£ `ON DELETE SET NULL` |
| `ix_ai_scans_user_date` | Äáº¿m scan quota theo user/ngÃ y |
| `ix_weight_goals_user_active`, `ix_weight_goals_user_calculated_at` | Láº¥y má»¥c tiÃªu active vÃ  lá»‹ch sá»­ má»¥c tiÃªu má»›i nháº¥t trÆ°á»›c |
| `ix_recipes_user_id`, `ix_recipes_user_pinned_updated` | List recipe theo user, Æ°u tiÃªn recipe ghim vÃ  recipe má»›i cáº­p nháº­t |

## LÆ°u Ã½ drift

- `food_logs` Ä‘Ã£ lÆ°u sáºµn macro totals; khÃ´ng nÃªn tÃ­nh láº¡i tá»« `foods` á»Ÿ client náº¿u API Ä‘Ã£ tráº£ total.
- `food_database_vn` Ä‘Ã£ seed 54 mÃ³n báº±ng `backend/scripts/seed_vn_foods.py`; script upsert theo `pth_class_index` Ä‘á»ƒ khÃ´ng táº¡o báº£n ghi trÃ¹ng.
- `003` lÃ m timestamp timezone-aware; náº¿u pgAdmin hiá»‡n `timestamp without time zone` thÃ¬ cÃ³ thá»ƒ Ä‘ang má»Ÿ DB/connection cÅ©.
- `004` bá»• sung scan tracking cho `foods`; `POST /ai-scan/confirm` tÄƒng `scan_count` vÃ  cáº­p nháº­t `last_scanned` khi tÃ¡i dÃ¹ng hoáº·c táº¡o food tá»« scan.
- `005` khÃ´ng táº¡o enum má»›i; `weight_goals.goal` vÃ  `weight_goals.activity_level` tÃ¡i dÃ¹ng enum Postgres `user_goal` vÃ  `activity_level`.
- `006` giá»¯ `dob` Ä‘á»ƒ tÆ°Æ¡ng thÃ­ch dá»¯ liá»‡u cÅ© nhÆ°ng onboarding/profile má»›i dÃ¹ng `age`; khi Ä‘á»•i tuá»•i, active weight goal Ä‘Æ°á»£c tÃ­nh láº¡i Ä‘á»ƒ BMR/TDEE/macro Ä‘á»•i theo.
- `007` cho phÃ©p `food_logs` lÆ°u source lÃ  food hoáº·c recipe; sau khi xÃ³a recipe, DB set `recipe_id=NULL` nhÆ°ng log váº«n cÃ²n computed totals Ä‘á»ƒ Diary hiá»ƒn thá»‹ fallback "Recipe da xoa".
- `008` chuyá»ƒn Recipes sang text tá»± do: nguyÃªn liá»‡u vÃ  bÆ°á»›c náº¥u náº±m chung trong `recipe_text`; `kcal` lÃ  calories cho má»™t recipe/serving hiá»ƒn thá»‹, cÃ²n macro recipe khÃ´ng cÃ²n lÆ°u riÃªng.
- Docker DB Ä‘Ãºng lÃ  `localhost:5433/ai_nutrition`.

