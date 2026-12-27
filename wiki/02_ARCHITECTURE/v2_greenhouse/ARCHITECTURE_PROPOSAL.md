# ARCHITECTURE PROPOSAL — Mupy v2 (Codename: Greenhouse)

> **Ngày đề xuất:** 2026-12-26  
> **Định danh sản phẩm:** Giữ nguyên **`Mupy`** (`com.ainutrition.app`, `ainutrition://`, EAS `tinmapumaps-team`, RevenueCat `mupy_premium:monthly` / `mupy_premium:annual` / `mupy_premium_lifetime`).  
> **Định hướng thẩm mỹ:** **Greenhouse Design System** (Premium Minimalism + Interactive Motion + Virtual Garden qua Rive Phase 5A / tùy chọn Native Filament 3D Phase 5B).  
> **Phương án đã chốt (`DEC-2026-004`):** **Option 2 — Flutter 3.50.4 + Dart 3.14.4** triển khai song song tại `mobile_flutter/` (đóng băng `mobile/` làm bản tham chiếu); phần Option 1 bên dưới giữ lại để đối chiếu.

---

## 1. Sơ đồ kiến trúc tổng thể hệ thống

```mermaid
flowchart TD
  subgraph Client["Mupy Mobile Client (Option 1: Expo SDK 58 CNG / Option 2: Flutter 3.50)"]
    UI["Feature Screens + Greenhouse Design System"]
    State["State & Cache (TanStack Query + Zustand / Riverpod)"]
    LocalDB["Local Storage (expo-sqlite / Drift + SecureStore)"]
    Media["Rive (Phase 5A) + Skia/fl_chart + Optional Filament 3D (Phase 5B)"]
    SDKs["Native SDKs (Supabase, Google/Apple Sign-In, Camera, RevenueCat, AdMob+UMP, Sentry)"]
  end

  subgraph Backend["Existing FastAPI Backend (Additive v2 Enhancements)"]
    API["FastAPI REST API /api/v1"]
    AuthMW["JWT & 1-Device Session Guard"]
    AI["PyTorch Food Classifier + OpenAI Vision + Coach gpt-4o-mini"]
    DB["PostgreSQL (SQLAlchemy 2.0 + Alembic 001-021)"]
    Redis["Redis (Rate Limit, Idempotency, Coach Cache)"]
  end

  subgraph External["External Services"]
    Supa["Supabase Auth"]
    RC["RevenueCat + App Store / Play Billing"]
    Ads["Google AdMob + UMP"]
  end

  UI --> State
  UI --> Media
  State --> LocalDB
  State --> API
  SDKs --> Supa
  SDKs --> RC
  SDKs --> Ads
  API --> AuthMW
  AuthMW --> Supa
  API --> AI
  API --> DB
  API --> Redis
  RC -.->|"Webhook / Sync"| API
```

---

## 2. Greenhouse Design System (Thương hiệu Mupy v2)

### 2.1 Color Tokens (Bỏ ghép nối `PlatformColor` Android XML)
Chuyển toàn bộ bảng màu sang token thuần JS/TS (Option 1) hoặc `ThemeExtension` trên core `widgets` (Option 2) để đổi Light/Dark runtime tức thời, không cần rebuild native khi tinh chỉnh màu:

| Token | Light Mode | Dark Mode | Vai trò |
|---|---|---|---|
| `brand.primary` | `#1C6B42` | `#86D3A0` (hoặc `#2E9660` cho nền button đặc) | Màu thương hiệu chính, CTA chính, vòng calories trọng tâm |
| `brand.accent` | `#86D3A0` | `#86D3A0` | Điểm nhấn tiến độ, biểu đồ, hiệu ứng Garden (dùng có kiểm soát) |
| `surface.background` | `#F5F8F5` | `#14231B` | Nền chính dịu mắt, tránh trắng chói / đen gắt |
| `surface.card` | `#FFFFFF` | `#1C2F25` | Card nổi, Bottom Sheet, Modal *(tạo tương phản với `#14231B`)* |
| `surface.elevated` | `#ECF2EC` | `#243B2F` | Input field, chip inactive, skeleton base |
| `text.primary` | `#122018` | `#EEF5F0` | Tiêu đề, số liệu dinh dưỡng chính (WCAG AA+) |
| `text.secondary` | `#4E6357` | `#A4B8AC` | Nhãn phụ, mô tả thời gian, helper text |
| `border.subtle` | `#DCE5DD` | `#2A4235` | Viền mảnh card / divider |
| `semantic.protein` / `carbs` / `fat` / `water` | Chốt bộ pastel tương phản cao trong Phase 2 | Biến thể sáng dịu trên nền `#1C2F25` | Không dùng 1 màu xanh duy nhất cho mọi macro |
| `semantic.error` / `warning` / `success` | `#C84032` / `#9E6700` / `#1C6B42` | `#F07C70` / `#F2C15A` / `#86D3A0` | Trạng thái lỗi, cảnh báo y tế, hoàn thành |

*(Lưu ý: Bắt buộc kiểm tra tương phản WCAG ≥ 4.5:1 cho chữ nhỏ và ≥ 3:1 cho icon/chữ lớn trước khi đóng băng token ở Phase 2, kế thừa bài học accessibility của `DEC-2026-003`.)*

### 2.2 Quy chuẩn hệ thống thành phần
- **Typography Scale**: Thang rõ ràng cho Hero Calories (`tabular-nums`), Display, Heading, Body, Caption; không hardcode fontSize trong từng màn hình.
- **Spacing & Radius**: Hệ lưới `4dp` (`4 / 8 / 12 / 16 / 20 / 24 / 32`); bo góc thống nhất (`8 / 12 / 16 / 24 / pill`).
- **Elevation**: Shadow mềm cực nhẹ ở Light Mode, viền mảnh `1px` + sắc độ nền ở Dark Mode.
- **Motion & Reduced Motion**: Mọi chuyển cảnh, skeleton, haptic (`expo-haptics` / `HapticFeedback`) và Rive scene **bắt buộc đọc cờ Reduced Motion** của OS; khi bật, chuyển về crossfade/trạng thái tĩnh.
- **Shared States**: Component dùng chung cho `LoadingSkeleton`, `EmptyState`, `ErrorState` (có nút retry & error mapping song ngữ `vi`/`en`), `BottomSheet`, `Button` variants, `MetricCard`, `SafeScreen` (xử lý Android Edge-to-Edge 3-button insets `BUG-2026-058/059` từ gốc).

---

## 3. Kiến trúc điều hướng (5 Tab chính + Recipe Studio)

Theo quyết định sản phẩm đã chốt:

```mermaid
flowchart LR
  Root["Root Guard (Auth / Onboarding / 1-Device Transfer)"] --> Tabs["Bottom Tab Bar (Edge-to-Edge Safe Insets)"]
  Tabs --> T1["Home (Dashboard + Water + Garden Preview + Quick Recipes)"]
  Tabs --> T2["Diary (Meals + Edit/Delete + Barcode + Quick Recipes)"]
  Tabs --> T3["Scan (Elevated Center CTA: Live Camera + Gallery + Batch)"]
  Tabs --> T4["Garden (Rive Virtual Garden + Streaks + Achievements)"]
  Tabs --> T5["Profile (Goals + Weight Chart + Settings + Subscription)"]

  T1 --> Insights["Nutrition Insights (D/W/M Charts + AI Coach V2)"]
  T1 --> Recipes["Recipe Studio Stack (100% preserved from recipes.tsx)"]
  T2 --> Recipes
  T5 --> Paywall["Paywall (RevenueCat Fail-Closed)"]
  T5 --> Settings["Settings / Preferences / Change Password / Privacy"]
  T4 -.->|"Phase 5B Optional"| Viewer3D["3D Food Showcase (Native Filament Modal)"]
```

- **Giữ nguyên 100% tính năng Recipe Studio** (tạo từ URL/YouTube/OCR/tên món, tối ưu, ghim, bộ sưu tập, log vào nhật ký) nhưng giải phóng 1 slot tab cho **Virtual Garden** để định hình bản sắc Greenhouse.

---

## 4. Cấu trúc thư mục Feature-First Modular

### 4.1 Option 1 (Khuyến nghị chính) — `mobile/src/` + thin `mobile/app/` + Expo CNG
```text
mobile/
├── app.config.ts                # Thay app.json tĩnh (CNG); đọc env cho AdMob/Google iOS+Android, Apple Sign-In, Sentry
├── eas.json                     # Giữ tinmapumaps-team, mupy_premium_lifetime, preview/production envs
├── app/                         # CHỈ là route wrapper mỏng (không chứa business logic)
│   ├── _layout.tsx              # Providers: Theme, QueryClient, SafeArea(initialWindowMetrics), Auth/DeepLink Guard
│   ├── (auth)/                  # login, register, verify-email, forgot/reset, onboarding, transfer-device, auth/callback
│   ├── (tabs)/                  # _layout, index (Home), diary, scan, garden, profile
│   ├── recipes/                 # index, create, [id] (tách từ 2,618 dòng recipes.tsx)
│   ├── nutrition-insights.tsx   # Insights (D/W/M) + AI Coach V2 entry
│   ├── paywall.tsx
│   ├── settings.tsx
│   ├── preferences.tsx
│   ├── change-password.tsx
│   └── food-3d-viewer.tsx       # (Phase 5B tùy chọn — lazy-load native Filament)
├── src/
│   ├── core/
│   │   ├── config/              # Env validation, constants
│   │   ├── theme/               # Greenhouse Light/Dark tokens, typography, spacing, motion
│   │   ├── api/                 # Axios client, interceptors (JWT, deviceId, locale, timezone), upload helpers (xóa trùng lặp)
│   │   ├── query/               # TanStack Query client + query keys chuẩn
│   │   ├── storage/             # Chunked SecureStore + expo-sqlite offline draft/cache
│   │   ├── errors/              # Mapping lỗi API song ngữ (bỏ hardcode tiếng Việt ở api.ts)
│   │   ├── i18n/                # i18next setup (bắt buộc không bypass ở scan.tsx)
│   │   └── telemetry/           # Sentry initialization + scrubbing PII/tokens
│   ├── shared/
│   │   ├── components/          # Button, Card, Input, BottomSheet, MetricRing, Skeleton, Empty/ErrorState, AdBanner
│   │   ├── motion/              # ReducedMotion helpers, shared Reanimated presets
│   │   └── utils/               # Date/timezone helpers, calorie/macro formatters
│   ├── features/                # Mỗi feature: api/, hooks/, components/, store/, types/, __tests__/
│   │   ├── auth/                # Decompose authStore.ts (1,252 LOC) + Apple Sign-In
│   │   ├── onboarding/          # Decompose onboarding.tsx (1,406 LOC)
│   │   ├── dashboard/           # Calorie ring, macros, water quick-add, garden mini-card, insights card
│   │   ├── food-scanner/        # Live expo-camera + batch 1-5 images + barcode + confirm
│   │   ├── food-diary/          # Meals, Edit PATCH log, delete, VN food search, manual entry, offline queue
│   │   ├── recipes/             # Tách từ recipes.tsx (2,618 LOC)
│   │   ├── nutrition-insights/  # Skia/victory-native charts (D/W/M) + micronutrients
│   │   ├── ai-coach/            # Chat V2 + persistent history + medical safety badges
│   │   ├── virtual-garden/      # Rive state machines + streaks + achievements (+ optional 3D launcher)
│   │   ├── profile/             # Tách từ profile.tsx (2,022 LOC), weight chart, privacy/deletion
│   │   └── subscription/        # Tách từ subscriptionStore.ts (997 LOC) & paywall.tsx (1,582 LOC)
│   └── services/                # revenueCatService, admobService, googleSignInService, appleAuthService, notificationService
├── assets/                      # fonts, icons, images, rive/*.riv, models_3d/*.glb (lazy/CDN khi bật Phase 5B)
└── tests/                       # Node/Jest unit + RNTL component + Maestro E2E flows
```
*(Thư mục `mobile/android/` và `mobile/android-backup/` sẽ được xóa sau khi kiểm chứng `npx expo prebuild` chạy sạch trên EAS Development Build.)*

### 4.2 Option 2 (Thay thế nếu chọn rewrite) — `mobile_flutter/` song song với `mobile/`
```text
mobile_flutter/
├── lib/
│   ├── main.dart
│   ├── core/                    # config, theme (ThemeExtension cách ly material_ui), router (GoRouter), network (Dio), storage (Drift + SecureStorage), errors, l10n, telemetry (Sentry)
│   ├── shared/                  # widgets, motion, models, utils
│   ├── features/                # auth, onboarding, dashboard, food_scanner, food_diary, recipes, nutrition_insights, ai_coach, virtual_garden, profile, subscription
│   │   └── <feature>/           # data/ (dto, repo), domain/ (entities, usecases), presentation/ (providers, screens, widgets)
│   └── services/                # supabase, google_sign_in, apple_sign_in, revenuecat, admob, notifications
├── assets/                      # images, icons, rive/*.riv, models_3d/*.glb, fonts
├── test/                        # Unit + Widget + Golden tests (port 192 assertions từ mobile/tests/)
└── integration_test/            # Critical user flows trên máy thật
```
*Quy tắc an toàn:* Giữ nguyên `mobile/` ở trạng thái đóng băng làm bản tham chiếu cho tới khi `mobile_flutter/` đạt 100% parity và vượt qua UAT thiết bị thật Android + iOS.

---

## 5. Luồng nghiệp vụ trọng yếu (Mermaid Diagrams)

### 5.1 Auth & 1-Device Transfer + Sign in with Apple
```mermaid
sequenceDiagram
  actor U as User
  participant App as Mupy App
  participant Supa as Supabase Auth
  participant API as FastAPI Backend

  U->>App: Email / Google / Apple Sign-In
  App->>Supa: Authenticate & obtain JWT
  Supa-->>App: Session (stored in chunked SecureStore)
  App->>API: POST /api/v1/auth/sync (Bearer JWT + device_id)
  alt Valid & active device
    API-->>App: 200 User + Profile + Subscription
    App->>App: Sync RevenueCat identity queue
  else Active session exists on another device
    API-->>App: 409 device_transfer_required
    App->>U: Show Transfer Device OTP screen
    U->>App: Enter OTP challenge
    App->>API: Confirm transfer -> revoke old session
  end
```

### 5.2 AI Food Scanner (Live Camera + Honesty + Atomic Quota)
```mermaid
flowchart LR
  Open["Mở Scan Tab"] --> Capture["Live expo-camera / Gallery (1-5 ảnh)"]
  Capture --> Upload["Upload progress + nén ảnh chuẩn"]
  Upload --> Reserve["Backend advisory-lock reserve quota"]
  Reserve --> AI["PyTorch Classifier (ngưỡng 0.25) -> OpenAI Vision fallback"]
  AI --> Result["Card kết quả + Confidence Badge + Cảnh báo ước tính 2D"]
  Result --> Adjust["Chỉnh món / khẩu phần / đổi barcode lookup"]
  Adjust --> Confirm["POST /ai-scan/confirm -> Ghi Food Diary"]
  AI -.->|"Lỗi / Timeout"| Refund["Auto refund quota + UI Error Recovery"]
```
*(Nguyên tắc trung thực AI §7.2: Hiển thị rõ mức độ tin cậy & không tuyên bố đo chính xác thể tích 3D từ 1 ảnh 2D khi backend chưa có dữ liệu chiều sâu.)*

---

## 6. Kiến trúc Core Product Experience & Chiến lược Đồ họa (Rive / 3D)

| Khu vực | Trọng tâm UX | Công nghệ render |
|---|---|---|
| **Dashboard (`Home`)** | Đọc hiểu trạng thái trong vài giây: vòng Calories consumed/remaining, Protein/Carbs/Fat bars, Water quick-add, Meal summary, Garden mini-preview, Insight ngắn, Quick actions (Scan / Log / Recipes) | Native UI + Skia/`CustomPainter` ring + Reanimated/Flutter Animation |
| **AI Food Scanner** | Viewfinder trực tiếp chuyên nghiệp, khung quét động, torch/gallery, batch 1–5 ảnh, progress upload, chỉnh sửa khẩu phần, barcode lookup | `expo-camera` / `camera` + Reanimated overlay nhẹ (không giật camera preview) |
| **Nutrition Insights** | Biểu đồ D/W/M giải quyết câu hỏi cụ thể (Calories, Macros, Water, Goal Completion), so sánh mục tiêu, xu hướng & disclaimer | `victory-native` XL (Skia) / `fl_chart` |
| **Food Diary** | Breakfast/Lunch/Dinner/Snacks, **Edit Food (`PATCH`)**, Delete, Search `foods` + `food_database_vn`, Manual entry, Barcode, Entry nổi bật vào Recipe Studio | Native FlashList/ListView + `expo-sqlite`/`drift` offline draft queue |
| **AI Nutrition Coach** | Chat ngữ cảnh từ dữ liệu được phép, quick prompts, lịch sử hội thoại bền vững, disclaimer y tế không chẩn đoán bệnh | Native chat list + `KeyboardAwareScrollView` / keyboard inset handling |
| **Virtual Garden** | Khu vườn phát triển theo streak / calories / water, Mascot phản hồi, Thành tựu & Milestones (không biến app thành game nặng nề) | **Phase 5A: Rive (`.riv`) State Machine** (<10 MB RAM, lazy-load, Reduced Motion fallback) |
| **Real 3D Explorer** *(Tùy chọn)* | Xem mô hình 3D thực phẩm / cúp thành tựu tương tác xoay | **Phase 5B: Native Filament** (`react-native-filament` / `thermion_flutter`), chỉ bật khi có `.glb` <15k tris + texture nén, tắt khi không mở màn hình |
| **Profile & Goals** | Thông tin cá nhân, TDEE/Weight Goal + biểu đồ cân nặng, mức vận động, đơn vị/ngôn ngữ, thông báo, RevenueCat, quyền riêng tư & xóa tài khoản | Native UI + Skia/`fl_chart` weight trend |

---

## 7. Đặc tả mở rộng Backend Additive (100% tương thích ngược)

Không sửa/phá bất kỳ contract hiện hữu nào của Mupy. Chỉ bổ sung 6 hạng mục đã thống nhất:

| # | Hạng mục | Thay đổi đề xuất | Tác động |
|---|---|---|---|
| **1** | Sửa bug macro = 0 ở Recipe Log | `backend/app/api/v1/food_logs.py:278-282`: tính `protein_total_g`, `carbs_total_g`, `fat_total_g`, `fiber_total_g` từ trường macro của `Recipe` × `servings_logged` (fallback `0.0` chỉ khi recipe thực sự null). | Sửa sai lệch số liệu Insights & Dashboard ngay lập tức |
| **2** | Edit Food Log | Thêm `PATCH /api/v1/food-logs/{log_id}` (chỉnh `quantity_g`, `servings_logged`, `meal_type`, `note`, `logged_at`, tự tính lại macros phía server). | Hoàn thiện §7.4 Food Diary |
| **3** | Multi-day Trends API | Thêm `GET /api/v1/nutrition/trends?from=YYYY-MM-DD&to=YYYY-MM-DD` trả mảng theo ngày (`calories`, `protein_g`, `carbs_g`, `fat_g`, `water_ml`, `goal_hit`). | Diệt N+1 ở `NutritionHeatmap.tsx` & cấp dữ liệu biểu đồ D/W/M |
| **4** | Water Tracking | **Alembic `020`**: bảng `water_logs` (`id`, `user_id`, `amount_ml`, `logged_at`, `client_request_id` unique chống trùng offline) + `GET/POST/DELETE /api/v1/water-logs`. | Hoàn thiện Dashboard & Insights |
| **5** | Virtual Garden, Streaks & Coach History | **Alembic `021`**: bảng `user_streaks`, `garden_state`, `user_achievements` (+ tùy chọn `coach_messages` vượt giới hạn Redis TTL 1 giờ) + endpoint `/api/v1/garden/*` & lịch sử `/nutrition/coach/history`. | Đồng bộ đa thiết bị, tăng retention |
| **6** | Timezone IANA | Đọc header `X-Timezone` (hoặc trường `users.timezone`), validate theo `zoneinfo.ZoneInfo`, **mặc định `Asia/Ho_Chi_Minh`** nếu thiếu để giữ tương thích ngược. | Đúng ngày reset calories & streak ngoài Việt Nam |

### Ranh giới Free vs. Premium (đã chốt)
| Tính năng | Free Tier | Premium (`mupy_premium:*`) |
|---|---|---|
| Daily Dashboard, Food Diary, Water Tracking, Barcode, Recipe Studio (giới hạn quota) | ✅ Có | ✅ Mở rộng / không giới hạn |
| **Basic 7-day Nutrition Insights** (Calories, Macros, Water) | ✅ **Mở mới** (route/guard tách riêng cho window ≤ 7 ngày) | ✅ Có |
| **Virtual Garden & Streaks & Achievements cơ bản** | ✅ **Mở mới** (tăng retention hàng ngày) | ✅ Có + vật phẩm/theme mở rộng nếu bổ sung sau |
| **30-day / Monthly Trends & So sánh nâng cao** | ❌ Locked (upsell) | ✅ Có |
| **Micronutrients Panel** | ❌ Locked | ✅ Có |
| **AI Nutrition Coach V2 (kèm lịch sử dài hạn)** | ❌ Locked (hoặc preview) | ✅ Có |
| **AI Food Scanner** | Quota miễn phí + AdMob + server `ad_free_scans_used` | Không giới hạn hợp lý (fair-use) & không quảng cáo |

---

## 8. Ngân sách Hiệu năng, Bảo mật & Kiểm thử

- **Hiệu năng mục tiêu (đo trên thiết bị thật Android tầm trung & iOS)**: 60 FPS ổn định ở mọi màn cốt lõi; lazy-load Rive & cô lập Filament 3D; giải phóng controller khi unmount; không chặn main thread hoặc làm giật camera viewfinder; RAM đỉnh trong màn Garden Rive < +25 MB (so với WebView Three.js ~80–150 MB).
- **Bảo mật & Quyền riêng tư**: Tuyệt đối không đặt secret key / `service_role` trong mobile; client không tự quyết quyền Premium/quota; loại bỏ dữ liệu sức khỏe khỏi AdMob (`SAFE_AD_REQUEST_CONFIG`); scrub PII/tokens khỏi Sentry logs; hỗ trợ xóa tài khoản & tuân thủ retention policy (`RISK-2026-025`).
- **Tháp kiểm thử (Testing Pyramid)**:
  - *Unit*: Business logic, TDEE/macros, timezone, error mapping, offline queue dedupe (≥ 192 assertions được giữ hoặc port).
  - *Component/Widget*: RNTL (Option 1) hoặc `flutter_test` (Option 2) cho Dashboard, Scanner, Diary, Garden, Paywall states (loading/empty/error/success).
  - *Integration*: API contracts (gồm `PATCH food-logs`, `from-recipe` macros, `trends`, `water-logs`), Auth 1-device, RevenueCat sync fail-closed.
  - *E2E & Device UAT*: Maestro (Option 1) hoặc `integration_test` (Option 2) + kiểm thử tay Android/iOS thật cho Camera, Apple/Google Sign-In, UMP/AdMob, RevenueCat Sandbox, Offline/Reconnect, Keyboard & 3-button insets.
