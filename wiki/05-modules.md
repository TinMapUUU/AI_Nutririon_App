# Tham chiếu module

## Backend App

### Vị trí

`backend/app/main.py`

### Trách nhiệm

Tạo FastAPI app, cấu hình CORS, mount `api_router` tại `/api/v1`, expose `/health`. Swagger chỉ bật khi `ENVIRONMENT=development`.

### Interface công khai

`app`, `GET /health`

### Phụ thuộc

`FastAPI`, `CORSMiddleware`, `settings`, `api_router`

### Lưu ý khi sửa

Không import model/service nặng ở startup nếu không cần; app đang không tạo DB schema tự động, migration do Alembic quản lý.

## Core Config/Database/Security

### Vị trí

`backend/app/core/config.py`, `backend/app/core/database.py`, `backend/app/core/security.py`, `backend/app/core/dependencies.py`

### Trách nhiệm

Load env, tạo async DB session, verify JWT Supabase, cung cấp dependency current user/premium.

### Interface công khai

`settings`, `get_db`, `verify_supabase_token`, `extract_user_id`, `get_current_user`, `get_premium_user`

### Phụ thuộc

`pydantic-settings`, SQLAlchemy async, `python-jose`, FastAPI dependency injection.

### Lưu ý khi sửa

`get_db` commit sau mỗi request thành công; nếu route tự commit/rollback cần tránh double transaction logic. `get_current_user` yêu cầu user đã sync trong DB.

## Auth API/Service

### Vị trí

`backend/app/api/v1/auth.py`, `backend/app/services/auth_service.py`

### Trách nhiệm

Sync Supabase user, trả current user, hoàn tất onboarding và tính calorie goal.

### Interface công khai

`POST /auth/sync`, `POST /auth/onboarding`, `GET /auth/me`, `get_or_create_user`, `complete_onboarding`

### Phụ thuộc

`User`, `UserProfile`, `Subscription`, Supabase JWT helpers.

### Lưu ý khi sửa

`sync_user` phải giữ kiểm tra `token_user_id == body.supabase_uid` để tránh mạo danh. Công thức calorie hiện đơn giản; nếu đổi cần cập nhật onboarding wiki và test.

## Foods and Food Logs

### Vị trí

`backend/app/api/v1/foods.py`, `backend/app/api/v1/food_logs.py`, `backend/app/models/food.py`, `backend/app/models/food_log.py`

### Trách nhiệm

Search/lookup/create food; tạo/xóa log; tính daily summary.

### Interface công khai

`GET /foods/search`, `GET /foods/barcode/{barcode}`, `GET /foods/{food_id}`, `POST /foods/`, `GET /food-logs/daily`, `POST /food-logs/`, `DELETE /food-logs/{log_id}`

### Phụ thuộc

SQLAlchemy models `Food`, `FoodLog`, `UserProfile`; schemas `FoodCreate`, `FoodLogCreate`, `DailySummary`.

### Lưu ý khi sửa

Daily summary tính macro từ `food.*_per_100g` và `quantity_g`; nếu thêm serving/unit cần giữ backward compatibility hoặc đổi schema/API rõ ràng.

## AI Scan

### Vị trí

`backend/app/api/v1/ai_scan.py`, `backend/app/services/ai_service.py`, `backend/app/models/ai_scan.py`

### Trách nhiệm

Nhận ảnh, kiểm tra free limit/premium, gọi GPT-4o Vision, lưu kết quả scan, confirm scan thành food/log.

### Interface công khai

`POST /ai-scan/`, `POST /ai-scan/confirm`, `analyze_food_image`, `encode_image_to_base64`

### Phụ thuộc

OpenAI SDK, `AIScan`, `Food`, `FoodLog`, `Subscription`, settings `AI_SCAN_DAILY_FREE_LIMIT`.

### Lưu ý khi sửa

Không lưu data URL đầy đủ vào `image_url` hiện tại vì code đang cắt 100 ký tự; nếu cần lưu ảnh thật hãy thêm storage service và migration. Confirm đang convert `meal_type` bằng enum thủ công, cần validate kỹ nếu mở API public.

## Subscriptions

### Vị trí

`backend/app/api/v1/subscriptions.py`, `backend/app/services/subscription_service.py`, `backend/app/models/subscription.py`

### Trách nhiệm

Đọc subscription, tạo Stripe checkout, xử lý Stripe webhook để active/cancel plan.

### Interface công khai

`GET /subscriptions/me`, `POST /subscriptions/checkout`, `POST /subscriptions/webhook/stripe`, `create_checkout_session`, `handle_stripe_webhook`

### Phụ thuộc

Stripe SDK, `Subscription`, `SubscriptionPlan`, `SubscriptionStatus`, env Stripe.

### Lưu ý khi sửa

Webhook không dùng auth nhưng phải verify `stripe-signature`. Nếu thêm RevenueCat, cần quy định source of truth khi Stripe và RevenueCat cùng có trạng thái.

## Recipes

### Vị trí

`backend/app/api/v1/recipes.py`, `backend/app/models/recipe.py`

### Trách nhiệm

CRUD recipe cá nhân, cho phép đọc recipe public.

### Interface công khai

`GET /recipes/`, `POST /recipes/`, `GET /recipes/{recipe_id}`, `PUT /recipes/{recipe_id}`, `DELETE /recipes/{recipe_id}`

### Phụ thuộc

`Recipe`, SQLAlchemy, Pydantic models local trong route file.

### Lưu ý khi sửa

File route đang định nghĩa `RecipeCreate/RecipeResponse` cục bộ dù có `backend/app/schemas/recipe.py`; nên thống nhất nếu schema phát triển.

## Mobile Auth Store

### Vị trí

`mobile/stores/authStore.ts`

### Trách nhiệm

Khởi tạo Supabase session, auth email/password/Google, sync backend, onboarding, sign out.

### Interface công khai

`initialize`, `signIn`, `signUp`, `signInWithGoogle`, `syncBackend`, `completeOnboarding`, `signOut`

### Phụ thuộc

Supabase client, Axios API client, Expo Linking/WebBrowser, Zustand.

### Lưu ý khi sửa

`isUserOnboarded` dựa vào profile fields truthy; giá trị `0` sẽ bị xem là chưa onboard. Token backend được inject ở Axios interceptor, không truyền tay trong store.

## Mobile Food Store

### Vị trí

`mobile/stores/foodStore.ts`

### Trách nhiệm

Fetch daily summary, search food, create/delete logs, scan/confirm image, fetch/create recipes.

### Interface công khai

`fetchDailySummary`, `searchFoods`, `createFoodLog`, `deleteFoodLog`, `scanImage`, `confirmScan`, `fetchRecipes`, `createRecipe`

### Phụ thuộc

Axios API client, Expo ImagePicker asset type, Zustand.

### Lưu ý khi sửa

Sau create/delete/confirm, store refresh daily summary. Nếu thêm optimistic update cần giữ đồng bộ `selectedDate`.

## Mobile Navigation and Screens

### Vị trí

`mobile/app/_layout.tsx`, `mobile/app/(auth)/*`, `mobile/app/(tabs)/*`

### Trách nhiệm

Guard route theo auth/onboarding và UI chính: dashboard, scan, diary, recipes, profile.

### Interface công khai

Expo Router file-based routes.

### Phụ thuộc

Expo Router, stores, UI components, lucide-react-native.

### Lưu ý khi sửa

Root guard phụ thuộc `segments[0]` và `segments[1]`; khi thêm route auth/tabs mới cần kiểm tra redirect không vòng lặp.
