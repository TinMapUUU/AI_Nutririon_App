# MIGRATION ROADMAP — Mupy v2 (Codename: Greenhouse)

> **Ngày lập:** 2026-12-26  
> **Nguyên tắc chuyển đổi:** **Không phá hủy code cũ (Non-Destructive Cutover).** Mọi thay đổi thực hiện trên nhánh `develop-v2` (hoặc thư mục song song `mobile_flutter/` nếu chọn Option 2). Chỉ gỡ bỏ code/asset cũ khi tính năng thay thế đã vượt qua kiểm thử tự động **và** UAT thiết bị thật Android + iOS.  
> **Định danh Store:** Giữ nguyên **`Mupy`** (`com.ainutrition.app`, `ainutrition://`, `mupy_premium:*`).  
> **Phương án đã chốt (`DEC-2026-004`):** **Option 2 — Flutter 3.50.4 + Dart 3.14.4** tại `mobile_flutter/` (lộ trình 16–22 tuần; đóng băng `mobile/` cho đến khi đạt 100% parity + UAT thiết bị thật Android & iOS).

---

## 1. So sánh tổng quan thời gian & nguồn lực

| Yếu tố | Option 1: Expo SDK 54→58 + CNG *(Khuyến nghị)* | Option 2: Flutter 3.50.4 + Dart *(Rewrite song song)* |
|---|---|---|
| **Tổng thời gian ước tính** | **8–12 tuần** | **16–22 tuần** |
| **Giai đoạn chuẩn bị SDK/CI** | Đã có Node 24 + EAS Cloud (`tinmapumaps-team`) build iOS từ Windows | Phải cài Flutter `3.50.4` + Android SDK + **mua/cấu hình macOS CI** (Codemagic / GH `macos-latest`) |
| **Rủi ro hồi quy nghiệp vụ** | Thấp–Trung bình (giữ nguyên 28k LOC + 192 tests) | Cao (phải viết lại & re-test toàn bộ 59 edge-case bug) |
| **Vị trí code mới** | Tái cấu trúc trực tiếp tại `mobile/src/` (route mỏng ở `mobile/app/`) | Dự án độc lập song song `mobile_flutter/` (đóng băng `mobile/`) |

---

## 2. Lộ trình chi tiết theo giai đoạn (Có cổng nghiệm thu bắt buộc)

### Phase 0 — Security, Ops & Repo Hygiene Gate *(Tuần 1 — Bắt buộc cho cả 2 Option)*
> **Cổng chặn (Hard Gate):** Không triển khai tính năng v2 hay phát hành công khai trước khi xử lý rủi ro bảo mật `CRITICAL`.

- **Công việc:**
  1. Đóng **`RISK-2026-035`**: Thu hồi / xoay vòng (revoke/rotate) khóa Supabase `service_role` cũ từng lọt vào git history; thực hiện làm sạch git history có phê duyệt (`git filter-repo`).
  2. Ổn định API Production (`RISK-2026-029/033`): Xác minh sức khỏe & cold-start trên Render (`nutritionhealth.id.vn`), kiểm tra trang `delete-account.html` đang hoạt động và chốt xử lý `RISK-2026-025` (worker dọn dữ liệu 30 ngày hoặc đồng bộ Privacy Policy).
  3. Vệ sinh repository: Di chuyển `mupy-upload.jks` ra khỏi repo vào kho lưu trữ bảo mật; xóa file crash dump JVM (`hs_err_pid24572.log`, `replay_pid24572.log`); dọn tách tài liệu báo cáo thực tập khỏi root (nếu không còn cần trong nhánh sản phẩm).
  4. Chạy lại baseline backend `pytest` trong môi trường đủ PostgreSQL + Redis (`docker compose up -d db redis` + cài `pytest` vào `.venv`).
  5. Bật lại **`.github/workflows/mobile-ci.yml`** (hiện 0 byte) chạy tối thiểu: `typecheck`, `test:v1`, `i18n:check`, `theme:check`, `ui:check`, `subscription:check`, `quota:check`, `eas:check`.
  6. **Chốt quyết định Framework (Option 1 vs Option 2)** sau khi đọc bộ 5 tài liệu Phase 1 này.
- **Tiêu chí nghiệm thu (Exit Gate):** Key Supabase cũ đã vô hiệu hóa; `mobile-ci.yml` xanh trên PR; backend `pytest` có log pass/fail hiện hành; có chữ ký duyệt framework.

---

### Phase 1 — Foundation & Modernization
- **Track Option 1 (Tuần 2–3):**
  1. **Chuyển Bare Workflow → Expo CNG**: Đổi `app.json` sang `app.config.ts` (đọc env động cho AdMob Android+iOS App ID, Google Sign-In Android+iOS, `expo-apple-authentication`, `expo-camera`, `expo-notifications`, `@sentry/react-native`). Xóa `mobile/android/` & `mobile/android-backup/` **sau khi** EAS `development` build Android & iOS compile xanh bằng `expo prebuild`.
  2. **Nâng cấp bậc thang SDK**: **Expo SDK 54 → 56 → 58** (RN `0.81.5 → 0.88`). Gỡ bỏ `patch-package` Kotlin hack cho `react-native-google-mobile-ads`, xử lý 23 npm advisories (`RISK-2026-032`), gỡ 5 dependency thừa (`@opentelemetry/api`, `react-native-purchases-ui` nếu không dùng, `expo-auth-session`...).
  3. **Greenhouse Design System**: Tạo `src/core/theme/` thuần JS/TS (Light/Dark tokens `#1C6B42`, `#86D3A0`, `#F5F8F5`, `#14231B`, `#FFFFFF`), ngắt phụ thuộc `PlatformColor` XML, xây primitive UI + Skeleton + Reduced Motion + `SafeScreen`.
  4. **Data Layer**: Tích hợp `@tanstack/react-query` v5 + chuẩn hóa `src/core/api/` (xóa hardcode tiếng Việt trong `api.ts`, gộp upload helpers đang trùng với `foodStore.ts`) + `expo-sqlite` wrapper + Sentry init.
- **Track Option 2 *(nếu chọn Flutter)* (Tuần 2–5):**
  1. Cài Flutter `3.50.4`, Dart `3.14.4`, Android SDK; thiết lập pipeline macOS CI (Codemagic hoặc GH `macos-latest`).
  2. Khởi tạo `mobile_flutter/` giữ nguyên `com.ainutrition.app`, `ainutrition://`, tách Design System lên core `widgets` + `ThemeExtension`.
  3. Cấu hình `flutter_riverpod`, `go_router`, `dio` (interceptors + retry), `freezed` + `json_serializable`, `drift` + `drift_flutter`, `flutter_secure_storage`, `sentry_flutter`.
  4. Port bộ test hợp đồng quota/subscription/i18n cốt lõi từ `mobile/tests/` sang Dart.
- **Exit Gate:** Build Development chạy thật trên thiết bị Android + iOS (đúng theme Light/Dark Greenhouse, Sentry nhận test event, API ping `nutritionhealth.id.vn` OK, CI xanh).

---

### Phase 2 — Additive Backend Enhancements *(Tuần 3–4, chạy song song Phase 1 cuối)*
*(Dùng chung cho cả Option 1 và Option 2; tương thích ngược 100% với app Mupy v1 đang phát hành)*

1. Sửa bug `POST /api/v1/food-logs/from-recipe` (`backend/app/api/v1/food_logs.py:278-282`) tính đúng protein/carbs/fat/fiber.
2. Thêm `PATCH /api/v1/food-logs/{log_id}` (chỉnh sửa món ăn / khẩu phần đã log).
3. Thêm `GET /api/v1/nutrition/trends?from=&to=` + tách guard cho phép **Free tier truy cập window ≤ 7 ngày**, giữ **30 ngày & vi chất cho Premium**.
4. **Alembic `020`**: Bảng `water_logs` + `GET/POST/DELETE /api/v1/water-logs` (có idempotency key chống trùng offline).
5. **Alembic `021`**: Bảng `user_streaks`, `garden_state`, `user_achievements` + endpoint `/api/v1/garden/*` (Free access); tùy chọn `coach_messages` nếu lưu chat dài hạn vượt Redis TTL 1 giờ.
6. Hỗ trợ header `X-Timezone` (IANA `ZoneInfo`), fallback `Asia/Ho_Chi_Minh`.
- **Exit Gate:** Migration `020`/`021` upgrade + downgrade sạch trên Postgres local/staging; thêm unit/integration test cho cả 6 hạng mục (`backend/tests/test_foods.py` không còn rỗng 0 byte); `backend-ci.yml` PASS.

---

### Phase 3 — Core Feature Refactor & Greenhouse Redesign
- **Track Option 1 (Tuần 4–8)** / **Track Option 2 (Tuần 6–15 — bao gồm viết lại toàn bộ nghiệp vụ + 7 native SDK từ đầu)**:
  1. **Auth & Onboarding**: Tách `authStore.ts` (1,252 LOC) & `onboarding.tsx` (1,406 LOC); cấu hình Google Native Sign-In **cả Android & iOS**; **triển khai Sign in with Apple** (Supabase Apple provider + xử lý account deletion / revoke token theo yêu cầu Apple); giữ nguyên 1-device OTP transfer & chunked SecureStore.
  2. **Dashboard (`Home`)**: Vòng calories động, macro bars, Water quick-add widget, Virtual Garden mini-preview, Insights ngắn, quick entry vào **Recipe Studio** & Scan.
  3. **AI Food Scanner**: Nâng cấp lên live camera viewfinder (`expo-camera` / `camera`), overlay quét nhẹ, batch 1–5 ảnh, progress upload, confidence badge trung thực, chỉnh khẩu phần, tích hợp **Barcode lookup** (`GET /foods/barcode/{barcode}`).
  4. **Food Diary & Recipe Studio**: Tách `diary.tsx` (1,774 LOC) & `recipes.tsx` (2,618 LOC); thêm Edit Food modal (`PATCH`), Meal Details sheet, offline draft queue (`expo-sqlite` / `drift`), xóa toàn bộ i18n bypass ở `scan.tsx`.
  5. **Nutrition Insights & AI Coach V2**: Biểu đồ D/W/M tương tác (`victory-native` XL / `fl_chart`) thay thế N+1 ở `NutritionHeatmap.tsx`; Free thấy 7 ngày, Premium mở 30 ngày + vi chất + AI Coach kèm lịch sử bền vững & disclaimer y tế.
  6. **Profile, Goals & Paywall**: Tách `profile.tsx` (2,022 LOC), `paywall.tsx` (1,582 LOC), `subscriptionStore.ts` (997 LOC); giữ nguyên fail-closed repurchase guard & `mupy_premium_lifetime`; biểu đồ cân nặng; màn quyền riêng tư & xóa tài khoản.
- **Exit Gate:** Tất cả 9 luồng cốt lõi chạy bằng API thật (không mock production), có loading/success/error/empty states, component/widget test phủ luồng chính, 0 cảnh báo TypeScript/Dart analyzer.

---

### Phase 4 — Premium Experience: Rive Virtual Garden & Optional 3D
- **Option 1 (Tuần 8–10)** / **Option 2 (Tuần 15–18):**
  1. **Phase 5A — Rive Virtual Garden (bắt buộc):** Thiết kế/tích hợp `.riv` state machine cho tab **`Garden`**, Mascot Mupy, hiệu ứng đạt mục tiêu & Thành tựu kết hợp `expo-haptics` / haptic feedback; nối dữ liệu thật từ `/api/v1/garden/*` & `user_streaks`; hỗ trợ đầy đủ **Reduced Motion fallback**.
  2. **Phase 5B — Native Filament 3D *(tùy chọn, chỉ mở khi đã có file `.glb` chuẩn)*:** Màn hình modal xem mô hình thực phẩm / thành tựu 3D qua `react-native-filament` (Option 1) hoặc `thermion_flutter` (Option 2); ngân sách <15,000 triangles, texture nén, lazy-load, hủy context ngay khi đóng modal, fallback 2D cho máy RAM thấp.
- **Exit Gate:** Tab Garden đạt ≥ 60 FPS trên máy Android tầm trung, bộ nhớ tăng có kiểm soát, không ảnh hưởng FPS màn Camera/Scanner.

---

### Phase 5 — Profiling, Hardening & Dual-Platform Production Release
- **Option 1 (Tuần 10–12)** / **Option 2 (Tuần 18–22):**
  1. **Profiling thực tế**: Đo FPS, dropped frames, cold startup time, RAM đỉnh (đặc biệt khi chuyển giữa Scan ↔ Garden Rive ↔ Insights), và pin trên máy Android tầm trung & iOS thật.
  2. **E2E & UAT thiết bị thật (10 luồng bắt buộc)**:
     - Email / Google / **Apple Sign-In** (Android + iOS) + 1-device OTP transfer.
     - AI Food Scanner (camera thật, quyền bị từ chối/cấp lại, batch lỗi một phần, refund quota).
     - Food Diary (create, **PATCH edit**, delete, offline → online sync không trùng).
     - Recipe Studio (URL/YouTube/image/name → log vào diary kiểm tra macro > 0).
     - Nutrition Insights (Free 7-day vs Premium 30-day/micronutrients) + AI Coach.
     - Virtual Garden Rive + Reduced Motion.
     - **RevenueCat Sandbox/Production**: mua mới, restore, hủy/hết hạn, kiểm tra `mupy_premium_lifetime`, fail-closed repurchase guard trên cả Google Play & App Store.
     - **AdMob thật + UMP**: kiểm tra không còn test ID ở bản release, không hiện quảng cáo cho Premium, chặn danh mục nhạy cảm, test device ID đã đăng ký.
     - Push notifications & Background/Foreground lifecycle.
     - Xóa tài khoản từ trong app & qua web `delete-account.html`.
  3. **Production Release Checklist**:
     - Build Android AAB + iOS IPA (EAS Production hoặc Codemagic/Xcode).
     - Upload Sentry sourcemaps/debug symbols.
     - Khai báo Google Play Data Safety & Apple App Store Privacy Nutrition Labels (nhất quán 100% với quyền camera, health/nutrition data, AdMob, RevenueCat).
     - Cập nhật `wiki/` (owner pages, `RELEASE_STATUS.md`, `07-changelog.md`) trước khi phát hành.

---

## 3. Chiến lược cắt chuyển & Quay lui (Cutover & Rollback)
- Giữ nhánh `feature/mupy-release-hardening` và tag bản release v1 làm mốc rollback an toàn.
- Khi dùng **Option 1**: Feature flag (`EXPO_PUBLIC_ENABLE_GARDEN_V2`, `EXPO_PUBLIC_ENABLE_3D_VIEWER`) cho phép phát hành tăng dần qua Google Play Closed/Open Testing & TestFlight mà không khóa cứng tính năng cũ.
- Khi dùng **Option 2**: Chạy bản build `mobile_flutter/` song song dưới kênh TestFlight/Internal Testing cùng `com.ainutrition.app` versionCode cao hơn; chỉ xóa `mobile/` sau ít nhất 1 chu kỳ ổn định trên Production với crash-free rate ≥ 99.5%.
