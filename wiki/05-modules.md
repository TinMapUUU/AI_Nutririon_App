# Tham chiếu module

## Backend core

| Module | Trách nhiệm | Lưu ý khi sửa |
|---|---|---|
| `backend/app/main.py` | Tạo FastAPI app, CORS, `/health`, mount `/api/v1` | Không tạo schema tự động ở startup |
| `backend/app/core/config.py` | Load env bằng Pydantic Settings | Không hardcode secret |
| `backend/app/core/database.py` | Async engine/session, commit/rollback theo request | Route không nên tự quản lý transaction nếu không cần |
| `backend/app/core/security.py` | Verify Supabase token qua Auth endpoint | Cần `SUPABASE_URL` và `SUPABASE_SERVICE_KEY` |
| `backend/app/core/dependencies.py` | `get_current_user`, `get_premium_user` | User phải sync DB trước |

## Backend API/service

| Module | Interface chính | Trách nhiệm |
|---|---|---|
| `backend/app/api/v1/auth.py` | `/auth/sync`, `/auth/onboarding`, `/auth/me` | Sync user, onboarding/profile update |
| `backend/app/services/auth_service.py` | `get_or_create_user`, `complete_onboarding` | Tạo user/profile/subscription, tính calorie/macro |
| `backend/app/api/v1/profiles.py` | `/profiles/me` GET/PUT | Profile CRUD trực tiếp |
| `backend/app/api/v1/foods.py` | `/foods/search`, `/foods/{id}`, `/foods/` | Food catalog |
| `backend/app/api/v1/food_logs.py` | `/food-logs/daily`, `/food-logs/` | Daily summary, create/delete log |
| `backend/app/api/v1/ai_scan.py` | `/ai-scan/`, `/ai-scan/confirm`, `/ai-scan/test-local` | Scan ảnh GPT-4o, quota, confirm, test local model trong development |
| `backend/app/services/ai_service.py` | `analyze_food_image` | Gọi GPT-4o Vision |
| `backend/app/services/local_model_service.py` | `LocalModelService.load`, `predict` | Load ResNet18 `.pth` một lần khi startup, preprocess ImageNet và trả top-3 prediction |
| `backend/app/api/v1/recipes.py` | `/recipes` CRUD | Recipe cá nhân/public |
| `backend/app/api/v1/subscriptions.py` | `/subscriptions/me`, checkout, webhook | Subscription và Stripe |
| `backend/app/services/subscription_service.py` | Stripe session/webhook helpers | Verify webhook signature |

## Backend models

| File | Model chính | Ghi chú |
|---|---|---|
| `models/user.py` | `User`, `UserProfile` | Goal/activity enum, macro goals, onboarding flag |
| `models/subscription.py` | `Subscription` | Free/premium/family |
| `models/food.py` | `FoodDatabaseVN`, `Food` | VN database + catalog |
| `models/food_log.py` | `FoodLog` | Lưu macro totals |
| `models/ai_scan.py` | `AIScan` | `model_used`, confidence, local/gpt4o |
| `models/recipe.py` | `Recipe` | Cuisine/tags |
| `models/meal_plan.py` | `MealPlan` | Chưa có API |

## Mobile stores/libs

| Module | Trách nhiệm | Lưu ý |
|---|---|---|
| `mobile/lib/supabase.ts` | Tạo Supabase client, validate env public | Frontend chỉ dùng anon/public key |
| `mobile/lib/api.ts` | Axios client, inject Bearer token | Base URL từ `EXPO_PUBLIC_API_URL` |
| `mobile/lib/storage.ts` | SecureStore native, localStorage web | Dùng cho Supabase session |
| `mobile/stores/authStore.ts` | Auth, sync backend, onboarding, sign out | `backendUser` là nguồn profile trên UI |
| `mobile/stores/foodStore.ts` | Daily summary, search/log, scan, recipes | Web scan upload dùng `Blob/File`; refresh summary sau create/delete/confirm theo `logged_at` |

## Mobile screens

| Screen | File | Trạng thái |
|---|---|---|
| Root guard | `mobile/app/_layout.tsx` | Điều hướng auth/onboarding/tabs |
| Tabs guard | `mobile/app/(tabs)/_layout.tsx` | Chặn vào tab nếu chưa auth/onboarding; ẩn Settings khỏi tab |
| Login/Register | `mobile/app/(auth)/login.tsx`, `register.tsx` | Supabase email/password |
| Onboarding | `mobile/app/(auth)/onboarding.tsx` | Thiết lập profile lần đầu |
| Home | `mobile/app/(tabs)/index.tsx` | Daily dashboard with CalendarPicker, dates-with-logs dots by month, calorie SVG ring and profile-based macro bars; selected date sync qua `foodStore`, refetch summary khi tab focus |
| Diary | `mobile/app/(tabs)/diary.tsx` | CalendarPicker thay nút ngày trước/sau, daily food log fetch theo selected date dùng chung với Home, grouped meal sections, bottom sheet search/add flow, long-press delete confirm, footer calorie progress; refetch khi tab focus |
| Scan | `mobile/app/(tabs)/scan.tsx` | Camera/gallery upload, preview ảnh, loading nhận diện, badge model scan, confidence bar, nutrition preview realtime theo khẩu phần, serving selector 0.5/1/1.5/2 phần, advanced gram input, backend trả `serving_size_g` từ `local_pth`/`food_database_vn` hoặc `gpt4o.estimated_quantity_g` rồi UI fallback 100g, alternatives, retry lỗi, paywall modal khi API trả 429, scan counter cho Free, confirm lưu log và reset màn |
| Recipes | `mobile/app/(tabs)/recipes.tsx` | List/create recipes |
| Profile | `mobile/app/(tabs)/profile.tsx` | Editable profile + subscription |
| Settings | `mobile/app/(tabs)/settings.tsx` | Account/app/logout |

## UI components

| Component | Vai trò |
|---|---|
| `Button` | Primary/secondary/ghost/danger, icon + loading |
| `CalendarPicker` | Month grid 7 cột cho Home/Diary, highlight ngày chọn/hôm nay, dot ngày có log, khóa ngày tương lai |
| `Card` | Panel/card surface |
| `Input` | Labeled text input |
| `MacroRing` | Calorie progress ring |
| `NutritionCard` | Macro tổng cũ, vẫn dùng được ở màn khác |
| `FoodLogItem` | Row log món ăn |
| `PaywallModal` | Modal chặn scan khi Free user hết lượt; hiển thị `{scans_used}/{scans_limit}`, nút upgrade sang Profile và note lượt scan reset khi sang ngày mới |
