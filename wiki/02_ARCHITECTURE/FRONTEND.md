# Frontend

> 2027-01-01 · Status: AUTOMATED_TESTED + WEB_DEMO_VERIFIED + RELEASE_BUILD_PROFILED (Stage B Multi-Item Interactive Scan Pins & Living Botanical Garden 2.0) · Scope: Nối UI đa món + đếm số lượng (`AiScanDetectedItemModel`, `InteractiveScanPhoto` pin tròn `30×30px` kèm tooltip chống cắt viền + dish chips đồng bộ, stepper `-1/+1` đơn vị & `±25g`, checkbox loại trừ, 11 vi chất hiển thị `—` khi `null`, khóa Free → `/paywall` và không gửi `selected_items`); gỡ bỏ hoàn toàn 7 ảnh tĩnh `assets/garden/*.jpg` và thay bằng **Living Botanical Garden 2.0** (`LivingBotanicalPainter` 60 FPS `CustomPainter` 5 cấp × 3 biome, 4 bầu trời thời gian thực `dawn/day/sunset/night`, đom đóm/bướm, vật lý lò xo giảm chấn `SpringSwayState`, nghi thức **"Tưới dinh dưỡng"** từ giọt dinh dưỡng thật lưu `SecureStorageKeys.gardenRitualState`, seam `GardenVisualEngine` cho Rive `.riv` tương lai); nâng cấp `main_demo.dart` (ảnh đĩa 5 món procedural PNG) · Source: `dart format` (`0 changed`), `flutter analyze` (`0 issues`), 3 contract/hardening gates PASS, `flutter test` (`160/160 passed`), split release APKs (`armeabi-v7a 25.1 MB`, `arm64-v8a 27.2 MB`, `x86_64 28.5 MB`), Web release (`main.dart.js 4.25 MB`, `Wasm dry run succeeded`), Browser Subagent live verification tại `http://127.0.0.1:8088/` (`0` console errors, `0/10` failed requests, `0` 404 `assets/garden/*.jpg`)

## Mupy v2 Stage B — Interactive Multi-Item Scan Pins & Living Botanical Garden 2.0 (`mobile_flutter/`) · 2027-01-01

- **Interactive Multi-Item Food Scanner (`lib/features/food_scanner/`):**
  - `scan_models.dart`: bổ sung `kCanonicalVitaminKeys`/`kCanonicalMineralKeys`, `AiScanDetectedItemModel` (`count`, `unitLabel`/`unitLabelVi`, `anchorX`/`anchorY`, `gramsPerUnit`), `DetectedItemOverride`, `ConfirmScanItemInputModel`, `ConfirmScanResponseModel.itemsLogged`, và `items` trên `AiScanResultModel`.
  - `scan_controller.dart`: thêm `selectDetectedItem`, `toggleDetectedItem`, `updateDetectedItemCount` (co giãn `quantityG` tỷ lệ theo `gramsPerUnit`), `updateDetectedItemPortion`. Trong `saveAllPending()`, **chỉ** gửi `selectedItems` khi `isPremium == true && card.detectedItems.isNotEmpty && card.includedItems.isNotEmpty` (đảm bảo Free không bao giờ đụng lỗi `403 premium_required`).
  - `interactive_scan_photo.dart`: giữ nguyên `Image.memory(..., cacheWidth: 960)` tuân thủ `check_phase6_hardening.dart`; vẽ pin tròn nhỏ `30×30px` (`1..N` PRO / `🔒` Free), vòng pulse dừng sạch khi bật `shouldReduceMotion`, tooltip nổi chống cắt cạnh trái/phải/trên, và thanh chip món đồng bộ ngay dưới ảnh.
  - `scan_result_card.dart` & `scan_screen.dart`: 3 nhánh UI (`PRO` đa món kèm trình kiểm tra từng món + 11 vi chất hiển thị `—` trung thực khi thiếu + ghi chú lưu riêng từng dòng; `PRO` 1 món đếm được; `Free` hiện teaser khóa đa món → `/paywall` và giữ nguyên mọi key kiểm thử cũ).
- **Living Botanical Virtual Garden 2.0 (`lib/features/virtual_garden/` & `dashboard/`):**
  - **Đã xóa toàn bộ 7 file JPG tĩnh `mobile_flutter/assets/garden/*.jpg`** (giảm dung lượng APK `armeabi-v7a` `25.33 → 25.1 MB`, `arm64-v8a` `27.41 → 27.2 MB`, `x86_64` `28.68 → 28.5 MB`) và gỡ `assets/garden/` khỏi `pubspec.yaml` cùng `GardenBiome.assetPathForStage`.
  - `living_garden_physics.dart`: `resolveGardenTimeOfDay` (`dawn`/`day`/`sunset`/`night`), `resolveGardenVitality` (`radiant`/`healthy`/`thirsty`), `deriveTodayNutrientOrbs` (tối đa 4 giọt thật: `meal_spark`, `protein_drop`, `fiber_leaf`, `balance_sun` dẫn xuất hoàn toàn từ bữa ăn đã ghi hôm nay), và bộ dao động lò xo giảm chấn `SpringSwayState`.
  - `living_botanical_painter.dart`: 60 FPS procedural vector `CustomPainter` (7 lớp: bầu trời + mặt trăng/mặt trời/sao/mây, tia sáng thể tích, hậu cảnh lá, 3 loại chậu đặc trưng — đất nung / khay suiban / chậu gỗ tuyết tùng, 5 cấp tiến hóa × 3 biome gồm Monstera/Ficus cổ điển, Bonsai Sakura rơi cánh hoa, Lan Nhiệt Đới phát sáng sinh học, giọt sương, bướm ban ngày / đom đóm ban đêm, tia năng lượng **"Tưới dinh dưỡng"** & vòng nở hoa). Chừa seam `GardenVisualEngine.riveAdapter` cho `.riv` tương lai.
  - `greenhouse_stage_art.dart` & `garden_controller.dart` & `garden_screen.dart`: giữ nguyên `RepaintBoundary` + `Semantics`, hỗ trợ chạm/kéo tán cây đàn hồi lò xo + `GreenhouseHaptics.medium`, lưu trạng thái các giọt đã tưới trong ngày vào `SecureStorageKeys.gardenRitualState(userId)` (tự xóa khi `signOut`/`deleteAccount`), và dùng `staticPreview: true` cho thumbnail 3 biome.
- **Lưu ý phạm vi kiểm chứng:** Đã kiểm chứng tự động (`160/160` tests, `0` issues), build Web/APK release và kiểm chứng trực quan trên trình duyệt (`http://127.0.0.1:8088/`). **Chưa** kiểm chứng hiệu năng FPS thực tế và cảm giác haptic/animation trên iPhone/Android vật lý cho Stage B (cần build `.ipa`/APK mới để UAT máy thật).

> 2027-01-01 · Status: AUTOMATED_TESTED + RELEASE_BUILD_PROFILED (Phase 6 Optimization, Security & Accessibility) · Scope: Nén ảnh upload scan (`1280px`, quality `80`), đặt `cacheWidth` cho toàn bộ `Image.memory`/`Image.asset`, cô lập `RepaintBoundary` & bổ sung `Semantics` trên `CalorieProgressRing`/`GreenhouseStageArt`/`Interactive3dDishStage`/`ScannerViewfinderCard`/`scan_queue_remove_*`; bật Android Release security (`allowBackup="false"`, `usesCleartextTraffic="false"` chỉ ở `release/AndroidManifest.xml`, loader `key.properties` tùy chọn, R8 `isMinifyEnabled`/`isShrinkResources` + `proguard-rules.pro` gồm 11 rule `-dontwarn play.core`); thêm cổng kiểm tra `tool/check_phase6_hardening.dart` vào `mobile-ci.yml` và `test/core/phase6_hardening_test.dart` · Source: `dart format` (`168 files, 0 changed`), `flutter analyze` (`0 issues`), 3 contract gates PASS, `flutter test` (`152/152 passed`), split release APKs (`armeabi-v7a 25.33 MB`, `arm64-v8a 27.41 MB`, `x86_64 28.68 MB`), Web release (`main.dart.js 4.2 MB`, `Wasm dry run succeeded`)

## Mupy v2 Phase 6 — Tối ưu hiệu năng, Bảo mật Android Release, A11y & Profiling (`mobile_flutter/`) · 2027-01-01

- **Image & Memory:** Tách hằng số `kScanImageMaxDimension = 1280`, `kScanImageQuality = 80` trong `scan_image_picker.dart` (áp dụng cho cả `pickImage` & `pickMultiImage` kèm `maxHeight`). Thêm `cacheWidth` cho mọi ảnh decoded (`scan_screen.dart`: `264`, `scan_result_card.dart`: `960`, `garden_screen.dart`: `480`, `greenhouse_stage_art.dart`: `480|960`).
- **RepaintBoundary & Accessibility (a11y):** Cô lập vẽ bằng `RepaintBoundary` cho `CalorieProgressRing` (`ExcludeSemantics` trên vòng vẽ), `GreenhouseStageArt` (`Semantics(image: true, button: ...)`), `Interactive3dDishStage` (`Semantics(label: specimen.nameFor(...))` giữ hotspot pins độc lập), và `ScannerViewfinderCard` (khung ngắm + tia laser). Nâng cấp nút xóa hàng đợi scan (`scan_queue_remove_*`) lên vùng chạm `32×32` kèm `Semantics(button: true)`.
- **Android Release Security & R8:** Thêm `android:allowBackup="false"` tại `main/AndroidManifest.xml`, tạo `release/AndroidManifest.xml` với `android:usesCleartextTraffic="false"` (giữ dev LAN hoạt động bình thường), tạo `proguard-rules.pro` (Flutter, Drift/SQLite, Sentry, RevenueCat, Google Sign-In, SecureStorage, 11 lớp tùy chọn `com.google.android.play.core.*` do R8 phát hiện), cấu hình `key.properties` tùy chọn + `isMinifyEnabled = true` + `isShrinkResources = true` trong `build.gradle.kts`, ignore `android/key.properties`, `*.jks`, `*.keystore`.
- **CI Gate & Release Bundle Profiling:** Thêm `tool/check_phase6_hardening.dart` gắn vào `.github/workflows/mobile-ci.yml` và `test/core/phase6_hardening_test.dart`.
  - Split Release APKs (R8, `276.6s`): `app-armeabi-v7a-release.apk` **`25.33 MB`**, `app-arm64-v8a-release.apk` **`27.41 MB`**, `app-x86_64-release.apk` **`28.68 MB`**; font tree-shake: `CupertinoIcons` **-99.7%**, `MaterialIcons` **-98.8%**.
  - Web Release demo (`221.5s`, `Wasm dry run succeeded`): `build/web/main.dart.js` **`4.2 MB`** (`4,401,637 B`).

> 2026-12-31 · Status: AUTOMATED_TESTED + LOCAL_BACKEND_READY · Scope: Thiết lập build iOS `.ipa` unsigned cho Sideloadly/AltStore trên máy Windows (`.github/workflows/ios-unsigned-ipa.yml`, `mobile_flutter/ios/Podfile` `iOS 15.0`, `Info.plist` `NSAllowsLocalNetworking` cho mạng LAN dev) và khởi chạy backend Docker cục bộ Alembic `021 (head)` (`54` món Việt, Redis 7, `/health` & `/api/v1/app/version-check` `200 OK` trên `http://192.168.1.3:8000`). Ghi nhận 2 lần thử `cloudflared` quick tunnel đều gặp NXDOMAIN trên `1.1.1.1`/`8.8.8.8`, đồng thời Supabase cũ `oxqmvrwgtkclbmevuzob.supabase.co` không còn phân giải DNS nên cần tạo project Supabase Free mới cho Auth thật · Source: `docker compose`, `alembic current`, `Invoke-WebRequest`, `flutter analyze` & contract checks

## Đóng gói iOS `.ipa` Unsigned & Kiểm thử trên iPhone thật từ Windows (`mobile_flutter/`) · 2026-12-31

- **`mobile_flutter/ios/Podfile`:** Khởi tạo từ template chính thức của Flutter, khóa `platform :ios, '15.0'` và ép `IPHONEOS_DEPLOYMENT_TARGET = '15.0'` trong `post_install` để khớp `Runner.xcodeproj`, `google_sign_in_ios` và `image_picker_ios`.
- **`mobile_flutter/ios/Runner/Info.plist`:** Thêm `NSLocalNetworkUsageDescription` và `NSAppTransportSecurity.NSAllowsLocalNetworking = true` (cho phép HTTP nội bộ RFC1918 như `http://192.168.1.3:8000/api/v1` trong môi trường dev cùng Wi-Fi, vẫn giữ bắt buộc HTTPS cho Internet công cộng).
- **`.github/workflows/ios-unsigned-ipa.yml`:** Workflow `workflow_dispatch` trên `macos-latest` (`target_mode`: `live|demo`, `app_env`: `dev|preview`). Kiểm tra đầu vào qua `env:` (chặn `service_role`, bắt buộc `https://` khi `preview`, chấp nhận `http://` hoặc `https://` khi `dev`), chạy `pod install --repo-update`, `flutter build ios --release --no-codesign`, đóng gói `Payload/Runner.app` thành `.ipa` và upload artifact `14` ngày để cài miễn phí qua **Sideloadly / AltStore**.
- **Backend Docker cục bộ & Giới hạn mạng:** `ai-nutrition-app-backend-1` + `db` + `redis` đã chạy, nâng cấp `alembic 019 → 020 → 021 (head)` (`54` món `food_database_vn`), phản hồi `200 OK` trên `http://127.0.0.1:8000` và `http://192.168.1.3:8000`. Hai lần chạy `cloudflared` quick tunnel (`QUIC` & `HTTP/2`) đều báo NXDOMAIN cho `*.trycloudflare.com` trên `1.1.1.1` và `8.8.8.8`. Chưa build `.ipa` thực tế trên runner macOS (chờ push & chạy Actions).

> 2026-12-30 · Status: AUTOMATED_TESTED + WEB_DEMO_VERIFIED (Phase 5 Polish, Settings/Preferences/Security, Fail-Closed Ads & Interactive 3D Explorer) · Scope: Commit sạch Phase 4C (`96efe45`) và hoàn thiện Phase 5 trong `mobile_flutter/`: tự reload tại chỗ khi đổi tier `Free → PRO` trên `Insights`/`Coach` + `GreenhouseHaptics` (no-op trên Web/Reduced Motion); triển khai `SettingsScreen` (`/settings`), `PreferencesScreen` (`/preferences` đúng schema `HealthConditionItem`/`FoodPreferenceItem`), `ChangePasswordScreen` (`/change-password` ẩn mật khẩu cũ cho Google-only, xác minh mật khẩu cũ cho email), luồng xóa tài khoản 2 bước (`DELETE /api/v1/account`, giữ nguyên phiên khi lỗi backend); chính sách quảng cáo fail-closed (`shouldShowBannerAd`, `InterstitialCapPolicy` grace `3`, cooldown `180s`, cap `< 3`) + `GreenhouseAdBannerSlot`; `Food3dViewerScreen` (`/food-3d-viewer`) mô hình 3D xoay `360°` pure Flutter `CustomPainter` (3 món, zoom/reset, hotspot pins, tắt tự xoay khi bật Reduced Motion, disclaimer trung thực không phải quét thể tích 2D); sửa bug `TextEditingController` dispose sớm khi đóng dialog (`preferences_screen.dart`, `recipes_screen.dart`); nâng cấp `main_demo.dart` (nút `3D View`, `Settings`, `_DemoProfileRepository`) · Source: `dart format` (`166 files, 0 changed`), `flutter analyze` (`0 issues`), `flutter test` (`148/148 passed`), `check_env_config.dart` & `check_quota_sync.dart` PASS, `flutter build web` (`158.2s`, `Wasm dry run succeeded`), `flutter build apk --debug` (`189.8s`) + Browser Subagent live verification tại `http://127.0.0.1:8088/?v=5` (`0` console errors, `0/17` failed requests, `0` overflow)

## Mupy v2 Phase 5 — Settings/Preferences/Security, Fail-Closed Ads, 3D Explorer & Motion Polish (`mobile_flutter/`) · 2026-12-30

- **Reactive Tier Reload & Haptics:** Thêm `ref.listen<bool>(subscriptionControllerProvider.select((s) => s.isPremium), ...)` tại `NutritionInsightsScreen` và `AiCoachScreen` để mở khóa/khóa lại ngay tại chỗ khi tier thay đổi. Thêm `lib/shared/motion/greenhouse_haptics.dart` (no-op khi `kIsWeb` hoặc `shouldReduceMotion`) và `clearSnackBars()` cho thao tác lưu công thức/scan/cá nhân hóa.
- **Settings, Personalization & Account Security (`lib/features/profile/`):**
  - `ApiProfileRepository`: nối `GET/PUT /api/v1/profiles/me`, `DELETE /api/v1/account`, và `GET /api/v1/app/version-check` (dùng `compareSemver` thuần trong `evaluateAppVersion`). Model `UserPersonalizationModel` gửi đúng schema backend (`health_conditions: list[{condition, notes?}]`, `food_preferences: list[{original_text, normalized_tags}]`).
  - `PreferencesScreen` (`/preferences`): 4 nhóm chip preset + thêm mục tùy chỉnh qua `_CustomTagDialog` (`StatefulWidget` tự quản lý `TextEditingController`), thanh lưu cố định. Đồng thời áp dụng cùng mẫu `_CreateCollectionDialog` an toàn cho `RecipesScreen`.
  - `ChangePasswordScreen` (`/change-password`): `AuthController.changeOrCreatePassword` ẩn trường *Mật khẩu hiện tại* với tài khoản Google-only, xác minh mật khẩu hiện tại qua `signInWithPassword` trước khi cập nhật cho tài khoản email, không tự đăng xuất sau khi đổi thành công.
  - `SettingsScreen` (`/settings`): hiển thị phương thức đăng nhập (`identities`/`app_metadata`), số điện thoại ẩn hoặc *Chưa thêm*, giao diện/ngôn ngữ, kiểm tra cập nhật phiên bản `v2.0.0`, dialog URL Điều khoản/Quyền riêng tư kèm *Sao chép URL* (không thêm native plugin thừa), và **Vùng nguy hiểm** xóa tài khoản 2 bước nhắc hủy gia hạn Google Play/App Store riêng; `AuthController.deleteAccount()` **chỉ** xóa dữ liệu local/đăng xuất sau khi backend trả thành công.
- **Fail-Closed Ads Policy (`lib/features/ads/`):** `shouldShowBannerAd` và `InterstitialCapPolicy` (grace `>= 3` scans, cooldown `>= 180s`, daily cap `< 3`) luôn trả `false` khi Premium, `!env.adsEnabled`, thiếu consent hoặc Google test ID trên production. `GreenhouseAdBannerSlot` thu gọn về `SizedBox.shrink()` khi chưa đủ điều kiện.
- **Interactive 3D Food Explorer (`lib/features/food_3d_viewer/`):** Dựng sân khấu 3D pure Flutter (`CustomPainter` chiếu phối cảnh, sắp xếp theo chiều sâu, đổ bóng & viền sáng, zero WebView/CDN/GLB nặng) cho 3 món (*Phở Bò Tái*, *Cơm Gà Áp Chảo*, *Salad Ức Gà & Bơ*). Hỗ trợ kéo xoay 360°, phóng to/thu nhỏ, đặt lại góc, chạm pin hotspot đọc dinh dưỡng từng lớp, tự động dừng quay khi bật *Giảm chuyển động* (`shouldReduceMotion`), và hiển thị ghi chú trung thực (*mô hình minh họa tham khảo, không phải quét thể tích từ ảnh 2D*). Gắn lối vào từ `ProfileScreen` và `GardenScreen` (`garden_open_3d_btn`). Không đổi backend; chưa kiểm chứng camera/AdMob/RevenueCat thật trên máy vật lý hay build iOS Xcode.

> 2026-12-30 · Status: AUTOMATED_TESTED + WEB_DEMO_VERIFIED (Phase 4C Recipes Studio, Nutrition Insights & AI Coach) · Scope: Commit sạch Phase 4B (`2d27ad4`) và hoàn thiện toàn bộ tính năng lõi Phase 4C trong `mobile_flutter/`: thêm `fl_chart 1.3.2` + `ApiTimeouts.aiGeneration = 60s`; triển khai `features/recipes/` (thư viện, ghim, bộ sưu tập Drift `RecipeLibraryPrefs`, tạo AI theo tên/URL/tự nhập, ép `source` chỉ `url|image`, dịch `/localize`, tối ưu AI khóa Free → `/paywall`, ghi nhật ký `POST /food-logs/from-recipe`); triển khai `features/nutrition_insights/` (`fl_chart` `BarChart` Calories + đường mục tiêu & `LineChart` Macro P/C/F tôn trọng Reduced Motion, zero trường nước, Free `7 ngày` / PRO `30 & 90 ngày` + `WeeklyReportModel`); triển khai `features/ai_coach/` (cổng khóa Free → `/paywall`, chat nhiều lượt UUID v4 `request_id` + `session`, chips ràng buộc, thẻ gợi ý, disclaimer y tế chỉ hiện khi server gắn `disclaimer_required`, xử lý `409/429/503`); mở lối vào từ `HomeScreen`, `DiaryScreen`, `ProfileScreen` (giữ nguyên thanh 5 tab); nâng cấp `main_demo.dart` liên thông `_DemoNutritionStore` · Source: `dart format` (`151 files, 0 changed`), `flutter analyze` (`0 issues`), `flutter test` (`136/136 passed`), `check_env_config.dart` & `check_quota_sync.dart` PASS, `flutter build web` (`258.0s`, `Wasm dry run succeeded`), `flutter build apk --debug` (`155.6s`) + Browser Subagent live verification tại `http://127.0.0.1:8088/?v=4c` (`0` console errors, `0` failed requests, `0` overflow)

## Mupy v2 Phase 4C — Recipes Studio, Nutrition Insights (`fl_chart`) & AI Nutrition Coach (`mobile_flutter/`) · 2026-12-30

- **Dependencies & Timeouts:** Thêm `fl_chart 1.3.2` (pure Dart/Flutter, tương thích Android/iOS/Web/Wasm) và thêm `ApiTimeouts.aiGeneration = Duration(seconds: 60)` tại `dio_client.dart`. Không sửa đổi backend.
- **Recipes Studio (`lib/features/recipes/`):**
  - `ApiRecipeRepository`: nối `GET /recipes`, `POST /recipes` (bắt buộc `source` chỉ `'url'` hoặc `'image'`), `PUT /recipes/{id}`, `PATCH /recipes/{id}/pin`, `DELETE /recipes/{id}`, `POST /recipes/{id}/localize`, `POST /recipes/generate-from-name`, `POST /recipes/generate-from-url`, `POST /recipes/optimize` (`403 premium_required` / `429 ai_quota_exhausted`), `POST /food-logs/from-recipe`, và lưu bộ sưu tập cá nhân qua bảng Drift sẵn có `RecipeLibraryPrefs` (không migrate schema).
  - UI (`RecipesScreen`, `CreateRecipeSheet`, `_RecipeDetailSheet`): tìm kiếm, lọc *Đã ghim*/bộ sưu tập, 3 chế độ tạo (*AI theo tên*, *AI từ URL*, *Tự nhập*), dịch VI/EN, tối ưu AI khóa Free → `/paywall`, và *Ghi nhật ký* 1 chạm làm mới đồng bộ Dashboard/Diary/Garden.
- **Nutrition Insights (`lib/features/nutrition_insights/`):**
  - `ApiInsightsRepository`: nối `GET /nutrition/trends?from=...&to=...` (đọc đúng alias JSON `from`/`to`, **không còn trường nước**) và `GET /nutrition/weekly-report`.
  - Biểu đồ có mục đích (`CaloriesTrendChart` bar chart + đường mục tiêu đứt nét; `MacroTrendChart` line chart P/C/F), đặt `duration: Duration.zero` khi bật `shouldReduceMotion`. **Free** xem `7 ngày`, khóa `30 & 90 ngày` → `/paywall`; **Premium** mở rộng đầy đủ kèm thẻ *Tổng kết tuần* (chất xơ + độ phủ vi chất).
- **AI Nutrition Coach (`lib/features/ai_coach/`):**
  - `ApiCoachRepository`: nối `GET /nutrition/coach/history` và `POST /nutrition/coach/chat` (gửi UUID v4 `request_id` ≥ 8 ký tự cùng `session`).
  - UI (`AiCoachScreen`): cổng khóa Free (`coach_premium_gate`) → `/paywall`; màn chat Premium hiện chips `applied_constraints`, thẻ `recommendations`, `quick_replies` chạm gửi ngay, banner `coach_medical_disclaimer` **chỉ khi** server gắn `disclaimer_required == true`, xử lý `409 coach_request_in_progress`, `429`, `503` mà không mất tin nhắn.
- **Entry Points & Lưu ý UX nhỏ:** Gắn nút truy cập từ `HomeScreen` (`Công thức`, `Phân tích`, `AI Coach`), `DiaryScreen` (`Công thức`), và `ProfileScreen` (`Phân tích dinh dưỡng`, `AI Coach`); giữ nguyên thanh 5 tab. *Ghi chú UX:* nếu đổi gói `Tier: Free → PRO` trực tiếp trong lúc đang đứng ở thẻ khóa `Insights 30 ngày` hoặc `Coach`, màn hình chưa tự tải lại tại chỗ cho tới khi bấm lại chip/mở lại route (sẽ bổ sung listener trong Phase 5 Polish). Chưa test API backend live / thiết bị thật / iOS Xcode.

> 2026-12-30 · Status: AUTOMATED_TESTED + WEB_DEMO_VERIFIED (Phase 4B AI Food Scanner & Full Food Diary) · Scope: Commit sạch Phase 4A++ (`8c3f71b`) và triển khai trọn vẹn Phase 4B trong `mobile_flutter/`: thêm `image_picker 1.2.4` + `http_parser 4.1.3` (kèm quyền `CAMERA` / `NSPhotoLibraryUsageDescription`); cập nhật `FoodLogEntryModel` (`servingsLogged`, `imageUrl`, `isRecipeBacked`) và sửa `HomeScreen.initState` tự gọi `loadGarden()` để đồng bộ `Lv.3`/biome ngay khi mở app; hoàn thiện `features/food_diary/` (4 bữa, lịch tháng `dates-with-logs`, Drift search cache fallback, vá lỗi tiềm ẩn v1 `vn-{id}` qua `POST /foods/` trước `POST /food-logs`, `FoodLogUpdate` loại trừ lẫn nhau food vs recipe, hàng đợi ngoại tuyến FIFO `OfflineFoodLogQueue`, mở rộng 11 vi chất Free/PRO); hoàn thiện `features/food_scanner/` (hàng đợi 1–5 ảnh, `POST /ai-scan/batch` `MultipartFile.fromBytes`, viewfinder tôn trọng Reduced Motion, carousel ngang `PageView`, hạ cấp dinh dưỡng thiếu thành `aiError`, retry từng ảnh, xác nhận xóa không hoàn lượt, xử lý `429 ai_quota_exhausted` → `/paywall`, lưu `POST /ai-scan/confirm` làm mới Dashboard/Diary/Garden); nâng cấp `main_demo.dart` dùng chung `_DemoNutritionStore` · Source: `dart format` (`133 files, 0 changed`), `flutter analyze` (`0 issues`), `flutter test` (`130/130 passed`), `check_env_config.dart` & `check_quota_sync.dart` PASS, `flutter build web` (`74.3s`, `Wasm dry run succeeded`), `flutter build apk --debug` (`117.7s`) + Browser Subagent live verification tại `http://127.0.0.1:8088` (`0` console errors, `0` failed requests, `0` overflow)

## Mupy v2 Phase 4B — AI Food Scanner & Full Food Diary (`mobile_flutter/`) · 2026-12-30

- **Dependencies & Native Permissions:** Thêm `image_picker 1.2.4` và `http_parser 4.1.3` (để `MediaType.parse` không vướng lint transitive), bổ sung `<uses-permission android:name="android.permission.CAMERA" />` tại `AndroidManifest.xml` và `NSCameraUsageDescription` / `NSPhotoLibraryUsageDescription` tại `ios/Runner/Info.plist`. Không thêm `camera` hoặc `cached_network_image` để giữ bề mặt native gọn và tương thích Android/iOS/Web.
- **Dashboard Boot Sync (`HomeScreen` & `FoodLogEntryModel`):** Thêm `servingsLogged`, `imageUrl`, `isRecipeBacked` vào `FoodLogEntryModel`. Sửa `HomeScreen.initState` tự động kích hoạt `gardenControllerProvider.notifier.loadGarden()` ngay lúc khởi động (khi `hasBackendUser` và chưa tải achievements) để Terrarium Hero hiển thị đúng cấp/biome (`Lv.3 · Tán xanh`) từ frame đầu tiên.
- **Full Food Diary (`lib/features/food_diary/`):**
  - `DiaryRepository` (`ApiDiaryRepository`): gọi `GET /food-logs/dates-with-logs?month=YYYY-MM`, `GET /foods/search` kèm cache Drift `CachedFoodSearch` (fallback khi offline/timeout), **vá lỗi v1 `vn-{id}`** bằng cách gọi `POST /foods/` (`source: 'vn_database'`, `vn_food_id`) lấy UUID thật trước khi `POST /food-logs`, ràng buộc nghiêm ngặt `FoodLogUpdate(extra="forbid")` (`quantity_g` XOR `servings_logged` theo `isRecipeBacked`), và hàng đợi ngoại tuyến FIFO `OfflineFoodLogQueue` cho `create`/`delete` (tự động đồng bộ lại khi bấm *Đồng bộ ngay*).
  - UI (`DiaryScreen`, `DiaryCalendarSheet`, `AddFoodSheet`, `EditFoodLogSheet`): đồng bộ `WeekDateStrip` với Dashboard, lịch tháng có chấm màu adherence, 4 thẻ bữa ăn với thanh tỷ lệ macro, tab *Tìm món* / *Nhập thủ công*, sửa/xóa bản ghi, và mở rộng chi tiết món hiện Chất xơ + khóa/mở 11 vi chất theo gói Free/PRO.
- **AI Food Scanner (`lib/features/food_scanner/`):**
  - `ScanImagePickerAdapter` (`FlutterImagePickerAdapter`): đọc `XFile.readAsBytes()` dùng chung Android/iOS/Web, kiểm tra MIME hợp lệ (`jpeg/png/webp/heic`) và trần `10 MB`.
  - `ScanRepository` (`ApiScanRepository`): upload `POST /ai-scan/batch` bằng `MultipartFile.fromBytes` + `MediaType.parse`, timeout `90s`, cập nhật tiến độ `onSendProgress`, lưu idempotent qua `POST /ai-scan/confirm`.
  - `ScanController` & UI (`ScannerViewfinderCard`, `ScanResultCard`, `ScanScreen`): giới hạn hàng đợi `1–5` ảnh (loại trùng), pre-flight quota & bắt `429 ai_quota_exhausted` dẫn `/paywall`, laser quét tôn trọng `shouldReduceMotion`, carousel ngang `PageView`, tự hạ cấp `status == success` thiếu dữ liệu calo/macro hợp lệ về `aiError` (trung thực, không bịa dinh dưỡng), cảnh báo độ tin cậy `< 65%`, retry riêng từng ảnh lỗi, xác nhận xóa nhắc không hoàn lượt, chỉnh khẩu phần `±25 g` / loại bữa live, khóa/mở 11 vi chất ước tính Free/PRO, và *Lưu tất cả* làm mới đồng thời Dashboard, Diary và Garden.
- **Demo Tương tác Liên thông (`lib/main_demo.dart`):** Dùng chung `_DemoNutritionStore` giữa Dashboard, Diary và Scan kèm nút `Diary`/`Scan` trên thanh trên cùng. Chưa kiểm chứng runtime camera/upload thật trên thiết bị vật lý Android/iOS hay build iOS Xcode.

> 2026-12-28 · Status: AUTOMATED_TESTED + WEB_DEMO_VERIFIED (Phase 4A++ Water Removal, Micronutrients, Paywall & Artistic Garden) · Scope: Gỡ sạch theo dõi nước khỏi `mobile_flutter/` (xóa `water_tracker_card.dart`, `home_shell_screen.dart`, `OfflineWaterLogQueue`, 11 khóa dịch, đổi `macroWater → macroFiber`); vá lỗi `error_mapper.dart` đọc `detail['error']` (`403 premium_required`); thêm `MicronutrientCard` (Chất xơ 30 g Free + 11 vi chất Premium mở `/paywall`); tích hợp `purchases_flutter 12.6.2` (`RevenueCatBillingAdapter` guarded `kIsWeb`), `PaywallScreen` (`/paywall`, 3 gói + fail-closed guard) và `ProfileScreen` (gói + hạn mức AI); tạo 7 tranh thực vật (`assets/garden/*.jpg`, `334 KB`) + `GreenhouseStageArt` đa lớp 60fps & `GardenScreen` 5 cấp / 3 Biome nối `/garden/*` · Source: `dart format` (`116 files, 0 changed`), `flutter analyze` (`0 issues`), `flutter test` (`122/122 passed`), `check_env_config.dart` & `check_quota_sync.dart` PASS, `flutter build apk --debug` PASS (`664.1s`), `flutter build web` (`127.6s`, `Wasm dry run succeeded`) + Browser Subagent live verification (`0` console errors, `0` failed requests, `0` overflow)

## Mupy v2 Phase 4A++ — Gỡ Nước, Vi lượng, Paywall & Khu vườn Nghệ thuật (`mobile_flutter/`) · 2026-12-28

- **Gỡ sạch Theo dõi nước:** Đã xóa `water_tracker_card.dart`, file chết `home_shell_screen.dart`, bảng Drift `OfflineWaterLogQueue` (`build_runner` tái sinh `app_database.g.dart`), `dailyWaterGoalMl` trên `BackendUserProfile`/Onboarding Bước 4, 11 khóa dịch nước trong `app_vi.arb`/`app_en.arb`, và đổi token `macroWater` sang `macroFiber` (`#0D7A6F` light / `#4FD1C5` dark, đạt WCAG `>= 4.5:1`).
- **Chất xơ & 11 Thành phần vi lượng (`MicronutrientCard`):** Thế chỗ thẻ nước trên `HomeScreen`. `DailySummaryModel` nay parse đầy đủ `total_vitamins`, `total_minerals`, `reference_goals`, `micronutrient_covered_logs`, `micronutrient_sources`. Chất xơ (`30 g`) mở miễn phí; **Free** thấy teaser khóa 11 vi chất + nút **Mở khóa Premium** → `/paywall`; **Premium** xem 2 tab *5 Vitamin* (`A, C, D, E, B12`) & *6 Khoáng chất* (`Canxi, Sắt, Magie, Kali, Kẽm, Phốt pho`) kèm nhãn nguồn trung thực.
- **Paywall, RevenueCat & Hồ sơ (`lib/features/subscription/`, `lib/features/profile/`):** Cài `purchases_flutter 12.6.2` qua `RevenueCatBillingAdapter` (guard `kIsWeb` cho web demo). `purchase_policy.dart` giữ nguyên ưu tiên `lifetime > annual > monthly` và lá chắn chống mua trùng fail-closed (`active / unknown / eligible`). Đã vá `error_mapper.dart::_extractCode` để đọc cả `detail['error']` (khắc phục lỗi `403 {"error": "premium_required"}`). Mount `/paywall` full-screen trên `app_router.dart`, thêm nút `PRO` trên header Dashboard và thay `ProfileShellScreen` bằng `ProfileScreen` (gói + thanh hạn mức `AI Food Scan` / `AI Công thức` + đổi theme/ngôn ngữ/đăng xuất).
- **Khu vườn Nghệ thuật 5 cấp & 3 Chủ đề (`lib/features/virtual_garden/`):** Đóng gói 7 tranh minh họa thực vật `640×640` JPEG tại `assets/garden/` (`classic_stage_1..5.jpg`, `biome_zen_bonsai.jpg`, `biome_tropical_orchid.jpg`, tổng `334 KB`). `GreenhouseStageArt` dựng sân khấu đa lớp 60fps (tia nắng xiên, đom đóm/hạt phấn, chuyển động thở/đung đưa, chạm phát sáng + haptic, tôn trọng Reduced Motion, chừa slot Rive `.riv` Phase 5A). `GardenScreen` nối thật `GET /garden/state`, `POST /garden/claim-milestone` và `PATCH /garden/theme` (2 biome Premium khóa Free → `/paywall`). *Ghi chú nhỏ:* `HomeScreen.initState` hiện chưa tự gọi `loadGarden()`, nên `GreenhouseTerrariumHero` hiển thị `Lv.1 · Hạt mầm` cho tới khi người dùng ghé tab `Khu vườn` (sau đó đồng bộ đúng cấp/biome). Chưa kiểm chứng giao dịch RevenueCat thật trên Store / build iOS Xcode.

> 2026-12-28 · Status: AUTOMATED_TESTED + WEB_DEMO_VERIFIED (Phase 4A+ TDEE Onboarding & Living Greenhouse UI) · Scope: Commit Phase 4A tại `6552eb0` và nâng cấp trực tiếp trong `mobile_flutter/`: khôi phục 100% động cơ TDEE/MET/Deadline 4 bước từ v1 (`tdee_calculator.dart`, `ActivityHabitPicker`, `ResultPanel` kèm tooltip `BMR`/`TDEE`), nâng cấp Dashboard sang bản sắc Nhà kính sống (`GreenhouseTerrariumHero`, 3 bình dưỡng chất lỏng `MacroProgressCard`, `WaterTrackerCard` Dew Vessel, hiển thị tên món + macro inline), bổ sung `GardenScreen` tương tác (`/garden`, xem trước `Lv.1`–`Lv.4`, tưới sương), sửa lỗi tràn `_InfoRow` + import `GreenhouseTypography`, sửa tách `sub:` trong `main_demo.dart` · Source: `dart format` PASS (`105 files, 0 changed`), `flutter analyze` (`0 issues`), `flutter test` (`118/118 passed`), `check_env_config.dart` & `check_quota_sync.dart` PASS, `flutter build web -t lib/main_demo.dart --no-web-resources-cdn` (`Wasm dry run succeeded`) + Browser Subagent live verification tại `http://127.0.0.1:8088` (`0` console errors, `0` failed requests, `0` overflow)

## Mupy v2 TDEE Onboarding Restoration & Living Greenhouse UI (`mobile_flutter/` Phase 4A+) · 2026-12-28

- **Khôi phục động cơ Onboarding khoa học từ v1 (`lib/features/onboarding/`):**
  - Port nguyên bản `mobile/constants/metCatalog.ts` + `ActivityHabitPicker.tsx` sang `domain/tdee_calculator.dart` (Mifflin-St Jeor BMR, `estimateActivityTdee` = `(BMR * 1.2) + ((MET * intensity * 3.5 * W / 200) * min * sessions) / 7`, `getSuggestedWeeklyRate`, kiểm tra hạn chót 3 tầng `validateTargetDeadline` `safe/warning/danger`, `buildPreviewWeightGoalSnapshot`).
  - Nâng cấp `onboarding_models.dart` gửi đủ `target_date`, `activity_type` (mã hóa `sub:` cho môn phụ), `sessions_per_week`, `minutes_per_session`, `workout_style` khớp `backend/app/schemas/user.py::OnboardingRequest`. `onboarding_repository.dart` gọi thêm `GET /profile/weight-goal/active` sau `POST /auth/onboarding` để nạp `WeightGoalSnapshot` (`lastWeightGoal` trên `AuthState`).
  - UI 4 bước (`onboarding_screen.dart` + `widgets/activity_habit_picker.dart`): (1) Thông tin cơ thể + **Live BMR pill** → (2) Mục tiêu + chặn giảm cân vị thành niên `<18` + cân nặng mục tiêu + `Gợi ý` + 4 tốc độ tuần + preset/`showDatePicker` + **bảng kiểm tra hạn chót 3 tầng** → (3) `ActivityHabitPicker` (11 bộ môn + môn phụ `Thể thao`/`Võ thuật`, 1–7 buổi/tuần, `30p/1h/1.5h/2h/2h+`, 4 cường độ `0.75×/1.0×/1.3×/1.6×`, **thẻ Live TDEE nền rừng tối**) → (4) `ResultPanel` hiển thị `kcal`, 4 macro/nước, `BMR`/`TDEE` kèm nút `(i)` giải thích, tốc độ tuần, cảnh báo `!isFeasible`. Đã bọc `Expanded`/`Flexible` cho `_InfoRow` chống tràn ở màn hẹp (`304dp`).
- **Bản sắc Nhà kính sống (Dashboard & Virtual Garden):**
  - `GreenhouseTerrariumHero` (`dashboard/presentation/widgets/greenhouse_terrarium_hero.dart`): lồng kính rừng sâu với `GreenhousePlantPainter` procedural biến đổi theo năng lượng + độ ẩm, cạnh `CalorieProgressRing`.
  - `MacroProgressCard`: 3 bình dưỡng chất lỏng dạng ống nghiệm có mặt khum meniscus (`CustomPainter`). `WaterTrackerCard`: `Dew Vessel` hình giọt sương gợn sóng, giữ đủ key `+250 ml`, `+500 ml`, badge chờ đồng bộ. `HomeScreen`: bổ sung `greenhouse_insight_card` trung thực và hiển thị thẳng tên món + `P/C/F` cho từng bữa (`Phở Bò Tái`, `Cơm Gà Áp Chảo`, `Sữa Chua Hy Lạp & Hạt`).
  - `GardenScreen` (`lib/features/virtual_garden/presentation/screens/garden_screen.dart`, route `/garden`): phòng trưng bày `Nhà kính Mupy` tương tác với `GreenhousePlantPainter` (chỗ cắm sẵn cho Rive `.riv` Phase 5A), nút *Tưới sương cho cây*, xem trước `Lv.1`–`Lv.4`, streak & cột mốc hằng ngày; tôn trọng `shouldReduceMotion`.
- **Kiểm chứng & sửa lỗi phát hiện qua demo trình duyệt:** Đã chạy `flutter build web -t lib/main_demo.dart --no-web-resources-cdn` (serve nội bộ `127.0.0.1:8088`) và kiểm chứng trực tiếp bằng Browser Subagent (Dashboard Hero/Vials/Dew Vessel/`+250 ml`, Garden `Lv.4`, Onboarding 4 bước `BMR 1640`, `TDEE 2182` với `Bóng đá`). Phát hiện `main_demo.dart` quên tách tiền tố `sub:` khỏi `payload.activityType` khiến `ResultPanel` demo hiện `2075` thay vì `2182` — đã sửa parser `sub:` trong `_DemoOnboardingRepository` và rebuild web. Chưa kiểm chứng runtime trên Android/iOS thiết bị thật và chưa gọi backend live.

> 2026-12-27 · Status: AUTOMATED_TESTED (Phase 4A Onboarding & Dashboard · committed `6552eb0`) · Scope: Commit Phase 3B tại `865015d` và triển khai trọn vẹn Phase 4A trong `mobile_flutter/`: Onboarding 3 bước + màn tổng kết (`holdingOnboardingSummary`) + cảnh báo vị thành niên `UNDER_18_WEIGHT_LOSS` 2 lớp; Greenhouse Dashboard (`HomeScreen`, `CalorieProgressRing` CustomPainter, `WeekDateStrip`, `MacroProgressCard`, `WaterTrackerCard` với Drift `60s` cache + offline water queue strict 3-field `POST /water-logs` idempotent) + ARB `vi`/`en` · Source: `dart format` PASS (99 files), `flutter analyze` (0 issues), `flutter test` (`115/115 passed`), `check_env_config.dart` & `check_quota_sync.dart` PASS, `flutter build apk --debug` PASS (`71.5s`, `aapt2` verified)

## Mupy v2 Onboarding & Greenhouse Dashboard (`mobile_flutter/` Phase 4A) · 2026-12-27

- **Onboarding (`lib/features/onboarding/`):** Form 3 bước (`name`/`age`/`gender` → `height`/`weight`/`target_weight`/`activity_level` → `goal`) + Bước 4 tổng kết (`kcal`, `Protein/Carbs/Fat`, `water`). Giữ cờ `holdingOnboardingSummary = true` trên `AuthController` sau `POST /auth/onboarding` để người dùng xem kế hoạch trước khi nhấn *Vào ứng dụng* (`finishOnboarding()`). `underage_goal.dart` bảo vệ 2 lớp (cả mã cấu trúc `UNDER_18_WEIGHT_LOSS` lẫn fallback HTTP `422` khi `age < 18 && goal == "lose_weight"`), kèm nút 1 chạm chuyển sang `Duy trì`.
- **Dashboard & Offline Water Queue (`lib/features/dashboard/`):** `HomeScreen` thay thế `HomeShellScreen`, gồm `WeekDateStrip` 7 ngày (race guard `CancelToken` + counter), `CalorieProgressRing` (CustomPainter arc + `tabularFigures` + tôn trọng `shouldReduceMotion`), `MacroProgressCard`, `WaterTrackerCard` (`+250 ml` / `+500 ml`, badge chờ đồng bộ, bọc `Flexible` tránh tràn ở `390x844`), tóm tắt 4 bữa và thao tác nhanh (`Scan`/`Diary`). `ApiDashboardRepository` dùng Drift cache `60s` cho `GET /food-logs/daily` (fallback bản cache cũ khi offline) và chỉ gửi đúng 3 trường `amount_ml`, `logged_at`, `client_request_id` cho `POST /water-logs` (`extra="forbid"`).
- **Lưu ý chưa kiểm chứng:** Chưa chạy runtime trên Android emulator/máy thật và chưa test gọi backend live.

> 2026-12-27 · Status: AUTOMATED_TESTED (Phase 3B Auth & Native Session · committed `865015d`) · Scope: Commit Phase 3A tại `15dd759` và triển khai trọn vẹn Phase 3B trong `mobile_flutter/`: `supabase_flutter 2.18.6` (`detectSessionInUri: false`, `SupabaseSecureLocalStorage` + `SecureGotrueAsyncStorage` trên Keystore/Keychain), `google_sign_in 7.2.0` (singleton API v7 + fallback OAuth PKCE), `sign_in_with_apple 8.2.0` (SHA-256 nonce), `app_links 7.2.2` làm chủ duy nhất deep link `ainutrition://` (`flutter_deeplinking_enabled=false` trên Android, `FlutterDeepLinkingEnabled=false` trên iOS), `flutter_timezone 5.1.1`, `AuthController` (default unauthenticated, 401 refresh-once, `PASSWORD_RECOVERY` bỏ qua sync, `409 device_transfer_required`), 7 màn hình Auth Greenhouse + ARB `vi`/`en` · Source: `dart format` PASS (81 files), `flutter analyze` (0 issues), `flutter test` (`102/102 passed`), `check_env_config.dart` & `check_quota_sync.dart` PASS, `flutter build apk --debug` PASS (`350.3s`, `aapt2` verified)

## Mupy v2 Flutter Auth & Native Session (`mobile_flutter/` Phase 3B) · 2026-12-27

- **Dependencies & Native Deep Links:** Đã khóa `supabase_flutter 2.18.6`, `google_sign_in 7.2.0` (API singleton `GoogleSignIn.instance.initialize/authenticate`), `sign_in_with_apple 8.2.0`, `app_links 7.2.2`, `flutter_timezone 5.1.1` (`TimezoneInfo.identifier`), `crypto 3.0.8`. Tắt auto deep-link mặc định của Flutter (`flutter_deeplinking_enabled=false` trong `AndroidManifest.xml`, `FlutterDeepLinkingEnabled=false` trong `Info.plist`) để `DeepLinkService` (`app_links`) làm chủ duy nhất `ainutrition://` và không mất `#fragment`.
- **Domain & Data Parity (`lib/features/authentication/`):** `auth_callback_parser.dart` (`#fragment` ghi đè `?query`, 4 bộ đệm in-memory tiêu thụ 1 lần), `google_oauth_completion.dart` (dedupe theo credential tuple, giữ session future riêng để retry `/auth/sync` không đổi lại PKCE code), `password_validation.dart` (min 8 ký tự, regex SĐT VN khớp backend), `email_verification.dart` (countdown 60s + 7 loại lỗi resend), `auth_methods.dart` (`mupy_password_set`, `current_password_required`, `reauthentication_needed`), `apple_nonce.dart` (32-char CSPRNG + SHA-256), `auth_gateway.dart` (`setSession(refreshToken, accessToken:)` đúng chữ ký `gotrue 2.27.4`), `auth_api_repository.dart` (`POST /auth/sync` timeout `15s` + retry `[500ms, 1500ms]`).
- **Providers & UI Greenhouse:** `authRedirectStateProvider` chuyển sang dẫn xuất trực tiếp từ `authControllerProvider` (mặc định chưa đăng nhập; bỏ preview auth Phase 3A). `MupyApp` khởi động `DeepLinkService` độc lập (`unawaited`) để không bao giờ chặn `AuthController.initialize()`. `dioClientProvider` nối live token reader/refresher và `deviceTimezoneProvider`. Triển khai đủ 7 màn Auth (`Login`, `Register`, `VerifyEmail`, `ForgotPassword`, `ResetPassword`, `TransferDevice`, `AuthCallback`) + `OnboardingPlaceholderScreen`, dùng `Wrap` tránh tràn `Row` trên màn hẹp/font lớn.
- **Lưu ý chưa kiểm chứng:** Chưa chạy runtime trên Android emulator/máy thật, chưa build iOS Xcode (`macOS`) và chưa gọi thực Supabase/Google/Apple/backend live.

> 2026-12-27 · Status: AUTOMATED_TESTED (Phase 3A Foundation · committed `15dd759`) · Scope: Khởi tạo `mobile_flutter/` (Flutter `3.50.4` / Dart `3.14.4`) song song với `mobile/` (v1 đóng băng làm tham chiếu) theo `DEC-2026-004`; giữ nguyên định danh `Mupy` (`com.ainutrition.app`, `ainutrition://`), Greenhouse Design System WCAG 2.1 AA (4 `ThemeExtension`), `GoRouter 18.2.1` 5 tab + `refreshListenable` 8-step redirect guard, `Dio 5.11.1` single-flight interceptors/retry/error mapper, `Drift 2.36.0` SQLite 6 bảng, `Sentry 10.10.0` PII/URL/health scrubber, ARB `vi`/`en`, 2 CLI contract tools & Android `app-debug.apk` compile · Source: `mobile_flutter/test/` (`64/64 passed`), `flutter analyze` (0 issues), `dart format` PASS, `check_env_config.dart` & `check_quota_sync.dart` PASS, `flutter build apk --debug` PASS (`aapt2` verified)

## Mupy v2 Flutter Foundation (`mobile_flutter/`) · 2026-12-27

- **Định danh Store giữ nguyên (đã xác minh trên `app-debug.apk` qua `aapt2`):** Android `namespace`/`applicationId` = `com.ainutrition.app`, `minSdkVersion=24`, `targetSdkVersion=36`, `android:label="Mupy"`, `com.ainutrition.app.MainActivity`, deep link `ainutrition://` trong `AndroidManifest.xml`; iOS `PRODUCT_BUNDLE_IDENTIFIER` = `com.ainutrition.app`, `CFBundleDisplayName` = `Mupy`, `CFBundleURLSchemes` = `ainutrition` trong `Info.plist`.
- **Greenhouse Design System (`lib/core/theme/`):** Tách khỏi default của `material_ui 1.1.0` qua 4 `ThemeExtension` (`GreenhouseColors`, `GreenhouseTypography` với `tabularFigures`, `GreenhouseSpacing`, `GreenhouseMotion`) cùng helper `context.shouldReduceMotion`, `SafeScreen` (dùng `max(viewPadding.bottom, viewInsets.bottom)` tránh cộng đúp bàn phím với thanh điều hướng) và `GreenhouseBottomBar` (cộng động `MediaQuery.viewPaddingOf(context).bottom` phòng `BUG-2026-058`/`BUG-2026-059`).
- **Core Infrastructure:** `AppEnvConfig` (fail-open `ENABLE_IN_APP_UPDATE_CHECK`, fail-closed ads) + `resolveApiBaseUrl` (release HTTPS-only, cấm loopback/private IPv4), `quota_policy.dart` đối chiếu cấu trúc đầy đủ với `backend/app/policies/quota_manifest.py::public_manifest()` (`2026-07-29`), `appRouterProvider` dùng `refreshListenable` (không tái tạo `GoRouter` khi đổi auth state), `MupyRequestInterceptor` + `DeviceIdentityProvider` (single-flight khởi tạo `X-Device-ID` & proactive JWT refresh `<60s`), `runBackendSyncWithRetry` (`[500ms, 1500ms]`, không retry `cancel`/`401`/`403`/`4xx`), `mapHttpResponseToFailure` (đủ 8 mã lỗi backend + `CancelledFailure`, không hardcode chuỗi tiếng Việt), `AppDatabase` (Drift 6 bảng + `clearUserData`), `scrubSentryEvent` (xóa user/cookie/body/header/URL query+fragment/custom contexts & 40+ khóa PII/sức khỏe).
- **Trạng thái tính năng:** Các màn hình 5 tab hiện là **Phase 3A shell foundation** (đã biên dịch thành công `app-debug.apk` với NDK `28.2.13676358`, đổi theme Light/Dark, đổi ngôn ngữ `vi`/`en`, chuyển 5 tab); chưa nối Supabase Auth, camera/scanner, RevenueCat hay AdMob (dự kiến Phase 3B–3E). `mobile/` (Expo SDK 54) giữ nguyên đóng băng.

> 2026-10-05 · Status: PENDING_USER_TEST · Scope: Đồng bộ cờ Premium UI với entitlement backend đã xác minh · Source: người dùng thấy quota backend 300/60 nhưng UI khóa; mobile contract/typecheck/79 tests PASS, chờ AAB Play mới

> 2026-10-02 · Status: IN_PROGRESS · Scope: BUG-2026-031 Android RevenueCat price resolution · Source: current patch, subscription contract check, TypeScript and mobile suite 79/79; new Play artifact UAT pending

## RevenueCat Android product aliases · 2026-10-02

Resolver phía mobile nhận cả ID logic và ba ID thật của catalog Android: `mupy_premium:monthly`, `mupy_premium:annual`, `mupy_premium_lifetime`. Alias mặc định được hợp nhất với alias cấu hình qua `EXPO_PUBLIC_REVENUECAT_*_PRODUCT_ALIASES`, nên Current Offering trả đúng package thì paywall đọc `StoreProduct.priceString` như thiết kế. EAS preview/production ghi rõ ba alias không bí mật. UI, purchase/restore handler và unknown-ID fail-closed không đổi; Current Offering và giá thật vẫn phải được xác minh trên AAB mới từ Play.

### Fallback entitlement Premium đang hoạt động · 2026-10-05

Trạng thái thuê bao ưu tiên entitlement RevenueCat đã cấu hình. Nếu entitlement đó không hoạt động/không tồn tại vì provider dùng ID khác, mobile chỉ dùng entitlement đang hoạt động khác khi `productIdentifier` phân giải thành SKU/alias Premium đã biết. Entitlement đã cấu hình nhưng product chưa map vẫn fail closed; chỉ thấy giá/package không đủ để cấp quyền.

Backend `EntitlementResponse.entitled` gắn với subscription của JWT user là nguồn quyền truy cập đã xác minh; client không phủ định quyền đó chỉ vì bản mobile chưa map được `product_id`. SKU mapping vẫn dùng để hiển thị plan và đối chiếu sync. `false`/không có subscription từ backend không mở Premium.

> 2026-10-01 · Status: VERIFIED · Scope: device-transfer email deep-link completion · Source: Android real-email callback runtime, callback parser patch and automated tests; final backend sync tracked separately

> 2026-10-01 · Status: VERIFIED · Scope: Google OAuth device-transfer routing, including restored sessions · Source: Android cold-start runtime, current mobile patch, TypeScript and mobile regression tests

## Google OAuth device-transfer routing · 2026-10-01

Sau khi Supabase tạo session Google thành công, `syncBackend` có thể trả `409` với mã `device_transfer_required` khi account đang gắn với thiết bị khác. Login và callback nhận diện mã lỗi có cấu trúc này trước nhánh lỗi backend chung. Auth store cũng giữ riêng mã sync failure khi khôi phục session; root navigation guard dùng mã đó để chuyển protected route tới `/(auth)/transfer-device` thay vì để Tabs hiển thị lỗi Retry chung.

Email truyền sang màn chuyển thiết bị chỉ được đọc từ `useAuthStore.getState().session.user.email` của session Supabase vừa xác thực. Không dùng email còn nằm trong form Login, profile hay storage. Nhánh này không gọi `requestPasswordReset`/`resetPasswordForEmail`; email OTP chuyển thiết bị chỉ được gửi sau khi người dùng chủ động bấm nút trên màn Transfer Device.

Callback Transfer Device chấp nhận app-owned URL `ainutrition://transfer-device` ở dạng PKCE `code`, `token_hash` hoặc access/refresh token fragment. URL gửi cho `emailRedirectTo` giữ nguyên chính xác route này, không gắn email/query PII, để khớp allow-list Supabase ổn định. Root giữ transient callback hợp lệ nếu Linking event đến trước route; màn hình consume một lần, tạo Supabase session mới rồi gọi lại `/auth/sync`. Token không được log hoặc persist ngoài Supabase secure session storage.

> 2026-09-19 · Status: PENDING_USER_TEST · Scope: safe area và responsive typography toàn mobile · Source: source audit, TypeScript, mobile regression gates và Android bundle export

## Responsive layout và typography · 2026-09-19

- `SafeAreaProvider` vẫn ở root; hai navigation group không có header sở hữu inset một lần: Auth dùng cạnh trên/dưới, Tabs dùng cạnh trên. Các màn auth bỏ padding inset trùng, còn root Stack screens tiếp tục dùng inset riêng theo route.
- Theme có hierarchy semantic `display`, `title`, `heading`, `body`, `bodySmall`, `caption`, `label`, `legal` cùng line-height. Button/Input giới hạn font multiplier chỉ cho control chật nhưng không tắt accessibility scaling toàn cục.
- Dashboard cho greeting xuống dòng, co dải 7 ngày theo flex và chuyển hàng action thành cột ở màn dưới 380dp hoặc font scale lớn. Paywall giữ ba plan theo chiều dọc trên phone và đưa CTA/disclosure/legal vào vùng cuộn để viewport thấp vẫn truy cập được.
- RevenueCat, product ID, entitlement, purchase/restore handlers, API, auth và state business không đổi. Device UAT trên nhiều viewport/font scale còn pending.

> 2026-09-11 · Status: PENDING_USER_TEST · Scope: Batch Scan queue and horizontal result carousel · Source: current mobile code, TypeScript and Node contract tests

## Batch Scan carousel · 2026-09-11

Scan tab có queue 1–5 ảnh cho camera/library và chỉ gọi AI sau nút xác nhận. Result dùng FlatList horizontal + pagingEnabled: swipe LEFT/RIGHT, không dùng vertical pagination; mỗi page ghép đúng một local image với một response item qua image_index và giữ riêng status/error/saved/deleted/quantity/meal.

Delete chỉ đặt deleted sau confirmation, điều chỉnh index và không gọi refund. Retry chỉ gửi item lỗi. Sticky Lưu tất cả nằm trên bottom tab, disabled khi không còn valid unsaved result, chống double tap bằng loading state, bỏ qua failed/deleted/saved item và refresh Food Diary sau các confirm thành công.

> 2026-08-28 · Record: AUDIT · Scope: Google Sign-In mobile flow and client-facing configuration handoff · Source: current source/config inspection and local checks

## Google Sign-In callback hardening - 2026-08-28

> 2026-08-28 - Status: BLOCKED_BY_EXTERNAL_CONFIG - Scope: Supabase Google OAuth callback, backend sync and Android dev-client UAT - Source: current mobile code, static regression checks and backend auth tests

- Login's existing Google button remains wired to `useAuthStore().signInWithGoogle()`. The flow is still Supabase browser OAuth with `skipBrowserRedirect: true`, then `WebBrowser.openAuthSessionAsync`.
- `signInWithGoogle()` now consumes the shared `parseAuthCallbackParams()` result, so both PKCE `?code=` callbacks and implicit `#access_token=&refresh_token=` callbacks are handled. It requires a Supabase session before calling the existing `syncBackend(session)` path.
- Callback/provider errors, missing credentials and missing sessions fail with localized safe retry copy. Browser cancellation returns to Login without clearing an existing session and uses a localized non-error notice. Backend sync failures remain distinguishable in Login and preserve the Supabase session according to the existing retry policy.
- Diagnostics use allowlisted markers only; access tokens, refresh tokens, authorization codes, JWTs and Google credentials are never logged.
- No native configuration change was needed: `app.json` already declares scheme `ainutrition`, so no EAS rebuild was run. Provider configuration, signed Android dev-client execution and the 14-case UAT matrix remain external gates.

> 2026-08-26 · Status: PENDING_USER_TEST · Scope: auth recovery, cache isolation and Android release UI · Source: current mobile patch, static gates and merged manifest

## Google OAuth UX finalization - 2026-08-28

> 2026-08-28 - Status: PENDING_USER_TEST - Scope: account chooser and duplicate callback race before Closed Testing - Source: current mobile source, regression tests and local quality gates

- `signInWithGoogle()` preserves the existing Supabase browser flow and adds `queryParams.prompt=select_account`; logout remains Supabase/local only and does not attempt Google-global sign-out.
- The shared completer marks duplicate callbacks, checks `supabase.auth.getSession()` through an injected session reader, and treats an already-established session as success. An exchange/set-session error is still surfaced when no valid session exists.
- The callback screen is an explicit `processing -> success|error` state machine with completed/navigation/mounted guards and URL dedupe. It performs a final session-truth check before committing invalid-link UI, so a browser-result/Linking race does not show a stale error; null or unrelated initial URLs remain processing. Existing backend sync dedupe, retry and onboarding/Home routing are unchanged.
- Local gates now pass at 54/54 Node tests; provider/device UAT remains pending. This is TS/TSX-only and requires no native rebuild.

## Password visibility controls · 2026-08-28

> 2026-08-28 · Status: PENDING_USER_TEST · Scope: password visibility toggle across auth, reset and change-password forms · Source: current mobile code and executed TypeScript/i18n/regression checks

- Shared `mobile/components/ui/Input.tsx` accepts optional `passwordToggle`. Each input owns independent visibility state, starts secure, renders `Eye`/`EyeOff`, keeps the controlled value unchanged and reserves a 48pt right-side touch target with matching text padding.
- The toggle is enabled for login, registration, reset-password new/confirmation and change-password current/new/confirmation fields. Forgot-password remains email-only; registration has no confirmation field.
- Labels use `common:actions.showPassword` / `common:actions.hidePassword` in Vietnamese and English. AuthStore, Supabase recovery/session logic, change-password contract and backend calls are unchanged.

## Password/profile auth UX and recovery callback · 2026-08-29

> 2026-08-29 · Status: PENDING_USER_TEST · Scope: Google-only password creation, account security status and email recovery deep-link race · Source: current mobile implementation and executed local gates

- `settings.tsx` derives provider labels from Supabase `identities`/`app_metadata.providers`; it never infers password state from email alone and never renders a password value. A successful authenticated `createPassword` update provides the local positive state used immediately by the profile settings screen.
- Missing phone remains visible as `Not added`/`Chưa thêm`; the action keeps the existing unsupported/no-SMS boundary. Existing phone values are masked.
- `reset-password.tsx` owns an explicit waiting/processing/ready/submitting/success/error state machine. It accepts only `ainutrition://reset-password`, consumes query/fragment/token-hash forms through the shared Supabase helper, observes existing session state (including `PASSWORD_RECOVERY`) and checks `getSession()` before committing invalid-link UI.
- Current-password input remains empty and only the existing `changePassword(currentPassword, newPassword)` path sends `current_password`. Forgot current password routes to the existing reset-email flow.
- `npx tsc --noEmit`, `npm.cmd run test:v1` (38/38) and `npm.cmd run i18n:check` pass. Device tap/visual/accessibility acceptance remains `PENDING_USER_TEST`.

## Recovery callback CASE-B handoff fix · 2026-08-29

> 2026-08-29 · Record: REVIEW · Scope: Android password-recovery root-to-screen handoff · Source: owner-provided UAT, current mobile fix and local automated checks

- `reset-password.tsx`, the root layout, auth guard, `authStore` and `supabase.ts` emit non-sensitive `RECOVERY_*` markers for root/screen handoff, route lifecycle, callback source/shape/path/scheme, guard/session state, auth events, decisions and exchange state; access/refresh values are represented only as booleans.
- CASE-B preserves one valid `ainutrition://reset-password` callback in a module-level memory slot and consumes it once before selecting Router params or `getInitialURL()`. The existing recovery parser/session path remains the only consumer; `exp+ai-nutrition://expo-development-client/...` cannot replace a pending callback. The 10-second duration is unchanged, but the waiting timer is not re-armed after `processingCallback` begins.
- Real cold-start and warm-start email UAT is still required to prove `preparePasswordRecovery` and new-password login; the code is not marked device-verified.

## Auth/release stabilization · 2026-08-26

- Settings mở root Stack route `change-password`; màn hình dùng safe area, keyboard avoidance, design tokens, 8-char/confirm validation, loading và localized feedback.
- Tabs không còn spinner vô hạn khi Supabase session có nhưng backend sync lỗi; hiển thị retry state và giữ session với lỗi không phải 401.
- Logout/delete/recovery clear Food, Usage, Recipe Library, Subscription và sync state theo user để tránh cross-account cache bleed.
- Login/register không render raw provider exception; production settings bỏ localhost demo.
- Android native manifest giữ Camera và loại audio/storage/overlay permission dư thừa. Merged release manifest không có dev-menu entry.

Device UX/deep-link/provider acceptance vẫn `PENDING_USER_TEST`.

## Account deletion UI · 2026-08-25

> 2026-08-25 · Status: PENDING_USER_TEST · Scope: Settings destructive flow and public deletion page · Source: current Expo/docs source and local contract checks

- Settings Danger Zone opens a two-step modal, explains irreversible data deletion and separate store-subscription cancellation, disables both actions during the request, and keeps the user signed in on failure.
- Success clears recipe-library SecureStore, Food/Usage/Subscription Zustand state and the local Supabase session, then routes to Login.
- `docs/legal/delete-account.html` is a real accessible form. It posts only email to `${API_BASE_URL}/account/delete-request`; the production base exists once in `mupy-api-base-url`, ready for a later custom API-domain swap.
- Device/browser visual UAT and production web submission are pending. The target domain currently does not serve the extensionless route.

## Coach and Personalization Editor · 2026-08-24

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: Premium Coach and four-group editor · Source: current React Native code and mobile contract checks

- Nutrition Insights sends a unique `requestId`, renders server quick replies/applied constraints and uses the backend Redis session rather than treating mobile session state as authoritative.
- Known constraint codes from lower-level recommendation data pass through VI/EN i18n before rendering chips; custom user text remains unchanged.
- Medical disclaimer appears only for a response flagged by the server; AI trace, prompt and tool data are never rendered. Technical/safety fallback stays readable in the existing card layout.
- Preferences supports preset and editable custom entries for allergies, diets, health conditions/notes and food preferences, using existing adaptive tokens and minimum 48px touch targets.
- Premium entitlement behavior is unchanged; device visual/accessibility UAT is pending.

## Profile rolling heatmap · 2026-08-24

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: rolling 7-day nutrition heatmap and contributor sheet · Source: current mobile code, local gates and Android production export

- `NutritionHeatmap` lấy ngày có log theo tối đa hai tháng rồi chỉ tải `DailySummary` cho các ngày cần thiết; cửa sổ luôn kết thúc ở ngày hiện tại và trượt theo ngày local.
- Energy/protein dùng mục tiêu đã lưu; fiber chỉ báo đang được ghi nhận vì chưa có mục tiêu cá nhân; micronutrient chỉ đánh giá khi mọi món có dữ liệu cho nutrient đó. Free vẫn khóa hàng vi chất.
- Sheet chi tiết dùng tổng ngày và log thật để xếp đóng góp. Không suy diễn thiếu chất từ dữ liệu thiếu và không dùng trạng thái đỏ khi contract chưa có UL chính thức.

## Personalized nutrition UX · 2026-08-21

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: Home, Diary/Add Food, Profile, preferences và AI Coach · Source: current mobile code and executed local checks

- Home thêm một Coach insight ngắn và điều hướng nhanh; Diary dùng Meal Tray Bar, contribution context, accordion một món và chỉ mở số liệu kỹ thuật khi người dùng yêu cầu.
- Add Food chọn bữa trước, hỗ trợ món gần đây và cho phép bỏ trống macro; Profile gom mục tiêu/vận động/cá nhân hóa/gói để tránh lặp số liệu.
- Preferences chỉ lưu cuisine, diet và allergy theo contract hiện có. AI Coach phản hồi từ snapshot đã tải, không giả lập chẩn đoán, UL vi chất, bệnh nền hoặc lịch sử chat phía server.
- Premium entitlement, quota, API và backend không đổi; Free vẫn ẩn vi chất.

## Recipe Library quy mô lớn · 2026-08-21

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: Recipe Library, collections và multi-select organizer · Source: current mobile code và executed local checks

- Search/filter/sort/view controls nằm ngoài `FlatList`; recipe card hỗ trợ grid hai cột hoặc list, còn Recent và All dùng render ảo hóa.
- Collection card dựng collage 2×2; detail gỡ món khỏi riêng collection; bottom sheet hỗ trợ multi-select và tạo collection inline.
- Collection, recent và optimized IDs lưu local theo backend `userId`; không thêm API/bảng và không đổi AI, quota hay create/detail. Collection chưa đồng bộ đa thiết bị; popularity dùng pinned làm proxy vì Recipe contract chưa có lượt xem.

## API network resolution · 2026-08-21

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: native API host rotation and cross-network configuration · Source: user screenshot, current mobile resolver and executed local checks

- `mobile/lib/api-url.ts` ưu tiên `EXPO_PUBLIC_API_URL_PUBLIC`, giữ bridge `10.0.2.2` cho Android emulator và thay IP private cũ bằng host Expo hiện tại khi Wi-Fi đổi.
- Backend local chỉ dùng được khi thiết bị cùng LAN; truy cập qua Wi-Fi/4G bất kỳ cần endpoint HTTPS công khai, không thể giải quyết bằng một IP private cố định.

## Recipe locale rendering · 2026-08-21

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: VI/EN recipe detail content · Source: current mobile code, automated checks and Android emulator runtime

- Recipe detail renders cached content for the active locale. If missing, it remains viewable with original text while fetching once, then replaces modal-local state immediately and caches the response in the list.

## V2 mobile surfaces · 2026-08-20

> 2026-08-20 · Status: PENDING_USER_TEST · Scope: Diary, Scan, Recipe, preferences and Premium insights · Source: current TypeScript and automated checks

- Diary expands meal/day macros, fiber, goals and remaining values; free users see a locked Premium preview.
- Scan and Recipe use neutral Lavender-bordered micronutrient panels without unapproved nutrient colors.
- `/preferences` separates cuisine/diet/allergy from language; `/nutrition-insights` shows grounded Coach output and weekly reporting.
- `/transfer-device` continues the email-link flow for one-device enforcement.

> 2026-07-29 · Status: TRIAGED · Scope: frontend P0+P1 current screens/state/flows · Source: user-approved P0/P1, current Expo routes, stores, API/types and recorded checks

> 2026-08-05 · Status: IN_PROGRESS · Scope: subscription lifecycle MVP mitigation · Source: current mobile implementation, owner decision and executed local checks

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: Supabase email verification and forgot/reset password UI · Source: current mobile implementation and executed TypeScript/i18n checks

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: Expo Go iOS LAN/API development connectivity · Source: current mobile scripts/config and executed LAN connectivity checks

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: mobile design-system rollout and global light/dark theme · Source: current Expo implementation, local contract checks and Android resource compilation

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: Daily Overview card redesign (270° arc progress gauge, weekday strip T2–T6, macro bars for Protein/Carb/Fat) · Source: current Expo implementation, TypeScript static checks

> 2026-08-16 · Status: PENDING_USER_TEST · Scope: Settings root Stack navigation and native Back behavior · Source: current Expo Router tree and executed TypeScript/iOS bundle checks

> 2026-08-18 · Status: PENDING_USER_TEST · Scope: V1 Recipe accordion/localization, Home truth states and Profile confirmation · Source: current implementation and local automated checks

## Screens và entry points

| Entry/screen | Responsibility | API/state boundary |
|---|---|---|
| `mobile/app/_layout.tsx` | Wait for i18n/auth, initialize subscription and guard login/onboarding/tabs | `authStore`, `subscriptionStore`, Expo Router segments |
| `mobile/app/(auth)/login.tsx`, `register.tsx`, `verify-email.tsx` | Supabase email/password, Google, phone validation, unverified-email guard and confirmation resend | `authStore`; backend sync happens only after a normal verified session |
| `mobile/app/(auth)/forgot-password.tsx`, `reset-password.tsx` | Send reset email, establish recovery session from deep link, update password and sign out locally | Supabase `resetPasswordForEmail`, callback code/token, `updateUser` |
| `mobile/app/(auth)/onboarding.tsx` | Multi-step identity/body/activity/goal/deadline form and result review | Local deadline helper → `/auth/onboarding` → active goal |
| `mobile/app/(tabs)/index.tsx` | Daypart greeting, signed calorie state, macro grams/targets, three real actions, meals and cache/error/skeleton states | `foodStore.dailySummary`, current profile |
| `mobile/app/(tabs)/diary.tsx` | Meal journal with calendar action, meal sections, food cards, daily summary and Add Food bottom sheet | `/food-logs/daily`, `/dates-with-logs`, search/create/delete |
| `mobile/app/(tabs)/profile.tsx` | Profile/goal editing with read-only recommendation confirmation plus current plan/quota | profile/weight-goal APIs, usage/subscription stores |
| `mobile/app/(tabs)/scan.tsx` | Empty scan, hero result sheet and saved-success states; preserves quota/paywall/confirm behavior | `getAIQuotaExhaustedDetail`, `PaywallModal` web hoặc `/paywall` native |
| `mobile/app/(tabs)/recipes.tsx` | Recipe list/detail, locale-aware title/body cache, create/confirm/optimize/save/pin | Recipe API, `foodStore`, `localized_recipe_texts` |
| `mobile/app/settings.tsx` | Root Stack child for language, global light/dark appearance, auth provider/password/phone status, password actions and sign-out | `authStore` session/provider state, `themeStore`, i18n |
| `mobile/app/paywall.tsx` | Render current product/lifecycle, lock active/unknown purchase, manage plan, purchase/restore khi eligible | RevenueCat store + generated `quotaPolicy` |
| `mobile/app/(tabs)/_layout.tsx` | Tab-level auth/onboarding guard and five canonical visible tabs | Supabase session + backend user state |

## Component/module

| Module | Responsibility | Source |
|---|---|---|
| `mobile/stores/authStore.ts` | Session/backend user, email confirmation resend, password recovery, active/history goals, onboarding/profile updates and locale | Supabase + auth/profile APIs |
| `mobile/stores/foodStore.ts` | Daily/calendar cache, food search/log mutations, scan state and saved recipe list | Food/diary/scan/recipe APIs |
| `mobile/stores/usageStore.ts` | Load/cache `UsageSummaryResponse`, silent refresh và expose loading/error | `refreshUsage()` |
| `mobile/stores/themeStore.ts`, `mobile/constants/theme.ts` | Persist global light/dark mode and expose adaptive Teal–Coral–Lavender semantic tokens on iOS, Android and web | `secureStorage`, React Native `Appearance`, native color resources |
| `mobile/lib/quota.ts` | Parse structured `ai_quota_exhausted`, format reset date và identify premium plan | Client error/presentation helper |
| `mobile/lib/subscriptionPurchasePolicy.ts` | Chuẩn hóa purchase state `active`/`eligible`/`unknown` để fail closed nhất quán | Paywall, Profile, subscription store |
| `mobile/constants/quotaPolicy.generated.ts` | Presentation manifest generated từ backend; không phải enforcement | `policy_version = "2026-07-29"` |
| `mobile/stores/subscriptionStore.ts` | RevenueCat init, current offering, fail-closed repurchase guard, purchase/restore, backend sync và safe error logging | Native payment orchestration |
| `mobile/lib/api.ts`, `mobile/lib/api-url.ts`, `mobile/types/api.ts` | Typed API calls, Bearer + `Accept-Language`, deterministic public/Expo/emulator base URL and normalized errors | Axios interceptor/contracts + pure resolver tests |
| `mobile/lib/home.ts`, `mobile/lib/recipe.ts` | Pure calorie/cache/daypart and recipe name/step/accordion rules | Home/Recipe screens and Node tests |
| `mobile/lib/i18n.ts` | Bundled resources, remote pack loading and persisted language | i18next + `secureStorage` |

## State và biến quan trọng

| State | Meaning | Source/consumer |
|---|---|---|
| `authStore.session`, `backendUser`, `isOnboarded` | Auth/navigation source for root guard | Root/auth layouts |
| `authStore.activeWeightGoal`, `weightGoalHistory` | Current calculated goal and immutable snapshots | Onboarding/Profile |
| `foodStore.selectedDate`, `dailySummary`, `datesWithLogs` | Diary date/cache state | Dashboard/Diary/Scan confirm |
| `foodStore.scanResult`, `recipes` | Current scan draft and saved recipe collection | Scan/Recipes |
| `usageSummary.plan` | Effective plan returned by backend | Profile/Paywall |
| `usageSummary.quotas.nutrition_scan` | Scan request count/remaining/reset | Profile/Scan |
| `usageSummary.quotas.recipe_ai` | Shared recipe allowance/remaining/reset | Profile/Recipes |
| `usageStore.isLoading`, `usageStore.error` | Loading/retry state, not entitlement proof | Profile/Paywall |
| `subscriptionStore.currentPlanProductId` | Canonical current RevenueCat product | Paywall selected card/current badge |
| `subscriptionStore.isPremium`, `willRenew`, `expirationDate` | Active entitlement và recurring/Lifetime lifecycle copy | Paywall purchase lock, renewal/expiration warning |
| `quotaPolicy.plans` | Presentation limits/reset semantics | Paywall copy only; backend remains source of truth |

## Navigation

- No session allows Login/Register, email verification and password-recovery entry routes. Recovery session stays on Reset Password; other sessions without completed backend profile go to Onboarding, and onboarded auth routes redirect to tabs.
- Main tabs follow the fixed order Home → Diary → Scan → Recipe → Profile. Settings is a root Stack child reached from Profile; Paywall is a root modal route.
- Native Scan/Recipes quota exhaustion opens `/paywall`; web Scan keeps `PaywallModal` and directs to Profile/checkout behavior.
- Profile and Paywall can retry `refreshUsage`; purchase/restore refreshes usage after backend sync.
- Settings uses `/settings`, native Back/swipe-back and safe-area padding; it remains unrelated to quota enforcement.
- Root tab screens do not render a fake Back action; sub/detail screens use Back, while modal sheets retain their close interaction.

## Theme và localization baseline

- Vietnamese is the first-run default and fallback language; a previously saved explicit language remains authoritative.
- Settings persists `light` or `dark` globally. Root layout waits for theme initialization and synchronizes status-bar appearance before rendering application routes.
- Light and dark semantic tokens are centralized in `mobile/constants/theme.ts`; Android mirrors them in `values/colors.xml` and `values-night/colors.xml`.
- Android adaptive colors resolve the app resource first and a built-in/native resource second, preventing a newer Metro bundle from crashing an older installed development binary before it is rebuilt.
- Small teal copy and filled controls use `primaryCTA`; AI/Premium surfaces use Lavender with contrast-safe text. Device visual/UAT evidence is still pending.

## Layout baseline

- The owner screenshots define component hierarchy and spacing, not only palette. Implemented states are Home, Add Food sheet, Diary, Scan empty/result/success, Recipe list/create/dish confirmation/detail.
- Screen content is constrained to a phone-first column; dashboard metrics use a two-column grid, food/recipe records use large white cards, and primary actions remain full-width or floating where shown in the reference.
- API payloads, quota reservation/refund, paywall routing, scan confirmation, diary mutations and recipe persistence are unchanged. Pixel comparison on authenticated light/dark device screens remains pending.

## Error/loading/empty states

- Development entry `npm start` chạy Expo Go Metro ở LAN mode; `start:clear` giữ cùng target/mode khi cần xóa Metro cache. Để trống native override cho phép app tự lấy host Expo sau khi đổi Wi-Fi; `10.0.2.2` chỉ là override của Android emulator.
- API base URL ưu tiên `EXPO_PUBLIC_API_URL_PUBLIC`; nếu chưa có public endpoint thì native development dùng host Expo hiện tại, sau đó mới tới native/web fallback. Release muốn hoạt động trên mọi mạng phải dùng HTTPS công khai.
- `getApiErrorMessage()` normalizes nested FastAPI/Axios errors and distinguishes network failures; stale/cancelled diary requests do not replace newer state.
- `getAIQuotaExhaustedDetail()` reads structured `detail.code`, `feature`, `plan`, `limit`, `used`, `remaining`, `reset_at`; UI does not rely on a legacy string message.
- Scan/Recipes show a paywall/upgrade action on `429 ai_quota_exhausted`, refresh usage after an action and keep non-quota errors separate.
- Paywall suppresses raw RevenueCat/backend exception text and shows localized safe copy.
- Active Premium không còn CTA switch-plan: package selection bị khóa và CTA chuyển sang `Quản lý gói`. Unknown/uninitialized/error state fail closed với retry verification.
- Recurring Premium hiển thị renewal date hoặc expiration warning theo `willRenew`; Lifetime hiển thị copy riêng và không có expiration warning.
- Profile renders loading skeleton, retry action and an error state when usage summary cannot load.
- No device purchase/restore/cancellation result is claimed here; that evidence remains `UNKNOWN`.

## Deadline và weight-goal UI

- Onboarding `validateTargetDeadline()` categorizes safe/warning/danger. Danger blocks progression; warning requires explicit risk acceptance; maintain skips target/deadline requirements.
- Profile `validateProfileDeadline()` blocks saving a danger deadline and can apply a suggested date.
- Both are local UI helpers. Although `mobile/lib/api.ts` defines `validateDeadline()`, current screen source does not call it.
- Profile first calls the read-only recommendation endpoint. Keeping the current goal writes `/profiles/me`; only explicit acceptance calls `/profile/weight-goal` and replaces the selected target.

## Mapping đến API, feature và test

| UI area | Backend contract | Evidence |
|---|---|---|
| Root/Auth/Onboarding | Supabase confirmation/resend/recovery + `/auth/sync`, `/auth/onboarding`, active goal | `typecheck`/`i18n:check` PASS; real email, provider redirect and device deep-link UAT pending |
| Dashboard/Diary | `/food-logs/*` with same-day cache rule and pure calorie-state tests | `test:v1`, typecheck; device visual UAT pending |
| Profile goal/deadline | `/profiles/me`, recommendation preview, explicit `/profile/weight-goal` | Backend focused tests + typecheck; device alert UAT pending |
| Profile quota panel | `GET /api/v1/usage/summary` | Source + `npm.cmd run ui:check`; no device runtime |
| Scan quota | `POST /api/v1/ai-scan/` structured 429 | Source + `ui:check`; `backend/tests/test_ai_scan.py` is empty |
| Recipes V1 | localized metadata, stable step accordion and shared pool | Backend recipe tests + mobile `test:v1`; device/restart UAT pending |
| Paywall plan/allowance/lifecycle | generated manifest + RevenueCat offering/customer state | `typecheck`, `i18n:check`, `subscription:check`, `ui:check` PASS; Development Build purchase/restore/guard UAT pending |
| API language/auth headers | `mobile/lib/api.ts` | `npm.cmd run typecheck`, `i18n:check` |
| Expo/native connectivity | Public HTTPS hoặc Metro LAN host tự nhận + backend `/health` | Resolver 4 tests, `api:check`, `api:check:device`, `typecheck` PASS; device/public UAT pending |
| Global mobile theme/navigation | No backend contract change | `typecheck`, `i18n:check`, `ui:check`, `subscription:check`, `quota:check` PASS; Android `:app:processDebugResources` PASS; device visual UAT pending |

Các PASS nêu trên là P0 automated/static evidence đã ghi trong Test Matrix. P1 chỉ source-inspected và không chuyển thành `VERIFIED`, UAT hoặc production evidence.

## Auth callback và backend availability · 2026-08-27

- `mobile/lib/auth-flow.ts` là nguồn duy nhất cho path redirect (`verify-email`, `reset-password`, `auth/callback`, `transfer-device`) và từ chối scheme ngoài `ainutrition` ở production.
- `mobile/lib/supabase.ts` đổi callback thành session thật qua `exchangeCodeForSession`, `setSession` hoặc `verifyOtp(token_hash)`; callback thiếu/sai/hết hạn hiển thị trạng thái an toàn.
- Verify-email có trạng thái đang xác minh, backend pending và retry; login phân biệt provider error với backend sync failure. Đây là local implementation evidence, chưa phải email/device/provider UAT.

## Google OAuth callback lifecycle · 2026-08-28

- `mobile/app/(auth)/auth/callback.tsx` là route `/auth/callback` cho custom scheme `ainutrition`. Route đọc `Linking.useURL()`, `Linking.getInitialURL()` và URL event để không phụ thuộc vào runtime/promise đã tạo browser session.
- `mobile/lib/google-oauth.ts` là completion path dùng chung cho browser result và deep-link callback. Nó validate scheme/path/parameter, exchange PKCE code hoặc restore token fallback, cập nhật session trước khi sync backend và deduplicate callback cùng nội dung.
- Cache session tách khỏi cache completion: backend outage giữ Supabase session và cho phép retry `/auth/sync` mà không exchange code lại. Root guard cho phép callback route và tiếp tục quyết định Onboarding/Home theo `backendUser`/`isOnboarded` hiện có.
- Đây là TypeScript/TSX-only change; scheme đã có trong `mobile/app.json`, không yêu cầu native rebuild. Provider và Android dev-client UAT vẫn là evidence ngoài repository.
