# TECHNOLOGY COMPARISON — Mupy v2 (Codename: Greenhouse)

> **Ngày đánh giá:** 2026-12-26  
> **Trạng thái:** ĐÃ CHỐT **Option 2 (Flutter 3.50.4 + Dart 3.14.4 + Riverpod + GoRouter + Drift + Rive)** theo quyết định Product Owner (`DEC-2026-004`); giữ nguyên bảng so sánh 3 phương án làm hồ sơ đối chiếu kiến trúc.  
> **Nguyên tắc:** Đánh giá dựa trên dữ liệu thực tế codebase **Mupy**, môi trường phát triển hiện có (Windows, chưa cài Flutter/macOS), và thực trạng hệ sinh thái di động tính đến tháng 12/2026 — không chọn công nghệ theo trào lưu.

---

## 1. Kiểm chứng thực tế bộ công nghệ người dùng tự tìm hiểu (12/2026)

Trước khi so sánh khung kiến trúc tổng thể, dưới đây là kết quả kiểm chứng tính tương thích và sức khỏe bảo trì của từng thư viện bạn đã liệt kê:

| Thành phần | Lựa chọn ban đầu | Thực trạng hệ sinh thái (12/2026) | Kết luận kỹ thuật |
|---|---|---|---|
| **Framework** | Flutter + Dart | **Flutter 3.50.4 / Dart 3.14.4** (Impeller mặc định trên iOS & Android mới). **Lưu ý kiến trúc quan trọng:** Flutter 3.50 bắt đầu **tách `material` và `cupertino` khỏi core framework** thành package độc lập (`material_ui`, `cupertino_ui`). | Năng lực render rất mạnh, nhưng chi phí rewrite 28k LOC + cài SDK + hạ tầng macOS CI cho iOS rất cao. |
| **State / Routing / Model** | Riverpod, GoRouter, Freezed + `json_serializable` | Đều là chuẩn công nghiệp, ổn định, type-safe cao trong hệ sinh thái Dart. | **Phù hợp 100%** nếu chọn Option 2 (Flutter). |
| **Local Storage** | Drift / Isar | **CẢNH BÁO:** Dự án **Isar gốc (`3.1.0+1`) đã ngừng bảo trì chính thức** (v4 đình trệ; chỉ còn fork cộng đồng như `isar_community`). **`drift` + `drift_flutter`** được bảo trì tích cực, SQL compile-time an toàn, hỗ trợ stream & migration. | **Loại Isar.** Dùng **`drift`** (nếu Flutter) hoặc **`expo-sqlite` (+ Drizzle/DAO mỏng)** (nếu React Native). |
| **Animation tương tác** | **Rive** | Hỗ trợ hạng nhất trên **cả 2 nền tảng**: Flutter (`rive` trên Impeller) và React Native (`@rive-app/react-native` v0.5+ viết lại trên **Nitro Modules/JSI**, hỗ trợ Expo SDK 53+ & New Arch, tải đa view nhanh hơn nhiều lần). Yếu nhất trên CMP (chỉ có wrapper cộng đồng). | **Chọn mạnh cho Phase 5A** (Virtual Garden, Mascot, Thành tựu, Scanning feedback). |
| **3D thời gian thực** | **Three.js trong WebView** | **RỦI RO HIỆU NĂNG:** Nhúng Three.js qua WebView phải khởi tạo cả tiến trình trình duyệt Chromium/WKWebView (**~80–150 MB RAM**), trễ bridge bất đồng bộ, hao pin, và lỗi z-order/scroll trên Android PlatformView. Giải pháp **native PBR** đã trưởng thành hơn hẳn: **`react-native-filament`** (RN) và **`thermion_flutter`** (Flutter). `flutter_scene` (`Flutter GPU`) vẫn cần Flutter kênh `main` + cờ thực nghiệm. | **Không dùng WebView Three.js trong UI cốt lõi.** Dành Phase 5B (tùy chọn) cho **native Filament** khi đã có bộ model `.glb` chuẩn. |
| **Motion & Graphics 2D** | Flutter Animation API, CustomPainter, `fl_chart` | Tương đương bên RN là `react-native-reanimated` v4 + `@shopify/react-native-skia` + `victory-native` (XL, nền Skia). | Cả hai đều đạt 60/120 FPS mượt mà ngoài JS/UI thread chính. |
| **API / Auth / Security** | Dio, `supabase_flutter`, `flutter_secure_storage`, `cached_network_image` | Đều là SDK chính thức và ổn định trong Dart. Tương ứng bên RN/Expo SDK 58 là `axios`/`@tanstack/react-query`, `@supabase/supabase-js`, `expo-secure-store`, `expo-image`. | Đạt yêu cầu thương mại trên cả hai hệ sinh thái. |
| **Native Modules** | `camera`, RevenueCat (`purchases_flutter`), Google Mobile Ads, `sentry_flutter` | SDK Flutter rất sạch (ít gặp kiểu patch Kotlin thủ công như RN AdMob 17.0.0 trên SDK 54 cũ). Tuy nhiên ở RN, khi lên **Expo SDK 58 + CNG** (`app.config.ts`), cả 4 SDK này cũng ổn định và **tái sử dụng trực tiếp toàn bộ logic fail-closed / UMP đã kiểm chứng của Mupy**. | Flutter nhỉnh nhẹ về độ sạch build native mới; RN/Expo thắng áp đảo về tái sử dụng nghiệp vụ. |

---

## 2. So sánh 10 tiêu chí bắt buộc giữa 3 phương án kiến trúc

| Tiêu chí | Option 1: React Native + Expo SDK 54→58 + CNG (Nâng cấp & Tái cấu trúc) | Option 2: Flutter 3.50.4 + Dart 3.14.4 (Rewrite FE song song) | Option 3: Kotlin Multiplatform + Compose Multiplatform 1.13.0 |
|---|---|---|---|
| **1. Performance** | **8.5 / 10** — New Arch (Fabric + JSI + Hermes) đã bật; Reanimated v4, Skia và Rive Nitro chạy mượt 60/120fps ngoài JS thread. | **9.5 / 10** — Impeller AOT native GPU, không qua JS bridge, nhịp khung hình đồng đều bậc nhất. | **9.0 / 10** — Native Android + CMP iOS chạy trên Metal, tốc độ rất tốt. |
| **2. UI/UX Freedom** | **8.5 / 10** — Tự do thiết kế Design System Greenhouse + `@shopify/react-native-skia` cho ring/glass/charts; giữ cảm giác native. | **9.5 / 10** — Render đồng nhất pixel trên iOS/Android qua Widget + `CustomPainter`. | **8.0 / 10** — Compose Canvas/Material 3 tốt nhưng có ma sát interop `UIKitView` trên iOS. |
| **3. Animation** | **9.0 / 10** — Reanimated v4 + `@rive-app/react-native` (Nitro) + Skia + Gesture Handler. | **9.5 / 10** — Flutter Animation API + `rive` chính thức trên Impeller. | **7.0 / 10** — Compose Animations tốt nhưng **chưa có Rive CMP SDK chính thức**. |
| **4. 3D Capability** | **8.0 / 10** — `react-native-filament` (C++ PBR native), `expo-gl` + R3F, hoặc WebView Three.js cô lập nếu cần. | **8.5 / 10** — `thermion_flutter` (Filament PBR), `model_viewer_plus`; `flutter_scene` chưa lên stable. | **5.5 / 10** — Thiếu wrapper 3D đa nền tảng trưởng thành, phải viết `expect/actual` thủ công cho 2 OS. |
| **5. Native Integrations** | **8.5 / 10** — Supabase, RevenueCat, AdMob+UMP, Google Sign-In, Edge-to-Edge **đã code & test 59 bug thực tế**; lên CNG + SDK 58 sửa `ios/` & bỏ patch AdMob. | **9.0 / 10** — Các plugin chính thức (`camera`, `supabase_flutter`, `purchases_flutter`, `google_mobile_ads`, `sentry_flutter`) gọn sạch, nhưng **phải code lại & UAT lại toàn bộ 7 tích hợp từ đầu**. | **6.0 / 10** — Có `supabase-kt` v4 & `purchases-kmp` v3, nhưng **không có Google AdMob KMP SDK chính thức**. |
| **6. Ecosystem Stability** | **8.0 / 10** — Trưởng thành; Expo CNG loại bỏ lệch bare workflow. Rủi ro chính là để SDK tụt hậu (hiện tụt 4 SDK lớn). | **9.0 / 10** — Gắn kết cao; cần chú ý tách `material`/`cupertino` ở Flutter 3.50 & tránh Isar. | **7.5 / 10** — Phát triển nhanh (CMP 1.13 ổn định iOS) nhưng kho SDK bên thứ 3 còn mỏng. |
| **7. Scalability** | **8.5 / 10** — Mạnh với Feature-First + TanStack Query v5 + Zustand v5 + TypeScript strict. | **9.5 / 10** — Rất mạnh với Feature-First + Riverpod + Freezed + GoRouter + Drift. | **8.5 / 10** — Tầng domain/data Kotlin dùng chung rất tốt. |
| **8. Maintainability** | **8.5 / 10** — Sau khi tách God-files, dọn deps chết & bỏ `mobile/android/` commit cứng; dùng chung hệ sinh thái TS với scripts/legal tools. | **9.0 / 10** — Một toolchain Dart thống nhất, built-in widget/golden tests mạnh. | **7.5 / 10** — Đòi hỏi bảo trì song song Kotlin + Swift/Xcode bridging. |
| **9. Learning / Switching Cost** | **9.5 / 10 (Thấp nhất)** — Tái sử dụng ngay 28,268 LOC TS/Expo, EAS org (`tinmapumaps-team`) & build iOS cloud từ Windows. | **4.0 / 10 (Cao)** — Học Dart/Riverpod/Drift, cài Flutter + Android SDK, thiết lập **macOS CI** (Codemagic / GH `macos-latest`) để build iOS. | **3.0 / 10 (Cao nhất)** — Học Kotlin/CMP + Swift interop + bắt buộc có macOS. |
| **10. Development Cost / TTM** | **9.0 / 10 (~8–12 tuần)** — Dồn 80% thời gian vào UX Greenhouse, Live Camera, Charts, Rive, Virtual Garden & phát hành iOS. | **4.5 / 10 (~16–22 tuần)** — Mất 8–12 tuần đầu chỉ để đạt lại mức tính năng hiện tại của Mupy & đối mặt lại các bug biên. | **3.5 / 10 (~20–26 tuần)** — Rewrite hoàn toàn + tự viết cầu nối AdMob/Rive/Camera. |
| **Tổng điểm (không trọng số)** | **87.0 / 100** | **84.0 / 100** | **63.0 / 100** |

> **Nhận định thực dụng:** Ở khía cạnh kỹ thuật thuần (Performance + UI + Scalability), **Flutter nhỉnh hơn ~0.5–1.0 điểm**. Nhưng ở khía cạnh **sản phẩm thương mại cho đội nhỏ đang chạy Windows với 28k LOC đã cứng cáp**, **Option 1 thắng lớn ở Learning Cost, Native Reuse và Time-to-Market** (nhanh hơn gần gấp đôi và ít rủi ro hồi quy hơn).

---

## 3. Phân tích chuyên sâu từng lớp công nghệ

### 3.1 Animation & 2D/3D Graphics
| Công nghệ | Vai trò phù hợp nhất | Ưu điểm | Nhược điểm / Giới hạn | Quyết định cho Mupy v2 |
|---|---|---|---|---|
| **Rive** | Virtual Garden, Mascot, Thành tựu, Feedback quét AI | State machine tương tác trực tiếp theo data (streak, water, kcal), file `.riv` rất nhẹ (<10 MB RAM), chạy native cả RN Nitro & Flutter Impeller | Cần thiết kế `.riv` bằng Rive Editor | **CHỌN (Phase 5A)** |
| **Lottie** | Minh họa tuyến tính một chiều (empty state, splash) | Kho asset sẵn có phong phú | Ít tương tác state machine hơn Rive, nặng hơn cho scene phức tạp | Tùy chọn phụ; ưu tiên Rive |
| **Reanimated v4 / Flutter Animation API** | Transition, micro-interactions, gesture sheet, progress | 60/120 FPS gốc, điều khiển trực tiếp UI thread | Reanimated v4 cần đúng New Arch / Expo SDK | **CHỌN** |
| **Skia (`@shopify/react-native-skia`) / `CustomPainter`** | Calorie ring, biểu đồ dinh dưỡng (`victory-native` XL / `fl_chart`), shader tinh tế | Sắc nét, tùy biến cao, animation mượt | Viết shader thủ công tốn công hơn dùng thư viện chart | **CHỌN** |
| **Native Filament (`react-native-filament` / `thermion_flutter`)** | Real 3D `.glb` food showcase / achievement object | Rendering PBR C++ thực (Metal/Vulkan), RAM thấp hơn WebView nhiều, tích hợp native lifecycle | Đòi hỏi pipeline asset `.glb` tối ưu (<15k tris, texture nén) | **CHỌN cho Phase 5B (tùy chọn)** |
| **Three.js + WebView** | Trình xem 3D web độc lập cô lập | Hệ sinh thái 3D phong phú, dễ tìm dev web/mẫu | **~80–150 MB RAM**, khởi động chậm, hao pin, lag JS bridge & lỗi z-order PlatformView Android | **TỪ CHỐI cho UI cốt lõi** (chỉ giữ phương án cô lập khẩn cấp nếu có module web sẵn) |
| **Unity (as a Library)** | Game 3D phức tạp | Engine game đỉnh cao | Tăng dung lượng app **+40–100 MB**, phức tạp hóa build iOS/Android, quá dư cho app dinh dưỡng | **LOẠI** |
| **Spline** | 3D prototype nhanh từ web | Dễ thiết kế | Nặng CPU/RAM khi nhúng WebView mobile, ít kiểm soát ngân sách bộ nhớ | **LOẠI** |
| **`flutter_scene` (`Flutter GPU`)** | Native 3D thuần Dart | Triển vọng dài hạn cho Flutter | **Chưa ổn định trên stable channel** (cần Flutter `main` + `--enable-flutter-gpu` tính đến 12/2026) | **HOÃN theo dõi** |
| **GSAP** | Animation DOM web | Không chạy native trên RN/Flutter UI | Chỉ hợp với môi trường Web/WebView | **LOẠI** |

### 3.2 Quản lý State & Tích hợp Backend / Offline
- **Option 1 (React Native)**:
  - **`@tanstack/react-query` v5** quản lý **server state** (cache theo ngày/tuần, tự dedupe request, optimistic update khi thêm nước/sửa log, retry có kiểm soát) + **`zustand` v5** chỉ giữ **client/session state nhẹ** (auth session, theme, bộ lọc UI). Tách hẳn server cache khỏi Zustand sẽ giảm mạnh độ phình của `authStore.ts` (1,252 dòng) và `foodStore.ts`.
  - **`expo-sqlite`** lưu hàng đợi bản nháp nhật ký khi mất mạng & cache tìm kiếm món ăn VN (bổ sung bảng idempotency client UUID tránh gửi trùng).
- **Option 2 (Flutter)**:
  - **`flutter_riverpod` (+ `riverpod_annotation`)**: Compile-time safe, tách DI/repository gọn gàng hơn Bloc cho đội nhỏ (ít boilerplate hơn Bloc khi có ~10 feature).
  - **`dio` + `freezed` + `json_serializable`**: Typed DTOs, Interceptor gắn JWT/device-id/locale/timezone và retry giới hạn.
  - **`drift` + `drift_flutter`**: Thay thế an toàn cho Isar đã ngừng bảo trì.

---

## 4. Tổng hợp 3 phương án kiến trúc

### Phương án 1 (KHUYẾN NGHỊ CHÍNH) — Nâng cấp & Tái cấu trúc trên **Expo SDK 58 (CNG) + RN 0.88 + Rive Nitro + Skia**
- **Ưu điểm:** Giữ trọn 28,268 LOC đã qua thực chiến & 192 tests; build cả Android và iOS từ Windows qua EAS Cloud (`tinmapumaps-team`); loại bỏ nợ bare workflow `mobile/android/`; đạt đủ chuẩn Premium Minimalism + Interactive Motion + Rive Virtual Garden + tùy chọn Filament 3D; **tiết kiệm 8–10 tuần** so với rewrite.
- **Nhược điểm:** Phải thực hiện nâng cấp bậc thang thận trọng **Expo SDK 54 → 56 → 58** và kiểm tra tương thích native của AdMob/Reanimated/Rive Nitro; vẫn phải đầu tư tái cấu trúc God-files thành Feature-First.

### Phương án 2 (THAY THẾ KHẢ THI) — Rewrite FE song song trên **Flutter 3.50.4 + Dart 3.14.4 + Riverpod + Drift + Rive**
- **Khi nào nên chọn:** Chỉ khi Product Owner chấp nhận **lộ trình 16–22 tuần**, sẵn sàng cài Flutter + Android SDK, thuê/cấu hình **macOS CI** (Codemagic hoặc GitHub Actions `macos-latest`) để build & ký iOS, và có lý do chiến lược dài hạn để chuyển toàn bộ đội ngũ sang Dart/Flutter.
- **Ưu điểm:** Kiến trúc xanh sạch từ đầu, rendering Impeller đồng nhất tuyệt đối, plugin native Flutter ít phải patch thủ công, kiểm thử widget/golden test tích hợp sẵn.
- **Nhược điểm:** Rủi ro rất cao lặp lại các bug biên đã vá (`BUG-2026-001`–`059`), chậm ra mắt thị trường 2–3 tháng chỉ để viết lại đúng những gì Mupy đang chạy tốt.

### Phương án 3 (LOẠI) — Kotlin Multiplatform + Compose Multiplatform 1.13.0
- **Lý do loại:** Thiếu Google AdMob KMP SDK chính thức, thiếu Rive CMP SDK chính thức, hệ sinh thái 3D yếu nhất, bắt buộc macOS/Xcode, chi phí chuyển đổi & phát triển cao nhất (20–26 tuần) mà không đem lại lợi thế sản phẩm rõ rệt so với Option 1 hoặc Option 2.

---

## 5. Bảng Dependency Stack cụ thể cho Option 1 & Option 2

### 5.1 Dependency Stack — Option 1 (Expo SDK 58 + CNG + TypeScript)
| Nhóm | Package đề xuất | Ghi chú |
|---|---|---|
| **Core & Routing** | `expo ~58.x`, `react-native 0.88.x`, `typescript ~5.9`, `expo-router` | Chuyển `app.json` → `app.config.ts` (CNG), xóa `mobile/android/` & `mobile/android-backup/` |
| **Server State & UI State** | `@tanstack/react-query ^5.x`, `zustand ^5.x` | Tách API cache ra khỏi Zustand |
| **Design System & Motion** | Pure JS/TS ThemeProvider (bỏ `PlatformColor` XML), `react-native-reanimated` v4, `react-native-gesture-handler`, `expo-haptics` | Tuân thủ Reduced Motion |
| **Interactive Animation** | `@rive-app/react-native` + `react-native-nitro-modules` | Virtual Garden, Mascot, Thành tựu (Phase 5A) |
| **Charts & Graphics** | `@shopify/react-native-skia`, `victory-native` (v41+ Skia) | Biểu đồ D/W/M tương tác mượt |
| **Optional Real 3D (Phase 5B)** | `react-native-filament` | Chỉ thêm khi có bộ `.glb` chuẩn; lazy-load |
| **Camera & Media** | `expo-camera`, `expo-image-picker`, `expo-image` | Live viewfinder + cache ảnh disk/memory |
| **Networking & Storage** | `axios`, `expo-secure-store`, `expo-sqlite` | Sửa hardcode lỗi tiếng Việt trong `api.ts`; offline draft queue |
| **Native SDKs** | `@supabase/supabase-js`, `@react-native-google-signin/google-signin` (Android+iOS), `expo-apple-authentication` (**bắt buộc iOS**), `react-native-purchases`, `react-native-google-mobile-ads` (v17.x bản mới không patch), `expo-notifications`, `@sentry/react-native` | Cấu hình cả Android & iOS qua `app.config.ts` |
| **Testing & CI** | Node test runner / Jest, `@testing-library/react-native`, **Maestro** E2E, `.github/workflows/mobile-ci.yml` | Bổ sung kiểm thử UI & E2E thực tế |
| **Cần gỡ bỏ (Dead deps)** | `@opentelemetry/api`, `react-native-purchases-ui` (trừ khi đổi sang RC remote paywall), `expo-auth-session`, `patch-package` (khi bỏ patch AdMob) | Giảm rác bundle & bảo trì |

> *Lưu ý tương thích:* Khi thực hiện Phase 1, phải chốt phiên bản patch chính xác của từng gói bằng `npx expo install` theo compatibility matrix của Expo SDK 58 (không cài tay version tự đoán).

### 5.2 Dependency Stack — Option 2 (Flutter 3.50.4 + Dart 3.14.4)
| Nhóm | Package đề xuất | Ghi chú |
|---|---|---|
| **Core** | Flutter `3.50.4`, Dart `3.14.4` | Dựng Design System trên core `widgets` + `ThemeExtension` để cách ly thay đổi tách `material_ui`/`cupertino_ui` |
| **State & DI** | `flutter_riverpod`, `riverpod_annotation`, `riverpod_generator` | Codegen an toàn kiểu |
| **Routing** | `go_router` | Typed routes, deep-link PKCE & auth redirect guard |
| **Networking & Model** | `dio`, `freezed`, `json_serializable`, `build_runner` | Interceptor JWT/device-id/locale/timezone + retry |
| **Persistence & Security** | `drift`, `drift_flutter`, `flutter_secure_storage` | **Dùng Drift, không dùng Isar** |
| **Animation & Charts** | `rive`, Flutter Animation API, `CustomPainter`, `fl_chart` | Rive trên Impeller (Phase 5A) |
| **Optional Real 3D (Phase 5B)** | `thermion_flutter` (Filament PBR) hoặc `model_viewer_plus` | Không dùng WebView Three.js ở UI cốt lõi; tránh `flutter_scene` khi còn trên kênh `main` |
| **Camera & Media** | `camera`, `image_picker`, `cached_network_image` | Live camera + cache ảnh |
| **Native SDKs** | `supabase_flutter`, `google_sign_in`, `sign_in_with_apple` (**bắt buộc iOS**), `purchases_flutter`, `google_mobile_ads`, `firebase_messaging`, `flutter_local_notifications`, `sentry_flutter` | Bắt buộc kiểm thử lại toàn bộ 7 SDK trên Android & iOS thật |
| **Testing & CI** | `flutter_test`, `mocktail`, `integration_test`, Codemagic / GH `macos-latest` | Cần port 192 assertion contract từ `mobile/tests/` |

> *Lưu ý tương thích:* Khi khởi tạo `mobile_flutter/`, chạy `flutter pub add` / `flutter pub outdated` để khóa chính xác minor/patch version tương thích với Dart `3.14.4` và kiểm tra AGP/Xcode requirement của từng plugin.
