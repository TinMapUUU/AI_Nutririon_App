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

### i18n, Settings, Account Security

- `backend/app/api/v1/languages.py` cung cấp `GET /languages` và `GET /languages/{locale}/translations` để mobile load language pack ngoài bundle.
- `mobile/lib/i18n.ts` giữ bundle `vi/en`, lưu locale bằng storage hiện có và cho phép nạp remote translations theo namespace.
- `mobile/lib/api.ts` tự gắn `Accept-Language` vào mọi request; các endpoint GPT trong Recipes và AI Scan dùng header này để trả output đúng ngôn ngữ.
- `mobile/app/(auth)/register.tsx` bắt buộc nhập SĐT, validate `0...` hoặc `+84...`, rồi gửi qua Supabase metadata để `/auth/sync` lưu vào `users.phone`.
- `mobile/app/(tabs)/settings.tsx` dùng dropdown + modal chọn ngôn ngữ, ẩn UID/auth provider, chỉ hiển thị email/SĐT đã mask và badge xác thực/coming soon.

| Module | Interface chính | Trách nhiệm |
|---|---|---|
| `backend/app/api/v1/auth.py` | `/auth/sync`, `/auth/onboarding`, `/auth/me` | Sync user, onboarding tạo profile và snapshot calorie/macro |
| `backend/app/api/v1/profile.py` | `/profile/weight-goal`, `/profile/weight-goal/active`, `/profile/weight-goal/history` | Tính lại mục tiêu cân nặng, lấy active snapshot và lịch sử |
| `backend/app/services/auth_service.py` | `get_or_create_user`, `complete_onboarding` | Tạo user/profile/subscription, gọi weight goal service khi onboarding |
| `backend/app/services/calorie_calculator.py` | Pure functions BMR/TDEE/rate/macro | Mifflin-St Jeor, legacy `activity_level`, detailed activity habit multiplier from sessions/minutes/intensity, sedentary override, safe weekly rate, calorie floor, macro split |
| `backend/app/services/weight_goal_service.py` | `create_weight_goal_snapshot`, `get_or_create_profile` | Deactivate snapshot cũ, tạo `WeightGoal`, sync kết quả về `user_profiles` |
| `backend/app/api/v1/profiles.py` | `/profiles/me` GET/PUT | Profile CRUD; `PUT` nhận `age`, lưu vào `users`, và tính lại active weight goal nếu đủ dữ liệu |
| `backend/app/api/v1/foods.py` | `/foods/search`, `/foods/{id}`, `/foods/` | Food catalog |
| `backend/app/api/v1/food_logs.py` | `/food-logs/daily`, `/food-logs/`, `/food-logs/from-recipe` | Daily summary, create/delete food log, log recipe theo serving |
| `backend/app/api/v1/ai_scan.py` | `/ai-scan/`, `/ai-scan/confirm`, `/ai-scan/test-local` | Scan ảnh GPT-4o, quota, confirm, test local model trong development |
| `backend/app/services/ai_service.py` | `analyze_food_image` | Gọi GPT-4o Vision |
| `backend/app/services/local_model_service.py` | `LocalModelService.load`, `predict` | Load ResNet18 `.pth` một lần khi startup, preprocess ImageNet và trả top-3 prediction |
| `backend/app/api/v1/recipes.py` | `/recipes` CRUD, generate URL/ảnh, generate từ tên món, optimize, pin | Recipe cá nhân dùng `recipe_text`, `kcal`, `source`, `pinned`; GPT-4o trích/tối ưu theo profile; URL fetch hỗ trợ YouTube/Shorts, web recipe JSON-LD và TikTok caption với `source_reliability`; nhánh ảnh D1.6 dùng classifier ảnh, identify tên món rồi lookup công thức chuẩn từ knowledge base |
| `backend/app/api/v1/subscriptions.py` | `/subscriptions/me`, checkout, webhook | Subscription và Stripe |
| `backend/app/services/subscription_service.py` | Stripe session/webhook helpers | Verify webhook signature |
| `backend/app/api/v1/payments.py` | `/payments/entitlement`, `/payments/sync`, `/payments/revenuecat/webhook` | Entitlement PostgreSQL, RevenueCat subscriber sync và webhook authorization |
| `backend/app/services/payment_service.py` | RevenueCat REST sync, event application, entitlement helpers | `app_user_id` phải khớp user; event webhook xử lý idempotent |

## Backend models

| File | Model chính | Ghi chú |
|---|---|---|
| `models/user.py` | `User`, `UserProfile` | Goal/activity enum, detailed activity habit fields, macro goals, onboarding flag, `age`, `target_date` |
| `models/weight_goal.py` | `WeightGoal` | Snapshot mục tiêu cân nặng, BMR/TDEE, calorie/macro, feasibility, active flag |
| `models/subscription.py` | `Subscription` | Free/premium/family |
| `models/food.py` | `FoodDatabaseVN`, `Food` | VN database + catalog |
| `models/food_log.py` | `FoodLog` | Lưu macro totals; source là `food_id` hoặc `recipe_id`, giữ log cũ khi recipe bị xóa |
| `models/ai_scan.py` | `AIScan` | `model_used`, confidence, local/gpt4o |
| `models/recipe.py` | `Recipe` | Recipe cá nhân, user-owned, `label`, `recipe_text`, `kcal`, `source`, `pinned`, `note` |
| `models/meal_plan.py` | `MealPlan` | Chưa có API |

## Mobile stores/libs

| Module | Trách nhiệm | Lưu ý |
|---|---|---|
| `mobile/lib/supabase.ts` | Tạo Supabase client, validate env public | Frontend chỉ dùng anon/public key |
| `mobile/lib/api.ts` | Axios client, inject Bearer token | Base URL từ `EXPO_PUBLIC_API_URL`; có helper onboarding, weight-goal, recipes CRUD, generate URL, generate ảnh qua pipeline lookup, generate từ tên món, optimize, pin và `logFromRecipe` API |
| `mobile/lib/storage.ts` | SecureStore native, localStorage web | Dùng cho Supabase session |
| `mobile/stores/authStore.ts` | Auth, sync backend, onboarding, profile age, weight goal, sign out | `backendUser`, `activeWeightGoal`, `weightGoalHistory` là nguồn profile/macro trên UI; sau PUT weight goal hoặc đổi tuổi đều refresh active snapshot |
| `mobile/stores/foodStore.ts` | Daily summary, search/log, scan, recipes | Web scan upload dùng `Blob/File`; refresh summary sau create/delete/confirm/log recipe theo `logged_at`; cache list recipes |
| `mobile/services/revenueCatService.ts` | RevenueCat native adapter | Dùng Test API key trong `__DEV__`, phát hiện Expo Go, lấy Current Offering, purchase/restore/manage và kiểm tra entitlement `premium` |
| `mobile/stores/subscriptionStore.ts` | Payment state và orchestration | Bind RevenueCat app user với backend user ID; purchase/restore đều sync `/payments/sync`; cancellation không tạo lỗi UI |
| `mobile/lib/payments.ts` | Web checkout helper | Map ba product sang URL env và thêm `app_user_id`; không dùng trên native paywall |

## Mobile screens

| Screen | File | Trạng thái |
|---|---|---|
| Root guard | `mobile/app/_layout.tsx` | Điều hướng auth/onboarding/tabs |
| Paywall | `mobile/app/paywall.tsx` | Một route với Annual/Monthly/Lifetime selector; Annual mặc định; một shared detail pane và CTA; store price/intro data từ RevenueCat; Expo Go preview-only; restore, Terms, Privacy và `__DEV__` badge |
| Tabs guard | `mobile/app/(tabs)/_layout.tsx` | Chặn vào tab nếu chưa auth/onboarding; ẩn Settings khỏi tab |
| Login/Register | `mobile/app/(auth)/login.tsx`, `register.tsx` | Supabase email/password |
| Onboarding | `mobile/app/(auth)/onboarding.tsx` | Wizard nhiều bước: thông tin cơ bản dùng `age`/ScrollPicker; mục tiêu cân nặng có Đề xuất, nút tốc độ và DatePicker có hard limit; bước vận động dùng `ActivityHabitPicker` + `ActivityPicker` với 11 loại hoạt động, sub-activity inline cho thể thao đội/võ thuật, số buổi/tuần, thời gian/buổi, cường độ `light/moderate/hard/intense`, sedentary hide details và TDEE preview realtime; kết quả calorie/macro, cảnh báo `is_feasible=false` và info BMR/TDEE |
| Home | `mobile/app/(tabs)/index.tsx` | Daily dashboard with CalendarPicker trên `react-native-calendars`, dot ngày có log màu vàng/xanh/đỏ theo `ratio`, calorie SVG ring và macro bars theo profile; selected date sync qua `foodStore`, refetch summary khi tab focus; recent meal rows hỗ trợ food log, recipe log và fallback recipe đã xóa |
| Diary | `mobile/app/(tabs)/diary.tsx` | CalendarPicker trên `react-native-calendars` thay nút ngày trước/sau, dot màu theo calories/goal, daily food log fetch theo selected date dùng chung với Home, grouped meal sections, bottom sheet search/add flow, recipe row có icon/serving label, fallback "Recipe da xoa" khi recipe null, long-press delete confirm, footer calorie progress; refetch khi tab focus |
| Scan | `mobile/app/(tabs)/scan.tsx` | Camera/gallery upload, serving selector và nutrition preview; khi quota lỗi, native mở `/paywall`, web giữ `PaywallModal`; confirm lưu log và reset màn |
| Recipes | `mobile/app/(tabs)/recipes.tsx` | Search + nút Tạo; panel URL/ảnh; URL giữ flow review cũ; ảnh dùng state `idle/identifying/confirming/generating`, gọi `/identify-dish` trước rồi luôn dừng ở modal xác nhận tên món có ảnh bìa, input sửa trực tiếp và alternative chip chỉ điền lại tên; bấm "Tạo công thức" mới gọi `/generate-from-name`; nếu ảnh là nguyên liệu thô hiện nút "Tìm công thức"; popup review dùng badge xanh "Công thức từ database đầu bếp", tách generated ingredients thành "Nguyên liệu chính" (`is_required=true`) và "Nguyên liệu tùy chọn" (`is_required=false`) với amount scale theo servings đang nhập, optimize theo hồ sơ, lưu note; grid cards ảnh nền 2-3 cột, pin optimistic và card ghim đứng đầu |
| Profile | `mobile/app/(tabs)/profile.tsx` | Quản lý mục tiêu/vận động/subscription; native mở `/paywall` không truyền package để Annual mặc định, web giữ RevenueCat checkout URL theo nút gói |
| Settings | `mobile/app/(tabs)/settings.tsx` | Dropdown ngôn ngữ có remote language packs, account security mask email/SĐT, ẩn UID/auth provider, logout |

## Recent onboarding update

- Backend `backend/app/services/calorie_calculator.py` now exposes `validate_deadline()` and `POST /api/v1/profile/validate-deadline` for safe deadline validation.
- Mobile Onboarding validates target date in realtime against current weight, target weight, and weekly rate; unsafe dates show an inline error, suggested minimum date, and disabled continue state.
- Risky but allowed deadlines show a warning and require explicit risk acknowledgement before continuing.
- Result step can show an inline diff panel for backend-suggested changes instead of navigating back to the deadline step.

## UI components

| Component | Vai trò |
|---|---|
| `Button` | Primary/secondary/ghost/danger, icon + loading |
| `CalendarPicker` | Wrapper `react-native-calendars` cho Home/Diary, highlight ngày chọn, khóa ngày tương lai, dot nhỏ màu vàng/xanh/đỏ theo `datesWithLogs[].ratio` và legend thiếu/vừa đủ/quá lượng |
| `Card` | Panel/card surface |
| `Input` | Labeled text input |
| `ActivityPicker` | Grid 2 cột cho loại hoạt động, tick selected, ô sedentary full width, dropdown sub-activity inline cho thể thao đội/võ thuật |
| `ActivityHabitPicker` | UI dùng chung cho Onboarding/Profile: bọc `ActivityPicker`, chọn buổi/tuần, phút/buổi, cường độ sau tập, preview TDEE và notice thay đổi TDEE |
| `ScrollPicker` | Picker số dùng cho tuổi/chiều cao/cân nặng trên mobile, render input number trên web |
| `MacroRing` | Calorie progress ring |
| `NutritionCard` | Macro tổng cũ, vẫn dùng được ở màn khác |
| `FoodLogItem` | Row log món ăn; hỗ trợ food log, recipe log và fallback recipe đã xóa |
| `PaywallModal` | Modal quota dành cho web Scan; native dùng route `/paywall` |

## Payment/Paywall

- UI policy metadata trong `paywall.tsx` mô tả monthly `100`, annual `100 + 100 bonus`, lifetime `60 + 300 bonus`; đây chỉ là metadata hiển thị, backend/RevenueCat mới là nguồn enforcement.
- Card dùng `StoreProduct.priceString`; không hardcode giá chính hoặc chuỗi test package. Intro offer chỉ render khi package data xác nhận có offer.
- Một `selectedProductId` điều khiển shared detail/CTA; `purchaseLockRef` và loading state ngăn double-tap.
- Expo Go không purchase/restore và chỉ Alert sau thao tác cuối. Development Build gọi store action, kiểm tra entitlement, sync backend rồi đóng paywall khi thành công.
- Legal links đọc `EXPO_PUBLIC_TERMS_OF_USE_URL` và `EXPO_PUBLIC_PRIVACY_POLICY_URL`; repo chưa cung cấp URL pháp lý production.
