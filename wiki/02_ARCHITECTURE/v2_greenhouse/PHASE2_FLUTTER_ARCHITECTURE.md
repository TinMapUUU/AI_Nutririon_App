# PHASE 2 — FLUTTER ARCHITECTURE BLUEPRINT (`mobile_flutter/`)

> **Ngày thiết kế:** 2026-12-27  
> **Nhánh Git:** `develop-v2`  
> **Quyết định nền tảng (`DEC-2026-004`):** `Flutter 3.50.4` / `Dart 3.14.4` triển khai song song tại `mobile_flutter/` (**đóng băng `mobile/` làm tham chiếu**).  
> **Định danh Store & Thương hiệu:** Giữ nguyên **`Mupy`** (`com.ainutrition.app`, `ainutrition://`, RevenueCat `mupy_premium:monthly` / `mupy_premium:annual` / **`mupy_premium_lifetime`**). `Greenhouse` chỉ là codename & Design System / Virtual Garden.  
> **Nguyên tắc tài liệu:** 100% hợp đồng API, key lưu trữ, error code và hành vi native trong tài liệu này được trích xuất trực tiếp từ `mobile/` và `backend/` hiện hành (không suy đoán). Chưa khởi tạo `mobile_flutter/` cho đến Phase 3.

---

## 1. Ma trận `pubspec.yaml` đã kiểm chứng (12/2026)

| Nhóm | Package | Ràng buộc phiên bản | Vai trò & Lưu ý tương thích |
|---|---|---|---|
| **State & DI** | `flutter_riverpod` | `^3.0.0` | Riverpod 3.x: unified `Ref`, retry tích hợp, tách repository sạch |
| **State Codegen** | `riverpod_annotation` | *(resolve via `flutter pub add`)* | Kết hợp `riverpod_generator` |
| **Routing** | `go_router` | `^18.2.1` | `StatefulShellRoute.indexedStack` cho 5 tab + typed routes (`go_router_builder`) |
| **Networking** | `dio` | `^5.9.2` | Interceptors JWT/Device/Locale/Timezone, `CancelToken`, multipart upload |
| **Data Models** | `freezed_annotation` | `^4.0.1` | Freezed 4.x immutable DTOs + `json_annotation` |
| **Local DB** | `drift` + `drift_flutter` | `^2.35.4` | **Thay thế hoàn toàn `Isar` (đã ngừng bảo trì)**; hỗ trợ SQLite FTS5 & stream |
| **Secure Storage** | `flutter_secure_storage` | `^9.2.4` | Token, `X-Device-ID`, flags per-user *(bản `^10.0.0` đã có; kiểm chứng migration Android/iOS ở Phase 3)* |
| **Image & Cache** | `cached_network_image` | `^4.1.2` | Cache disk/memory ảnh món ăn & công thức |
| **Camera & Media** | `camera` | `^0.11.3+1` | Live viewfinder (mặc định CameraX trên Android) |
| **Gallery** | `image_picker` | `^1.1.2` | Chọn 1–5 ảnh từ thư viện |
| **Barcode** | `mobile_scanner` | *(resolve via `flutter pub add`)* | Quét mã vạch gọi `GET /api/v1/foods/barcode/{barcode}` |
| **Animation (5A)** | `rive` | `^0.15.0` | Kèm `rive_native` `0.2.0` trên Impeller cho Virtual Garden, Mascot, Thành tựu |
| **Charts** | `fl_chart` | `^1.3.2` | Biểu đồ D/W/M tương tác (Calories, Macros, Water, Weight Trend) |
| **3D (5B — Tùy chọn)** | `thermion_flutter` | *(CHƯA thêm ở Phase 3)* | Native Google Filament C++ PBR; **chỉ thêm ở Phase 5B khi có model `.glb`** |
| **Auth** | `supabase_flutter` | `^2.18.0` | Supabase Auth (chưa dùng bản `3.0.0-dev`) |
| **Google Sign-In** | `google_sign_in` | `^7.2.0` | Native Android + iOS (`google_sign_in_android`, `google_sign_in_ios`) |
| **Apple Sign-In** | `sign_in_with_apple` | `^8.2.0` | **Bắt buộc App Store Guideline 4.8** vì app có Google Sign-In |
| **Subscription** | `purchases_flutter` | `^12.6.1` | RevenueCat Flutter SDK |
| **Ads & UMP** | `google_mobile_ads` | `^9.3.0` | AdMob + UMP consent (`AdRequest(nonPersonalizedAds: true)`) |
| **Monitoring** | `sentry_flutter` | `^10.8.0` | Crash/error monitoring (bắt buộc scrub PII/token/health data) |
| **Localization** | `flutter_localizations` + `intl` | SDK / matched | ARB song ngữ `vi` (mặc định) & `en` |
| **Dev Dependencies** | `build_runner`, `freezed: ^4.0.1`, `json_serializable`, `drift_dev: ^2.35.4`, `riverpod_generator`, `go_router_builder`, `mocktail`, `flutter_lints` | *(khóa bằng `flutter pub add`)* | Đảm bảo tương thích tuyệt đối Dart `3.14.4` / Flutter `3.50.4` |

> **Cấm sử dụng:** Không thêm `isar` / `isar_flutter_libs`, không nhúng `webview_flutter` + Three.js vào UI cốt lõi, không thêm `flutter_scene` khi còn trên kênh `main`.

---

## 2. Flavors & Bảo vệ cấu hình môi trường (`--dart-define-from-file`)

Tạo 3 flavor riêng (`dev`, `preview`, `production`) dùng `--dart-define-from-file=env/<flavor>.json` (gitignored, có `env/example.json` commit mẫu — **không đặt `service_role` hay private key vào client**).

| Biến `--dart-define` | Tương ứng cũ (`mobile/`) | Quy tắc an toàn |
|---|---|---|
| `APP_ENV` | `__DEV__` | `"dev" \| "preview" \| "production"` |
| `API_URL_PUBLIC` | `EXPO_PUBLIC_API_URL_PUBLIC` | Cao nhất; khi `APP_ENV != "dev"` **bắt buộc `https://`**, cấm loopback (`localhost`, `127.0.0.1`, `0.0.0.0`, `::1`) và IPv4 private (`10.x`, `172.16-31.x`, `192.168.x`) |
| `API_URL_NATIVE` | `EXPO_PUBLIC_API_URL_NATIVE` | Fallback Android emulator dev: `http://10.0.2.2:8000/api/v1` |
| `SUPABASE_URL` / `SUPABASE_ANON_KEY` | `EXPO_PUBLIC_SUPABASE_*` | Chỉ dùng publishable/anon key; fail build check nếu chứa `service_role` |
| `GOOGLE_WEB_CLIENT_ID` | `EXPO_PUBLIC_GOOGLE_WEB_CLIENT_ID` | Dùng cho native Google Sign-In lấy `idToken` |
| `REVENUECAT_ANDROID_API_KEY` / `IOS_API_KEY` / `TEST_API_KEY` | `EXPO_PUBLIC_REVENUECAT_*_API_KEY` | Test key chỉ dùng trong `dev` |
| `REVENUECAT_ENTITLEMENT_ID` | `EXPO_PUBLIC_REVENUECAT_ENTITLEMENT_ID` | Mặc định `"premium"` |
| `REVENUECAT_MONTHLY_ALIASES` / `ANNUAL_ALIASES` / `LIFETIME_ALIASES` | `EXPO_PUBLIC_REVENUECAT_*_PRODUCT_ALIASES` | Mặc định: `mupy_premium:monthly`, `mupy_premium:annual`, **`mupy_premium_lifetime`** |
| `ADS_ENABLED` | `EXPO_PUBLIC_ADS_ENABLED` | Fail-closed: khác `"true"` ⇒ tắt SDK/UMP/ads |
| `ADMOB_BANNER_ID` / `ADMOB_INTERSTITIAL_ID` | `EXPO_PUBLIC_ADMOB_*` | Dev fallback test ID; **production rỗng ⇒ trả `null` (fail-closed)** |
| `ENABLE_IN_APP_UPDATE_CHECK` | `EXPO_PUBLIC_ENABLE_IN_APP_UPDATE_CHECK` | Fail-open nếu `"false"` |
| `ENABLE_3D_VIEWER` | *(mới — Phase 5B)* | Mặc định `"false"` cho tới khi có asset `.glb` |
| `SENTRY_DSN` | *(mới)* | Tắt ở `dev` nếu rỗng |
| `TERMS_OF_USE_URL` / `PRIVACY_POLICY_URL` | `EXPO_PUBLIC_*_URL` | `https://tinmapuuu.github.io/ai-nutrition-legal/...` |

- **Deep-link guard (`ainutrition://`)**: Trong release (`APP_ENV != "dev"`), `validateAuthRedirectUrl` từ chối mọi redirect không dùng đúng scheme `ainutrition`.
- **Script kiểm tra CI**: Viết `mobile_flutter/tool/check_env_config.dart` tương đương `mobile/scripts/check-eas-env.mjs` để chặn lộ `service_role`, `client_secret`, `PRIVATE KEY` và thiếu alias.

---

## 3. Greenhouse Design System (WCAG 2.1 Đã Kiểm Chứng)

### 3.1 Cách ly khỏi biến động Flutter 3.50 (`material_ui` / `cupertino_ui`)
Flutter `3.50.4` đã bắt đầu tách `material` và `cupertino` thành package rời. Do đó toàn bộ Design System của **Mupy v2** được đặt trong `lib/core/theme/` thông qua **4 `ThemeExtension` độc lập** (`GreenhouseColors`, `GreenhouseTypography`, `GreenhouseSpacing`, `GreenhouseMotion`) và chỉ dùng các primitive lõi qua wrapper `lib/shared/widgets/` (hạn chế phụ thuộc trực tiếp `Material` defaults trong màn feature).

### 3.2 Bảng Color Tokens & Tỷ lệ tương phản WCAG 2.1 (đã đo bằng script Python)

| Token | Light Mode | Dark Mode | Tỷ lệ tương phản đã đo (WCAG AA ≥ 4.5:1) |
|---|---|---|---|
| `background` | `#F5F8F5` | `#14231B` | Nền chính dịu mắt |
| `surfaceCard` | `#FFFFFF` | `#1C2F25` | Tách lớp rõ với `background` |
| `surfaceElevated` | `#ECF2EC` | `#243B2F` | Input, chip inactive, skeleton base |
| `brandPrimary` | `#1C6B42` | `#86D3A0` | Light: trên `#FFFFFF` = **`6.50:1`**, trên `#F5F8F5` = **`6.07:1`** · Dark: trên `#14231B` = **`9.21:1`**, trên `#1C2F25` = **`7.98:1`** |
| `onBrandPrimary` | `#FFFFFF` | `#14231B` | Light: `#FFFFFF` trên `#1C6B42` = **`6.50:1`** · Dark: `#14231B` trên `#86D3A0` = **`9.21:1`** *(hoặc `#122018` = **`9.51:1`**)* |
| `brandAccent` | `#86D3A0` | `#86D3A0` | **CẤM dùng chữ `#FFFFFF` trên `#86D3A0` (`1.77:1` — FAIL)**; luôn dùng `#122018` (`9.51:1`) hoặc `#14231B` (`9.21:1`) |
| `textPrimary` | `#122018` | `#EEF5F0` | Light trên `#F5F8F5` = **`15.76:1`** · Dark trên `#14231B` = **`14.74:1`**, trên `#1C2F25` = **`12.78:1`** |
| `textSecondary` | `#4E6357` | `#A4B8AC` | Light trên `#F5F8F5` = **`6.05:1`**, trên `#FFFFFF` = **`6.47:1`** · Dark trên `#14231B` = **`7.80:1`**, trên `#1C2F25` = **`6.76:1`** |
| `borderSubtle` | `#DCE5DD` | `#2A4235` | Viền mảnh `1px` cho card/divider |
| `error` | `#C84032` | `#F07C70` | Light trên `#FFFFFF` = **`4.96:1`** · Dark trên `#1C2F25` = **`5.28:1`** |
| `warning` | `#9E6700` | `#F2C15A` | Dùng cho cảnh báo y tế & hạn chế tuổi `<18` |
| `macroProtein` / `Carbs` / `Fat` / `Water` | Chọn cặp ≥ `4.5:1` khi render text nhãn ở Phase 3 | Biến thể sáng dịu trên `#1C2F25` | Không dùng 1 màu xanh lá duy nhất cho cả 4 chỉ số |

### 3.3 Typography, Spacing, Motion & Insets
- **Typography**: Mọi số calories, gram macro, ml nước, thời gian bắt buộc bật `FontFeature.tabularFigures()` để không rung lắc layout khi số thay đổi động. Giới hạn `TextScaler` hợp lý trên nút/tab hẹp để tránh vỡ layout.
- **Spacing & Radius**: Lưới `4dp` (`4, 8, 12, 16, 20, 24, 32`); radius (`8, 12, 16, 24, 999`).
- **Reduced Motion**: Tạo helper `context.shouldReduceMotion` đọc `MediaQuery.disableAnimationsOf(context)`; khi bật ⇒ tắt animation Rive chuyển động liên tục, chuyển skeleton/tab/sheet sang crossfade tối giản.
- **Edge-to-Edge Safe Insets (`SafeScreen` & Bottom Bar)**: Học trực tiếp từ `BUG-2026-058` & `BUG-2026-059` — Bottom Tab Bar và FAB/Modal bottom sheet luôn cộng động `MediaQuery.viewPaddingOf(context).bottom` và xử lý bàn phím qua `viewInsetsOf(context).bottom` (không hardcode chiều cao cố định đè 3 nút điều hướng Android).

---

## 4. Cấu trúc thư mục Feature-First (`mobile_flutter/`)

```text
mobile_flutter/
├── pubspec.yaml
├── analysis_options.yaml          # strict-casts, strict-inference, strict-raw-types
├── env/example.json               # Mẫu --dart-define-from-file (không chứa secret thật)
├── tool/
│   ├── check_env_config.dart      # Tương đương check-eas-env.mjs
│   └── check_quota_sync.dart      # Đối chiếu policy_version & limits với backend
├── lib/
│   ├── main.dart                  # Bootstrap Sentry, Supabase, Drift, ProviderScope
│   ├── app.dart                   # MaterialApp.router (hoặc core Widgets shell) + Theme + l10n + DeepLink listener
│   ├── core/
│   │   ├── config/                # app_env.dart, api_url_resolver.dart, quota_policy.dart
│   │   ├── theme/                 # greenhouse_colors.dart, typography.dart, spacing.dart, motion.dart, app_theme.dart
│   │   ├── router/                # app_router.dart, route_paths.dart, auth_redirect.dart
│   │   ├── network/               # dio_client.dart, auth_interceptor.dart, device_interceptor.dart, api_error.dart, retry_policy.dart
│   │   ├── storage/               # secure_store.dart, app_database.dart (Drift), tables/*.dart
│   │   ├── errors/                # app_failure.dart, error_mapper.dart
│   │   ├── l10n/                  # app_vi.arb, app_en.arb, remote_translation_overlay.dart
│   │   └── telemetry/             # sentry_config.dart (PII scrubber)
│   ├── shared/
│   │   ├── widgets/               # safe_screen.dart, greenhouse_button.dart, greenhouse_card.dart, bottom_sheet.dart, skeleton.dart, empty_state.dart, error_state.dart, ad_banner.dart
│   │   ├── motion/                # reduced_motion.dart, animated_ring.dart
│   │   └── utils/                 # semver.dart, date_tz.dart, nutrition_formatters.dart
│   ├── services/                  # revenuecat_service.dart, ads_service.dart, ads_policy.dart, ads_interstitial_session.dart, google_auth_service.dart, apple_auth_service.dart, app_update_service.dart
│   └── features/                  # Mỗi feature gồm: data/ (dto, repository), domain/ (entities, policies), presentation/ (providers, screens, widgets)
│       ├── auth/                  # Supabase + Google + Apple + 1-device transfer + deep-link callbacks
│       ├── onboarding/            # Step wizard + BMR/TDEE + underage <18 guard
│       ├── dashboard/             # Calories ring, macros, water quick-add, meal summary, garden preview, recipes CTA
│       ├── food_scanner/          # Live camera + batch 1-5 images + barcode + confirm + honesty badge
│       ├── food_diary/            # Meals, PATCH edit, delete, search foods/VN DB, manual entry, offline queue
│       ├── recipes/               # Toàn bộ Recipe Studio (URL/YouTube/OCR/name/optimize/localize/library/pin)
│       ├── nutrition_insights/    # fl_chart D/W/M (Free 7-day / Premium 30-day) + micronutrients
│       ├── ai_coach/              # Coach V2 chat + request_id idempotency + persistent history + medical disclaimer
│       ├── virtual_garden/        # Rive state machines (Phase 5A) + streaks + achievements (+ optional 3D Phase 5B)
│       ├── profile/               # Weight goal/chart, activity habits, locale/theme, privacy, account deletion
│       └── subscription/          # RevenueCat fail-closed sync, repurchase guard, paywall, quota banner
├── assets/
│   ├── fonts/
│   ├── icons/
│   ├── images/
│   ├── rive/                      # Phase 5A: garden_scene.riv, mupy_mascot.riv, achievement_badge.riv
│   └── models_3d/                 # Phase 5B tùy chọn (.glb <15k tris)
├── test/                          # Mirror đủ 23 bộ test mobile/tests/ + contract tests + widget/golden tests
└── integration_test/              # E2E critical flows trên thiết bị thật
```

---

## 5. `GoRouter` (`^18.2.1`) Route Tree & 8-Step Redirect State Machine

### 5.1 Cây điều hướng
- **Auth & Public Routes**: `/login`, `/register`, `/verify-email`, `/forgot-password`, `/reset-password`, `/transfer-device?email=<encoded>`, `/auth/callback`, `/onboarding`.
- **Main Shell (`StatefulShellRoute.indexedStack` — 5 Tab đã chốt)**:
  0. `/home` — Dashboard
  1. `/diary` — Food Diary (+ entry nổi bật sang `/recipes`)
  2. `/scan` — AI Food Scanner (nút trung tâm nổi bật; live camera)
  3. `/garden` — Virtual Garden (Rive Phase 5A)
  4. `/profile` — Profile & Goals
- **Modal / Stack Routes** (dùng `rootNavigatorKey` để che bottom tab bar):
  - `/recipes`, `/recipes/create`, `/recipes/:id`
  - `/nutrition-insights` (Free 7 ngày / Premium 30 ngày + vi chất)
  - `/ai-coach` (Premium + lịch sử hội thoại bền vững)
  - `/paywall` (modal fullscreen)
  - `/settings`, `/preferences`, `/change-password`
  - `/food-3d-viewer` *(Phase 5B tùy chọn — guarded bởi `ENABLE_3D_VIEWER`)*

### 5.2 Máy trạng thái Redirect (bảo toàn 100% thứ tự ưu tiên từ `mobile/app/_layout.tsx`)
```mermaid
flowchart TD
  S0{"initialized & i18nReady & themeReady?"} -- "Không" --> Splash["Giữ Splash"]
  S0 -- "Có" --> S1{"!auth.loading?"}
  S1 -- "Không" --> Hold1["Chờ (không redirect)"]
  S1 -- "Có" --> S2{"session == null?"}
  S2 -- "Có" --> S2a{"Đang ở public auth route?"}
  S2a -- "Không" --> ToLogin["go('/login')"]
  S2a -- "Có" --> StayPub["Giữ nguyên"]
  S2 -- "Không" --> S3{"Đang ở /reset-password?"}
  S3 -- "Có" --> StayRec["GIỮ NGUYÊN (PASSWORD_RECOVERY session)"]
  S3 -- "Không" --> S4{"backendUser == null && syncError == device_transfer_required?"}
  S4 -- "Có" --> ToTransfer["go('/transfer-device?email=...')"]
  S4 -- "Không" --> S5{"backendUser == null?"}
  S5 -- "Có" --> Hold2["Chờ backend sync"]
  S5 -- "Không" --> S6{"!isOnboarded?"}
  S6 -- "Có" --> ToOnb["go('/onboarding') nếu chưa ở đó"]
  S6 -- "Không" --> S7{"Đang ở auth route?"}
  S7 -- "Có" --> ToHome["go('/home')"]
  S7 -- "Không" --> Allow["Cho phép truy cập"]
```
*Quy tắc `isOnboarded`:* `true` khi đủ cả 5 trường `height_cm`, `weight_kg`, `goal`, `activity_level`, `daily_calorie_goal` (và giữ `false` tạm trong bước màn hình tổng kết sau `POST /auth/onboarding` cho đến khi người dùng bấm hoàn tất).

---

## 6. Giao tiếp mạng (`Dio ^5.9.2`) & Quản lý lỗi (`Riverpod ^3.0.0`)

### 6.1 Headers, Timeouts & Multipart
- **Headers tự động gắn qua Interceptor**:
  - `Accept: application/json`
  - `Accept-Language: vi | en` *(cập nhật ngay khi đổi ngôn ngữ; `getRecipes` hỗ trợ override locale)*
  - `X-Device-ID`: đọc từ `flutter_secure_storage` (`nutrition.device.id.v1`, sinh 1 lần dạng `<base36_ts>-<random>`)
  - `X-Device-Label`: `"iOS device"` | `"Android device"`
  - `X-Timezone`: IANA timezone của thiết bị (vd `"Asia/Ho_Chi_Minh"`) — hỗ trợ Phase 2 Backend #6
  - `Authorization: Bearer <access_token>`: gọi refresh chủ động trước request nếu `session.expiresAt <= nowSeconds + 60`
- **Timeouts**:
  - Mặc định: `connectTimeout = 30s`, `receiveTimeout = 30s`, `sendTimeout = 30s`
  - `POST /auth/sync`: `15s`
  - `POST /ai-scan/batch`: `90s` (gửi kèm `onSendProgress` để hiển thị % upload thật)
- **Multipart field names (khớp backend 100%)**:
  - `POST /ai-scan/`: field `"file"`, filename `meal.<ext>`, field `"locale"`
  - `POST /ai-scan/batch`: lặp field `"files"`, filename `meal.<ext>`, field `"locale"`
  - `POST /recipes/generate-from-image`, `POST /recipes/identify-dish`: field `"file"`, filename `recipe.<ext>`, field `"locale"`
  - MIME fallback theo đuôi: `png → image/png`, `webp → image/webp`, `heic → image/heic`, mặc định `image/jpeg`.

### 6.2 Chính sách Retry & Chống Race Condition
- **`POST /auth/sync`**: `maxAttempts = 3`, delay `[500ms, 1500ms]`. Chỉ retry lỗi `network | timeout | 5xx`. Không retry `401/403/4xx` (trừ duy nhất 1 lần refresh Supabase session khi gặp `401`; nếu vẫn `401` khi boot/auth event ⇒ xóa phiên local & dữ liệu user).
- **`POST /payments/sync`**: Lịch offset tích lũy `[0, 2s, 8s, 30s]` (`max(0, target - elapsed)`), có generation token hủy toàn bộ callback cũ khi đổi user hoặc `resetSubscription()`.
- **Race guard bằng `CancelToken` + counter tăng dần**: Áp dụng cho `food_diary` (`fetchDailySummary`, `fetchDatesWithLogs`), `recipes`, `usage`, `nutrition_insights`, `subscription`.
- **Không hardcode thông báo lỗi tiếng Việt ở layer network** (khắc phục nợ kỹ thuật của `mobile/lib/api.ts:114-116`): Dio interceptor chỉ trả `AppFailure` có cấu trúc, UI dịch qua ARB (`app_vi.arb` / `app_en.arb`).

### 6.3 Bảng ánh xạ mã lỗi Backend bắt buộc xử lý
| HTTP / Code | Nguồn | Hành vi client Flutter |
|---|---|---|
| `401` `authentication_failed` | Mọi endpoint bảo vệ | Refresh 1 lần; thất bại ⇒ logout sạch |
| `403` `premium_required` | `/nutrition/*` (30 ngày / vi chất / coach), `/recipes/optimize` | Mở sheet upsell Paywall |
| `409` `device_transfer_required` | `get_current_user`, `POST /auth/sync` | Chuyển `/transfer-device?email=...` (lưu `challenge_id` nếu có) |
| `409` `coach_request_in_progress` | `POST /nutrition/coach/chat` | Đọc `Retry-After`, khóa gửi trùng trên cùng `request_id` |
| `422` `UNDER_18_WEIGHT_LOSS` *(hoặc string `422` ở `/auth/onboarding`)* | Weight goal / Onboarding | Kiểm tra cả structured code **và** fallback `age < 18 && goal == lose_weight && status == 422` |
| `429` `ai_quota_exhausted` *(CHÚ Ý: không phải `QUOTA_EXHAUSTED`)* | AI Scan / Recipe AI | Parse `{feature, plan, limit, used, remaining, reset_at}`, hiện modal quota + CTA Premium |
| `429` `rate_limit_exceeded` | 6 AI routes / Delete request | Hiển thị đếm ngược `retry_after_seconds` |
| `503` RevenueCat / Usage / Rate-limit | `/payments/sync`, `/usage/summary`, AI routes | **Fail-closed**: không mở khóa Premium, không cho mua trùng, không bỏ qua limit |

---

## 7. Lưu trữ cục bộ (`Drift ^2.35.4` + `flutter_secure_storage`)

### 7.1 Schema Drift (không dùng Isar)
| Bảng | Mục đích & Khóa chống trùng |
|---|---|
| `cached_daily_summaries` | PK `(user_id, date_iso)`, payload JSON `DailySummary`, `fetched_at` (`60s` fresh window giống `DAILY_SUMMARY_STALE_MS = 60_000`) |
| `offline_food_log_queue` | PK `client_request_id` (UUID v4), `user_id`, `payload_json`, `op_type` (`create\|patch\|delete`), `target_log_id?`, `status` (`pending\|syncing\|failed`), `retry_count`, `created_at` |
| `offline_water_log_queue` | PK `client_request_id` (UUID v4), `user_id`, `amount_ml`, `logged_at`, `status`, `created_at` (khớp partial unique index backend) |
| `cached_food_search` | PK `(query_norm, lang)`, `results_json`, `cached_at` |
| `recipe_library_prefs` | PK `user_id`, `collections_json`, `updated_at` (tương đương `ai_nutrition.recipe_library.<userId>`) |
| `kv_meta` | Cache nhỏ không nhạy cảm (vd `last_trends_sync_at`, remote language pack version) |

*Chính sách sync offline:* Chỉ bật offline queue cho **Food Diary** & **Water Logs** (chống trùng bằng `client_request_id`). Các luồng AI Scan, Thanh toán, Coach và Auth **luôn yêu cầu online**.

### 7.2 Ánh xạ 8 SecureStorage Keys (giữ tương thích tên key)
| Key | Ý nghĩa | Xóa khi `signOut` / `deleteAccount`? |
|---|---|---|
| `nutrition.device.id.v1` | `X-Device-ID` cố định của thiết bị | **Không** (gắn thiết bị) |
| `ai_nutrition.language` | `"vi" \| "en"` | Không |
| `ai_nutrition.theme` | `"light" \| "dark"` | Không |
| `mupy_app_update_snoozed_until` | Timestamp ms snooze soft-update 24h | Không |
| `mupy_ad_interstitial_stats_<userId>` | JSON `{countToday, lastImpressionDate, localScanCount}` | **Có** (theo user) |
| `mupy_password_reminder_stats_<userId>` | JSON `{count, lastPromptAt}` | **Có** (theo user) |
| `ai_nutrition.recipe_library.<userId>` | Dữ liệu thư viện recipe user | **Có** (theo user) |
| Supabase Auth Session | JWT / refresh token (`supabase_flutter`) | **Có** (`supabase.auth.signOut()`) |

*(Lưu ý: `flutter_secure_storage` trên Android Keystore / iOS Keychain không bị giới hạn 2,048 byte của Expo SecureStore, nên app Flutter cài mới không cần chunking; nếu phát hành bản nâng cấp ghi đè trực tiếp trên user Mupy v1 Android/iOS thì sẽ kiểm tra migration đọc key cũ trước khi ghi mới ở Phase 5.)*

---

## 8. Hợp đồng hành vi các Native Services bắt buộc bảo toàn

1. **Auth, Google Sign-In (`^7.2.0`) & Sign in with Apple (`^8.2.0`)**
   - Native Google Sign-In chạy cho **cả Android & iOS** → `supabase.auth.signInWithIdToken`; fallback web OAuth gửi `prompt=select_account`, `redirectTo = ainutrition://auth/callback`, deduplicate PKCE theo tuple `[code, access_token, refresh_token, error, error_code]`.
   - **Sign in with Apple** (bắt buộc iOS Guideline 4.8): sinh raw nonce + SHA-256 hash → `supabase.auth.signInWithIdToken(provider: OAuthProvider.apple, ...)`; cập nhật quy trình xóa tài khoản gọi thu hồi Apple token khi cần.
   - Deep-link parser đọc cả `?query` và `#fragment` (`fragment` ghi đè `query`), xử lý `token_hash` / `code` / `access_token+refresh_token`, phân biệt đúng `acceptedTypes` (`recovery`, `signup|email|email_change`, `magiclink|email`), giữ **4 bộ đệm transient in-memory** không log/lưu disk.
   - Bỏ qua backend sync trong sự kiện `PASSWORD_RECOVERY` để không bị đá khỏi `/reset-password`.
2. **RevenueCat (`purchases_flutter ^12.6.1`)**
   - **Hàng đợi FIFO tuần tự (`Completer` chain)** bọc mọi thao tác SDK (`configure/logIn`, `getCustomerInfo`, `getAppUserID`, `getOfferings`, `purchasePackage`, `restorePurchases`, `logOut`).
   - Sau `logIn(appUserId)`, xác minh lại `getAppUserID() == appUserId` (fail-closed nếu lệch).
   - Product resolver: `premium_monthly` (`mupy_premium:monthly`), `premium_annual` (`mupy_premium:annual`), `premium_lifetime` (**`mupy_premium_lifetime`**) — **ambiguous alias ⇒ fail-closed trả `null`**.
   - Ưu tiên entitlement: `premium_lifetime > premium_annual > premium_monthly`.
   - Repurchase guard: `"active"` (đã sở hữu/khóa switch plan, mở Quản lý gói), `"unknown"` (chưa init/loading/error ⇒ khóa nút mua), `"eligible"` (gọi fresh `getCustomerInfo()` **trước khi** mở native purchase sheet).
   - Lỗi hiển thị UI luôn được mask thành thông điệp an toàn chung (`"Subscription service is temporarily unavailable. Please try again."` / bản dịch tiếng Việt tương ứng).
3. **AdMob (`google_mobile_ads ^9.3.0`) + UMP & Đồng bộ 3-Free-Scan**
   - Request config cứng: `AdRequest(nonPersonalizedAds: true)` — **tuyệt đối cấm truyền 21 khóa dữ liệu sức khỏe** (`weight`, `height`, `allergies`, `health_conditions`, `calories`, `macros`, `food_name`, `chat_messages`, `coach`, v.v.).
   - `evaluateAdsEnabled` fail-closed: chỉ `true` khi `ADS_ENABLED == "true" && initialized && !loading && error == null && !isPremium && !backendEntitled && !backendSyncPending`.
   - Interstitial: miễn 3 lần scan đầu (`effectiveScanCount = max(local, backendUsed, profile.ad_free_scans_used) > 3`), tối đa `3/ngày` theo lịch `UTC+7` *(hoặc timezone thiết bị sau Phase 2 Backend #6)*, timeout `5000ms` trước `onAdShowedFullScreenContent`, guard `AppLifecycleState` (background trước khi mở ⇒ resolve `false`), chỉ ghi impression tại `onAdShowedFullScreenContent`, preload sau `onAdDismissedFullScreenContent`.
   - Sau mỗi scan thành công: tính `nextLocal = max(max(local, profile.ad_free_scans_used) + 1, backendUsed)` → lưu local + `PUT /profiles/me { ad_free_scans_used: nextLocal }`.
4. **In-App Update Check**: `GET /app/version-check`, fail-open khi flag tắt hoặc lỗi mạng, `compareSemver` (`< min_version` ⇒ `force_update`, `< latest_version` ⇒ `soft_update` nếu hết snooze `24h`).
5. **Rive (`^0.15.0`) Phase 5A & Filament 3D (`thermion_flutter`) Phase 5B**:
   - Chỉ khởi tạo `RiveWidgetController` / state machine khi tab `/garden` đang hiển thị; dừng/giải phóng khi rời tab hoặc app background.
   - Đọc `context.shouldReduceMotion` → render khung tĩnh khi bật.
   - `thermion_flutter` chỉ nạp ở màn `/food-3d-viewer` (sau `ENABLE_3D_VIEWER == "true"`), `.glb` < `15k` tris, texture nén, giải phóng context ngay khi pop route, fallback ảnh 2D khi thiết bị RAM thấp.

---

## 9. Kế hoạch chuyển đổi Localization & 23 bộ Test Parity

### 9.1 Localization (`1,065` leaf keys × 2 ngôn ngữ `vi`/`en`)
Chuyển toàn bộ 8 namespace JSON từ `mobile/locales/{vi,en}/` sang ARB (`app_vi.arb`, `app_en.arb`, tiền tố theo namespace để tránh đụng tên) + script kiểm tra đủ **1,065 keys** mỗi ngôn ngữ:
- `auth` (`156`), `common` (`56`), `diary` (`175`), `errors` (`4`), `payments` (`100`), `profile` (`248`), `recipes` (`131`), `settings` (`195`).
- Giữ cơ chế `normalizeAuthLocale` (mọi chuỗi bắt đầu bằng `"vi"` → `"vi"`, còn lại → `"en"`), remote override từ `GET /languages/{locale}/translations`, và **không để lọt hardcode song ngữ kiểu `scan.tsx` cũ**.

### 9.2 Danh sách 23 bộ test + 2 script hợp đồng cần port sang `mobile_flutter/test/`
- **Core / Network / Config (5 bộ)**: `api-url` (6), `backend-sync` (3), `eas-env`→`env_config` (8), `release-safety` (11), `check-quota-sync` (script).
- **Auth & Security (6 bộ)**: `auth-flow` (14), `email-template-locale` (6), `email-verification` (9), `google-oauth` (10), `google-signin` (10) *(+ thêm `apple_signin_test.dart`)*, `password-recovery` (14), `password-reminder-and-phone` (15), `password-validation` (2).
- **Ads / Monetization / Update (3 bộ + 1 script)**: `ads` (30), `app-update` (15), `check-subscription-contract` (script → `subscription_contract_test.dart`).
- **Product / UX (7 bộ)**: `batch-scan-flow` (2), `coach-labels` (2), `home` (3), `profile-heatmap` (4), `recipe-library` (4), `recipe` (5), `responsive-layout` (6), `underage-goal` (10), `auth-screen-wrapper` (3).
- **Bổ sung mới cho Flutter v2**: `water_logs_offline_queue_test.dart`, `trends_chart_test.dart`, `garden_state_machine_test.dart`, `greenhouse_theme_contrast_test.dart`, widget/golden tests cho 5 tab chính và `integration_test/` trên thiết bị thật.
