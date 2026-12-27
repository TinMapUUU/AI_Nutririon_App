# PROJECT AUDIT — Mupy v2 (Codename: Greenhouse)

> **Ngày kiểm toán:** 2026-12-26  
> **Nhánh Git:** `develop-v2` (tách từ `feature/mupy-release-hardening`, commit `5fd4e10`)  
> **Phạm vi:** Kiểm toán chỉ đọc (read-only) toàn bộ codebase `mobile/`, `backend/`, cấu hình build, tài liệu `wiki/`, và kiểm tra quality gates cục bộ. **Chưa chỉnh sửa, xóa hay rewrite bất kỳ mã nguồn nào.**  
> **Lưu ý thương hiệu (đã chốt):** **Giữ nguyên tên sản phẩm & định danh Store là `Mupy`** (`com.ainutrition.app`, `ainutrition://`, `mupy_premium:*`). **`Greenhouse`** chỉ là **tên mã (codename)** cho đợt nâng cấp v2 và định hướng Design System / trải nghiệm Virtual Garden.

---

## 1. Tóm tắt điều hành (Executive Summary)

So với mô tả ban đầu trong Master Prompt và `README.md` cũ, codebase thực tế của **Mupy** đã trưởng thành hơn rất nhiều ở tầng nghiệp vụ, bảo mật xác thực, hạn ngạch AI và kiểm soát thanh toán, nhưng đồng thời tích tụ nợ kỹ thuật đáng kể ở tầng giao diện, workflow native và một số hợp đồng backend chặn trải nghiệm v2:

| Hạng mục | Giả định ban đầu / Tài liệu cũ | Thực tế đã xác minh (2026-12-26) |
|---|---|---|
| **Tên sản phẩm & Store** | Đổi sang Greenhouse | **Giữ nguyên `Mupy`** (`com.ainutrition.app`, `ainutrition://`, EAS org `tinmapumaps-team`, Project ID `0af378c9-e5b2-4116-b77a-5cfc6a61659c`) |
| **Màu sắc thương hiệu hiện tại** | Greenhouse green | Mupy Teal (`#0E8A82`), Coral (`#FF6F59`), Lavender (`#B8A4D4`) trong `mobile/constants/theme.ts` (`PlatformColor` Android XML) |
| **Mobile Framework** | Expo SDK 54 | `expo ~54.0.37`, `react-native 0.81.5`, `react 19.1.0`, `typescript ~5.9.2` — **chậm 4 bản SDK lớn** so với Expo SDK 58 / RN 0.88 (12/2026) |
| **Quy mô Mobile (`mobile/`)** | Không rõ | **28,268 dòng gốc (raw lines)** trên **89 file `.ts/.tsx`**, **21 route** Expo Router, **5 Zustand store**, **16 file i18n JSON** (`vi`/`en` × 8 namespace) |
| **Quy mô Backend (`backend/app/`)** | Không rõ | **13,643 dòng gốc (raw lines)** trên **73 file `.py`**, **17 bảng ORM**, **19 Alembic migrations (`001`–`019`)** |
| **ORM Backend** | SQLModel | **SQLAlchemy 2.0** (không dùng SQLModel) |
| **AI Pipeline thực tế** | Claude / Vision chung chung | PyTorch classifier cục bộ (`torch==2.3.1`, `torchvision==0.18.1`, ngưỡng `LOCAL_MODEL_CONFIDENCE_THRESHOLD = 0.25`) chạy trước → fallback OpenAI Vision; AI Coach V2 mặc định **`openai` / `gpt-4o-mini`** (`backend/app/core/config.py:26-28`), dù `anthropic==0.28.0` có cài |
| **Camera Scanner** | Live Camera | Đang dùng `expo-image-picker` (gọi camera/gallery OS), **chưa có live camera viewfinder (`expo-camera`)** |
| **Test Suite** | 240 backend tests (theo log wiki cũ) | Mobile: **192/192 `test:v1` PASS** (pure Node unit/contract tests; 0 RNTL, 0 E2E). Backend: **227 hàm `def test_*` tĩnh** trên 26 file (`test_foods.py` rỗng 0 byte; **chưa chạy live `pytest` trong đợt audit này**) |
| **Mobile CI** | Đã có CI | `.github/workflows/mobile-ci.yml` đang **0 byte (trống)**; chỉ `backend-ci.yml` chạy trên `master` |
| **iOS readiness** | Đa nền tảng iOS + Android | **Chưa có `mobile/ios/`**, `app.json` thiếu `iosAppId` AdMob, Google Native Sign-In đang bỏ qua non-Android (`google-signin.ts:137`), **chưa có Sign in with Apple** (bắt buộc theo Apple Guideline 4.8) |
| **Môi trường dev cục bộ** | Không rõ | Windows, có `node v24.14.0`, `python 3.14.3` (global `pytest 9.0.3`; `.venv` cục bộ thiếu `pytest`), OpenJDK `17.0.20`. **Chưa cài `flutter`, `dart`, `adb`, không có macOS/Xcode** |

---

## 2. Kiểm kê Codebase đã xác minh

### 2.1 Cấu trúc Mobile (`mobile/`)
- **Entrypoint & Config**: `mobile/package.json`, `mobile/app.json`, `mobile/eas.json`, `mobile/tsconfig.json`, `mobile/babel.config.js`.
- **Routes (21 file trong `mobile/app/`)**:
  - Root & modals/stack: `_layout.tsx`, `paywall.tsx`, `nutrition-insights.tsx`, `settings.tsx`, `preferences.tsx`, `change-password.tsx`.
  - `(auth)/`: `_layout.tsx`, `login.tsx`, `register.tsx`, `verify-email.tsx`, `forgot-password.tsx`, `reset-password.tsx`, `onboarding.tsx`, `transfer-device.tsx`, `auth/callback.tsx`.
  - `(tabs)/`: `_layout.tsx`, `index.tsx` (Home), `diary.tsx`, `scan.tsx`, `recipes.tsx`, `profile.tsx`.
- **Thư viện chính đang sử dụng**:
  - `expo-router ~6.0.24`, `zustand ^4.5.5`, `axios ^1.7.7`, `@supabase/supabase-js ^2.45.4`, `i18next ^26.3.6`, `react-i18next ^17.0.10`, `lucide-react-native ^0.511.0`, `react-native-calendars ^1.1305.0`, `react-native-keyboard-controller 1.18.5`, `react-native-svg 15.12.1`, `expo-secure-store ~15.0.8`, `expo-image-picker ~17.0.11`.
  - Native SDK: `@react-native-google-signin/google-signin ^16.1.5`, `react-native-google-mobile-ads 17.0.0` (kèm bản vá `patch-package`), `react-native-purchases ^10.4.3`.
- **Cấu hình EAS Build (`mobile/eas.json`)**:
  - `development`: `developmentClient: true`, `distribution: "internal"`.
  - `preview`: APK nội bộ, `EXPO_PUBLIC_ADS_ENABLED="true"`, AdMob test IDs (`ca-app-pub-3940256099942544/9214589741`, `.../1033173712`).
  - `production`: `autoIncrement: true`, `EXPO_PUBLIC_ADS_ENABLED="false"`.
  - **RevenueCat Product Aliases chính xác** (`mobile/eas.json:26-28`):
    - Monthly: `mupy_premium:monthly`
    - Annual: `mupy_premium:annual`
    - Lifetime: **`mupy_premium_lifetime`** *(dấu gạch dưới `_`, không phải dấu hai chấm `:` — rất quan trọng vì backend mapping là fail-closed `503` theo `RISK-2026-003`)*.
  - Backend Public API URL: `https://nutritionhealth.id.vn/api/v1`.
  - Legal URLs: `https://tinmapuuu.github.io/ai-nutrition-legal/terms-of-use.html`, `.../privacy-policy.html`.
- **Thư mục native hiện có**:
  - `mobile/android/` (44 file được commit cứng vào Git → bare workflow, chặn EAS chạy `expo prebuild`).
  - `mobile/android-backup/` (37 file thừa không còn dùng).
  - `mobile/ios/` **không tồn tại**.

### 2.2 Kết quả Quality Gates Mobile (đã chạy trực tiếp trên `develop-v2`)
Tất cả **8/8 cổng kiểm tra cục bộ đều PASS**:
- `npm run typecheck` (`tsc --noEmit`): **PASS (0 lỗi)**
- `npm run test:v1` (23 bộ Node.js unit/contract tests): **192/192 PASS (605ms)**
- `npm run i18n:check`: **PASS**
- `npm run theme:check`: **PASS (18 adaptive resources)**
- `npm run ui:check`: **PASS**
- `npm run subscription:check`: **PASS**
- `npm run quota:check`: **PASS**
- `npm run eas:check`: **PASS**

*Khoảng trống kiểm thử:* Chưa có React component test (`@testing-library/react-native`), chưa có E2E test (Maestro/Detox), và `.github/workflows/mobile-ci.yml` đang **trống (0 byte)**.

### 2.3 Kiểm kê Backend & Cơ sở dữ liệu (`backend/`)
- **17 bảng SQLAlchemy 2.0 ORM**:
  `users`, `user_profiles`, `language_packs`, `weight_goals`, `foods`, `food_database_vn`, `food_logs`, `recipes`, `ai_scans`, `meal_plans`, `subscriptions`, `revenuecat_events`, `usage_logs`, `quota_reservations`, `user_device_sessions`, `device_transfer_challenges`, `account_deletion_requests`.
- **19 Alembic migrations**: `001`–`019` (trong đó migration `019` bổ sung `ad_free_scans_used` chống cài lại app để farm 3 lượt scan miễn phí).
- **Test tĩnh Backend**: 227 hàm `def test_*` (sync + async) trên 26 file trong `backend/tests/` (`test_foods.py` rỗng 0 byte). *(Lưu ý: `pytest` chưa được thực thi trực tiếp trong phiên audit này do `.venv` thiếu `pytest` và PostgreSQL/Redis Docker chưa bật; số liệu 240 tests trong các log `wiki/07-changelog.md` cũ là kết quả lịch sử từ các phiên trước, có thể khác do parametrize.)*
- **Route chết / chưa gắn**:
  - `backend/app/api/v1/activity.py` không được mount trong `router.py`.
  - `GET /api/v1/foods/barcode/{barcode}` (`backend/app/api/v1/foods.py:102-112`) có sẵn trên backend nhưng mobile chưa từng gọi.
- **Lịch sử lỗi đã ghi nhận**: 59 bug trong wiki (`BUG-2026-001`–`BUG-2026-059`).

---

## 3. Danh sách tính năng đang hoạt động bắt buộc bảo toàn (Must-Not-Regress)

Mọi phương án nâng cấp hoặc rewrite đều **không được làm thoái lui** 7 nhóm nghiệp vụ cốt lõi sau:

1. **Xác thực kiên cố & Bảo mật 1 thiết bị (1-Device Enforcement)**
   - Supabase Auth với chunked `expo-secure-store` (`mobile/lib/storage.ts:4-108`).
   - Xử lý deep link PKCE + hash + `token_hash` (`mobile/app/_layout.tsx:53-75`).
   - Google Native Sign-In (Android) + fallback web OAuth (`prompt=select_account`), xác minh email, quên/đặt lại mật khẩu, reauth OTP nonce.
   - Giới hạn 1 thiết bị hoạt động (`409 device_transfer_required` + OTP chuyển thiết bị).
   - Xóa tài khoản chuẩn GDPR/Google Play (`DELETE /api/v1/account` + web form `docs/legal/delete-account.html`).
2. **Batch AI Food Scanner (1–5 ảnh)**
   - `POST /api/v1/ai-scan/batch` + `confirm` với PostgreSQL advisory-lock đặt chỗ/hoàn trả quota nguyên tử (atomic quota reservation/refund).
   - Carousel xử lý lỗi một phần (partial-failure) và điểm chuyển cảnh quảng cáo interstitial tự nhiên.
3. **Food Diary & CSDL món ăn Việt Nam**
   - Tổng hợp theo ngày (`GET /food-logs/daily`), chỉ báo lịch có log (`GET /food-logs/dates-with-logs`), tìm kiếm liên bảng `foods` + `food_database_vn`, tạo món thủ công, xóa log, panel vi chất (Premium).
4. **AI Recipe Studio đầy đủ**
   - CRUD, ghim/yêu thích, bộ sưu tập thư viện cục bộ, sinh công thức từ URL (gồm fallback YouTube thumbnail + Vision), sinh từ ảnh/OCR, sinh từ tên món, tối ưu theo mục tiêu dinh dưỡng, song ngữ `vi`/`en`, và ghi công thức vào nhật ký.
5. **Cá nhân hóa, Activity MET & Weight Goals**
   - Tính BMR/TDEE, chọn thói quen vận động, lá chắn an toàn cấm giảm cân dưới 18 tuổi (`422 UNDER_18_WEIGHT_LOSS`), quản lý mục tiêu cân nặng đang chạy + lịch sử + kiểm tra deadline.
6. **AI Nutrition Coach V2 (Premium)**
   - `POST /api/v1/nutrition/coach/chat` có tool calling, bộ lọc an toàn y tế & cảnh báo disclaimer, Redis idempotency + rate limiting, gợi ý bữa tiếp theo.
7. **Monetization & Tuân thủ Quảng cáo**
   - Đồng bộ quyền RevenueCat do server quyết định (`POST /payments/sync`, retry `[0, 2s, 8s, 30s]`, hàng đợi identity tuần tự trong `mobile/services/revenueCatService.ts:35-42`, fail-closed repurchase guard).
   - AdMob + UMP consent kèm cấu hình loại trừ dữ liệu sức khỏe (`SAFE_AD_REQUEST_CONFIG`) và chống gian lận 3 lượt scan miễn phí qua backend (`ad_free_scans_used`).

---

## 4. Vấn đề kỹ thuật & Nợ kỹ thuật (Technical Debt)

### 4.1 Nợ kỹ thuật phía Mobile
1. **God-Files cực lớn (51.8% mã nguồn nằm trong `mobile/app/`)**:
   - `recipes.tsx`: **2,618 dòng**
   - `profile.tsx`: **2,022 dòng**
   - `diary.tsx`: **1,774 dòng**
   - `paywall.tsx`: **1,582 dòng**
   - `onboarding.tsx`: **1,406 dòng**
   - `authStore.ts`: **1,252 dòng**
   - `subscriptionStore.ts`: **997 dòng**
2. **Bare workflow dễ vỡ & Nợ native iOS/Android**:
   - Commit cứng `mobile/android/` (44 file) và thư mục chết `mobile/android-backup/` (37 file) khiến EAS không thể chạy `expo prebuild` (CNG).
   - `AndroidManifest.xml` vẫn chứa **Google Test AdMob App ID** (`ca-app-pub-3940256099942544~3347511713`).
   - Thiếu hoàn toàn `mobile/ios/`, thiếu `iosAppId` trong `app.json`, Google Native Sign-In bỏ qua iOS (`google-signin.ts:137`), và **thiếu Sign in with Apple** (chắc chắn bị App Store từ chối theo Guideline 4.8 vì app có Google Sign-In).
   - `react-native-google-mobile-ads@17.0.0` phải vá Kotlin null-safety thủ công bằng `patch-package` (`mobile/patches/react-native-google-mobile-ads+17.0.0.patch`).
3. **Ghép chặt theme vào `PlatformColor` Android XML**:
   - `mobile/constants/theme.ts:9-59` trói 18 token vào `values/colors.xml` và `values-night/colors.xml` (`versionCode >= 2`), buộc rebuild native mỗi khi đổi bảng màu và khó chuyển theme động.
4. **Thư viện cài thừa (Unused Dependencies)**:
   - `git grep` toàn bộ `mobile/` cho thấy **0 import trực tiếp** với: `react-native-reanimated`, `react-native-worklets`, `@opentelemetry/api`, `react-native-purchases-ui`, `expo-auth-session` (riêng `react-native-gesture-handler` có 0 import trực tiếp nhưng là peer dependency của `expo-router`).
5. **Thiếu chiều sâu Motion, Camera trực tiếp & Offline/Telemetry**:
   - Chưa có live viewfinder (`expo-camera`), chưa có biểu đồ tương tác (Skia/`fl_chart`), chưa có Sentry/crash monitoring, chưa có cơ sở dữ liệu cục bộ/hàng đợi offline.
6. **Vi phạm i18n, trùng lặp code & lỗi mạng N+1**:
   - `mobile/app/(tabs)/scan.tsx:51-88` bypass `i18next` bằng hàm `textFor(language, vi, en)`.
   - `mobile/lib/api.ts:114-116` hardcode thông báo lỗi mạng tiếng Việt.
   - `mobile/stores/foodStore.ts:83-120` sao chép hàm `getAssetMimeType` / `appendImageFile` từ `api.ts`.
   - `mobile/components/profile/NutritionHeatmap.tsx:67-73` bắn **tối đa 7 request song song `GET /food-logs/daily` (N+1)** mỗi lần focus Profile.
7. **Rác workspace & Rủi ro bảo mật nghiêm trọng**:
   - Legacy Supabase `service_role` JWT còn nằm trong git history (`RISK-2026-035`, trạng thái `BLOCKED`).
   - File keystore `mupy-upload.jks` nằm ngay tại thư mục gốc repo (dù đã gitignore vẫn rủi ro).
   - File crash dump JVM (`hs_err_pid24572.log`, `replay_pid24572.log` 2.6 MB) và script báo cáo thực tập nằm ở root.

### 4.2 Sáu (6) khoảng trống & lỗi hợp đồng Backend tác động trực tiếp đến Mupy v2 (Greenhouse)
1. **Thiếu API sửa Food Log (`PATCH/PUT`)**: `backend/app/api/v1/food_logs.py:219-315` chỉ có `POST`, `POST /from-recipe`, và `DELETE /{log_id}` — không hỗ trợ chỉnh sửa món ăn/khẩu phần đã lưu.
2. **Bug ghi nhận macro = 0 khi log từ Recipe**: `backend/app/api/v1/food_logs.py:278-282` tính `calories_total = recipe.kcal * multiplier` nhưng gán cứng `protein_total_g=0.0`, `carbs_total_g=0.0`, `fat_total_g=0.0`, `fiber_total_g=None`, làm sai lệch vòng tròn/biểu đồ macro hằng ngày.
3. **Thiếu API xu hướng nhiều ngày (Multi-day Macro Trends)**: `backend/app/api/v1/nutrition.py:186-213` (`/weekly-report`) chỉ trả trung bình tuần vô hướng, còn `/food-logs/dates-with-logs` chỉ trả calories → khiến mobile phải gọi N+1.
4. **100% `/api/v1/nutrition/*` bị khóa sau Premium**: Mọi endpoint trong `backend/app/api/v1/nutrition.py:48-234` đều yêu cầu `Depends(get_premium_user)`, không có bản tóm tắt 7 ngày miễn phí cho Free tier.
5. **Lịch sử chat AI Coach không lưu lâu dài**: Backend chỉ giữ hội thoại trong Redis với `AI_COACH_CONVERSATION_TTL_SECONDS = 3600` (1 giờ) (`backend/app/services/coach_state_service.py:84-93`, `backend/app/core/config.py:37`); mobile chỉ giữ `.slice(-5)` (`mobile/app/nutrition-insights.tsx:80`).
6. **Thiếu bảng domain mới & Hardcode múi giờ `UTC+7`**:
   - 0 bảng/endpoint cho **Water Tracking**, **Virtual Garden**, **Streaks** (đã hoãn trong `wiki/01_PROJECT/RELEASE_STATUS.md:173`), **Achievements**, và **Push Notification tokens**.
   - `APP_TIMEZONE = timezone(timedelta(hours=7))` / `Asia/Ho_Chi_Minh` đang hardcode trong `food_logs.py:24` & dòng 185, `nutrition_service.py`, và `ads-policy.ts`.

---

## 5. Đề xuất sơ bộ & Chuyển tiếp Phase 1

- Xem phân tích khách quan 10 tiêu chí và so sánh Option 1 (Expo SDK 58 + CNG — khuyến nghị chính), Option 2 (Flutter 3.50.4 + Dart — rewrite song song), Option 3 (KMP/CMP — loại) tại [TECHNOLOGY_COMPARISON.md](TECHNOLOGY_COMPARISON.md).
- Xem kiến trúc Feature-First đầy đủ cho cả Option 1 & Option 2, Design System Greenhouse (giữ thương hiệu Mupy) và đặc tả Backend additive tại [ARCHITECTURE_PROPOSAL.md](ARCHITECTURE_PROPOSAL.md).
- Xem lộ trình triển khai & cắt chuyển an toàn tại [MIGRATION_ROADMAP.md](MIGRATION_ROADMAP.md).
- Xem ma trận rủi ro & danh mục mục chưa thể kiểm chứng từ repo cục bộ tại [RISK_ASSESSMENT.md](RISK_ASSESSMENT.md).
