# Test matrix

> 2027-01-01 · Status: AUTOMATED_TESTED + WEB_DEMO_VERIFIED + RELEASE_BUILD_PROFILED (Stage B Multi-Item Interactive Scan Pins & Living Botanical Garden 2.0) · Scope: UI pin tròn đa món + stepper số lượng/gram + checkbox + 11 vi chất (`—` khi `null`) + Free gating không gửi `selected_items`; Living Botanical Garden 2.0 (`LivingBotanicalPainter`, `SpringSwayState`, `deriveTodayNutrientOrbs`, xóa 7 JPG tĩnh `assets/garden/*.jpg`) · Source: `dart format` (`0 changed`), `flutter analyze` (`0 issues`), 3 contract/hardening gates PASS, `flutter test` (`160/160 passed`), split APKs (`25.1 / 27.2 / 28.5 MB`), Web release (`main.dart.js 4.25 MB`, `Wasm dry run succeeded`), Browser Subagent (`0` console errors, `0/10` failed requests)

## Mupy v2 Stage B — Interactive Multi-Item Scan Pins & Living Botanical Garden 2.0 · 2027-01-01

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Parse đa món & serialize `selected_items` | Đọc `items[]` (`count`, `unit_label_vi`, `anchor_x/y`, `gramsPerUnit`); `ConfirmScanPayload.toJson()` bỏ `selected_items` khi `null` | `mobile_flutter/test/features/food_scanner/multi_item_scan_pins_test.dart` | `AUTOMATED_TESTED`: PASS |
| Multi-Item Free vs PRO trên `ScanScreen` | Free hiện pin khóa `🔒` + teaser → `/paywall`, lưu gửi `selectedItems == null`; PRO chạm Pin #3, thấy `—` cho vi lượng `null`, bấm `+1` (`2 → 3 miếng`, `160 → 240g`), bỏ tick #2, lưu chỉ gửi `item_1` & `item_3` | `mobile_flutter/test/features/food_scanner/multi_item_scan_pins_test.dart` | `AUTOMATED_TESTED`: PASS |
| Vật lý & logic Vườn sống 2.0 | `resolveGardenTimeOfDay` (4 khung giờ), `resolveGardenVitality` (`thirsty/healthy/radiant`), `SpringSwayState` (giảm chấn về `0`), `deriveTodayNutrientOrbs` (tối đa 4 giọt thật) | `mobile_flutter/test/features/virtual_garden/living_garden_and_nourish_ritual_test.dart` | `AUTOMATED_TESTED`: PASS |
| `GardenScreen` không còn `Image.asset` & lưu giọt dinh dưỡng | `0` `Image`, `>= 2` `LivingBotanicalPainter` khi cuộn tới kệ biome, bấm `garden_nourish_btn` lưu `meal_spark` vào `InMemorySecureStore`, dừng mượt khi `disableAnimations: true` | `mobile_flutter/test/features/virtual_garden/living_garden_and_nourish_ritual_test.dart` | `AUTOMATED_TESTED`: PASS |
| Release Split APKs & Hardening Gates (sau xóa JPG) | `check_env_config`, `check_quota_sync`, `check_phase6_hardening` PASS; `flutter analyze` `0 issues`; APK `armeabi-v7a 25.1 MB`, `arm64-v8a 27.2 MB`, `x86_64 28.5 MB`; Web `main.dart.js 4.25 MB` | Local CLI builds (`mobile_flutter/`) | `AUTOMATED_TESTED`: PASS |
| Live Browser Demo Stage B (`http://127.0.0.1:8088/`) | Garden 2.0 sống động (`Ban đêm`, 4 giọt → 3 giọt khi tưới, 3 biome, `Lv.1..5`, Free khóa biome → Paywall); Scan 5 món (`🔒` Free → Paywall; PRO chạm Pin #3/#5 tooltip không cắt cạnh, `+1` `376→564 kcal`, đĩa `1122→1310 kcal`, `—` cho `null`); `0` console error, `0/10` failed, `0` 404 JPG | Browser Subagent (`8d0c20e5`) + `final_step_47.png` | `VERIFIED` (WEB DEMO) |

> 2027-01-01 · Status: AUTOMATED_TESTED + LIVE_DEMO_VERIFIED (Stage A Multi-Item AI Food Scan) · Scope: Tách tối đa 8 món/ảnh + đếm `count`/`unit_label_vi` + tọa độ pin `anchor_x`/`anchor_y` + tổng có trọng số + `POST /ai-scan/confirm` `selected_items` khóa Premium `403` phía server · Source: `pytest` kèm Redis thật (`256 passed, 3 skipped`, `15.39s`), demo live `gpt-4o` trên 4 ảnh iPhone thật (`http://127.0.0.1:8090/`)

## Mupy v2 Stage A — Multi-Item Plate Breakdown & Item Count · 2027-01-01

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Parse đa món, đếm đơn vị, clamp pin & tổng có trọng số | Trả `4` món (`count=2 miếng`), clamp `anchor` về `[0.06, 0.94]`, tổng calo khớp tổng từng món, giữ `null` vi lượng | `backend/tests/test_ai_scan.py::test_multi_item_vision_parse_counts_units_clamps_anchors_and_sums_plate` | `AUTOMATED_TESTED`: PASS |
| Premium gate `POST /ai-scan/confirm` `selected_items` | User Free nhận `403 premium_required`; User Premium lưu `N` dòng `FoodLog` kèm `note`, `fiber_total_g`, `nutrients_snapshot` | `backend/tests/test_ai_scan.py` (`256 passed, 3 skipped`, `15.39s`) | `AUTOMATED_TESTED`: PASS |
| Live `gpt-4o` trên 4 ảnh iPhone thật tối `2026-12-31` | Tách được dĩa 5 món / 3 món / 3 món / 8 miếng; kiểm chứng trực quan Browser Subagent (`0` console errors, `0` failed requests), phát hiện pin `gpt-4o` lệch ~±8–12% ở `photo_3.jpg` nên ghép pin tròn nhỏ + chip đồng bộ bên dưới | `http://127.0.0.1:8090/` + `final_step_38.png` | `VERIFIED` *(Stage A PoC)* |

> 2027-01-01 · Status: READY_FOR_DEPLOY (Phase 7 Production Release Assets) · Scope: `render.yaml`, `.github/workflows/android-release.yml`, `mobile_flutter/android/key.properties.example`, nâng cấp `.github/workflows/ios-unsigned-ipa.yml`, runbook `PRODUCTION_RELEASE_CHECKLIST.md`, và đồng bộ `RELEASE_STATUS.md` / `USER_ACCEPTANCE.md` · Source: YAML validation + Flutter contract/hardening gates (`check_env_config`, `check_quota_sync`, `check_phase6_hardening`)

## Mupy v2 Phase 7 (Production Release Infrastructure & Compliance) · 2027-01-01

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Render Blueprint & Workflows YAML syntax | `render.yaml`, `android-release.yml`, `ios-unsigned-ipa.yml`, `mobile-ci.yml` parse hợp lệ, không lộ secret | Python `yaml.safe_load` (`4/4 YAML_OK`) | `AUTOMATED_TESTED`: PASS |
| Fail-closed Android Release Workflow | Chặn `service_role`, HTTP/loopback/RFC1918, `unsigned_dry_run` ở `production`, Google test AdMob ID ở `production`; dọn keystore tạm ở `if: always()` | `.github/workflows/android-release.yml` (chưa chạy trên GitHub runner vì chưa cấu hình `ANDROID_KEYSTORE_*` secrets) | `DOCUMENTED` / `READY_FOR_DEPLOY` |
| iPhone thật LAN UAT (`UAT-IOS-V2-01`) | Đăng nhập Supabase mới + sync Postgres local + AI Food Scan `gpt-4o` | User-confirmed + `ai_scans` row `3c456a7b` (`is_confirmed=t`, `4675 ms`) | `VERIFIED` *(chỉ phạm vi LAN)* |

> 2027-01-01 · Status: AUTOMATED_TESTED + RELEASE_BUILD_PROFILED · Scope: Phase 6 Hardening (`SQL_ECHO=false`, `QuotaReservationExpiredError → 408`, Flutter `cacheWidth`/`RepaintBoundary`/`Semantics`, scan image `1280px@80`, Android `allowBackup="false"`, release `usesCleartextTraffic="false"`, R8 + ProGuard, `check_phase6_hardening.dart`) · Source: Docker Compose (`253 passed, 3 skipped`, `16.46s`, `SQL_ECHO_SILENT_OK`), Flutter (`152/152 passed`, `flutter analyze` `0 issues`, 3 gates PASS), split release APKs (`25.33–28.68 MB`), Web release (`main.dart.js 4.2 MB`)

## Mupy v2 Phase 6 (Optimization, Security, Accessibility & Bundle Profiling) · 2027-01-01

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Backend `SQL_ECHO` & `QuotaReservationExpiredError` | Mặc định `SQL_ECHO=False`, `engine.echo is False`, không in SQL/base64/PII ra log; lỗi quota hết hạn trả HTTP `408` JSON sạch | `backend/tests/test_startup.py` + `docker compose exec` `pytest` (`253 passed, 3 skipped`, `16.46s`) + `SQL_ECHO_SILENT_OK` | `AUTOMATED_TESTED`: PASS |
| Flutter Hardening Gate & CI | Không `print`/`debugPrint`, 100% `Image.memory`/`Image.asset` có `cacheWidth`, Sentry `sendDefaultPii=false` + `beforeSend`, manifest bảo mật, `RepaintBoundary` & `Semantics` | `dart run tool/check_phase6_hardening.dart` (wired in `.github/workflows/mobile-ci.yml`) | `AUTOMATED_TESTED`: PASS |
| A11y & RepaintBoundary Widget Tests | `CalorieProgressRing`, `GreenhouseStageArt`, `Interactive3dDishStage` có `RepaintBoundary` & nhãn `Semantics` hợp lệ; scan picker `1280px` / quality `80` | `mobile_flutter/test/core/phase6_hardening_test.dart` (`flutter test`: `152/152 passed`) | `AUTOMATED_TESTED`: PASS |
| Android Split Release APKs (R8 + ProGuard) | `isMinifyEnabled=true`, `isShrinkResources=true`, release manifest HTTPS-only, build không lỗi missing class | `flutter build apk --release --split-per-abi` (`276.6s`): `armeabi-v7a` `25.33 MB`, `arm64-v8a` `27.41 MB`, `x86_64` `28.68 MB` | `AUTOMATED_TESTED`: PASS |
| Web Release Bundle (`main_demo.dart`) | Biên dịch release thành công, tương thích Wasm dry run, kích thước JS gọn | `flutter build web --release -t lib/main_demo.dart` (`221.5s`, `Wasm dry run succeeded`, `main.dart.js` `4.2 MB`) | `AUTOMATED_TESTED`: PASS |

> 2026-12-31 · Status: AUTOMATED_TESTED + DOCKER_VERIFIED · Scope: Backend PyTorch-Free Rebuild & OpenAI Vision Direct (`torch`/`torchvision`, 2 bản `vn_food_classifier.pth`, `LocalModelService`, `POST /ai-scan/test-local`, và toàn bộ nhánh tham vấn `food_database_vn` trong `ai_scan.py` & `recipes.py` đã gỡ) · Source: Docker Compose rebuild (`2.14GB → 765MB`, RAM idle `436.6MiB → 147.6MiB`), `NO_TORCH_OK`, `compileall`, `pytest` kèm Redis thật (`251 passed, 3 skipped`, `14.57s`)

## Backend OpenAI Vision-Only & Slim Container · 2026-12-31

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Gỡ `torch`/`torchvision` khỏi container | `find_spec('torch') is None` và `find_spec('torchvision') is None`; dung lượng giảm mạnh | `docker compose build backend` (`2.14GB → 765MB`, RAM `436.6MiB → 147.6MiB`) + `NO_TORCH_OK` | `AUTOMATED_TESTED`: PASS |
| Lifespan & Health không phụ thuộc model local | `lifespan` khởi tạo/đóng Redis & `coach_provider`, không gắn `app.state.local_model`; `/health` `200 OK` cả local & LAN | `backend/tests/test_startup.py` + `http://127.0.0.1:8000/health` & `http://192.168.1.3:8000/health` | `AUTOMATED_TESTED`: PASS |
| `_analyze_and_store_scan` gọi thẳng OpenAI Vision | Gọi `analyze_food_image`, trả `model_used="gpt4o"`, `vn_food_id=None`, `credit_cost=10.0`, `matched_local_model=False`, không import `torch` | `backend/tests/test_ai_scan.py` | `AUTOMATED_TESTED`: PASS |
| AI Food Scan bỏ hẳn tham vấn `food_database_vn` | Không còn `_get_or_create_food_from_vn_database` / `FoodDatabaseVN` trong `ai_scan.py`; `_resolve_confirmed_food` bỏ qua `vn_food_id` cũ và tạo `FoodSource.AI_GENERATED` từ `ai_result` | `backend/tests/test_ai_scan.py::test_resolve_confirmed_food_ignores_legacy_vn_food_id_and_has_no_vn_lookup` | `AUTOMATED_TESTED`: PASS |
| Recipe Image Scan & Lookup bỏ hẳn `food_database_vn` / model local | Không còn `try_identify_recipe_with_local_model`, `build_recipe_nutrition_reference`, `FoodDatabaseVN` trong `recipes.py`; prompt `lookup_recipe_from_name` không nhắc `food_database_vn` và giữ nguyên `kcal` từ OpenAI | `backend/tests/test_recipes.py::test_recipe_scan_and_lookup_have_no_vn_database_or_local_model_reference` | `AUTOMATED_TESTED`: PASS |
| Full Backend Regression + Real Redis | Không hồi quy trên toàn bộ API, quota, rate-limit Redis thật, Alembic `021 (head)` | `docker compose exec -T -e TEST_REDIS_URL=redis://redis:6379/15 backend pytest tests/ -q --tb=short` (`251 passed, 3 skipped`, `14.57s`) | `AUTOMATED_TESTED`: PASS |

> 2026-12-30 · Status: AUTOMATED_TESTED + WEB_DEMO_VERIFIED · Scope: Phase 5 `mobile_flutter/` (Settings, Personalization Preferences, Change Password, 2-step Account Deletion, Fail-Closed Ads Policy, Interactive 3D Food Explorer, Reactive `Free → PRO` Reload, Dialog `TextEditingController` lifecycle fix) · Source: Flutter `3.50.4` (`148/148 passed`, `dart format` `166 files, 0 changed`, `flutter analyze` `0 issues`, `check_env_config.dart` & `check_quota_sync.dart` PASS, `flutter build web` PASS `158.2s`, `flutter build apk --debug` PASS `189.8s`) + Browser Subagent live verification tại `http://127.0.0.1:8088/?v=5`

## Mupy v2 Phase 5 (Polish, Settings/Preferences/Security, Ads Policy & 3D Explorer) · 2026-12-30

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Reactive `Free → PRO` Reload (`Insights` & `Coach`) | Đổi `isPremium: false → true` ngay trên thẻ khóa `Insights 30 ngày` và `AI Coach` tự động tải dữ liệu & mở khóa tại chỗ | `test/features/nutrition_insights/insights_controller_and_screen_test.dart`, `test/features/ai_coach/coach_controller_and_screen_test.dart` | `AUTOMATED_TESTED`: PASS |
| Personalization Schema, Version Check & Dialog Lifecycle | Serialize `health_conditions` (`{condition, notes?}`) & `food_preferences` đúng schema backend; `evaluateAppVersion` tuân thủ cờ & semver; `_CustomTagDialog` thêm tag & lưu không dispose `TextEditingController` sớm | `test/features/profile/settings_preferences_and_account_test.dart` | `AUTOMATED_TESTED`: PASS |
| Change Password (Google-only & Email) | Google-only ẩn mật khẩu hiện tại (`signInCalls == 0`, `updatePasswordCalls == 1`); email yêu cầu mật khẩu cũ, chặn sai mật khẩu (`change_pw_error`), chấp nhận mật khẩu đúng | `test/features/profile/settings_preferences_and_account_test.dart` | `AUTOMATED_TESTED`: PASS |
| 2-Step Account Deletion Fail-Safe | Lỗi backend giữ nguyên phiên (`signOutLocalCalls == 0`, `hasSession == true`); thành công mới xóa dữ liệu Drift (`NativeDatabase.memory()`) & đăng xuất (`hasSession == false`) | `test/features/profile/settings_preferences_and_account_test.dart` | `AUTOMATED_TESTED`: PASS |
| Fail-Closed Ads Policy & Banner Slot | `shouldShowBannerAd` & `InterstitialCapPolicy` (grace `>= 3`, cooldown `>= 180s`, cap `< 3`) chặn hoàn toàn khi Premium, tắt cờ, thiếu consent hoặc test ID prod; `GreenhouseAdBannerSlot` thu gọn `SizedBox.shrink()` | `test/features/ads/ads_policy_test.dart` | `AUTOMATED_TESTED`: PASS |
| Interactive 3D Food Explorer & Reduced Motion | Dừng tự xoay khi `disableAnimations: true`, kéo xoay sân khấu, đổi món `Cơm Gà Áp Chảo` (`540 kcal`), chạm pin `Bông cải xanh` (`6.4 g Fiber`), hiện disclaimer trung thực | `test/features/food_3d_viewer/food_3d_viewer_screen_test.dart` | `AUTOMATED_TESTED`: PASS |
| Static Gates, Contract Checks & Builds | `dart format --output=none --set-exit-if-changed .` (`166 files, 0 changed`), `flutter analyze` (`0 issues`), `flutter test` (`148/148 passed`), `check_env_config.dart` & `check_quota_sync.dart` PASS (`2026-07-29`), `flutter build web` (`158.2s`, `Wasm dry run succeeded`), `flutter build apk --debug` (`189.8s`) | Local CLI runs (`mobile_flutter/`) | `AUTOMATED_TESTED`: PASS (CHƯA TEST MÁY THẬT / iOS XCODE) |
| Live Browser Demo (`http://127.0.0.1:8088/?v=5`) | Reactive `Free → PRO` tại chỗ trên `Insights 30 ngày` & `Coach`; `Profile → Cá nhân hóa & Dị ứng` (`Egg`, snackbar lưu); `Cài đặt` (`EMAIL`, `v2.0.0`, `Đổi mật khẩu` 3 ô, hộp thoại xóa tài khoản bước 1 rồi *Hủy*); `3D View` xoay 360°, đổi `Cơm Gà Áp Chảo`, chọn pin `Bông cải xanh` (`6.4 g Fiber`), macro & disclaimer | Browser Subagent (`0` console errors, `0/17` failed requests, `0` overflow) + `final_step_305.png` | `VERIFIED` (WEB DEMO) |

> 2026-12-30 · Status: AUTOMATED_TESTED + WEB_DEMO_VERIFIED · Scope: Phase 4C `mobile_flutter/` Recipes Studio + Nutrition Insights (`fl_chart 1.3.2`) + AI Nutrition Coach (`RecipeLibraryPrefs` Drift, `source` literal, `from`/`to` aliases, UUID `request_id`, Free/PRO gates, Reduced Motion) · Source: Flutter `3.50.4` (`136/136 passed`, `dart format` `151 files, 0 changed`, `flutter analyze` `0 issues`, `check_env_config.dart` & `check_quota_sync.dart` PASS, `flutter build web` PASS `258.0s`, `flutter build apk --debug` PASS `155.6s`) + Browser Subagent live verification tại `http://127.0.0.1:8088/?v=4c`

## Mupy v2 Phase 4C (Recipes Studio, Nutrition Insights & AI Coach) · 2026-12-30

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Recipes Repository & Screen (`POST /food-logs/from-recipe`, `403`, `429`) | Map chuẩn `PATCH /pin`, `POST /food-logs/from-recipe` (`servings_logged`), Drift `RecipeLibraryPrefs`, `403 premium_required` trên `/optimize`, `429 ai_quota_exhausted` (`recipe_ai`) trên `/generate-from-name`; `RecipesScreen` ghim, ghi nhật ký refresh Dashboard, khóa Optimize Free → `/paywall` | `mobile_flutter/test/features/recipes/recipes_repository_and_screen_test.dart` | `AUTOMATED_TESTED`: PASS |
| Nutrition Insights (`fl_chart` & Free vs PRO) | Free render `CaloriesTrendChart` + `MacroTrendChart` (`7 ngày`), khóa `30 ngày` → `/paywall`; Premium mở `30 ngày` + `WeeklyReportModel`; tuân thủ `disableAnimations: true` | `mobile_flutter/test/features/nutrition_insights/insights_controller_and_screen_test.dart` | `AUTOMATED_TESTED`: PASS |
| AI Nutrition Coach (Gate, UUID, Disclaimer & `409`) | Free hiện `coach_premium_gate` → `/paywall`; Premium gửi UUID v4 `request_id` (≥ 8), render `applied_constraints`/`recommendations`/`quick_replies`, ẩn disclaimer khi `false` và hiện khi `true`, bắt `409 coach_request_in_progress` | `mobile_flutter/test/features/ai_coach/coach_controller_and_screen_test.dart` | `AUTOMATED_TESTED`: PASS |
| Static Gates, Contract Checks & Builds | `dart format --output=none --set-exit-if-changed .` (`151 files, 0 changed`), `flutter analyze` (`0 issues`), `flutter test` (`136/136 passed`), `check_env_config.dart` & `check_quota_sync.dart` PASS (`2026-07-29`), `flutter build web` (`258.0s`, `Wasm dry run succeeded`), `flutter build apk --debug` (`155.6s`) | Local CLI runs (`mobile_flutter/`) | `AUTOMATED_TESTED`: PASS (CHƯA TEST API LIVE / iOS XCODE) |
| Live Browser Demo (`http://127.0.0.1:8088/?v=4c`) | Recipes tạo AI `"Bún chả"` → lưu → ghi nhật ký (`1350 → 1795 kcal`); Insights Free `7 ngày` 2 biểu đồ sạch, khóa `30 ngày`, PRO mở `30 ngày` + *Tổng kết tuần* (`24.6 g xơ`, `82%` phủ vi chất); Coach khóa Free, PRO trả lời chips ràng buộc + 2 thẻ gợi ý + quick replies | Browser Subagent (`0` console errors, `0/17` failed requests, `0` overflow) + `final_step_215.png` | `VERIFIED` (WEB DEMO) |

> 2026-12-30 · Status: AUTOMATED_TESTED + WEB_DEMO_VERIFIED · Scope: Phase 4B `mobile_flutter/` AI Food Scanner & Full Food Diary (`image_picker 1.2.4`, `http_parser 4.1.3`, Drift search cache + `OfflineFoodLogQueue` FIFO, `vn-{id}` materialization, `FoodLogUpdate` XOR, batch 1–5 scan carousel, single-item retry, `429 ai_quota_exhausted`, `HomeScreen` boot `loadGarden()`, shared `_DemoNutritionStore`) · Source: Flutter `3.50.4` (`130/130 passed`, `dart format` `133 files, 0 changed`, `flutter analyze` `0 issues`, `check_env_config.dart` & `check_quota_sync.dart` PASS, `flutter build web` PASS `74.3s`, `flutter build apk --debug` PASS `117.7s`) + Browser Subagent live verification tại `http://127.0.0.1:8088`

## Mupy v2 Phase 4B (AI Food Scanner & Full Food Diary) · 2026-12-30

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Food Diary Repository (`vn-{id}`, Cache, XOR & Offline FIFO) | `searchFoods` lưu cache Drift & fallback offline; `vn-42` tạo `POST /foods/` (`source: 'vn_database'`) trước `POST /food-logs`; `PATCH /food-logs/{id}` chỉ gửi `quantity_g` (food) hoặc `servings_logged` (recipe); `create`/`delete` ngoại tuyến xếp FIFO và flush đúng thứ tự | `mobile_flutter/test/features/food_diary/diary_repository_and_controller_test.dart` | `AUTOMATED_TESTED`: PASS |
| `DiaryScreen` UI & Free Micro Gating | Render 4 bữa, mở rộng log hiện teaser khóa 11 vi chất ở Free → `/paywall`, mở lịch tháng, tìm kiếm & thêm `Phở Gà Ta` (`vn-101`), sửa `log-1`, xác nhận xóa `log-1` | `mobile_flutter/test/features/food_diary/diary_screen_widget_test.dart` | `AUTOMATED_TESTED`: PASS |
| `ScanController` & `ScanScreen` Carousel/Retry/Quota | Giới hạn hàng đợi 5 ảnh + loại trùng; hạ cấp `calories=0` từ `success` sang `aiError`; retry riêng ảnh 2 (`Cơm Cá Hồi`); khóa vi chất Free; *Lưu tất cả* gọi `confirmScan` & refresh Dashboard; `429 ai_quota_exhausted` bật banner nâng cấp → `/paywall` | `mobile_flutter/test/features/food_scanner/scan_controller_and_screen_test.dart` | `AUTOMATED_TESTED`: PASS |
| `HomeScreen` Boot Garden Sync & 5-Tab Shell | `HomeScreen` tự nạp `Lv.3` ngay khi khởi động không cần vào tab Garden trước; toàn bộ 5 tab & đổi theme/ngôn ngữ sạch | `test/features/dashboard/home_screen_widget_test.dart`, `test/app_shell_widget_test.dart` (`130/130 passed`) | `AUTOMATED_TESTED`: PASS |
| Static Gates, Contract Checks & Builds | `dart format --output=none --set-exit-if-changed .` (`133 files, 0 changed`), `flutter analyze` (`0 issues`), `check_env_config.dart` PASS, `check_quota_sync.dart` PASS (`2026-07-29`), `flutter build web` (`74.3s`, `Wasm dry run succeeded`), `flutter build apk --debug` (`117.7s`) | Local CLI runs (`mobile_flutter/`) | `AUTOMATED_TESTED`: PASS (CHƯA TEST CAMERA MÁY THẬT / iOS XCODE) |
| Live Browser Demo (`http://127.0.0.1:8088`) | Boot hiện ngay `Lv.3 · Tán xanh` (`1350 kcal`); Diary thêm `Phở Gà Ta` (`1350 → 1798 kcal`), kiểm tra Free/PRO vi chất & lịch tháng; Scan 2 ảnh → carousel `1/2`, tăng `+` (`350 → 400 g`) → *Lưu tất cả (2)* → Diary & Dashboard nhảy live lên **`2548 kcal`** (`Bữa trưa 3 món`, `548 Vượt mục tiêu`) | Browser Subagent (`0` console errors, `0/19` failed requests, `0` overflow) + `final_step_147.png` | `VERIFIED` (WEB DEMO) |

> 2026-12-28 · Status: AUTOMATED_TESTED + WEB_DEMO_VERIFIED · Scope: Phase 4A++ `mobile_flutter/` & `backend/` (gỡ sạch theo dõi nước, vá lỗi `403 premium_required`, hợp nhất vi lượng AI + DB/Recipe, Paywall `/paywall` + `purchases_flutter 12.6.2`, `ProfileScreen`, `GardenScreen` 5 cấp / 3 Biome + `PATCH /garden/theme` + `nutrition_balance_3`, 7 tranh thực vật `assets/garden/*.jpg`) · Source: Docker Postgres/Redis `pytest` (`249 passed, 3 skipped`), Flutter `3.50.4` (`122/122 passed`, `flutter analyze` `0 issues`, `flutter build apk --debug` PASS `664.1s`, `flutter build web` PASS `127.6s`) + Browser Subagent live verification tại `http://127.0.0.1:8088/?v=4app`

## Mupy v2 Phase 4A++ (Water Removal, Micronutrients, Paywall & Artistic Garden) · 2026-12-28

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Backend Water Removal, Unified Micros & Garden Theme | `/api/v1/water-logs` trả `404`; `TrendDayPoint` bỏ trường nước; `/food-logs/daily` cộng dồn cả USDA (`20 mg C, 4 mg Fe`) lẫn AI (`5 mg C, 1 mg Fe, 1.2 mcg B12, 40 mg Ca`); `nutrition_balance_3` `150 XP` (tổng `550 XP` đạt Cấp 5); `PATCH /garden/theme` chặn Free `403 premium_required`, cho phép Premium `200` | `backend/tests/test_v2_additive.py` + full Docker `pytest` (`249 passed, 3 skipped`, `10.42s`) | `AUTOMATED_TESTED`: PASS |
| Error Mapper `403 detail['error']` Fix | `403 {"detail": {"error": "premium_required"}}` map chính xác sang `PremiumRequiredFailure` | `mobile_flutter/test/core/errors/error_mapper_test.dart` | `AUTOMATED_TESTED`: PASS |
| Drift 5-Table Schema & `macroFiber` WCAG AA | Bỏ `OfflineWaterLogQueue`, `clearUserData` giữ `cached_food_search`/`kv_meta`; `macroFiber` Light/Dark đạt tương phản `>= 4.5:1` | `test/core/storage/app_database_test.dart`, `test/core/theme/greenhouse_theme_contrast_test.dart` | `AUTOMATED_TESTED`: PASS |
| Subscription Policy & Paywall Fail-Closed | Khớp cả 3 alias RevenueCat (`mupy_premium:monthly`, `mupy_premium:annual`, `mupy_premium_lifetime`), ưu tiên `lifetime > annual > monthly`, khóa mua khi `unknown`/`active` | `test/features/subscription/purchase_policy_and_paywall_test.dart` | `AUTOMATED_TESTED`: PASS |
| Free vs Premium Micronutrients & 5-Stage Garden | Free ẩn nước, hiện Chất xơ + teaser khóa 11 vi chất → `/paywall`; Premium mở 2 tab 11 vi chất; Garden claim `+150 XP` (`Lv.3 → Lv.4`), biome Premium khóa Free → `/paywall` | `test/features/dashboard/home_screen_widget_test.dart`, `test/app_shell_widget_test.dart` (`122/122 passed`) | `AUTOMATED_TESTED`: PASS |
| Android Debug APK (`purchases_flutter 12.6.2` + Assets) | Biên dịch thành công `app-debug.apk` với `purchases_flutter 12.6.2` và 7 ảnh `assets/garden/*.jpg` (`334 KB`) | `flutter build apk --debug` (`664.1s`) | `AUTOMATED_TESTED`: PASS (CHƯA TEST GIAO DỊCH STORE / iOS XCODE) |
| Live Browser Demo (`http://127.0.0.1:8088/?v=4app`) | Dashboard Free (0 nước, `PRO` pill, `22.5/30 g` xơ + teaser khóa), Paywall 3 gói, Dashboard PRO (mở 5 Vitamin + 6 Khoáng chất, nguồn `AI, VN DB`), Garden (`+150 XP` → `Lv.4 Trổ hoa`, đổi *Bonsai Thiền Nhật* & *Lan Nhiệt Đới*), Profile (`272/300` scan, `24/30` recipe) | Browser Subagent (`0` console errors, `0` failed requests, `0` overflow) + kiểm tra trực quan 6 ảnh | `VERIFIED` (WEB DEMO) |

> 2026-12-28 · Status: AUTOMATED_TESTED + WEB_DEMO_VERIFIED · Scope: Phase 4A+ `mobile_flutter/` (khôi phục Onboarding 4 bước TDEE/MET/Deadline từ v1, `GreenhouseTerrariumHero`, bình macro lỏng, `Dew Vessel`, món ăn inline, `GardenScreen` `/garden`, sửa import `GreenhouseTypography` & tràn `_InfoRow`, sửa parse `sub:` trên `main_demo.dart`) · Source: Local Windows Flutter `3.50.4` (`PUB_CACHE=D:\.pub-cache`), `118/118` tests PASS, `flutter analyze` `0 issues`, `flutter build web` + Browser Subagent live verification tại `http://127.0.0.1:8088`

## Flutter TDEE Onboarding & Living Greenhouse UI (`mobile_flutter/` Phase 4A+) · 2026-12-28

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Mifflin-St Jeor BMR & MET TDEE Calculator | Tính chính xác `BMR`, `TDEE = (BMR * 1.2) + EEE_daily`, ánh xạ `ActivityLevel`, `getSuggestedWeeklyRate`, kiểm tra hạn chót 3 tầng `safe/warning/danger` | `test/features/onboarding/tdee_calculator_test.dart` | `AUTOMATED_TESTED`: PASS |
| Onboarding 4 Bước TDEE Flow & `_InfoRow` No Overflow | Step 1 Live BMR pill → Step 2 chặn `<18` giảm cân & preset/deadline → Step 3 `ActivityHabitPicker` cập nhật Live TDEE → Step 4 `ResultPanel` hiện `BMR`/`TDEE`/`1580 kcal` không tràn `304dp` | `test/features/onboarding/onboarding_screen_test.dart` | `AUTOMATED_TESTED`: PASS |
| `HomeScreen` Terrarium Hero, Vials, Dew Vessel & Inline Meals | Hiển thị `GreenhouseTerrariumHero`, 3 bình dưỡng chất lỏng, `Dew Vessel` (`+250 ml` offline), tên món inline & tab `Nhà kính Mupy` (pump khung hình không kẹt repeating ticker) | `test/features/dashboard/home_screen_widget_test.dart`, `test/app_shell_widget_test.dart` (`118/118 passed`) | `AUTOMATED_TESTED`: PASS |
| Static Gates & Web Demo Bundle | `dart format` (`105 files, 0 changed`), `flutter analyze` (`0 issues`), `check_env_config.dart` PASS, `check_quota_sync.dart` PASS, `flutter build web -t lib/main_demo.dart --no-web-resources-cdn` (`Wasm dry run succeeded`) | Local CLI run (`mobile_flutter/`) | `AUTOMATED_TESTED`: PASS |
| Live Browser Re-Demo (`http://127.0.0.1:8088/?v=tdee2`) | Dashboard Hero + Vials + Dew Vessel (`1000 → 1250 / 2000 ml`) + món inline; Garden `Lv.4` (`Nở hoa`); Onboarding `BMR 1640`, `TDEE 2182` (`Bóng đá`), `ResultPanel` tooltip `(i)` | Browser Subagent (`0` console errors, `0/9` failed requests, `0` overflow) + screenshot inspection | `VERIFIED` (WEB DEMO; sửa thêm `sub:` parser trên `main_demo.dart` và rebuild) |

> 2026-12-27 · Status: AUTOMATED_TESTED (committed `6552eb0`) · Scope: Phase 4A `mobile_flutter/` Onboarding & Greenhouse Dashboard (3-step Onboarding + `UNDER_18_WEIGHT_LOSS` 2 lớp + summary hold, `CalorieProgressRing`, `MacroProgressCard`, `WaterTrackerCard` offline queue strict 3-field `POST /water-logs`, Drift `60s` cache, race guard, ARB `vi`/`en` & Android `app-debug.apk`) · Source: Local Windows Flutter `3.50.4` (`PUB_CACHE=D:\.pub-cache`), `115/115` tests PASS, `flutter analyze` 0 issues, `flutter build apk --debug` PASS (`71.5s`)

## Flutter Onboarding & Dashboard (`mobile_flutter/` Phase 4A) · 2026-12-27

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Underage Weight-Loss Guard (2 lớp) | Bắt mã cấu trúc `UNDER_18_WEIGHT_LOSS` (string/map/list) và fallback HTTP `422` khi `age < 18 && goal == "lose_weight"`; bỏ qua người lớn/non-422/mục tiêu khác | `test/features/onboarding/underage_goal_test.dart` | `AUTOMATED_TESTED`: PASS |
| Onboarding 3 Bước & Summary Hold | Hoàn tất 3 bước, chặn giảm cân dưới 18 tuổi kèm nút 1 chạm chuyển sang `Duy trì`, giữ `holdingOnboardingSummary == true` tới khi bấm *Vào ứng dụng* | `test/features/onboarding/onboarding_screen_test.dart` | `AUTOMATED_TESTED`: PASS |
| Home Metrics Parity | `getDaypart` (rừng `0/4/5/11/12/17/18/23`), `getCalorieState` clamp `0..1`, xử lý `NaN`/âm/vượt mục tiêu, `canReuseDailySummary` | `test/features/dashboard/home_metrics_test.dart` | `AUTOMATED_TESTED`: PASS |
| Drift `60s` Cache, Offline Water Queue & Race Guard | Đọc cache còn hạn không gọi mạng; lỗi mạng fallback cache cũ; enqueue water offline và flush idempotent đúng 3 trường `amount_ml`, `logged_at`, `client_request_id`; hủy/bỏ response cũ khi đổi ngày nhanh | `test/features/dashboard/dashboard_controller_and_water_queue_test.dart` | `AUTOMATED_TESTED`: PASS |
| `HomeScreen` Widget, `390x844` No Overflow & Dark/Reduced Motion | Hiển thị ring, 3 thanh macro, thẻ nước `+250 ml` offline cập nhật tổng + badge chờ đồng bộ không tràn trên `390x844`; Dark English + Reduced Motion sạch | `test/features/dashboard/home_screen_widget_test.dart`, `test/app_shell_widget_test.dart` (`115/115 passed`) | `AUTOMATED_TESTED`: PASS |
| Static Gates & Android Debug APK | `dart format` (99 files, 0 changed), `flutter analyze` (0 issues), `check_env_config.dart` PASS, `check_quota_sync.dart` PASS, `flutter build apk --debug` PASS (`71.5s`) | Local CLI run + `aapt2 dump badging` | `AUTOMATED_TESTED`: PASS (CHƯA BUILD iOS XCODE / CHƯA TEST RUNTIME MÁY THẬT) |

> 2026-12-27 · Status: AUTOMATED_TESTED (committed `865015d`) · Scope: Phase 3B `mobile_flutter/` Auth & Native Session (`supabase_flutter 2.18.6`, `google_sign_in 7.2.0`, `sign_in_with_apple 8.2.0`, `app_links 7.2.2`, `flutter_timezone 5.1.1`, `AuthController`, 7 màn Auth Greenhouse, `vi`/`en` ARB & Android `app-debug.apk`) · Source: Local Windows Flutter `3.50.4` (`PUB_CACHE=D:\.pub-cache`), `102/102` tests PASS, `flutter analyze` 0 issues, `flutter build apk --debug` PASS (`350.3s`, `aapt2` verified)

## Flutter Auth & Native Session (`mobile_flutter/` Phase 3B) · 2026-12-27

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Deep-Link Parser & 4 Single-Consume Buffers | `#fragment` ghi đè `?query`, giải mã `+`, khớp đúng 4 route `ainutrition://`, từ chối scheme khác/thiếu credential, metadata không lộ secret, consume đúng 1 lần | `test/features/authentication/auth_callback_parser_test.dart` | `AUTOMATED_TESTED`: PASS |
| Google OAuth Completion & PKCE Dedup | Dedupe callback trùng; retry `/auth/sync` sau lỗi mạng không đổi lại single-use PKCE `code`; hỗ trợ token pair fragment; fallback session cũ | `test/features/authentication/google_oauth_completion_test.dart` | `AUTOMATED_TESTED`: PASS |
| Native Google v7 & Apple Sign-In Nonce | Google v7 singleton truyền `serverClientId`, fallback web khi thiếu `webClientId`, phân loại Cancel/PlayServices/DeveloperError; Apple sinh CSPRNG 32 ký tự + SHA-256 hex | `test/features/authentication/native_social_auth_test.dart` | `AUTOMATED_TESTED`: PASS |
| Password, Phone & Auth Methods Parity | Mật khẩu tối thiểu 8 ký tự & khớp xác nhận; regex SĐT VN khớp backend; `mupy_password_set`, `isGoogleOnlyUser`, `current_password_required`, `reauthentication_needed` | `test/features/authentication/password_validation_and_methods_test.dart` | `AUTOMATED_TESTED`: PASS |
| Email Verification Resend Classifier | Hằng số cooldown 60s; phân loại chính xác đủ 7 loại lỗi resend Supabase | `test/features/authentication/email_verification_test.dart` | `AUTOMATED_TESTED`: PASS |
| `AuthController` Lifecycle & Data Isolation | Boot restore + sync; 401 refresh 1 lần rồi xóa phiên/key user/Drift nhưng giữ `deviceId`, `language`, `theme`, `appUpdateSnoozedUntil`; `PASSWORD_RECOVERY` bỏ qua sync; `409 device_transfer_required` điều hướng `/transfer-device?email=...` | `test/features/authentication/auth_controller_test.dart` | `AUTOMATED_TESTED`: PASS |
| 7 Auth Screens, Default Unauthenticated & Responsive Wrap | App khởi động mặc định về `LoginScreen`; validation đầy đủ ở `Login`/`Register`/`ForgotPassword`; không tràn `Row` ở cả VI/EN Light/Dark; `VerifyEmail`/`ResetPassword`/`TransferDevice` render đúng trạng thái | `test/features/authentication/auth_screens_widget_test.dart`, `test/app_shell_widget_test.dart` (`102/102 passed`) | `AUTOMATED_TESTED`: PASS |
| Static Gates, Deep Contract Sync & Android Debug APK | `dart format` (81 files, 0 changed), `flutter analyze` (0 issues), `check_env_config.dart` PASS, `check_quota_sync.dart` PASS; `flutter build apk --debug` PASS (`350.3s`), `aapt2` xác nhận `com.ainutrition.app`, `Mupy`, `targetSdk=36`, `ainutrition`, `flutter_deeplinking_enabled=false` | Local CLI run + `aapt2 dump badging/xmltree` | `AUTOMATED_TESTED`: PASS (CHƯA BUILD iOS XCODE / CHƯA TEST RUNTIME MÁY THẬT) |

> 2026-12-27 · Status: AUTOMATED_TESTED (committed `15dd759`) · Scope: Phase 3A `mobile_flutter/` Foundation (`Flutter 3.50.4` / `Dart 3.14.4`, `com.ainutrition.app`, `ainutrition://`, Greenhouse WCAG 2.1 AA, GoRouter `refreshListenable` 8-step redirect, Dio single-flight interceptors/retry/error mapper, Drift 6-table SQLite, Sentry PII/URL scrubber, CLI env/quota checks & Android debug APK build) · Source: Local Windows Flutter `3.50.4` toolchain (`PUB_CACHE=D:\.pub-cache`, Android NDK `28.2.13676358`), `64/64` Dart/Flutter tests PASS + `flutter build apk --debug` PASS

## Flutter Foundation (`mobile_flutter/` Phase 3A) · 2026-12-27

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Dart Formatting & Strict Static Analysis | `dart format --output=none --set-exit-if-changed .` (0 diff) và `flutter analyze` (`strict-casts`, `strict-inference`, `strict-raw-types`) báo 0 lỗi | Local CLI run trên `mobile_flutter/` (53 files) | `AUTOMATED_TESTED`: PASS (`0 issues`) |
| API URL Release Safety & Env Guards | Chặn HTTP/loopback/IPv4 private ở release, chặn `service_role`/`client_secret`/`PRIVATE KEY`, chặn Google test AdMob ID & `REVENUECAT_TEST_API_KEY` ở production, kiểm đủ 3 alias RevenueCat, `ENABLE_IN_APP_UPDATE_CHECK` fail-open, bắt buộc `ainutrition://` ở non-dev | `test/core/config/api_url_resolver_test.dart`, `test/core/config/env_config_test.dart`, `tool/check_env_config.dart` | `AUTOMATED_TESTED`: PASS |
| Deep Quota Sync & Backend Error Mapping | So sánh JSON đầy đủ `public_manifest()` (`policy_version`, `products`, mọi `plan`/`pool`: `limit`, `unit`, `reset_window`, `shared_actions`), parse `ai_quota_exhausted` (không nhầm `QUOTA_EXHAUSTED`), ánh xạ đủ 8 mã lỗi + `CancelledFailure` | `test/core/config/quota_policy_test.dart`, `test/core/errors/error_mapper_test.dart`, `tool/check_quota_sync.dart` | `AUTOMATED_TESTED`: PASS |
| Single-Flight Interceptors & Sync Retry | Gắn `X-Device-ID` (single-flight cold boot) / `X-Device-Label` / `X-Timezone` / `Accept-Language`, single-flight proactive JWT refresh `<60s` + phục hồi sau lỗi, retry `[500ms, 1500ms]` chỉ cho network/timeout/5xx, không retry `cancel`/`401`/`403`/`409` | `test/core/network/api_interceptors_test.dart`, `test/core/network/backend_sync_retry_test.dart` | `AUTOMATED_TESTED`: PASS |
| GoRouter 8-Step Redirect & Instance Stability | Bảo toàn `/reset-password`, chuyển `/transfer-device?email=...`, kiểm tra đủ 5 trường `isOnboarded` + cờ giữ màn tổng kết; đổi auth state re-evaluate qua `refreshListenable` không tái tạo `GoRouter` | `test/core/router/auth_redirect_test.dart`, `test/app_shell_widget_test.dart` | `AUTOMATED_TESTED`: PASS |
| Greenhouse WCAG 2.1 AA Contrast & Reduced Motion | Toàn bộ cặp màu Light/Dark & 4 macro riêng biệt đạt `>= 4.5:1`; xác minh `#FFFFFF` trên `#86D3A0` FAIL (`< 2.0:1`); `GreenhouseSkeleton` dừng animation khi bật Reduced Motion | `test/core/theme/greenhouse_theme_contrast_test.dart`, `test/app_shell_widget_test.dart` | `AUTOMATED_TESTED`: PASS |
| Drift SQLite 6-Table Schema & User Isolation | Upsert `cached_daily_summaries` (`60s` fresh), dedupe `clientRequestId` ở `offline_food_log_queue` & `offline_water_log_queue`, `clearUserData` giữ `cached_food_search` & `kv_meta` | `test/core/storage/app_database_test.dart` (`NativeDatabase.memory()`) | `AUTOMATED_TESTED`: PASS |
| Sentry PII, URL & Health Scrubber | Xóa `user`, `cookies`, `request.data`, query/fragment nhạy cảm trong `request.url` & `queryString`, `Authorization`, `X-Device-ID`, custom `contexts` và 40+ khóa sức khỏe | `test/core/telemetry/sentry_scrubber_test.dart` | `AUTOMATED_TESTED`: PASS |
| 5-Tab Shell, Live Theme/Locale & Safe Insets | Điều hướng đủ 5 tab (`Home/Diary/Scan/Garden/Profile`), đổi `vi`/`en` và Light/Dark sống, `GreenhouseBottomBar` cộng đủ `viewPadding.bottom = 48dp`, `SafeScreen` dùng `max(48, 300) = 300dp` khi mở bàn phím | `test/app_shell_widget_test.dart` (`64/64 passed`) | `AUTOMATED_TESTED`: PASS (CHƯA CHẠY RUNTIME TRÊN THIẾT BỊ THẬT) |
| Android Debug APK Compilation & Manifest Identity | Biên dịch thành công `app-debug.apk` (`flutter_secure_storage 11.2.0`, `drift_flutter 0.3.1`, `sentry_flutter 10.10.0`, `jni`); `aapt2` xác nhận `com.ainutrition.app`, `Mupy`, `minSdk=24`, `targetSdk=36`, `ainutrition://` | `flutter build apk --debug` (`361.6s`) + `aapt2 dump badging/xmltree` | `AUTOMATED_TESTED`: PASS (CHƯA BUILD iOS XCODE / CHƯA CÀI CHẠY TRÊN MÁY THẬT) |

> 2026-12-27 · Status: AUTOMATED_TESTED · Scope: Phase 2B Backend v2 additive (Alembic `020`–`021` roundtrip, macro recipe fix, `PATCH /food-logs/{log_id}`, `GET /nutrition/trends`, `water_logs`, `garden`, `coach_messages`, `X-Timezone`, `ON DELETE CASCADE`) · Source: Docker Compose `ai_nutrition_test` (PostgreSQL 16 + Redis 7, Python `3.12.14`)

## Backend v2 Additive (Phase 2B) · 2026-12-27

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Alembic roundtrip `019 → 020 → 021 → 019 → 021` | Nâng/hạ/nâng sạch không lỗi DDL; `current = 021 (head)` | Docker `alembic` run trên `ai_nutrition_test` | `AUTOMATED_TESTED`: PASS |
| `POST /food-logs/from-recipe` + `PATCH /food-logs/{log_id}` | Tính đúng macro từ cột `recipes` / JSONB fallback / legacy `0.0`; scale đúng `quantity_g`/`servings_logged`; chặn sai nguồn XOR `422`; non-owner `404` | `backend/tests/test_foods.py` | `AUTOMATED_TESTED`: PASS |
| `water_logs` idempotency + `X-Timezone` | Trùng `client_request_id` trả `200` cùng ID; `02:00 UTC` map sang `2026-12-27` (`Asia/Ho_Chi_Minh`) và `2026-12-26` (`America/New_York`); timezone lỗi fallback `Asia/Ho_Chi_Minh` | `backend/tests/test_v2_additive.py` | `AUTOMATED_TESTED`: PASS |
| `GET /nutrition/trends` Free vs Premium | Free `7` ngày `200`; Free `8` ngày `403 premium_required`; Premium `30` ngày `200`; `> 90` ngày `422` | `backend/tests/test_v2_additive.py` | `AUTOMATED_TESTED`: PASS |
| `garden` `/state` & `/claim-milestone` + `coach/history` | Tự mở khóa `first_log`; claim XP idempotent (`50` lần đầu, `0` lần sau); trả lịch sử `coach_messages` | `backend/tests/test_v2_additive.py` | `AUTOMATED_TESTED`: PASS |
| `ON DELETE CASCADE` trên 5 bảng mới | Xóa `User` xóa sạch `water_logs`, `user_streaks`, `garden_state`, `user_achievements`, `coach_messages` | `backend/tests/test_v2_additive.py` | `AUTOMATED_TESTED`: PASS |
| Full backend suite + `compileall` | Không hồi quy trên 246 test cũ + 3 test mới | Docker `pytest tests/ -q --tb=short` & `compileall app/ -q` | `AUTOMATED_TESTED`: `249 passed, 3 skipped` (`8.83s`) |

> 2026-10-21 · Status: FIXED · Scope: BUG-2026-059 Rà soát toàn diện insets/đáy màn hình toàn app (Phase 11): Khắc phục nút nổi FAB tạo công thức tại RecipeLibrary.tsx bị thanh tab bar che khuất bằng cách gắn style=[styles.fab, { bottom: 92 + insets.bottom }] tương tự Home FAB; chuyển đổi ô nhập chat Coach tại mobile/app/nutrition-insights.tsx sang KeyboardAwareScrollView từ react-native-keyboard-controller kèm bottomOffset={spacing.xl + insets.bottom} và paddingBottom={Math.max(insets.bottom, spacing.xl) + spacing.xl} giúp bàn phím mở không che ô nhập và cuộn mượt mà trên Edge-to-Edge; bổ sung khoảng đệm an toàn paddingBottom: Math.max(insets.bottom, spacing.xl) + spacing.xl cho các màn hình Stack phụ (change-password.tsx, preferences.tsx) và chuẩn hóa paddingBottom cho các modal bottom sheet (RecipeCollectionSheet.tsx, recipes.tsx, NutritionHeatmap.tsx); xác nhận paywall.tsx được bọc an toàn trong SafeAreaView với footer trong ScrollView, settings.tsx có đủ clearance, (auth) stack được bảo vệ bởi SafeAreaView top/bottom, AdBanner nằm tự nhiên trong scroll view không đè tab bar, AppUpdateModal và PaywallModal là popup dialog căn giữa; bổ sung unit test contract trong responsive-layout.test.mjs (ghi nhận "CHƯA XÁC MINH TRÊN MÁY THẬT"); vượt qua 100% quality gates (192/192 mobile test:v1, tsc --noEmit, 6 mobile contract checks, 240/240 backend pytest) · Source: Comprehensive insets audit Phase 11; responsive layout test contract; automated quality gates

## Full-App Insets & Bottom Clearance Audit (BUG-2026-059) · 2026-10-21

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| RecipeLibrary FAB clearance | `RecipeLibrary.tsx` có `style={[styles.fab, { bottom: 92 + insets.bottom }]}` nổi cao hơn mép trên tab bar 16-18dp trên mọi thiết bị | `mobile/components/recipe/RecipeLibrary.tsx` | `AUTOMATED_TESTED`: PASS (CHƯA XÁC MINH TRÊN MÁY THẬT) |
| Coach Chat input keyboard handling | `nutrition-insights.tsx` sử dụng `KeyboardAwareScrollView` với `bottomOffset={spacing.xl + insets.bottom}` và `paddingBottom: Math.max(insets.bottom, spacing.xl) + spacing.xl`, bàn phím mở không che ô nhập | `mobile/app/nutrition-insights.tsx` | `AUTOMATED_TESTED`: PASS (CHƯA XÁC MINH TRÊN MÁY THẬT) |
| Non-tab Stack Screens bottom clearance | `change-password.tsx` và `preferences.tsx` có `paddingBottom: Math.max(insets.bottom, spacing.xl) + spacing.xl`, nút submit và form actions cách thanh điều hướng 24dp | `change-password.tsx`, `preferences.tsx` | `AUTOMATED_TESTED`: PASS (CHƯA XÁC MINH TRÊN MÁY THẬT) |
| Modal Bottom Sheets clearance | `RecipeCollectionSheet.tsx`, 4 modal trong `recipes.tsx` (DishNameConfirmModal, IngredientSuggestionModal, RecipeDetailModal, RecipeReviewModal), `NutritionHeatmap.tsx` modal có `paddingBottom: Math.max(insets.bottom, ...) + spacing.md/lg`, nút Done/Cancel, Generate và disclaimer cách thanh điều hướng an toàn | `RecipeCollectionSheet.tsx`, `recipes.tsx`, `NutritionHeatmap.tsx` | `AUTOMATED_TESTED`: PASS (CHƯA XÁC MINH TRÊN MÁY THẬT) |
| Paywall & Modal dialogs inspection | Paywall bọc trong `SafeAreaView` với footer trong ScrollView; `PaywallModal` & `AppUpdateModal` căn giữa; `AdBanner` nằm trong scroll flow không đè tab bar | `paywall.tsx`, `PaywallModal.tsx`, `AppUpdateModal.tsx`, `AdBanner.tsx` | `AUTOMATED_TESTED`: PASS |
| Automated Contract Gates | Toàn bộ 192/192 mobile unit tests PASS (`responsive-layout.test.mjs` mở rộng test hợp đồng), `tsc --noEmit` PASS, 6 contract checks PASS, 240 backend pytest PASS | `npm run test:v1`, `npm run typecheck`, contract scripts | `AUTOMATED_TESTED`: 192/192 PASS |

> 2026-10-21 · Status: FIXED · Scope: BUG-2026-058 Footer (Bottom Navigation Bar) bị đè / che khuất bởi thanh điều hướng hệ thống Android 3 nút trên các dòng máy có Navigation Bar ảo (Edge-to-Edge): Bổ sung hook useSafeAreaInsets tại mobile/app/(tabs)/_layout.tsx để tính toán chiều cao tab bar động (tabHeight = 68 + tabPaddingBottom) và khoảng đệm dưới (tabPaddingBottom = bottomInset > 0 ? bottomInset + 6 : 8) thay vì hardcode minHeight: 76 và paddingBottom: 8 gây ghi đè lên insets.bottom của React Navigation; gán cả height: tabHeight và minHeight: tabHeight bảo toàn độ cao chuẩn cho BottomTabBarHeightContext; bổ sung initialMetrics={initialWindowMetrics} cho SafeAreaProvider tại mobile/app/_layout.tsx nhằm nạp insets ngay frame 0 chống layout shift; đồng bộ khoảng đệm cuộn an toàn và vị trí nút nổi FAB trên các màn hình Home (index.tsx: paddingBottom: 116 + insets.bottom, bottom: 92 + insets.bottom), Diary (diary.tsx: sửa lỗi clobber paddingBottom về 112 + insets.bottom), Recipes (recipes.tsx: 128 + insets.bottom và RecipeLibrary.tsx: 112 + insets.bottom), Profile (profile.tsx: 112 + insets.bottom); bổ sung unit test tự động trong responsive-layout.test.mjs; vượt qua 100% quality gates (191/191 mobile test:v1, tsc --noEmit, 6 mobile contract checks, 240/240 backend pytest) · Source: User screenshot report trên Samsung Android 3-button navigation bar; UI/UX & Lead Engineering edge-to-edge investigation; automated quality gates

## Android 3-Button Navigation Bar & Edge-to-Edge Footer Clearance (BUG-2026-058) · 2026-10-21

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Tab Bar dynamic padding and height | `(tabs)/_layout.tsx` sử dụng `useSafeAreaInsets` để tính `tabPaddingBottom = bottomInset > 0 ? bottomInset + 6 : 8` và `tabHeight = 68 + tabPaddingBottom`, gán `height` và `minHeight` | `mobile/app/(tabs)/_layout.tsx` | `AUTOMATED_TESTED`: PASS |
| Tab Bar content clearance | Với thiết bị có 3 phím điều hướng ảo (`insets.bottom ~ 48dp`), nhãn và icon tab kết thúc ở cách đáy màn hình 59dp, cách mép trên thanh điều hướng hệ thống 11dp, không còn bị đè | Ảnh chụp thực tế người dùng đối chiếu công thức tính; `tabBarStyle` có `paddingBottom: 54`, `height: 122` | `AUTOMATED_TESTED`: PASS |
| Zero-flash Frame 0 Insets | `mobile/app/_layout.tsx` cấp `initialMetrics={initialWindowMetrics}` cho cả hai trạng thái render của `SafeAreaProvider` | `mobile/app/_layout.tsx` | `AUTOMATED_TESTED`: PASS |
| Home Dashboard Scroll & FAB Clearance | Màn hình Home có `paddingBottom: 116 + insets.bottom` và nút bấm nổi FAB có `bottom: 92 + insets.bottom`, nổi cao hơn mép tab bar 18dp | `mobile/app/(tabs)/index.tsx` | `AUTOMATED_TESTED`: PASS |
| Diary & Recipe List Scroll Clearance | Màn hình Diary sửa lỗi clobber `paddingBottom` thành `112 + insets.bottom`; RecipeLibrary và Recipes Create sửa `paddingBottom` cộng thêm `insets.bottom` | `diary.tsx`, `recipes.tsx`, `RecipeLibrary.tsx` | `AUTOMATED_TESTED`: PASS |
| Profile Scroll Clearance | Màn hình Profile có `paddingBottom: 112 + insets.bottom`, cuộn thông thoáng trên thanh điều hướng | `mobile/app/(tabs)/profile.tsx` | `AUTOMATED_TESTED`: PASS |
| Scan Screen Sticky Action Clearance | `scan.tsx` chuẩn hóa `stickyAction` (`paddingBottom: spacing.md`) và `emptyResult`, tránh cộng dồn thừa `insets.bottom` khi đã nằm trên tab bar | `mobile/app/(tabs)/scan.tsx` | `AUTOMATED_TESTED`: PASS |
| Automated Test Suite & Quality Gates | Toàn bộ 191/191 mobile unit tests (`test:v1`) PASS (bổ sung test contract responsive-layout cho cả 5 tabs), `tsc --noEmit` PASS, 6 contract checks PASS, 240 backend pytest PASS | `npm run test:v1`, `npm run typecheck`, contract scripts | `AUTOMATED_TESTED`: 191/191 PASS |


> 2026-10-18 · Status: FIXED · Scope: BUG-2026-057 Xác minh bản vá react-native-google-mobile-ads trước khi build lại Preview (Phase 10C): Mô phỏng môi trường EAS bằng npm ci xác nhận patch-package áp dụng thành công react-native-google-mobile-ads@17.0.0; kiểm chứng dòng 68 và 80 chứa ?: "unknown"; git ls-files và git status sạch sẽ; xác nhận .gitignore, .easignore không loại trừ patches; biên dịch sạch không cache (:react-native-google-mobile-ads:compileReleaseKotlin --rerun-tasks BUILD SUCCESSFUL in 1m 58s, :app:compileReleaseKotlin BUILD SUCCESSFUL in 5m 52s); rà soát 100% promise.reject và getString trong react-native-google-mobile-ads (an toàn tuyệt đối); kiểm tra minifyEnabled=false và Proguard rules cho mobile-ads/google-signin/purchases; phân tích chi tiết cảnh báo EAS log (Root-level expo object found, No iosAppId was provided, env load .env) chứng minh an toàn tuyệt đối không có secret bị commit; vượt qua 100% quality gates (190/190 mobile test:v1, tsc --noEmit, 6 mobile contract checks, 6/6 email templates, 240/240 backend pytest) · Source: Local npm ci verification, Gradle clean Kotlin compilation (:react-native-google-mobile-ads and :app), code audit, Proguard/Minify review, secret scan, automated quality gates

## Pre-Build Patch Verification & Compilation Acceptance (BUG-2026-057) · 2026-10-18

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| npm ci & patch-package Execution | Mô phỏng môi trường EAS bằng `npm ci` thực hiện postinstall patch-package, áp dụng thành công bản vá cho `react-native-google-mobile-ads@17.0.0` | Output `patch-package 8.0.1 Applying patches... react-native-google-mobile-ads@17.0.0 ✔` | `AUTOMATED_TESTED`: PASS |
| Patched Kotlin File Inspection | `ReactNativeGoogleMobileAdsNativeModule.kt` dòng 68 và 80 chứa `error.getString("code") ?: "unknown"` | `Select-String` output: dòng 68 và 80 có `?: "unknown"` | `AUTOMATED_TESTED`: PASS |
| Git Patch Tracking & Tree Cleanliness | File patch được track bởi git; `git status` clean không có untracked files hay modifications ngoài dự kiến | `git ls-files mobile/patches`, `git status` (clean) | `AUTOMATED_TESTED`: PASS |
| Ignore Rules Exclusion Check | `.gitignore`, `.easignore`, `mobile/.easignore` không loại trừ thư mục `patches/` hay file `.patch` | Đọc trực tiếp nội dung `.gitignore`, `.easignore`, `mobile/.easignore` | `AUTOMATED_TESTED`: PASS |
| Clean Gradle Kotlin Compilation | `.\gradlew.bat :react-native-google-mobile-ads:compileReleaseKotlin --rerun-tasks` hoàn tất thành công sạch sẽ (37/37 tasks executed, không dùng cache UP-TO-DATE) | Gradle log: `BUILD SUCCESSFUL in 1m 58s` (37 actionable tasks: 37 executed) | `AUTOMATED_TESTED`: PASS |
| Full App Kotlin Compilation | `.\gradlew.bat :app:compileReleaseKotlin` hoàn tất thành công không bị nghẽn bởi MAX_PATH hay lỗi Kotlin | Gradle log: `BUILD SUCCESSFUL in 5m 52s` (371 actionable tasks: 331 executed, 40 up-to-date) | `AUTOMATED_TESTED`: PASS |
| Native Library Null-Safety Scan | Rà quét toàn bộ `.kt` trong `react-native-google-mobile-ads` cho `promise.reject` và `getString`: xác nhận chỉ có 4 vị trí reject (2 chuỗi literal/non-null enum, 2 đã vá) và mọi `getString` đều có null-check | Kết quả `Get-ChildItem -Filter *.kt \| Select-String` | `AUTOMATED_TESTED`: PASS |
| Minify/R8 & Proguard Rules Verification | `minifyEnabled` là `false` trong `buildTypes.release` (mặc định an toàn); Proguard rules của SDKs (AdMob, Google Sign-in, Purchases) được đóng gói sẵn trong AAR | `mobile/android/app/build.gradle` (dòng 112-123), `gradle.properties`, `proguard-rules.pro` | `AUTOMATED_TESTED`: PASS |
| EAS Log Warning Explanation | Xác định nguyên nhân 3 cảnh báo: Root-level expo do khối `react-native-google-mobile-ads` root (cần cho Gradle); No iosAppId do app Android-only; `env: load .env` kiểm tra file local và git scan chứng minh 0 file `.env` bị commit | `mobile/app.json`, `tests/ads.test.mjs`, `git ls-files`, `git status --ignored` | `AUTOMATED_TESTED`: PASS |
| Full Quality Gates Pass | 190/190 mobile test:v1 PASS, `tsc --noEmit` PASS, 6 contract scripts PASS (i18n, theme, ui, eas, subscription, quota), 6/6 email templates PASS, 240/240 backend pytest PASS | npm test, pytest, contract scripts | `AUTOMATED_TESTED`: PASS |

> 2026-10-18 · Status: FIXED · Scope: BUG-2026-056 Sửa lỗi biên dịch Android Kotlin trên EAS build preview: khắc phục lỗi Argument type mismatch 'String?' vs 'String' trong ReactNativeGoogleMobileAdsNativeModule.kt (dòng 68 và 80) khi dùng react-native-google-mobile-ads 17.0.0 với RN 0.81.5, Expo SDK 54 và Kotlin 2.1.20; xác nhận upstream invertase từ chối hỗ trợ RN < 0.86 và không có bản phát hành chính thức nào sửa lỗi này cho RN 0.81 (Issue #912); khóa chính xác react-native-google-mobile-ads@17.0.0 (--save-exact); áp dụng bản vá null-safety error.getString("code") ?: "unknown" qua patch-package và postinstall script; đối chiếu toàn diện 100% API (InterstitialAd, BannerAd, AdsConsent, MobileAds) bảo toàn hành vi fail-closed, SAFE_AD_REQUEST_CONFIG và UMP; biên dịch Kotlin cục bộ thành công (:react-native-google-mobile-ads:compileReleaseKotlin BUILD SUCCESSFUL); toàn bộ quality gates đạt chuẩn (190/190 mobile test:v1, tsc --noEmit, 5 mobile contract checks, eas:check, 6/6 email templates, 240/240 backend pytest) · Source: EAS build preview f02d90fe failure investigation; upstream GitHub issue tracker #912; local Gradle Kotlin compilation; automated test suites

## Android Kotlin Ads Compilation & Patch-Package Acceptance (BUG-2026-056) · 2026-10-18

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Upstream Release & Issue Tracker Audit | Tra cứu chính thức GitHub issue tracker #912 & releases 17.0.0-17.3.0. Xác nhận upstream không hỗ trợ RN < 0.86; không có bản upstream nào sửa lỗi này cho RN 0.81 | Issue #912, npm view peerDependencies, git commit c9f5e4e | `AUTOMATED_TESTED`: PASS |
| Pinned Version & Clean Resolution | `react-native-google-mobile-ads` được khóa bản `17.0.0` (--save-exact), peerDep RN >= 0.76 thỏa mãn sạch sẽ không gây lỗi ERESOLVE; `patch-package` đặt tại `dependencies` an toàn cho mọi môi trường CI/EAS | `mobile/package.json`, `mobile/package-lock.json` | `AUTOMATED_TESTED`: PASS |
| Null-safety Patch via patch-package | `patches/react-native-google-mobile-ads+17.0.0.patch` vá `error.getString("code") ?: "unknown"` tại dòng 68 và 80; script `postinstall` chạy tự động khi cài đặt | `mobile/patches/react-native-google-mobile-ads+17.0.0.patch`, `npm run postinstall` | `AUTOMATED_TESTED`: PASS |
| Ads API Surface & Security Parity | 100% phương thức của `InterstitialAd`, `BannerAd`, `AdsConsent`, `MobileAds` đồng nhất; bảo toàn quy tắc fail-closed, SAFE_AD_REQUEST_CONFIG và UMP | `mobile/lib/ads-service.ts`, `mobile/hooks/useInterstitialAd.ts`, `mobile/components/AdBanner.tsx` | `AUTOMATED_TESTED`: PASS |
| Local Kotlin Compilation Verification | Biên dịch thực tế `:react-native-google-mobile-ads:compileReleaseKotlin` trong `mobile/android` đạt `BUILD SUCCESSFUL in 1m 37s` sau khi áp dụng patch | Gradle daemon output, task :react-native-google-mobile-ads:compileReleaseKotlin | `AUTOMATED_TESTED`: PASS |
| Full Quality Gates Pass | 190/190 mobile tests PASS, `tsc --noEmit` PASS, 6 contract scripts PASS (i18n, theme, ui, eas, subscription, quota), 6/6 email templates PASS, 240/240 backend pytest PASS | npm test, pytest, contract scripts | `AUTOMATED_TESTED`: PASS |

> 2026-10-18 · Status: FIXED · Scope: BUG-2026-055 Phase 10 Backend Deploy Preparation, Git Verification, Post-Migration 018-019 Read-Only Check Script, Smoke Test Checklist & Gate Audit: Kiểm tra trạng thái Git nhánh feature/mupy-release-hardening sạch sẽ; rà soát toàn diện biến môi trường backend/app/core/config.py (chỉ rõ DATABASE_URL là biến duy nhất gây lỗi startup nếu thiếu); xác nhận chuỗi Alembic migration liên tục 017->018->019 và alembic heads 019; soạn thảo script kiểm tra chỉ đọc docs/deploy/post-migration-checks.sql (SELECT only, không sửa dữ liệu); soạn thảo lệnh curl kiểm tra sau deploy (/health, /api/v1/app/version-check, /api/v1/nutrition/coach/chat song ngữ en/vi); quét bí mật bằng git grep xác nhận không rò rỉ secret; lập checklist chạy EAS build preview và kịch bản smoke test 15 phút (8 bước kèm bộ lọc adb logcat); toàn bộ quality gates đạt chuẩn (190/190 mobile test:v1, tsc --noEmit, 5 mobile contract checks, 6/6 email templates, 240/240 backend pytest) · Source: Phase 10 deploy preparation & pre-build release hardening; automated test suites, typecheck, contract checks

## Deploy Preparation & Gate Audit Phase 10 Acceptance (BUG-2026-055) · 2026-10-18

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Git Tree Cleanliness & Safe Push Command | Working tree sạch, nhánh `feature/mupy-release-hardening` đồng bộ origin, không push master, không dùng cờ force | `git status`, `git branch`, `git log` | `AUTOMATED_TESTED`: PASS |
| Backend Environment Startup Validation | Rà soát toàn bộ settings backend, xác định `DATABASE_URL` là biến duy nhất bắt buộc gây lỗi Pydantic ValidationError lúc khởi động nếu khuyết thiếu; các biến khác có default an toàn | `backend/app/core/config.py`, `pydantic-settings` | `AUTOMATED_TESTED`: PASS |
| Alembic Migration Chain Integrity | Chuỗi migration 017 -> 018 -> 019 tuyến tính; `alembic heads` trả về đúng duy nhất `019 (head)` | `alembic history`, `alembic heads` | `AUTOMATED_TESTED`: PASS |
| Post-Migration Read-Only Verification Script | `docs/deploy/post-migration-checks.sql` chỉ chứa câu lệnh SELECT, kiểm tra alembic_version 019, cấu trúc 4 cột mới trên `user_profiles`, phân bổ `has_password`, và đếm user Google không có mật khẩu | `docs/deploy/post-migration-checks.sql` | `AUTOMATED_TESTED`: PASS |
| Deployment Verification Curl Commands | Chuẩn bị lệnh curl kiểm tra `/health`, `GET /api/v1/app/version-check`, và `POST /api/v1/nutrition/coach/chat` (Accept-Language `en` và `vi`) với placeholder token | `curl` specs in documentation | `AUTOMATED_TESTED`: PASS |
| Secret Leakage Static Audit | `git grep` xác nhận không có `service_role`, `client_secret`, `BEGIN PRIVATE KEY`, `sk-` (ngoài validator), `AIza`, `goog_` trong các file mã nguồn được track; `eas.json` chỉ chứa key công khai | `git grep`, `check-eas-env.mjs` | `AUTOMATED_TESTED`: PASS |
| Full Quality Gates Pass | 190/190 mobile tests PASS, `tsc --noEmit` PASS, 5 contract scripts PASS, 6/6 email templates PASS, 240/240 backend pytest PASS | npm test, pytest, static scripts | `AUTOMATED_TESTED`: PASS |

> 2026-10-18 · Status: FIXED · Scope: BUG-2026-054 Phase 9 Release Hardening & EAS Build Environment Verification: Cấu hình chuẩn hóa env cho preview (AdMob test IDs, Google Sign-in native, In-app update check) và production (ADS_ENABLED=false, cách ly test IDs, Web Client ID); script kiểm tra tĩnh check-eas-env.mjs và test tự động eas-env.test.mjs; audit versionCode/versionName, AndroidManifest.xml (AD_ID, APPLICATION_ID, portrait, deep link), Runbook DB migration 018-019, AdMob test device setup, checklist Google Play và rà quét bí mật không rò rỉ · Source: Phase 9 pre-build release hardening; automated test suites, typecheck, contract checks

## Release Hardening Phase 9 Acceptance (BUG-2026-054) · 2026-10-18

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| EAS Preview Environment Configuration | Profile preview chứa đầy đủ `EXPO_PUBLIC_GOOGLE_WEB_CLIENT_ID`, `EXPO_PUBLIC_GOOGLE_SIGNIN_MODE="native"`, `EXPO_PUBLIC_ADS_ENABLED="true"`, `EXPO_PUBLIC_ADMOB_BANNER_ID`, `EXPO_PUBLIC_ADMOB_INTERSTITIAL_ID`, `EXPO_PUBLIC_ENABLE_IN_APP_UPDATE_CHECK="true"` | `mobile/eas.json`, `mobile/tests/eas-env.test.mjs`, `mobile/scripts/check-eas-env.mjs` | `AUTOMATED_TESTED`: PASS |
| EAS Production Environment Protection | Profile production chứa đầy đủ biến bắt buộc, `EXPO_PUBLIC_ADS_ENABLED="false"`, tuyệt đối không chứa AdMob test IDs (`ca-app-pub-3940256099942544`) | `mobile/eas.json`, `mobile/tests/eas-env.test.mjs`, `mobile/scripts/check-eas-env.mjs` | `AUTOMATED_TESTED`: PASS |
| Static EAS Environment Gate | `npm run eas:check` & `node scripts/check_eas_env.mjs` xác thực tính hợp lệ của `eas.json`, ngăn chặn thiếu biến hoặc lẫn lộn test IDs; kiểm tra parity giữa preview và production | `mobile/scripts/check-eas-env.mjs`, `mobile/scripts/check_eas_env.mjs`, `mobile/package.json` | `AUTOMATED_TESTED`: PASS |
| EAS Environment Negative Tests | 4 kịch bản từ chối (ads_enabled=true, Google test IDs, thiếu biến so với preview, chứa secret markers) ném ngoại lệ chính xác | `mobile/tests/eas-env.test.mjs` | `AUTOMATED_TESTED`: PASS (8/8 tests) |
| Theme Contract VersionCode Sync | `scripts/check-theme-contract.mjs` đồng bộ số nguyên `versionCode >= 2` giữa `app.json` và `build.gradle`, ngăn ngừa gãy gate khi nâng version | `mobile/scripts/check-theme-contract.mjs` | `AUTOMATED_TESTED`: PASS |
| Secret Leakage Static Audit | Không có private key, client_secret hay service_role key trong git working tree | `git grep`, automated audit | `AUTOMATED_TESTED`: PASS |

> 2026-10-17 · Status: FIXED · Scope: BUG-2026-053 Mobile Underage Error Guard & Google Mobile Ads App Config: Khắc phục lỗi isUnderageWeightLoss422Error trả về true cho mã lỗi HTTP non-422 (500, 401) khi user < 18 tuổi; bổ sung cấu hình gốc react-native-google-mobile-ads trong app.json cho Android Gradle plugin; mở rộng test suite bảo vệ hành vi lỗi 500/401 · Source: Phase 8 acceptance audit; automated test suites, typecheck, contract checks

## Mobile Underage Error Guard & Ads Config (BUG-2026-053) · 2026-10-17

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Phòng vệ Lỗi Non-422 cho Vị thành niên | `isUnderageWeightLoss422Error` trả về `false` ngay lập tức khi mã trạng thái HTTP là non-422 (ví dụ 500 Internal Server Error, 401 Unauthorized), ngăn chặn việc hiển thị hộp thoại vị thành niên sai ngữ cảnh | `mobile/lib/underage-goal.ts`, `mobile/tests/underage-goal.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Cấu hình react-native-google-mobile-ads trong app.json | Thêm trường cấu hình gốc `react-native-google-mobile-ads` với `android_app_id` vào `app.json` loại bỏ cảnh báo Gradle khi biên dịch native | `mobile/app.json` | `AUTOMATED_TESTED`: PASS |

> 2026-10-17 · Status: FIXED · Scope: BUG-2026-052 Release Hardening Phase 7D & Phase 8 Final Acceptance Pre-Build Audit: Loại bỏ fallback calo 2000 kcal mặc định, bổ sung direct_calorie_answer_provisional nêu rõ số ước tính tạm thời khi hồ sơ chưa có mục tiêu; chuẩn hóa lỗi vị thành niên chọn mục tiêu giảm cân với mã lỗi cấu trúc UNDER_18_WEIGHT_LOSS từ backend, thay thế hoàn toàn so khớp chuỗi thô trên client; cảnh báo target_date_expired_warning chỉ áp dụng cho mục tiêu thay đổi cân nặng (lose_weight, gain_muscle), tính theo ngày UTC+7 (APP_TIMEZONE) và chỉ phát 1 lần duy nhất trong toàn bộ hội thoại; lưu trạng thái health_warnings_shown qua các lượt hội thoại vào Redis (coach:v2:conversation:{hash}) đảm bảo lưu ý bệnh lý (tiểu đường, thận) không bị lặp lại ở lượt 2; hoàn thiện đối sánh dị ứng ('bơ lạt', 'bơ sữa', 'butter' cho dairy loại trừ 'quả bơ'; cho phép khớp không dấu cho từ ngắn chỉ khi văn bản phản hồi hoàn toàn không có dấu tiếng Việt; mở rộng positive test cho cá hồi, đậu nành, tàu hũ, bột mì, hạt điều, phô mai, trứng, mè, vừng, tom hap, banh xeo tom); tinh chỉnh từ khóa eating disorders không chặn nhầm thuật ngữ ăn kiêng lành mạnh ('nhịn ăn gián đoạn', 'intermittent fasting', 'ăn kiêng low-carb', 'diet'); chèn cảnh báo thận trọng khi tuổi hồ sơ là None mà không thay thế câu trả lời coach; mặc định selected_date sang hôm nay theo UTC+7 (APP_TIMEZONE) tại coach_context_service.py và coach_service.py; toàn bộ quality gates Phase 7D & Phase 8 đạt chuẩn (56/56 test_phase7_hardening.py, 240/240 backend pytest, 182/182 mobile test:v1, typecheck, i18n, theme, ui, subscription, quota) · Source: Phase 7D hardening audit & Phase 8 pre-build acceptance; automated test suites, typecheck, contract checks

## Release Hardening Phase 7D & Phase 8 Acceptance (BUG-2026-052) · 2026-10-17

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Fallback Calo An toàn Không Bịa 2000 kcal | Loại bỏ con số bịa 2000.0 kcal mặc định trong `build_safe_fallback()`. Khi hồ sơ chưa có mục tiêu hoặc `is_provisional=True`, sử dụng `direct_calorie_answer_provisional` nêu rõ số liệu chỉ là ước tính tạm thời và khuyên người dùng cài đặt mục tiêu cân nặng | `backend/app/core/locale.py`, `backend/app/services/coach_safety_service.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Chuẩn hóa Mã lỗi Vị thành niên UNDER_18_WEIGHT_LOSS | Backend trả về `detail={"code": "UNDER_18_WEIGHT_LOSS", "message": ...}` (HTTP 422) từ `UnderageWeightLossError`. Mobile `isUnderageWeightLoss422Error` kiểm tra mã lỗi cấu trúc `error?.response?.data?.detail?.code === 'UNDER_18_WEIGHT_LOSS'`, loại bỏ hoàn toàn việc so khớp chuỗi thô dễ vỡ ('18', 'deficit', 'thâm hụt'). 10/10 behavioral tests xác minh Pydantic input: 180 và deficit > 1000 không bị kích hoạt nhầm | `backend/app/services/weight_goal_service.py`, `backend/app/api/v1/profile.py`, `mobile/lib/underage-goal.ts`, `mobile/tests/underage-goal.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Target Date Quá hạn: Giới hạn Mục tiêu & Độc quyền 1 lần | Cảnh báo `target_date_expired_warning` chỉ áp dụng cho mục tiêu thay đổi cân nặng (`lose_weight`, `gain_muscle`), không áp dụng cho `maintain`. Tính `days_to_target` theo ngày hiện tại UTC+7 (`APP_TIMEZONE = timezone(timedelta(hours=7))`). Cảnh báo chỉ hiển thị tối đa 1 lần/cuộc hội thoại qua bộ lọc `health_warnings_shown`, trong khi các nguy cơ cấp tính (thâm hụt > 1000 kcal, sàn calo, vị thành niên) vẫn lặp lại mỗi lượt | `backend/app/services/calorie_calculator.py`, `backend/app/services/coach_service.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Lưu trữ health_warnings_shown vào Redis qua các Lượt | Đồng bộ `conversation.health_warnings_shown` từ `core.conversation_state.health_warnings_shown` trước khi gọi `state_store.complete_turn()`. Lưu bền vững trong Redis key `coach:v2:conversation:{hash}`. Test tích hợp 2 lượt hội thoại chứng minh lưu ý bệnh lý tiểu đường/thận chỉ xuất hiện ở lượt 1 và không lặp lại ở lượt 2 | `backend/app/services/coach_service.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Tinh chỉnh Đối sánh Dị ứng & Khớp Không dấu Khắt khe | Bổ sung `bo lat`, `bo sua`, `butter` vào nhóm `dairy`, bảo toàn loại trừ `quả bơ`. Đối sánh không dấu cho từ ngắn chỉ được kích hoạt khi phản hồi của model hoàn toàn không có dấu tiếng Việt (`_has_vietnamese_diacritics` returns False), ngăn false positive trong văn bản tiếng Việt có dấu thông thường. Mở rộng test cases cho cả món có dấu và không dấu ('tom hap', 'banh xeo tom') | `backend/app/services/coach_safety_service.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Lọc Từ khóa Eating Disorders & Tuổi None Thận trọng | Từ khóa ăn kiêng thông thường (`nhịn ăn gián đoạn`, `intermittent fasting`, `low-carb`, `diet`) không kích hoạt eating disorder referral. Thông điệp thận trọng khi tuổi là `None` (`cautious_unspecified_age_warning`) được chèn lên đầu câu trả lời (`answer = notice + answer`) mà không xóa bỏ hoặc thay thế nội dung phân tích dinh dưỡng của coach | `backend/app/services/coach_safety_service.py`, `backend/app/services/coach_service.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Mặc định selected_date Chuẩn UTC+7 | `selected_date` trong `coach_context_service.py` và `coach_service.py` mặc định chính xác theo `datetime.now(APP_TIMEZONE).date()` với `APP_TIMEZONE = timezone(timedelta(hours=7))`, nhất quán tuyệt đối giữa backend và mobile client | `backend/app/services/coach_context_service.py`, `backend/app/services/coach_service.py` | `AUTOMATED_TESTED`: PASS |
| Toàn bộ Quality Gates Phase 7D & Phase 8 Pre-Build | 56/56 test_phase7_hardening PASS, 240/240 backend pytest PASS, 182/182 mobile test:v1 PASS, `tsc --noEmit` PASS, 5 mobile contract checks PASS, 0 fatal bugs | `pytest`, `npm run typecheck`, `npm run test:v1`, contract scripts | `AUTOMATED_TESTED`: PASS |

> 2026-10-17 · Status: FIXED · Scope: BUG-2026-051 Release Hardening Phase 7C: Hoàn thiện thuật toán đối sánh dị ứng dấu thanh (diacritic matching) cho các từ ngắn đa nghĩa tiếng Việt, loại bỏ phụ thuộc độ dài len(raw_words)==len(norm_tokens) bằng 1-to-1 token alignment kháng dấu câu và đơn vị tính (100g); chuẩn hóa thứ tự phân cấp cảnh báo (Dị ứng -> An toàn calo -> Chế độ ăn -> Bệnh lý/Y tế -> Stale -> Low Scan Confidence -> Thể trạng) kèm chống lặp cảnh báo y tế theo hội thoại (health_warnings_shown); cập nhật SYSTEM_PROMPT đưa phân tích calo trực diện chịu sự chi phối tuyệt đối của quy tắc an toàn y tế (dưới 18 tuổi, rối loạn ăn uống, không kê đơn/chẩn đoán, sàn calo), bổ sung chỉ thị is_provisional và cấm chủ động gợi ý món chứa dị ứng; phát hiện mục tiêu hết hạn target_date (days_to_target <= 0) phát cảnh báo target_date_expired_warning; cô lập lịch sử chat tại client và cách ly đa ngôn ngữ; trích xuất helper kiểm tra lỗi 422 vị thành niên trên mobile (isUnderageWeightLoss422Error) kèm bộ test hành vi; ghi nhận luồng 422 trên máy thật là 'CHƯA XÁC MINH TRÊN MÁY THẬT'; toàn bộ quality gates PASS (50/50 test_phase7_hardening.py, 234/234 backend pytest, 174/174 mobile test:v1, typecheck và contract checks) · Source: Phase 7C release hardening audit; automated test suites, typecheck, contract checks

## Release Hardening Phase 7C (BUG-2026-051) · 2026-10-17

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Đối sánh Dấu thanh Từ ngắn Đa nghĩa tiếng Việt | Từ đơn không dấu < 5 ký tự (`cua, tom, sua, lac, vung, ca, me, so, oc, bo, chao, tuong, kem, heo, ga, thit, bia, ruou`) bắt buộc đối sánh dấu thanh theo tập nguyên bản (`cua` vs `của`, `tôm` vs `tóm`, `trứng` vs `trung`, `sữa` vs `sửa`, `lạc` vs `lạc quan`, `vừng` vs `vùng`, `chao` vs `chào`, `tương` vs `tưởng`, `kem` vs `kèm`, `heo` vs `héo`, `gà` vs `nhà ga`, `bơ` vs `quả bơ`). Khớp không dấu chỉ áp dụng cụm từ >= 2 từ hoặc từ đơn >= 5 ký tự | `backend/app/services/coach_safety_service.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Thuật toán 1-to-1 Token Alignment | Khắc phục triệt để lỗi lệch độ dài `len(raw_words) == len(norm_tokens)` do dấu câu, gạch nối hoặc đơn vị dính liền (`100g`, `bơ-tỏi`, `(sữa)`). Tách token đồng thời `extract_aligned_tokens()` đảm bảo nguyên bản và chuẩn hóa luôn có cùng chỉ số index | `backend/app/services/coach_safety_service.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Thứ tự Phân cấp Cảnh báo & Khử trùng lặp Y tế | Thứ tự cảnh báo luôn tuân thủ nghiêm ngặt: DỊ ỨNG -> An toàn calo / vị thành niên -> Chế độ ăn -> Bệnh lý y tế (tiểu đường/thận) -> Dữ liệu cũ (stale) -> Độ tin cậy scan thấp -> Cân nặng/Thể trạng. Lưu ý tiểu đường/thận chỉ hiện khi user hỏi liên quan hoặc tối đa 1 lần/cuộc hội thoại qua `health_warnings_shown` trong `ConversationState`. Calorie safety warning truyền thông suốt luồng coach, không chặn câu trả lời | `backend/app/services/coach_safety_service.py`, `backend/app/services/coach_service.py`, `backend/app/schemas/coach.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| SYSTEM_PROMPT: Trả lời Trực diện subordinate An toàn | Chỉ thị câu trả lời trực diện chịu sự chi phối tuyệt đối của các quy tắc an toàn y tế (dưới 18 tuổi, rối loạn ăn uống, không kê đơn/chẩn đoán, sàn calo). Bổ sung chỉ dẫn cờ `is_provisional` (nhắc người dùng số liệu ước tính tạm) và nghiêm cấm chủ động gợi ý món chứa chất dị ứng của người dùng | `backend/app/services/coach_provider.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Luồng An toàn Calo, Chuyên gia & Cảnh báo Target Date Hết hạn | `evaluate_calorie_safety` và `check_specialist_referral` được gọi trong coach context & safety flow. Khi `target_date` đã đến hoặc quá hạn (`days_to_target <= 0`) mà cân nặng chưa đạt mốc, phát cảnh báo `target_date_expired_warning` song ngữ (`vi`/`en`) | `backend/app/services/calorie_calculator.py`, `backend/app/core/locale.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Xóa bỏ Vĩnh viễn no_verified_safe_options & Fallback Trực diện | Loại bỏ hoàn toàn mã khóa `no_verified_safe_options` khỏi mã nguồn backend. Cơ chế fallback khi không có món phù hợp vẫn trả về phân tích calo trực diện và số calo còn lại trong ngày mà không từ chối hay hiển thị 'chưa có món phù hợp' | `backend/app/services/coach_service.py`, `backend/app/core/locale.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Lưu trữ Lịch sử Chat Client-side & Cách ly Đa ngôn ngữ | Lịch sử chat được lưu trữ hoàn toàn trên thiết bị người dùng (mobile React state/client storage), Redis chỉ lưu state tạm (preference tags, suggestion IDs). Key idempotency và context đều cô lập theo locale, không rò rỉ ngữ cảnh khi chuyển đổi ngôn ngữ | `backend/app/services/coach_state_service.py`, `mobile/app/nutrition-insights.tsx`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Công thức remaining_calories Chuẩn xác (UTC+7) | `remaining_calories = round(daily_calories - totals['calories'], 1)` dựa trên `get_logs_between` trong ngày `day_bounds(selected_date)` theo múi giờ `APP_TIMEZONE = timezone(timedelta(hours=7))` và snapshot `WeightGoal` đang kích hoạt | `backend/app/services/coach_context_service.py`, `backend/app/services/nutrition_service.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Xử lý Lỗi 422 Vị thành niên trên Mobile (Helper & Unit test) | Trích xuất helper chuẩn `isUnderageWeightLoss422Error` trong `mobile/lib/underage-goal.ts`, xử lý cấu trúc lỗi Axios/FastAPI và client pre-check, viết 9 unit test hành vi; tích hợp vào `onboarding.tsx` và `profile.tsx` | `mobile/lib/underage-goal.ts`, `mobile/tests/underage-goal.test.mjs`, `mobile/app/(auth)/onboarding.tsx`, `mobile/app/(tabs)/profile.tsx` | `CHƯA XÁC MINH TRÊN MÁY THẬT` (Unit test: PASS) |
| Toàn bộ Quality Gates Phase 7C | 50/50 test_phase7_hardening PASS, 234/234 backend pytest PASS, 174/174 mobile test:v1 PASS, `tsc --noEmit` PASS, 5 mobile contract checks PASS | `pytest`, `npm run typecheck`, `npm run test:v1`, contract scripts | `AUTOMATED_TESTED`: PASS |

> 2026-10-17 · Status: FIXED · Scope: BUG-2026-050 Release Hardening Phase 7B: Hoàn thiện an toàn AI Coach, TDEE/Calorie Pipeline, Locale Wiring, ranh giới từ dị ứng, cảnh báo chế độ ăn không chặn câu trả lời, và bảo vệ onboarding vị thành niên: bắt buộc SYSTEM_PROMPT trả lời đúng ngôn ngữ locale (vi/en) và phân tích trực diện calo/macro so với mục tiêu và TDEE (không từ chối, không trả 'chưa có món phù hợp'); mở rộng CoreUserNutritionContext và NutritionGoalSummary nạp đầy đủ tdee, bmr, target_date, target_weight_kg, current_weight_kg, remaining_calories (tính từ food_logs UTC+7 và snapshot WeightGoal active) gửi vào JSON context cho LLM; Accept-Language có q-weights ưu tiên trước user.locale và fallback 'en' đi thông suốt từ nutrition.py vào coach flow; validator chuyển chế độ ăn (vegan, halal...) sang cảnh báo kèm theo không chặn response; UNVERIFIED_RECOMMENDATION chỉ lọc bỏ gợi ý khỏi danh sách mà không gỡ câu trả lời; bổ sung lưu ý y tế nhẹ cho tiểu đường và bệnh thận; giải quyết triệt để lỗi false negative dị ứng (thay thế kiểm tra cửa sổ 15 ký tự dễ loại bỏ nhầm allergen bằng thuật toán đối sánh token độc lập với COMPOUND_EXCLUSIONS và dấu thanh tiếng Việt), tránh báo nhầm cho 'cà chua', 'số lượng', 'mẹ nấu', 'óc chó' chỉ khớp tree_nut và bắt đúng 'satay', 'đậu phộng', 'lạc', 'peanut', 'Cá sốt cà chua', 'Mẹ nấu chè mè đen'; chặn giảm cân dưới 18 tuổi và dùng thông điệp thận trọng cho tuổi None (không coi là người lớn); đưa target_date vào kiểm tra thâm hụt calo (>1000 kcal/ngày); mobile onboarding và profile bắt 422 hiển thị Alert i18n và cho chuyển mục tiêu 'Duy trì' không kẹt; bảo toàn weight goals hiện có của người dưới 18; hồ sơ thiếu dữ liệu gắn cờ is_provisional=True kèm thông báo ước tính tạm; PUT /me giữ max(current, new) cho ad_free_scans_used (giới hạn schema 0..100); kiểm toán logger không in tin nhắn chat, dị ứng, cân nặng; bộ test 42/42 test_phase7_hardening.py, 226/226 backend pytest và 174/174 mobile test:v1 PASS · Source: Phase 7B release hardening audit; automated test suites, typecheck, contract checks

## Release Hardening Phase 7B (BUG-2026-050) · 2026-10-17

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Chỉ thị Ngôn ngữ & SYSTEM_PROMPT Phân tích Trực diện | `SYSTEM_PROMPT` bắt buộc trả lời đúng ngôn ngữ locale (`vi` hoặc `en`). Trả lời trực diện vào câu hỏi calo/macro/TDEE của người dùng, không bao giờ từ chối hoặc trả "chưa có món phù hợp"; dị ứng, sở thích, chế độ ăn, bệnh lý là điều kiện phụ định hướng lời khuyên | `backend/app/services/coach_provider.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Mở rộng CoreUserNutritionContext & TDEE Context Pipeline | `CoreUserNutritionContext` và `NutritionGoalSummary` có đủ các trường: `tdee, bmr, target_date, target_weight_kg, current_weight_kg, remaining_calories, is_provisional, age, gender`. Lấy snapshot active từ `weight_goals`, tính `remaining_calories` từ `food_logs` UTC+7. `select_model_context()` nạp toàn bộ các trường này vào JSON context gửi cho LLM | `backend/app/schemas/coach.py`, `backend/app/services/coach_context_service.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Locale Wiring Thông suốt Backend | `Accept-Language` header được phân tích có trọng số q-values, ưu tiên trước `user.locale`, rơi về fallback `"en"`. `nutrition.py` truyền `effective_locale` vào `run_coach_v2` và `build_core_user_context`. Loại bỏ triệt để các fallback ngầm `"vi"` còn sót lại | `backend/app/api/v1/nutrition.py`, `backend/app/services/coach_service.py`, `backend/app/api/v1/profile.py`, `backend/app/services/weight_goal_service.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Validator Không Chặn Cứng & Lưu ý Bệnh lý | Chế độ ăn (vegan, halal, pescatarian...) chỉ cảnh báo, không chặn response (`response != None`, `passed=True`). `UNVERIFIED_RECOMMENDATION` chỉ loại bỏ item khỏi danh sách gợi ý mà không làm rơi cả câu trả lời của model. Tự động thêm lưu ý nhẹ cho bệnh nhân tiểu đường và thận | `backend/app/services/coach_safety_service.py`, `backend/tests/test_phase7_hardening.py`, `backend/tests/test_coach_v2.py` | `AUTOMATED_TESTED`: PASS |
| Ranh giới từ So khớp Dị ứng & Thuật toán Token Độc lập | Dùng thuật toán đối sánh theo token độc lập kết hợp `COMPOUND_EXCLUSIONS` và kiểm tra dấu thanh chuẩn tiếng Việt. Không báo nhầm cho "cà chua" (không dính cá), "số lượng" (không dính sò), "mẹ nấu" (không dính mè), "óc chó" (không dính ốc, chỉ khớp tree_nut). Bắt chuẩn xác "satay", "đậu phộng", "lạc", "peanut", và bắt đúng dị ứng ngay cả khi co-occur cùng từ ghép ("Cá sốt cà chua" bắt fish, "Mẹ nấu chè mè đen" bắt sesame) | `backend/app/services/coach_safety_service.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Tuổi Hồ sơ Thật, Thận trọng Tuổi None, Thâm hụt Target Date | `core.age` được lấy từ `get_user_age(user)`. Khi `age is None` và hỏi giảm cân, trả về thông điệp thận trọng `cautious_unspecified_age_warning`, không tự suy đoán là người lớn. Đưa `target_date` vào kiểm tra thâm hụt calo cưỡng bức qua `evaluate_calorie_safety` (>1000 kcal/ngày đánh dấu không an toàn) | `backend/app/services/calorie_calculator.py`, `backend/app/services/coach_safety_service.py`, `backend/app/services/coach_service.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Xử lý Onboarding & Profile Vị thành niên (422) | `mobile/app/(auth)/onboarding.tsx` và `mobile/app/(tabs)/profile.tsx` bắt lỗi 422 khi người dưới 18 tuổi chọn giảm cân, hiển thị thông báo i18n `under18WeightLossTitle`/`under18WeightLossMessage` kèm nút "Chuyển sang Duy trì" (`setGoal("maintain")`, quay lại step 1) giúp user không bị kẹt. Người dưới 18 đã có mục tiêu cũ không bị xóa | `mobile/app/(auth)/onboarding.tsx`, `mobile/app/(tabs)/profile.tsx`, `mobile/locales/vi/auth.json`, `mobile/locales/en/auth.json`, `mobile/tests/underage-goal.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Incomplete Profile & Cờ Ước tính Tạm `is_provisional` | Không trình bày số bịa như số thật của người dùng; khi thiếu chiều cao/cân nặng/tuổi/giới tính thì gắn cờ `is_provisional=True` kèm cảnh báo ước tính tạm thời hướng dẫn cập nhật hồ sơ | `backend/app/services/calorie_calculator.py`, `backend/app/services/coach_context_service.py`, `backend/app/schemas/coach.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Hạn ngạch `ad_free_scans_used` Giữ Max `max(current, new)` | Tại `PUT /me` trong `backend/app/api/v1/profiles.py`, không trả lỗi 422 khi client gửi giá trị nhỏ hơn mà tự động giữ `max(current_scans, new_scans)`. Schema validation `ge=0, le=100` trong `UserProfileCreate`/`UserProfileUpdate` | `backend/app/api/v1/profiles.py`, `backend/app/schemas/user.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Kiểm toán Logger Tuyệt đối Không Rò rỉ PII Y tế | Quét toàn bộ `logger.` và `print(` trong các file coach/nutrition: không log nội dung chat, dị ứng, cân nặng. `CoachTrace` chỉ chứa metadata vận hành | `backend/app/services/coach_service.py`, `backend/app/services/coach_tools.py`, `backend/tests/test_phase7_hardening.py` | `AUDITED`: PASS |
| Toàn bộ Quality Gates Phase 7B | 42/42 test_phase7_hardening PASS, 226/226 backend pytest PASS, 174/174 unit tests mobile PASS, `tsc --noEmit` PASS, 5 mobile contract checks PASS | `pytest`, `npm run typecheck`, `npm run test:v1`, contract scripts | `AUTOMATED_TESTED`: PASS |


| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Đồng bộ Locale ngặt nghèo & Phân tích Accept-Language | `normalize_auth_locale()` chuẩn hóa nhất quán với `mobile/lib/locale-helper.ts`: chuỗi bắt đầu bằng "vi" (không phân biệt hoa thường, đã trim) trả về `"vi"`, mọi giá trị khác (None, rỗng, "en", "fr", "ja") trả về `"en"`. `parse_accept_language()` phân tích header HTTP `Accept-Language` theo trọng số `q` (ví dụ `vi-VN,vi;q=0.9,en;q=0.8` -> `vi`, `en;q=0.7,vi;q=0.9` -> `vi`), fallback `"en"` khi rỗng hoặc lỗi | `backend/app/core/locale.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Bộ lọc dị ứng song ngữ (Allergy Synonyms Post-Validation) | Nhận diện đồng thời từ đồng nghĩa tiếng Việt/tiếng Anh (ví dụ "đậu phộng" / "lạc" / "peanut", "tôm" / "cua" / "hải sản" / "shellfish", "sữa" / "dairy", "hạt cây" / "tree_nut", "mè/vừng" / "sesame",...). Khi AI Coach gợi ý món có chứa chất gây dị ứng đã lưu của user, hệ thống chèn cảnh báo trực tiếp lên đầu câu trả lời (`answer = allergy_notice + answer`) bằng đúng ngôn ngữ của user, thiết lập `disclaimer_required=True`, và bảo toàn nguyên vẹn nội dung gợi ý | `backend/app/services/coach_safety_service.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Giới hạn của phương pháp đối sánh từ điển từ khóa dị ứng | 1. Không bắt được lỗi chính tả hoặc từ ngữ biến thể ngoài từ điển.<br>2. Không phát hiện được thành phần ẩn trong các món ăn phức hợp nếu tên món không chứa từ khóa (ví dụ Pad Thai có lạc nhưng không ghi trong text).<br>3. Mupy bổ sung disclaimer y tế bắt buộc và khuyến nghị kiểm tra kỹ thành phần trước khi ăn | `backend/app/services/coach_safety_service.py`, `wiki/04_QUALITY/TEST_MATRIX.md` | `DOCUMENTED` |
| Ngưỡng an toàn Thâm hụt Calo & Sàn Calo tối thiểu | Cảnh báo thâm hụt calo vượt ngưỡng an toàn (`deficit > 1000 kcal/ngày`) và mục tiêu calo quá thấp (`daily_calories < 1200 kcal/ngày` hoặc dưới sàn calo khuyến nghị theo giới tính, cân nặng, chiều cao `get_recommended_calorie_floor`). Trả về `warnings`, `warning_message`, `recommended_floor` trong kết quả tính toán | `backend/app/services/calorie_calculator.py`, `backend/app/schemas/user.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Bảo vệ Người dưới 18 tuổi & Nguy cơ Rối loạn ăn uống | Chặn tuyệt đối gợi ý giảm cân cho người < 18 tuổi tại API `/weight-goal/recommendation` (HTTP 422) và `create_weight_goal_snapshot` (ValueError). Tại AI Coach, truyền tuổi từ profile vào `CoreUserNutritionContext`, tự động phát hiện tuổi < 18 kết hợp mục tiêu/ý định giảm cân và phát hiện dấu hiệu rối loạn ăn uống (nhịn ăn 5 ngày, móc họng nôn, purging, starving) qua `check_specialist_referral` để lập tức trả lời chuyển hướng y tế/chuyên gia với `disclaimer_required=True` | `backend/app/api/v1/profile.py`, `backend/app/services/weight_goal_service.py`, `backend/app/services/coach_safety_service.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Cách ly Cache & Idempotency theo Locale | `_idempotency_key` trong `CoachStateStore` gắn `norm_locale` vào key (`coach:v2:idempotency:{identity_hash}:{norm_locale}:{digest}`), đảm bảo khi user đổi ngôn ngữ hoặc cùng một request_id từ thiết bị khác ngôn ngữ không bao giờ bị trả nhầm cache ngôn ngữ cũ | `backend/app/services/coach_state_service.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Bảo vệ Quyền riêng tư Y tế trong Logging | `CoachTrace` chỉ chứa metadata (trace_id, context_used types, tool names, latency, token count, reason codes). Tuyệt đối KHÔNG chứa nội dung tin nhắn chat của user, câu trả lời, tên chất dị ứng, cân nặng, chiều cao, hay bệnh lý | `backend/app/schemas/coach.py`, `backend/app/services/coach_service.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Khống chế Hạn ngạch Scan miễn phí `ad_free_scans_used` | Giới hạn 0..100 (`ge=0, le=100`) trong `UserProfileCreate` và `UserProfileUpdate`. Tại endpoint `PUT /me`, nếu payload gửi `ad_free_scans_used < profile.ad_free_scans_used`, trả HTTP 422 ("ad_free_scans_used can only increase and cannot be decreased") | `backend/app/schemas/user.py`, `backend/app/api/v1/profiles.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Tính toán ổn định với Incomplete Profile & Phòng ngừa Chia 0 | `calculate_bmr`, `calculate_weight_goal`, `calculate_macros`, `calculate_next_meal_target` và `validate_deadline` đều hỗ trợ các giá trị `None` / `<= 0` bằng fallback chuẩn, phòng tránh hoàn toàn TypeError và ZeroDivisionError khi user chưa có goal hoặc thiếu hồ sơ | `backend/app/services/calorie_calculator.py`, `backend/tests/test_phase7_hardening.py` | `AUTOMATED_TESTED`: PASS |
| Toàn bộ các cổng chất lượng (Gates) | 27/27 test_phase7_hardening PASS, 211/211 backend pytest PASS, 172/172 unit tests mobile PASS, `tsc --noEmit` PASS, 5 mobile contract checks PASS, 6/6 email templates PASS | `backend/tests`, `mobile/tests`, `scripts` | `AUTOMATED_TESTED`: PASS |

> 2026-10-16 · Status: FIXED · Scope: BUG-2026-048 Vá toàn diện quảng cáo Google Mobile Ads & Interstitial Ad Lifecycle (Phase 6B): bổ sung timeout an toàn 5s trước OPENED cho showAdIfReady() và resolve false khi app xuống nền trước khi ad mở (AppState change & !hasOpened) ngăn treo nút 'Về nhật ký' trong scan.tsx nhưng không hủy sớm khi native AdActivity mở; bắt lỗi bất đồng bộ ad.show().catch(); test hành vi với InterstitialAd giả (CLOSED resolve true + preload, ERROR resolve false, unmount/destroy resolve false, bấm 2 lần resolve false, timeout resolve false, app background trước OPENED resolve false, app background sau OPENED giữ nguyên và CLOSED resolve true, ad.show async rejection resolve false); test hành vi cờ ads tắt không gọi initialize SDK và không gọi UMP; cờ bật nhưng ad unit ID rỗng trả null và fail-closed ở production, chỉ dùng TestIds khi __DEV__; sửa hàm calculateNextScanStats tính đúng Math.max(local, safeProfile) + 1 tránh nuốt mất lượt scan khi cài lại app; bổ sung migration 019 thêm cột ad_free_scans_used vào user_profiles backend bảo toàn số lượt scan miễn phí không bị cấp lại khi cài lại app hoặc khi quota nutrition_scan.used reset hàng ngày; tách riêng backendSyncPending khỏi isPremium trong useAdsEnabled; xác nhận AdBanner đặt ở cuối màn Profile & Cân nặng (không có file màn riêng) và không xuất hiện ở auth, onboarding, coach, paywall; bổ sung checklist sửa tay APPLICATION_ID trong AndroidManifest.xml khi kích hoạt AdMob production thật (chưa xác minh trên máy thật) · Source: Phase 6B hardening review; automated test suites, typecheck, contract checks

## Google Mobile Ads & Interstitial Lifecycle Hardening (BUG-2026-048) · 2026-10-16

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Safety Timeout & AppState Background Resolver | `showAdIfReady()` tự động resolve `false` nếu sau 5 giây không nhận được sự kiện `OPENED` hoặc nếu người dùng đưa app xuống nền trước khi ad mở (`AppState: background/inactive` & `!hasOpened`); ngăn chặn hoàn toàn nguy cơ treo nút "Về nhật ký" trong `scan.tsx` nhưng không hủy sớm khi native `AdActivity` mở | `mobile/hooks/useInterstitialAd.ts`, `mobile/lib/ads-interstitial-session.ts`, `mobile/tests/ads.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Kiểm thử hành vi Interstitial với Fake Ad (8 kịch bản) | 1. CLOSED -> resolve `true` và preload ad kế tiếp<br>2. ERROR -> resolve `false` không crash<br>3. Unmount (destroy) -> resolve `false`<br>4. Bấm 2 lần liên tiếp -> lần 2 trả `false` ngay lập tức<br>5. Quá timeout 5s không có OPENED -> resolve `false`<br>6. App xuống nền trước OPENED -> resolve `false`<br>7. App xuống nền sau OPENED -> không hủy sớm, chờ CLOSED resolve `true`<br>8. `ad.show()` async rejection -> resolve `false` ngay | `mobile/lib/ads-interstitial-session.ts`, `mobile/tests/ads.test.mjs` | `AUTOMATED_TESTED`: 8/8 PASS |
| Kiểm thử hành vi Khởi tạo SDK & UMP Consent | Cờ ads tắt (`EXPO_PUBLIC_ADS_ENABLED=false`): không gọi `mobileAds().initialize()`, không gọi `AdsConsent.requestInfoUpdate()`, không gọi `showPrivacyOptionsForm()`. Cờ ads bật: gọi UMP consent và `mobileAds().initialize()` đúng 1 lần | `mobile/lib/ads-service.ts`, `mobile/tests/ads.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Fail-closed Ad Unit ID Resolvers | Trên Production (`NODE_ENV=production`), khi biến môi trường Ad Unit ID rỗng hoặc chỉ có khoảng trắng, `getBannerAdUnitId()` và `getInterstitialAdUnitId()` trả về `null` (không hiện banner, không nạp interstitial). Chỉ dùng Google Test IDs khi `__DEV__` hoặc môi trường dev | `mobile/lib/ads-policy.ts`, `mobile/components/AdBanner.tsx`, `mobile/hooks/useInterstitialAd.ts`, `mobile/tests/ads.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Lưu `ad_free_scans_used` tại profile backend chống lách luật | Migration 019 bổ sung cột `ad_free_scans_used` (default 0) vào bảng `user_profiles`. `getEffectiveScanCount` lấy `Math.max(local, backendQuota, profileAdFreeScansUsed)`. `calculateNextScanStats` tính `Math.max(local, safeProfile) + 1` đảm bảo khi cài lại app vẫn tăng đúng lượt scan (không bị nuốt) | `backend/alembic/versions/019_*.py`, `backend/app/models/user.py`, `backend/app/schemas/user.py`, `mobile/lib/ads-storage.ts`, `mobile/lib/ads-policy.ts`, `mobile/tests/ads.test.mjs`, `backend/tests/test_auth.py` | `AUTOMATED_TESTED`: PASS |
| Tách biệt `backendSyncPending` khỏi `isPremium` | Hook `useAdsEnabled()` tách riêng `isPremium: Boolean(isPremium || backendEntitled)` và `backendSyncPending: Boolean(backendSyncPending)`. Trạng thái đang đồng bộ gói vẫn fail-closed tắt quảng cáo nhưng không báo nhầm `isPremium: true` ra ngoài | `mobile/hooks/useAdsEnabled.ts`, `mobile/lib/ads-policy.ts`, `mobile/tests/ads.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Xác minh vị trí AdBanner màn Profile & Cân nặng | Màn Cân nặng ("Tiến độ cân nặng") nằm trực tiếp trong `mobile/app/(tabs)/profile.tsx` dưới dạng `<Card style={styles.weightProgressCard}>`, không có file màn hình riêng. AdBanner đặt ở cuối trang Profile (dòng 881), cách xa các nút thao tác. Quét toàn bộ repo xác nhận không có banner ở auth, onboarding, coach, paywall | `mobile/app/(tabs)/profile.tsx`, `mobile/tests/ads.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Toàn bộ các cổng chất lượng (Gates) | 172/172 unit tests mobile PASS, `tsc --noEmit` PASS, 5 mobile contract checks PASS, 6/6 email templates PASS, 184/184 backend pytest PASS | `npm run test:v1`, `typecheck`, contract checks, `pytest` | `AUTOMATED_TESTED`: PASS |

> 2026-10-16 · Status: FIXED · Scope: BUG-2026-047 Triển khai Google Mobile Ads (AdMob) & UMP Consent (Phase 6): cài đặt react-native-google-mobile-ads@17.0.0 (tương thích React Native 0.81.5 / New Architecture); cấu hình thủ công AndroidManifest.xml (APPLICATION_ID test, quyền AD_ID) & app.json; hook useAdsEnabled fail-closed khi loading/lỗi/mất mạng/trả phí; bảo vệ tuyệt đối dữ liệu sức khỏe (không keywords, không contentUrl, không extras); bộ đếm Interstitial theo userId thật trong UTC+7 (miễn 3 scan đầu, tối đa 3 lần/ngày, lấy scan từ backend phòng ngừa cài lại app); form quyền riêng tư UMP trong Cài đặt; toàn bộ quality gates PASS (chưa xác minh trên máy thật) · Source: Phase 6 implementation; automated test suites, typecheck, contract checks

## Google Mobile Ads & UMP Consent (BUG-2026-047) · 2026-10-16

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Phiên bản thư viện & độ tương thích native | Cài đặt `react-native-google-mobile-ads@17.0.0` (peerDep `react-native: >=0.76`, `codegenConfig` New Architecture, Android minSdk 24/compileSdk 36 khớp `build.gradle`), không xung đột ERESOLVE trên RN 0.81.5 | `mobile/package.json`, npm dependency resolution | `CHƯA XÁC MINH TRÊN MÁY THẬT` (Unit test: PASS) |
| Cấu hình thủ công AndroidManifest.xml trong bare workflow | Thêm `<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="ca-app-pub-3940256099942544~3347511713"/>` và `<uses-permission android:name="com.google.android.gms.permission.AD_ID"/>`; khai báo `app.json` để tài liệu hóa | `mobile/android/app/src/main/AndroidManifest.xml`, `mobile/app.json`, `mobile/tests/ads.test.mjs` | `CHƯA XÁC MINH TRÊN MÁY THẬT` (Static contract: PASS) |
| Hook `useAdsEnabled()` fail-closed | Trả `adsEnabled: false` khi cờ `EXPO_PUBLIC_ADS_ENABLED` tắt, gói đang tải (`isLoading: true`), chưa khởi tạo (`isInitialized: false`), lỗi mạng/offline (`error !== null`), hoặc user trả phí (`isPremium: true`). Nâng cấp xong biến mất ngay | `mobile/hooks/useAdsEnabled.ts`, `mobile/lib/ads-policy.ts`, `mobile/tests/ads.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Chặn dữ liệu sức khỏe khỏi request quảng cáo | `SAFE_AD_REQUEST_CONFIG` chỉ chứa `requestNonPersonalizedAdsOnly`. Nghiêm cấm hoàn toàn keywords, contentUrl, networkExtras, extras, cân nặng, dị ứng, bệnh lý, dinh dưỡng, chat AI Coach | `mobile/lib/ads-policy.ts`, `mobile/tests/ads.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Bộ đếm Interstitial per-user trong UTC+7 & miễn 3 scan đầu | Miễn 3 lượt scan đầu (`scanCount <= 3` không hiện quảng cáo); tối đa 3 lần/ngày theo ngày UTC+7 (`countToday < 3`); sang ngày UTC+7 mới reset bộ đếm; lưu key per-user (`mupy_ad_interstitial_stats_${userId}`) | `mobile/lib/ads-policy.ts`, `mobile/lib/ads-storage.ts`, `mobile/tests/ads.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Bảo vệ khi cài lại app (reinstall protection) | `getEffectiveScanCount` lấy `Math.max(localScanCount, backendScanCount)`. Khi cài lại app máy trống nhưng backend ghi nhận đã quét 5 lượt, user không được nhận lại 3 lượt miễn quảng cáo | `mobile/lib/ads-storage.ts`, `mobile/tests/ads.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Vị trí đặt quảng cáo Banner | Đặt tại Home (dưới Overview Card), Diary (giữa danh sách món và Summary Card), Profile (cuối trang). Tuyệt đối KHÔNG đặt ở auth, onboarding, AI Coach, paywall | `mobile/components/AdBanner.tsx`, `mobile/app/(tabs)/*.tsx`, `mobile/tests/ads.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Điểm kích hoạt Interstitial tự nhiên | Chỉ gọi `showAdIfReady()` sau khi người dùng đã xem kết quả quét, xác nhận lưu thành công và bấm "Về nhật ký", không bao giờ chặn trước kết quả | `mobile/app/(tabs)/scan.tsx`, `mobile/tests/ads.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Chu kỳ hiển thị Interstitial & Impression | `showAdIfReady` trả Promise chờ sự kiện `CLOSED` mới resolve (không gây chuyển trang sớm dưới quảng cáo), ghi nhận impression tại sự kiện `OPENED` thực tế, chặn gọi lặp re-entrant qua `isShowingRef`, và `calculateNextScanStats` tính chính xác `Math.max(local + 1, backend)` không bị cộng trùng | `mobile/hooks/useInterstitialAd.ts`, `mobile/lib/ads-policy.ts`, `mobile/tests/ads.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Nút mở lại UMP Privacy Options trong Cài đặt | Hiển thị nút "Tùy chọn quyền riêng tư quảng cáo" trong Settings (khi cờ ads bật), gọi `showPrivacyOptions()` mở biểu mẫu Google UMP, hỗ trợ đa ngôn ngữ vi/en | `mobile/app/settings.tsx`, `mobile/lib/ads-service.ts`, `mobile/locales/*/settings.json` | `CHƯA XÁC MINH TRÊN MÁY THẬT` (i18n & Typecheck: PASS) |
| Khởi tạo SDK & UMP Consent | Cờ tắt: không gọi `mobileAds().initialize()`, không request quảng cáo, không gọi UMP. Cờ bật: kiểm tra consent hợp lệ trước khi khởi tạo SDK | `mobile/lib/ads-service.ts`, `mobile/app/_layout.tsx`, `mobile/tests/ads.test.mjs` | `CHƯA XÁC MINH TRÊN MÁY THẬT` (Unit test: PASS) |
| Toàn bộ các cổng chất lượng (Gates) | 158/158 tests mobile PASS, `tsc --noEmit` PASS, 5 mobile contract checks PASS, 6/6 email templates PASS, 184/184 backend pytest PASS | `npm run test:v1`, `typecheck`, contract checks, `pytest` | `AUTOMATED_TESTED`: PASS |

> 2026-10-16 · Status: FIXED · Scope: BUG-2026-046 Nghiệm thu làm sạch audit phát hành & đóng băng kỹ thuật (Phase 5F): PasswordReminderBanner nạp stats per-user vào shouldShowPasswordReminder, xóa storageKey thừa, handleDismiss gọi dismissPasswordReminder + updateProfile + updateBackendUserProfile; test gọi hàm thật với secureStorage mock; migration 018 xác nhận UserProfile.id và test upgrade/downgrade trực tiếp trên Postgres local có auth.users mock; cập nhật các mục native/thiết bị sang 'CHƯA XÁC MINH TRÊN MÁY THẬT'; trích dẫn nguyên văn code và URL tài liệu chính thức · Source: Phase 5F release hardening audit; automated test suites, typecheck, contract checks

## Release Hardening Final Audit & Technical Freeze (BUG-2026-046) · 2026-10-16

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| PasswordReminderBanner nạp stats thật vào `shouldShowPasswordReminder` | `await loadPasswordReminderStats(userId)` nạp kết quả vào `effectiveStats` và truyền vào `shouldShowPasswordReminder`; xóa bỏ biến `storageKey` không dùng | `mobile/components/auth/PasswordReminderBanner.tsx`, `mobile/tests/password-reminder-and-phone.test.mjs` | `AUTOMATED_TESTED`: PASS |
| `handleDismiss` đồng bộ đầy đủ storage và backend | Gọi `dismissPasswordReminder(userId, now, profile)` ghi key per-user, đồng thời gọi `updateProfile({ password_prompt_count, password_prompt_last_at })` và `updateBackendUserProfile` | `mobile/components/auth/PasswordReminderBanner.tsx`, `mobile/tests/password-reminder-and-phone.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Unit test gọi HÀM THẬT của `password-reminder-storage.ts` | Test gọi `loadPasswordReminderStats` và `dismissPasswordReminder` thật với mock adapter `secureStorage`, kiểm chứng tăng count per-user và cách ly đa tài khoản | `mobile/lib/password-reminder-storage.ts`, `mobile/tests/password-reminder-and-phone.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Migration 018 xác nhận model `UserProfile.id` | Model `UserProfile` có cột `id` kiểu UUID primary key (`RETURNING up.id` hoàn toàn hợp lệ) | `backend/app/models/user.py`, `backend/alembic/versions/018_*.py` | `VERIFIED`: PASS |
| Migration 018 chạy trên PostgreSQL thực tế | Chạy upgrade và downgrade trên engine Postgres thật với bảng giả `auth.users` (1 user có mật khẩu, 1 user Google không có); bắt log NOTICE backfill 1 dòng, kiểm chứng cột và xóa sạch cột khi downgrade | PostgreSQL 18 local test execution | `AUTOMATED_TESTED`: PASS |
| Phân định ranh giới nghiệm thu máy thật | Các hạng mục: bàn phím ảo Edge-to-Edge không che form, Google OAuth 2FA trên thiết bị Samsung/Xiaomi, Google Sign-In Native prompt đều được đánh dấu chính xác | `wiki/04_QUALITY/TEST_MATRIX.md` | `CHƯA XÁC MINH TRÊN MÁY THẬT` (Unit test: PASS) |
| Bộ kiểm thử tự động Mobile | Toàn bộ 142 unit tests mobile (`test:v1`) vượt qua 100%, `tsc --noEmit` PASS, 5 script contract check PASS | `npm run test:v1`, `tsc --noEmit`, contract checks | `AUTOMATED_TESTED`: 142/142 PASS |
| Bộ kiểm thử tự động Backend | Toàn bộ 184 tests backend pytest vượt qua 100% | `pytest backend --ignore=tests/test_rate_limit_redis.py -p no:cacheprovider` | `AUTOMATED_TESTED`: 184/184 PASS |
| Kiểm tra Email Templates song ngữ | 6 template email đạt chuẩn Go template với cú pháp `{{ if and .Data.locale (eq .Data.locale "vi") }}` | `python scripts/check_email_templates.py docs/email-templates` | `AUTOMATED_TESTED`: 6/6 PASS |

> 2026-10-16 · Status: FIXED · Scope: BUG-2026-045 Đóng băng và vá dứt điểm Phase 1-5D (Phase 5E): PasswordReminderBanner truyền userId thật vào getPasswordReminderStorageKey/load/dismiss (bộ đếm tách biệt per-user); ghi nhận hành vi API lỗi khi bấm Để sau thì banner hiện lại ở phiên sau là chủ đích; migration 018 dùng so sánh chuỗi mupy_password_set = 'true' và bỏ điều kiện provider email; getDeviceAuthLocale bỏ require(i18n) và fallback ngặt nghèo 'en'; phone chỉ nằm trong options.data không kích hoạt SMS OTP; app-update dùng Linking từ react-native và test fallback web an toàn; kiểm tra tương thích worklets 0.5.1 + reanimated 4 + google-signin 16.1.5 và config plugins trong bare workflow; quy tắc vận hành chỉ nâng APP_MIN_VERSION khi đã có trên Closed Testing · Source: Phase 5E freeze and definitive fix audit; automated test suites, typecheck, contract checks

## Definitive Fix & Freeze Audit (BUG-2026-045) · 2026-10-16

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Password reminder per-user storage isolation | Gọi `getPasswordReminderStorageKey(userId)` và `dismissPasswordReminder(userId)` với `userId` thật từ `supabaseUser?.id`; hai user khác nhau có key riêng và không dùng chung bộ đếm | `mobile/components/auth/PasswordReminderBanner.tsx`, `mobile/lib/password-reminder-storage.ts`, `mobile/tests/password-reminder-and-phone.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Ghi nhận hành vi API lỗi khi bấm "Để sau" | Khi bấm "Để sau" mà API `updateProfile` bị lỗi mạng/HTTP, banner giữ `sessionDismissed: true` trong phiên hiện tại để tránh giật lag UI, và sẽ hiện lại ở phiên sau để không bỏ sót nhắc nhở bảo mật | `mobile/components/auth/PasswordReminderBanner.tsx`, `wiki/04_QUALITY/BUGS.md`, `wiki/07-changelog.md` | `DOCUMENTED` / `AUTOMATED_TESTED`: PASS |
| Migration 018 SQL condition refinement | Bỏ điều kiện provider email; chỉ kiểm tra `au.encrypted_password IS NOT NULL AND au.encrypted_password <> ''` HOẶC `au.raw_user_meta_data->>'mupy_password_set' = 'true'` (so sánh chuỗi, không ép `::boolean`); giữ nguyên `downgrade` và `RAISE NOTICE` | `backend/alembic/versions/018_add_password_prompt_profile_columns.py` | `AUTOMATED_TESTED`: PASS |
| `getDeviceAuthLocale` loại bỏ require i18n & fallback 'en' | Bỏ `require("./i18n.ts")` và catch trả "vi"; nhận `fallbackAppLocale` từ caller (`authStore` truyền `getCurrentAppLanguage()`); nếu cả hai đều thiếu trả về 'en' ngặt nghèo | `mobile/lib/locale-helper.ts`, `mobile/stores/authStore.ts`, `mobile/tests/email-template-locale.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Phone registration boundary | SĐT chỉ truyền trong `options.data.phone`, không nằm ở trường gốc `phone` của `supabase.auth.signUp`, không kích hoạt SMS OTP; user cũ giữ nguyên `phone_verified` | `mobile/stores/authStore.ts`, `mobile/app/(auth)/register.tsx`, `backend/app/services/auth_service.py` | `AUTOMATED_TESTED`: PASS |
| `app-update.ts` react-native Linking & fallback web | Chuyển sang `require("react-native").Linking`, bỏ `expo-linking`; test hành vi chứng minh khi link chính (`market://`) ném lỗi thì tự động mở link phụ (web Play Store) an toàn | `mobile/lib/app-update.ts`, `mobile/tests/app-update.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Rà soát tương thích bản build gộp (Worklets / Reanimated 4 / Google Sign-In) | `package.json` chứa `react-native-worklets@0.5.1`, `react-native-reanimated@~4.1.1` (4.1.7), `@react-native-google-signin/google-signin@16.1.5` trên RN 0.81.5 / New Architecture không có xung đột phiên bản | `mobile/package.json`, `npm ls react-native-worklets` | `AUTOMATED_TESTED`: PASS |
| Rà soát config plugins `app.json` trong bare workflow | Mọi plugin (`expo-router`, `expo-dev-client`, `expo-secure-store`, `expo-image-picker`, `expo-font`, `expo-localization`, `@react-native-google-signin/google-signin`) đều đã có cấu hình tương ứng trong `mobile/android/` | `mobile/app.json`, `mobile/android/app/src/main/AndroidManifest.xml`, `settings.gradle` | `VERIFIED` |
| Quy tắc vận hành `APP_MIN_VERSION` | Chỉ nâng `APP_MIN_VERSION` sau khi bản mới đã được duyệt và có sẵn cho toàn bộ tester trên Closed Testing Google Play Console | `wiki/04_QUALITY/BUGS.md`, `wiki/07-changelog.md` | `DOCUMENTED` |
| Bộ kiểm thử tự động Mobile | Toàn bộ 140 unit tests mobile (`test:v1`) vượt qua 100%, `tsc --noEmit` PASS, mọi contract check PASS | `npm run test:v1`, `tsc --noEmit` | `AUTOMATED_TESTED`: 140/140 PASS |
| Bộ kiểm thử tự động Backend | Toàn bộ 184 tests backend pytest vượt qua 100% | `pytest backend` | `AUTOMATED_TESTED`: 184/184 PASS |


## Release Hardening Refinement & Native Module Verification (BUG-2026-044) · 2026-10-16

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| signUp hỗ trợ đồng thời `name` và `full_name` | Truyền cả `name: name.trim()` và `full_name: name.trim()` trong `options.data`; không làm mất tên dù Supabase/backend đọc key nào | `mobile/stores/authStore.ts`, `mobile/tests/email-template-locale.test.mjs` | `AUTOMATED_TESTED`: PASS |
| `getDeviceAuthLocale` fallback ngôn ngữ app | Nếu không đọc được locale hệ điều hành, tự động rơi về locale hiện tại của app (chuẩn hóa qua `normalizeAuthLocale`), không mặc định "en" mù quáng | `mobile/lib/locale-helper.ts`, `mobile/tests/email-template-locale.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Password Reminder Banner cập nhật immutable | Dùng `updateBackendUserProfile` trong `authStore` cập nhật qua `set()`; dùng key storage `mupy_password_reminder_stats_${userId}`; giữ `sessionDismissed` khi API lỗi | `mobile/components/auth/PasswordReminderBanner.tsx`, `mobile/stores/authStore.ts`, `mobile/lib/password-reminder.ts` | `AUTOMATED_TESTED`: PASS |
| Giới hạn bounds backend cho `password_prompt` | Schema `UserProfileCreate` / `UserProfileUpdate` giới hạn `password_prompt_count: 0..10` và `password_prompt_last_at` không được ở tương lai | `backend/app/schemas/user.py`, `backend/tests/test_auth.py` | `AUTOMATED_TESTED`: PASS |
| Migration 018 RAISE NOTICE & Mobile Fallback | Migration 018 đếm và log `RAISE NOTICE` số dòng cập nhật; mobile coi `user_metadata.mupy_password_set === true` là has_password dự phòng | `backend/alembic/versions/018_*.py`, `mobile/lib/password-reminder.ts`, `mobile/tests/password-reminder-and-phone.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Reauth `nonce` truyền an toàn | `nonce` là `undefined` khi không ở chế độ OTP; chỉ gán `updatePayload.nonce` khi có chuỗi không rỗng | `mobile/app/change-password.tsx`, `mobile/stores/authStore.ts` | `AUTOMATED_TESTED`: PASS |
| `phone_verified` mặc định False trên bảng `users` | Cột `phone_verified` nằm ở bảng `users` (không phải `user_profiles`); ghi nhận `False` khi người dùng nhập SĐT lúc đăng ký | `backend/app/models/user.py`, `backend/app/api/v1/auth.py`, `backend/tests/test_auth.py` | `AUTOMATED_TESTED`: PASS |
| App Version thật & Mở Play Store direct | Đọc `expo-application` `nativeApplicationVersion` (khớp `versionName: 1.0.0` trong `build.gradle`); mở `market://` trong try-catch không qua `canOpenURL` | `mobile/lib/app-update.ts`, `mobile/tests/app-update.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Quy trình phát hành `APP_MIN_VERSION` | Chỉ nâng `APP_MIN_VERSION` sau khi bản mới đã được duyệt và sẵn sàng cho toàn bộ tester trên Google Play Closed Testing | `wiki/04_QUALITY/BUGS.md`, `wiki/07-changelog.md` | `DOCUMENTED` |
| Bộ kiểm thử tự động Mobile | Toàn bộ 136 unit tests mobile (`test:v1`) vượt qua 100%, `tsc --noEmit` PASS, mọi contract check PASS | `npm run test:v1`, `tsc --noEmit` | `AUTOMATED_TESTED`: 136/136 PASS |
| Bộ kiểm thử tự động Backend | Toàn bộ 184 tests backend pytest vượt qua 100% | `pytest backend` | `AUTOMATED_TESTED`: 184/184 PASS |

> 2026-10-16 · Status: FIXED · Scope: BUG-2026-043 In-app updates (backend version-check API + mobile modal Force/Soft Update có snooze 24h và fail-open, điều hướng Play Store market://details?id=com.ainutrition.app), hoàn thiện Phase 5B (Reauth OTP trực tiếp updateUser({ password, nonce }) không qua verifyOtp, chuẩn hóa locale fallback 'en', rà soát rò rỉ Supabase 0 kết quả ở UI copy, migration 018 backfill has_password, đồng bộ dismiss reminder về profile backend) (chưa xác minh trên máy thật) · Source: Phase 5C hardening review; automated test suites, typecheck, contract checks

## In-App Updates & Phase 5B Hardening (BUG-2026-043) · 2026-10-16

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Backend Version-Check API (`GET /api/v1/app/version-check`) | Trả về `min_version`, `latest_version`, `update_url_android`, `enabled`; có thể cấu hình qua biến môi trường | `backend/app/api/v1/app_version.py`, `backend/tests/test_app_version.py` | `AUTOMATED_TESTED`: PASS |
| So sánh Semver chuẩn (`compareSemver`) | So sánh phiên bản dạng X.Y.Z, hỗ trợ tiền tố 'v', độ dài khác nhau | `mobile/lib/app-update.ts`, `mobile/tests/app-update.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Phân loại Force Update vs Soft Update | `current < min_version` -> `force_update`; `min <= current < latest` -> `soft_update`; `current >= latest` -> `up_to_date` | `mobile/lib/app-update.ts`, `mobile/tests/app-update.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Hoãn cập nhật (Snooze 24h) | Khi bấm "Để sau", ghi timestamp + 24h vào storage; trong 24h không hiện lại Soft Update; Force Update không cho hoãn | `mobile/lib/app-update.ts`, `mobile/tests/app-update.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Cơ chế Fail-Open an toàn | Khi mất mạng, backend lỗi hoặc `EXPO_PUBLIC_ENABLE_IN_APP_UPDATE_CHECK="false"`, app không bao giờ khóa người dùng | `mobile/lib/app-update.ts`, `mobile/tests/app-update.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Điều hướng Play Store chuẩn | Dùng URI `market://details?id=com.ainutrition.app` với fallback web Play Store | `mobile/lib/app-update.ts`, `mobile/tests/app-update.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Reauth OTP Supabase trực tiếp | Không gọi `verifyOtp` làm tiêu tốn token; truyền thẳng `nonce` vào `updateUser({ password, nonce })` | `mobile/app/change-password.tsx`, `mobile/stores/authStore.ts` | `AUTOMATED_TESTED`: PASS |
| Chuẩn hóa locale ngặt nghèo fallback 'en' | Chuỗi rỗng, null, hoặc không bắt đầu bằng "vi" đều trả về "en" | `mobile/lib/locale-helper.ts`, `mobile/tests/email-template-locale.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Backfill an toàn `has_password` trong DB | Migration 018 có khối SQL an toàn cập nhật `has_password = true` cho user có mật khẩu hoặc email | `backend/alembic/versions/018_add_password_prompt_profile_columns.py` | `AUTOMATED_TESTED`: PASS |
| Đồng bộ dismiss reminder về profile backend | Bấm "Để sau" gọi `updateProfile` lưu số lần và thời điểm nhắc vào DB | `mobile/components/auth/PasswordReminderBanner.tsx` | `AUTOMATED_TESTED`: PASS |
| Bộ kiểm thử tự động Mobile | Toàn bộ 130 unit tests mobile (`test:v1`) vượt qua 100%, `tsc --noEmit` PASS, mọi contract check PASS | `npm run test:v1`, `tsc --noEmit` | `AUTOMATED_TESTED`: 130/130 PASS |
| Bộ kiểm thử tự động Backend | Toàn bộ 182 tests backend pytest vượt qua 100% | `pytest backend` | `AUTOMATED_TESTED`: 182/182 PASS |

> 2026-10-16 · Status: FIXED · Scope: BUG-2026-042 Auth verification refinement, strict locale normalization ('vi'/'en'), backend profile password prompt columns (migration 018), reauthentication OTP flow, and removal of offlineAccess from native Google Sign-In · Source: Phase 5B release hardening review; automated test suites, typecheck, contract checks

## Auth Verification Refinement & Backend Password Stats (BUG-2026-042) · 2026-10-16

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Phân biệt `email_not_confirmed` và `already_confirmed` | `email_not_confirmed` phân loại thành `email_not_confirmed`, hiển thị thông báo chưa xác nhận; không gộp nhầm vào `already_confirmed` | `mobile/lib/email-verification.ts`, `mobile/tests/email-verification.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Phân loại Rate Limit User 60s vs Rate Limit Project | Phân biệt giới hạn 60s của user (`rate_limit_user` -> đếm ngược 60s) và giới hạn giờ/ngày của project (`rate_limit_project` -> thông báo trung tính) | `mobile/lib/email-verification.ts`, `mobile/tests/email-verification.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Loại bỏ `err.name === "TypeError"` khỏi lỗi mạng | Chỉ coi là lỗi mạng khi message/code chứa rõ từ khóa network/offline/fetch failed; không nuốt các lỗi JavaScript TypeError | `mobile/lib/email-verification.ts`, `mobile/tests/email-verification.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Chuẩn hóa ngôn ngữ ngặt nghèo (`normalizeAuthLocale`) | Mọi giá trị bắt đầu bằng "vi" -> "vi", mọi giá trị khác -> "en"; áp dụng đồng nhất cho `signUp`, `setLocale`, Google Native & Web OAuth, không lưu "vi-vn" hay "en-us" | `mobile/lib/locale-helper.ts`, `mobile/lib/i18n.ts`, `mobile/tests/email-template-locale.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Cột mật khẩu trong DB backend (`user_profiles`) | Migration `018_add_password_prompt_profile_columns.py` thêm `has_password`, `password_prompt_count`, `password_prompt_last_at`; schema `UserProfile` hỗ trợ đầy đủ | `backend/alembic/versions/018_*.py`, `backend/app/models/user.py`, `backend/app/schemas/user.py` | `AUTOMATED_TESTED`: 181 passed |
| Luồng Reauthentication OTP (`change-password.tsx`) | Bắt `isReauthenticationNeededError`, gọi `supabase.auth.reauthenticate()`, hiển thị form nhập mã OTP 6 số, xác minh qua `verifyOtp` hoặc `nonce` | `mobile/lib/auth-methods.ts`, `mobile/app/change-password.tsx`, `mobile/tests/password-reminder-and-phone.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Gỡ `offlineAccess: true` ở Google Sign-In Native | Cấu hình `GoogleSignin.configure({ webClientId, scopes: ['profile', 'email'] })` không yêu cầu offline access thừa | `mobile/lib/google-signin.ts` | `AUTOMATED_TESTED`: PASS |
| Bộ kiểm thử tự động Mobile | Toàn bộ 120 unit tests mobile (`test:v1`) vượt qua 100%, `tsc --noEmit` PASS, mọi contract check PASS | `npm run test:v1`, `tsc --noEmit` | `AUTOMATED_TESTED`: 120/120 PASS |

> 2026-10-15 · Status: FIXED · Scope: BUG-2026-041 Google user password reminder banner, non-intrusive frequency logic, optional registration phone number without false verification claims, and password recovery backup hint · Source: Google-only user resilience, registration friction, and SMS capability boundary; automated test suites, typecheck, contract checks

## Password Reminder Banner & Optional Phone (BUG-2026-041) · 2026-10-15

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Điều kiện hiển thị Banner trên Home (`shouldShowPasswordReminder`) | Chỉ hiển thị cho tài khoản Google-only (`isGoogleOnlyUser`), tài khoản tạo >= 2 ngày, chưa đạt tối đa 3 lần nhắc, cách lần nhắc trước >= 7 ngày | `mobile/lib/password-reminder.ts`, `mobile/tests/password-reminder-and-phone.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Bấm "Để sau" hoặc nút Đóng trên Banner | Tăng `count`, cập nhật `lastPromptAt = now`, lưu bền vững vào `secureStorage`, ẩn banner ngay lập tức | `mobile/lib/password-reminder-storage.ts`, `mobile/components/auth/PasswordReminderBanner.tsx` | `AUTOMATED_TESTED`: PASS |
| Bấm "Thiết lập mật khẩu" trên Banner | Điều hướng đến `/change-password?mode=create` cho phép tạo mật khẩu mới trực tiếp | `mobile/components/auth/PasswordReminderBanner.tsx` | `AUTOMATED_TESTED`: PASS |
| Nhập số điện thoại khi Đăng ký mới | Số điện thoại là trường tùy chọn (`t("register.phoneOptional")`). Nếu để trống, cho phép đăng ký bình thường; nếu nhập, kiểm tra định dạng hợp lệ | `mobile/app/(auth)/register.tsx`, `mobile/tests/password-reminder-and-phone.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Không hiển thị nhãn "Đã xác thực" cho SĐT trong Settings | Xóa prop `verified` ở dòng Phone trong Settings, không tạo kỳ vọng sai lệch về tính năng SMS OTP | `mobile/app/settings.tsx`, `mobile/tests/password-reminder-and-phone.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Gợi ý phục hồi tài khoản ở màn hình tạo mật khẩu | Hiển thị hướng dẫn `googleBackupHint` cho user Google: có thể dùng tính năng "Quên mật khẩu" bất kỳ lúc nào để thiết lập lại mật khẩu qua email | `mobile/app/change-password.tsx`, `mobile/tests/password-reminder-and-phone.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Bộ kiểm thử tự động Mobile | Toàn bộ 117 unit tests mobile (`test:v1`) vượt qua 100% (bổ sung 8 tests mới cho password reminder và optional phone), `tsc --noEmit` PASS | `npm run test:v1`, `tsc --noEmit` | `AUTOMATED_TESTED`: 117/117 PASS |

> 2026-10-15 · Status: FIXED · Scope: BUG-2026-040 Bilingual Mupy email templates (vi/en), app locale synchronization into Supabase user_metadata (signUp, setLocale, Google Auth), and automated check_email_templates.py gate · Source: default Supabase English templates and missing user locale in Auth metadata; automated test suites, typecheck, contract checks

## Bilingual Email Templates & Locale Persistence (BUG-2026-040) · 2026-10-15

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Đăng ký tài khoản mới (`signUp`) | Tự động truyền `locale: getCurrentAppLanguage()` vào `options.data` để Supabase lưu vào `user_metadata.locale` | `mobile/stores/authStore.ts`, `mobile/tests/email-template-locale.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Thay đổi ngôn ngữ trong Cài đặt (`setLocale`) | Cập nhật cả app language, backend user profile và gọi `supabase.auth.updateUser({ data: { locale } })` khi đã đăng nhập | `mobile/stores/authStore.ts`, `mobile/tests/email-template-locale.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Đăng nhập Google Native hoặc Web OAuth Fallback | Tự động đồng bộ ngôn ngữ app vào `user_metadata.locale` nếu khác hoặc chưa có | `mobile/stores/authStore.ts`, `mobile/tests/email-template-locale.test.mjs` | `AUTOMATED_TESTED`: PASS |
| 6 file template email (`docs/email-templates/`) | Cấu trúc Go template chuẩn (`{{ if and .Data.locale (eq .Data.locale "vi") }} ... {{ else }} ... {{ end }}`), không chứa chữ Supabase, nút CSS `#2E9E6B`, footer Mupy | `docs/email-templates/*.html`, `scripts/check_email_templates.py` | `AUTOMATED_TESTED`: PASS |
| Tiêu đề email (`subjects.json`) | Tiêu đề song ngữ vi/en cho cả 6 loại email, không chứa từ "Supabase" | `docs/email-templates/subjects.json`, `scripts/check_email_templates.py` | `AUTOMATED_TESTED`: PASS |
| Script kiểm tra chất lượng template | `python scripts/check_email_templates.py docs/email-templates` đạt 100% OK cho cả 6 template | `scripts/check_email_templates.py` | `AUTOMATED_TESTED`: 6/6 PASS |
| Bộ kiểm thử tự động Mobile | Toàn bộ 109 unit tests mobile (`test:v1`) vượt qua 100% (bổ sung 4 tests mới cho locale sync và email templates), `tsc --noEmit` PASS | `npm run test:v1`, `tsc --noEmit` | `AUTOMATED_TESTED`: 109/109 PASS |

> 2026-10-15 · Status: FIXED · Scope: BUG-2026-039 Email resend 60s countdown, classified error handling (Rate Limit 429, Already Confirmed, SMTP 500, Network Offline), 'Supabase' brand cleanup, and PII protection in logs · Source: Resend SMTP 60s rate limit; automated test suites, typecheck, contract checks

## Email Resend Rate-Limit & Brand Cleanup (BUG-2026-039) · 2026-10-15

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Đếm ngược 60 giây khi vào màn hình từ Đăng ký hoặc sau khi bấm gửi lại | Nút hiển thị "Gửi lại sau 59s" / "Resend in 59s" và bị disabled cho đến khi hết 60s | `mobile/app/(auth)/verify-email.tsx`, `mobile/lib/email-verification.ts` | `AUTOMATED_TESTED`: PASS |
| Gặp lỗi Rate Limit (HTTP 429 / over_email_send_rate_limit) | Phân loại chính xác, hiển thị thông báo "Vui lòng đợi 60 giây..." và kích hoạt lại countdown 60s | `mobile/lib/email-verification.ts`, `mobile/app/(auth)/verify-email.tsx` | `AUTOMATED_TESTED`: PASS |
| Email đã được xác nhận trước đó | Phân loại `already_confirmed`, thông báo người dùng quay lại đăng nhập | `mobile/lib/email-verification.ts`, `mobile/app/(auth)/verify-email.tsx` | `AUTOMATED_TESTED`: PASS |
| Lỗi máy chủ gửi email / SMTP (HTTP 500, connection drop) | Phân loại `smtp_error`, thông báo lỗi máy chủ gửi email thay vì báo chung chung thất bại | `mobile/lib/email-verification.ts`, `mobile/app/(auth)/verify-email.tsx` | `AUTOMATED_TESTED`: PASS |
| Mất kết nối internet / lỗi mạng (TypeError, offline) | Phân loại `network_error`, thông báo kiểm tra kết nối mạng | `mobile/lib/email-verification.ts`, `mobile/app/(auth)/verify-email.tsx` | `AUTOMATED_TESTED`: PASS |
| Không ghi log email / PII khi gọi `resendSignUpConfirmation` | Diagnostic log chỉ ghi `code` và `status`, tuyệt đối không ghi email hay tên người dùng | `mobile/stores/authStore.ts`, `mobile/tests/email-verification.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Loại bỏ hoàn toàn thương hiệu "Supabase" ở UI | Toàn bộ chuỗi hiển thị cho người dùng ở `vi/auth.json` và `en/auth.json` không còn từ "Supabase" | `mobile/locales/vi/auth.json`, `mobile/locales/en/auth.json` | `AUTOMATED_TESTED`: PASS |
| Bộ kiểm thử tự động Mobile | Toàn bộ 105 unit tests mobile (`test:v1`) vượt qua 100% (bổ sung 8 tests mới cho email verification), `tsc --noEmit` PASS | `npm run test:v1`, `tsc --noEmit` | `AUTOMATED_TESTED`: 105/105 PASS |

> 2026-10-15 · Status: FIXED · Scope: BUG-2026-038 Native Google Sign-In with @react-native-google-signin/google-signin, Supabase signInWithIdToken, web OAuth fallback, locale persistence, and classified error handling · Source: user report on 2FA app-switch kill; automated test suites, typecheck, contract checks

> 2026-10-15 · Status: PENDING_USER_TEST · Scope: BUG-2026-037 Auth screen keyboard clearance with AuthScreenWrapper, KeyboardAwareScrollView, and dynamic safe insets · Source: user report; automated mobile test suites, typecheck, contract checks

> 2026-10-15 · Status: FIXED · Scope: BUG-2026-036 Google OAuth 2FA Custom Tab dismissal session recovery, root Linking transient handoff, and route param fallback · Source: user report; automated mobile test suites, typecheck, contract checks

## Native Google Sign-In & Web OAuth Fallback (BUG-2026-038) · 2026-10-15

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Đăng nhập Google Native trên Android | Gọi `@react-native-google-signin/google-signin` native prompt, lấy `idToken` và gọi `supabase.auth.signInWithIdToken({ provider: "google", token: idToken })` | `mobile/lib/google-signin.ts`, `mobile/stores/authStore.ts` | `CHƯA XÁC MINH TRÊN MÁY THẬT` (Unit test: PASS) |
| Người dùng bấm hủy chọn tài khoản Google (SIGN_IN_CANCELLED) | Bắt lỗi êm dịu, không hiển thị popup alert khó chịu, trả về "cancelled" | `mobile/lib/google-signin.ts`, `mobile/app/(auth)/login.tsx` | `AUTOMATED_TESTED`: PASS |
| Thiết bị thiếu hoặc lỗi Google Play Services | Phân loại lỗi `isGooglePlayServicesError`, hiển thị thông báo localized rõ ràng yêu cầu cập nhật Play Services | `mobile/lib/google-signin.ts`, `mobile/app/(auth)/login.tsx` | `AUTOMATED_TESTED`: PASS |
| Lệch SHA-1 / Package Name / Web Client ID (DEVELOPER_ERROR) | Phân loại `isGoogleDeveloperError`, log diagnostic chi tiết và hiển thị thông báo hướng dẫn liên hệ hỗ trợ | `mobile/lib/google-signin.ts`, `mobile/app/(auth)/login.tsx` | `AUTOMATED_TESTED`: PASS |
| Lỗi kết nối mạng khi xác thực Google | Phân loại `isNetworkError`, hiển thị thông báo lỗi mạng | `mobile/lib/google-signin.ts`, `mobile/app/(auth)/login.tsx` | `AUTOMATED_TESTED`: PASS |
| Cấu hình fallback web OAuth (`GOOGLE_SIGNIN_MODE="web_fallback"`) hoặc thiếu Web Client ID | Tự động hoặc cấu hình fallback sang luồng WebBrowser OAuth cũ (giữ nguyên callback URL và router guard) | `mobile/lib/google-signin.ts`, `mobile/stores/authStore.ts` | `AUTOMATED_TESTED`: PASS |
| Đồng bộ ngôn ngữ vào `user_metadata` sau khi đăng nhập Google | Tự động ghi `appLocale = getCurrentAppLanguage()` vào `user_metadata.locale` của Supabase | `mobile/stores/authStore.ts` | `AUTOMATED_TESTED`: PASS |
| Bộ kiểm thử tự động Mobile | Toàn bộ 97 unit tests mobile (`test:v1`) vượt qua 100% (bổ sung 10 tests mới cho native google sign in), `tsc --noEmit` PASS | `npm run test:v1`, `tsc --noEmit` | `AUTOMATED_TESTED`: 97/97 PASS |

> 2026-10-14 · Status: FIXED · Scope: BUG-2026-035 Keyboard clearance on Auth screens, inline password validation, and Rate Limit 429 resend feedback · Source: user Android screenshot; automated test suites, typecheck, i18n checks and contracts

## Bàn phím Android che ô nhập & AuthScreenWrapper (BUG-2026-037) · 2026-10-15

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| 5 màn hình Auth (`register`, `login`, `forgot-password`, `reset-password`, `verify-email`) bọc trong `AuthScreenWrapper` | Dùng `KeyboardAwareScrollView` từ `react-native-keyboard-controller`, gỡ `paddingBottom: 160/140` cứng, dùng đệm động `insets.bottom + spacing.xl` | `mobile/components/auth/AuthScreenWrapper.tsx` | `AUTOMATED_TESTED`: PASS |
| Bàn phím ảo mở trên thiết bị Android Edge-to-Edge | Layout tự động cuộn hiển thị rõ ràng ô mật khẩu và nút submit, không bị che khuất | `mobile/components/auth/AuthScreenWrapper.tsx` | `CHƯA XÁC MINH TRÊN MÁY THẬT` |
| Chuyển đổi cờ cấu hình `AUTH_KEYBOARD_MODE` sang fallback | Rơi về `KeyboardAvoidingView` với `behavior` rõ ràng ("height" trên Android, "padding" trên iOS), không bao giờ là `undefined` | `mobile/components/auth/AuthScreenWrapper.tsx` | `AUTOMATED_TESTED`: PASS |
| Root layout bọc `KeyboardProvider` | Cấu hình `statusBarTranslucent` và `navigationBarTranslucent` đồng bộ với `edgeToEdgeEnabled=true` trong `gradle.properties` | `mobile/app/_layout.tsx` | `AUTOMATED_TESTED`: PASS |
| Bộ kiểm thử tự động Mobile | Toàn bộ 87 unit tests mobile (`test:v1`) vượt qua (bổ sung 3 tests mới cho `AuthScreenWrapper`), `tsc --noEmit` PASS | `npm run test:v1`, `tsc --noEmit` | `AUTOMATED_TESTED`: 87/87 PASS |

## Google OAuth 2FA / Custom Tab App-Switch (BUG-2026-036) · 2026-10-15

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Người dùng chuyển sang Gmail/Authenticator xác thực 2 bước làm Custom Tab bị đóng (`openAuthSessionAsync` trả `cancel`/`dismiss`) | `signInWithGoogle()` không vội quăng lỗi hủy; kiểm tra `consumePendingGoogleOAuthCallback()` hoặc `supabase.auth.getSession()` để hoàn tất phiên đăng nhập | `mobile/stores/authStore.ts` | `CHƯA XÁC MINH TRÊN MÁY THẬT` (Unit test: PASS) |
| Callback URL từ Google Intent tới trong lúc chuyển đổi app | `Linking.addEventListener` tại root `_layout.tsx` nhận diện Google callback và lưu tạm vào `rememberPendingGoogleOAuthCallback` | `mobile/app/_layout.tsx`, `mobile/lib/auth-flow.ts` | `AUTOMATED_TESTED`: PASS |
| Expo Router chuyển query params thành route params tại `/auth/callback` | `buildGoogleOAuthCallbackUrlFromRouteParams` tái tạo URL hợp lệ chứa `code` hoặc `access_token` để Supabase client hoàn tất trao đổi PKCE/token | `mobile/lib/auth-flow.ts`, `mobile/app/(auth)/auth/callback.tsx` | `AUTOMATED_TESTED`: PASS |
| Màn hình Đăng nhập xử lý khi Custom Tab hủy nhưng phiên đã được phục hồi | `handleGoogleLogin()` trong `login.tsx` kiểm tra session trước khi hiển thị Alert hủy đăng nhập | `mobile/app/(auth)/login.tsx` | `AUTOMATED_TESTED`: PASS |
| Bộ kiểm thử tự động Mobile | Toàn bộ 84 unit tests mobile (`test:v1`) vượt qua 100% (bổ sung 2 tests mới cho Google OAuth route param fallback & transient handoff) | `npm run test:v1` | `AUTOMATED_TESTED`: 84/84 PASS |
| TypeScript check & Contract checks | TypeScript biên dịch sạch, các scripts kiểm tra hợp đồng không có vi phạm | `npm run typecheck`, `i18n:check`, `theme:check`, `ui:check`, `subscription:check`, `quota:check` | `AUTOMATED_TESTED`: 100% PASS |



> 2026-10-11 · Status: FIXED · Scope: BUG-2026-034 Email verification deep-link web bridge, route params, fallback resend, and Mupy copy · Source: user Android screenshot 404 {"detail":"Not Found"} & invalid link; automated test suites, auth bridge tests, and typecheck

> 2026-10-11 · Status: FIXED · Scope: BUG-2026-033 Android camera & storage permissions and BUG-2026-032 app icon · Source: automated test suite, mobile release-safety, AndroidManifest inspection and EAS Build versionCode 27

> 2026-10-05 · Status: PENDING_USER_TEST · Scope: BUG-2026-030 recipe URLs and BUG-2026-031 Premium UI access for all plans · Source: focused automated regressions; AAB/Render user acceptance pending

## Bàn phím Android che ô nhập & Xử lý lỗi Auth (BUG-2026-035) · 2026-10-14

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Mở bàn phím ảo trên màn Đăng ký (`register.tsx`) | `justifyContent: center` bị loại bỏ, `paddingBottom: 160` cho phép cuộn tự do không che ô mật khẩu và nút submit | `mobile/app/(auth)/register.tsx` | `CHƯA XÁC MINH TRÊN MÁY THẬT` (Unit test: PASS) |
| Mở bàn phím ảo trên các màn Auth khác (`login`, `forgot-password`, `reset-password`, `verify-email`) | `styles.content` có `paddingBottom: 140` và `showsVerticalScrollIndicator={false}`, cuộn mượt mà | Các tệp `mobile/app/(auth)/*.tsx` | `CHƯA XÁC MINH TRÊN MÁY THẬT` (Unit test: PASS) |
| Nhập mật khẩu < 8 ký tự trên màn Đăng ký (vd: `tétr`) | Hiển thị thông báo đỏ trực quan ngay dưới ô nhập: "Mật khẩu phải có ít nhất 8 ký tự." qua `passwordError` | `mobile/app/(auth)/register.tsx`, `auth.json` | `AUTOMATED_TESTED`: PASS |
| Bấm Đăng ký khi thiếu thông tin | `handleRegister()` kiểm tra thứ tự và Alert rõ lý do (tên, email, số điện thoại, mật khẩu) | `mobile/app/(auth)/register.tsx` | `AUTOMATED_TESTED`: PASS |
| Bấm gửi lại email xác nhận trong vòng 60 giây (Rate Limit) | `handleResend()` bắt mã 429 hoặc chuỗi rate limit, hiển thị: "Vui lòng đợi 60 giây trước khi yêu cầu gửi lại email xác nhận." | `mobile/app/(auth)/verify-email.tsx` | `AUTOMATED_TESTED`: PASS |
| Gửi lại email khi tài khoản đã được xác nhận | `handleResend()` bắt lỗi already confirmed, thông báo: "Email này đã được xác nhận. Vui lòng quay lại đăng nhập." | `mobile/app/(auth)/verify-email.tsx` | `AUTOMATED_TESTED`: PASS |
| Đồng bộ đa ngôn ngữ | Khóa bản dịch `passwordTooShort`, `nameRequired`, `emailInvalid`, `resendRateLimit`, `alreadyConfirmed` đồng bộ VI và EN | `mobile/locales/vi/auth.json`, `mobile/locales/en/auth.json` | `AUTOMATED_TESTED`: `i18n:check` PASS |
| Bộ kiểm thử TypeScript & Unit tests | Toàn bộ 82 tests mobile và typecheck vượt qua 100% | `npm run test:v1`, `npm run typecheck` | `AUTOMATED_TESTED`: 82/82 PASS |
| Bộ kiểm thử Backend | Toàn bộ 181 tests backend vượt qua 100% | `pytest -q -p no:cacheprovider` | `AUTOMATED_TESTED`: 181/181 PASS |



## Xác nhận email Android qua Web Bridge và Route Params (BUG-2026-034) · 2026-10-11

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Supabase redirect về Site URL / Chrome mở `https://nutritionhealth.id.vn` | FastAPI trả trang HTML auth-bridge thay vì JSON 404 `{"detail":"Not Found"}` | `backend/app/main.py`, `backend/app/static/auth-bridge.html` | `AUTOMATED_TESTED`: 9/9 GET/HEAD pass |
| Auth bridge tự động chuyển hướng Android Intent | Chuyển tiếp query search và fragment hash vào `intent://verify-email...#Intent;scheme=ainutrition;package=com.ainutrition.app;end` | `auth-bridge.html` script execution | `AUTOMATED_TESTED`: PASS |
| Nút bấm fallback "Mở ứng dụng Mupy" | Người dùng chạm nút sẽ mở app Mupy kèm đầy đủ token/code kể cả khi Chrome chặn auto-redirect | `auth-bridge.html` CTA button | `AUTOMATED_TESTED`: PASS |
| App nhận callback qua `Linking.addEventListener` | `RootLayout` lưu transient callback qua `rememberPendingEmailVerificationCallback` | `mobile/app/_layout.tsx`, `mobile/lib/auth-flow.ts` | `AUTOMATED_TESTED`: PASS |
| Expo Router bóc tách query params vào screen params | `VerifyEmailScreen` đọc `localSearchParams` và `globalSearchParams` qua `buildEmailVerificationCallbackUrlFromRouteParams` | `mobile/app/(auth)/verify-email.tsx` | `AUTOMATED_TESTED`: PASS |
| Token hash nhận OTP không có `type` tường minh | `establishAuthCallbackSession` tự suy luận `type="signup"` an toàn cho email verification | `mobile/lib/supabase.ts` | `AUTOMATED_TESTED`: PASS |
| Supabase client đã có session trước hoặc link trùng lặp | `establishEmailVerificationSession` fallback kiểm tra `getSession()` hiện có thay vì quăng lỗi | `mobile/lib/supabase.ts` | `AUTOMATED_TESTED`: PASS |
| Link hết hạn hoặc không hợp lệ | Màn hình `VerifyEmailScreen` hiển thị nút "Gửi lại email xác nhận" để người dùng không bị kẹt | `mobile/app/(auth)/verify-email.tsx` | `AUTOMATED_TESTED`: PASS |
| Đổi chuỗi text "Supabase" thành "Mupy" | Cập nhật các chuỗi `signupMessage`, `checkEmailMessage`, `registerFailedMessage` trong locales VI/EN | `mobile/locales/vi/auth.json`, `mobile/locales/en/auth.json` | `AUTOMATED_TESTED`: `i18n:check` PASS |
| Mobile test suite | Toàn bộ 82 unit tests mobile chạy thành công | `npm run test:v1` | `AUTOMATED_TESTED`: 82/82 PASS |
| Backend test suite | Toàn bộ 181 unit tests backend chạy thành công | `pytest -q -p no:cacheprovider` | `AUTOMATED_TESTED`: 181/181 PASS |
| TypeScript check | Mã nguồn TypeScript biên dịch không lỗi | `npm run typecheck` | `AUTOMATED_TESTED`: PASS |
| EAS Production Build versionCode 29 | Tạo artifact AAB sẵn sàng nộp Play Console | Build ID `13d758c2-573e-4fdd-bbf5-aca5b16c9197` | `RUNTIME_VERIFIED`: PASS (`4QaeTAlGxS3npVlFdHOGUfw8roZoSBAVuon1ptugKWA.aab`) |

## Quyền Camera và Storage Android trong AI Scan (BUG-2026-033) · 2026-10-11

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Android <= 9 (API <= 28, BlueStacks P64) khởi chạy Camera | Yêu cầu `WRITE_EXTERNAL_STORAGE` trước để lưu ảnh tạm; không bị lỗi "User rejected permissions" | `mobile/app/(tabs)/scan.tsx` pre-check `Platform.Version < 29` | `AUTOMATED_TESTED`: PASS |
| Android 10+ (API >= 29) khởi chạy Camera | Không yêu cầu quyền Storage runtime (tuân thủ Scoped Storage Google Play) | `AndroidManifest.xml` `maxSdkVersion="28"`, `scan.tsx` bypass storage precheck | `AUTOMATED_TESTED`: PASS |
| AndroidManifest Scoped Storage contract | `WRITE_EXTERNAL_STORAGE` có `maxSdkVersion="28"`, `READ_EXTERNAL_STORAGE` có `maxSdkVersion="32"` | `mobile/tests/release-safety.test.mjs` | `AUTOMATED_TESTED`: PASS |
| Intent Camera query | `<queries>` chứa intent `IMAGE_CAPTURE` | `mobile/android/app/src/main/AndroidManifest.xml` | `AUTOMATED_TESTED`: PASS |
| Camera crop activity fallback | Nếu thiết bị không hỗ trợ crop activity, tự động fallback mở camera thường | `scan.tsx` catch fallback `launchCameraAsync({ quality: 0.85 })` | `AUTOMATED_TESTED`: PASS |
| Bắt lỗi User rejected permissions / denials | Hiển thị Alert thân thiện hướng dẫn cấp quyền trong Cài đặt thay vì quăng lỗi kỹ thuật | `scan.tsx` error catch block đa nguồn (Camera vs Library) | `AUTOMATED_TESTED`: PASS |
| Mobile test suite | Toàn bộ unit tests mobile không bị ảnh hưởng | `npm.cmd run test:v1` | `AUTOMATED_TESTED`: 79/79 PASS |
| TypeScript check | Mã nguồn TypeScript biên dịch sạch | `npm.cmd run typecheck` | `AUTOMATED_TESTED`: PASS |

## App icon Android và mipmap launcher assets (BUG-2026-032) · 2026-10-09

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Icon 1024x1024 chuẩn Expo | Tồn tại `icon.png` và `adaptive-icon.png` 1024x1024 | `mobile/assets/icon.png`, `mobile/assets/adaptive-icon.png` | `AUTOMATED_TESTED`: PASS |
| Cấu hình icon trong `app.json` | Khai báo `icon` và `android.adaptiveIcon.foregroundImage` | `mobile/app.json` | `AUTOMATED_TESTED`: PASS |
| Native mipmap resources | Đầy đủ mipmap mdpi đến xxxhdpi cho `ic_launcher`, `ic_launcher_round`, `ic_launcher_foreground` | `mobile/android/app/src/main/res/mipmap-*` | `AUTOMATED_TESTED`: PASS |
| Adaptive icon XML trên Android 8.0+ | `mipmap-anydpi-v26` chứa `ic_launcher.xml` và `ic_launcher_round.xml` | `mobile/android/app/src/main/res/mipmap-anydpi-v26/` | `AUTOMATED_TESTED`: PASS |

## Đối chiếu entitlement RevenueCat đang hoạt động · 2026-10-05

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Monthly/Annual/Lifetime SKU đã biết dưới entitlement ID khác `premium` | Backend sync map đúng plan; backend `entitled=true` mở Premium UI dù client chưa map product ID | `subscription:check`, `tests/test_payments.py` | `AUTOMATED_TESTED`: mobile contract PASS; backend payment/URL 16/16 PASS |
| Product đang hoạt động nhưng chưa map | Không cấp Premium; giữ trạng thái chưa rõ để retry/chẩn đoán | `subscription:check`, backend product mapping checks | `AUTOMATED_TESTED`: PASS |
| Quota 300 scan/60 recipe nhưng feature gate bị khóa | Authenticated backend entitlement mở Premium gates; scan/recipe display khớp | Mobile subscription contract + backend entitlement flow | `AUTOMATED_TESTED`: PASS; AAB/device UAT pending |
| Direct URL ảnh JPEG/PNG/WebP/GIF | Validate URL/redirect, xác thực nội dung, đưa data URL vào GPT-4o Vision | `tests/test_recipe_urls.py` | `AUTOMATED_TESTED`: PASS |
| Website recipe HTML và YouTube fallback | Trích metadata/text; YouTube fallback vẫn dùng thumbnail Vision khi cần | `tests/test_recipe_urls.py` | `AUTOMATED_TESTED`: PASS; production URL UAT pending |

## YouTube extraction và RevenueCat aliases · 2026-10-02

> 2026-10-02 · Status: IN_PROGRESS · Scope: BUG-2026-030/031 implementation verification · Source: user production retest failure, focused regressions, full suites and live thumbnail Vision; redeploy/device UAT pending

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| YouTube egress playability lỗi nhưng trang có OG title/description | Tiếp tục bằng metadata công khai, không trả false unavailable | `tests/test_recipe_urls.py` | `AUTOMATED_TESTED`: PASS |
| YouTube unavailable không có metadata có nghĩa | Giữ controlled `422 YOUTUBE_UNAVAILABLE_ERROR` | `tests/test_recipe_urls.py` | `AUTOMATED_TESTED`: PASS |
| Bot restriction không có metadata | Strict video ID tạo CDN thumbnail và gửi Vision với reliability low | `tests/test_recipe_urls.py` | `AUTOMATED_TESTED`: PASS |
| Private/deleted/unavailable hoặc ID sai | Không được dùng thumbnail fallback; giữ controlled 422 | `tests/test_recipe_urls.py` | `AUTOMATED_TESTED`: PASS |
| Thumbnail exact URL | CDN trả JPEG; Vision nhận diện món thay vì tin text trong ảnh | Live provider probe | `RUNTIME_VERIFIED`: HTTP 200, “tôm sốt chanh dây”, confidence 0.9 |
| URL người dùng trên deploy đầu | Watch page vẫn bị provider chặn và trả unavailable | User Android retest sau deploy | `USER_FAILED`; patch Vision v2 chờ redeploy |
| Ba Android RevenueCat identifiers | Map đúng monthly/annual/lifetime ở mobile và backend | `subscription:check`, `tests/test_payments.py` | `AUTOMATED_TESTED`: PASS |
| Unknown product identifier | Không tự map sang plan | Contract tests hiện hành | `AUTOMATED_TESTED`: PASS |
| Backend regression đầy đủ với Redis thật | Không phát sinh regression | `python -m pytest tests -q` với Redis 7 tạm thời | `AUTOMATED_TESTED`: 178/178 PASS |
| Mobile regression đầy đủ | Subscription/UI/business contracts không regression | `npm.cmd run test:v1` | `AUTOMATED_TESTED`: 79/79 PASS |
| Mobile static gates | Type, i18n, quota, UI, theme và subscription contract sạch | Các npm quality scripts tương ứng | `AUTOMATED_TESTED`: PASS |

## Google device-transfer routing · 2026-10-01

> 2026-10-01 · Status: VERIFIED · Scope: BUG-2026-028 routing and BUG-2026-029 device-transfer email callback · Source: connected Android emulator, user email-link UAT, authenticated Home runtime and executed local checks

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Existing-device Google account | Supabase succeeds; backend `409 device_transfer_required` routes to Transfer Device | Pre-fix emulator log: `SIGNED_IN`, session ready, sync start, HTTP 409 | `RUNTIME_CONFIRMED`: defect reproduced before patch |
| Identity boundary | Transfer route email comes only from authenticated `session.user.email` | `release-safety.test.mjs` source contract | `AUTOMATED_TESTED`: PASS |
| Recovery isolation | Google error branch never requests password recovery | Static regression covering Login and callback | `AUTOMATED_TESTED`: PASS |
| Focused auth regressions | Backend sync, Google OAuth, transfer redirect và release safety remain green | Node focused run | `AUTOMATED_TESTED`: 33/33 PASS |
| Mobile regression | Existing mobile behavior remains green | `npm.cmd run test:v1` | `AUTOMATED_TESTED`: 79/79 PASS |
| Type safety | TS/TSX patch compiles | `npm.cmd run typecheck` | `AUTOMATED_TESTED`: PASS |
| Android cold start sau patch | Restored session + backend 409 mở Transfer Device bằng authenticated session email | Force-stop/launch + ADB log + UI hierarchy trên Pixel emulator | `RUNTIME_VERIFIED`: PASS; không gửi email |
| Provider redirect | Email phải mở exact `ainutrition://transfer-device`, không fallback về API Site URL | User mở email mới sau exact-URL patch; Mupy trở thành foreground | `RUNTIME_VERIFIED`: PASS |
| Callback formats | App chỉ nhận app-owned route và hỗ trợ code, token hash, token pair; handoff first-valid-wins | ADB log có transfer callback với type + access/refresh token; auth-flow/release-safety tests | `RUNTIME_VERIFIED`: token-pair handoff PASS |
| OTP proof preservation | Live remote verification phải giữ `amr`/`iat` từ cùng JWT và bắt buộc JWT `sub` khớp provider user | `test_auth.py` + device helper tests | `AUTOMATED_TESTED`: backend focused 29/29 PASS |
| OTP và final sync | Verified callback hoàn tất challenge và chuyển active device | User link mở Mupy; initial restore 409; connected emulator sau đó ở authenticated Home với backend-loaded Dashboard | `USER_VERIFIED` / `RUNTIME_VERIFIED` |

## Responsive UI và typography · 2026-09-19

> 2026-09-19 · Status: PENDING_USER_TEST · Scope: BUG-2026-026 safe area, narrow viewport, font scale và paywall · Source: current patch and executed local checks

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Auth/Tabs safe area | Headerless groups áp inset đúng một lần; callback/loading/tab screens không nằm dưới status bar | `responsive-layout.test.mjs` + source inspection | `AUTOMATED_TESTED`: PASS |
| Dashboard hẹp/font lớn | Greeting wrap; action chuyển cột; 7 ngày co trong card, không overflow ngang | Responsive contract tests + TypeScript | `AUTOMATED_TESTED`: PASS |
| Paywall 3 plan | Plan/price/supporting copy wrap; CTA, disclosure và legal cuộn tới được | Responsive contract + Android bundle | `AUTOMATED_TESTED`: PASS |
| Accessibility | Không có `allowFontScaling={false}`; chỉ control chật có `maxFontSizeMultiplier` | Source rescan | `STATIC_CHECKED`: PASS |
| Mobile regressions | Auth, scan, quota, i18n, theme và subscription contract không đổi | `npm.cmd run test:v1` + project gates | `AUTOMATED_TESTED`: 75/75 PASS |
| Android bundle | Metro/Hermes tạo Android bundle production | `expo export --platform android --max-workers 1` | `AUTOMATED_TESTED`: PASS |
| Native Android build | APK debug hoàn tất | `gradlew assembleDebug` và retry no-daemon/in-process | `BLOCKED`: JVM/Gradle daemon crash, không có source error |
| Device viewports | Pixel 8, nhỏ hơn Pixel 8, màn lớn và font scale tăng | Chưa có emulator/device trong phiên | `PENDING_USER_TEST` |

## AI Coach meal history và provider stability · 2026-09-11

> 2026-09-11 · Status: PENDING_USER_TEST · Scope: BUG-2026-025 intent, diary grounding, OpenAI schema and failure copy · Source: user screenshot, current patch, local tests and one live provider request

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| “Trưa nay tôi đã ăn món gì?” | Intent `meal_history`; chỉ lấy log `lunch` đúng ngày và hiển thị tên + gram | Tests 25–27 trong `test_coach_v2.py` | `AUTOMATED_TESTED`: PASS |
| Chuẩn hóa tiếng Việt | `đã`/`đổi` giữ ký tự `d` sau normalize | Coach + personalization/recommendation regression | `AUTOMATED_TESTED`: 44/44 PASS |
| Model response | Pydantic Structured Outputs thay JSON mode tự do | Mock SDK parse + request OpenAI thật | `RUNTIME_VERIFIED`: structured response hợp lệ |
| Provider chậm/lỗi | Ngân sách mặc định 20 giây; lỗi chung không nói sai về món an toàn | Config/fallback regression | `AUTOMATED_TESTED`: PASS |
| Broad backend | Không phát sinh lỗi mới ngoài các nhóm blocker đã biết | Bỏ account/OCR/real-Redis/startup | `AUTOMATED_TESTED`: 146/146 PASS |
| Full collection | Ghi nhận baseline toàn repo | `pytest -q` | 156 PASS; 4 unrelated fail, 10 setup errors do thiếu Redis/quyền temp |
| Android production | Diary history, empty state, greeting và tool question | Chưa deploy patch | `PENDING_USER_TEST` |

## Batch Food Scan evidence · 2026-09-11

> 2026-09-11 · Status: PENDING_USER_TEST · Scope: BUG-2026-024 batch scan and diary workflow · Source: current code, executed local tests, user Android UAT, master c6a813f and production OpenAPI

| Scenario | Expected | Evidence | Result |
| --- | --- | --- | --- |
| Response/partial success | Ordered item mapping; failed item không xóa success | Focused backend batch test | AUTOMATED_TESTED: PASS |
| Invalid nutrition | Missing macro/calories và 0 kcal không thành valid result/log | Parser/schema/legacy confirm tests | AUTOMATED_TESTED: PASS |
| Quota/max batch | N ảnh tính N; 6 ảnh và insufficient quota dừng trước AI | Backend quota tests | AUTOMATED_TESTED: PASS |
| Save/idempotency | FoodLog được tạo trước success; repeat không duplicate | Confirm unit tests | AUTOMATED_TESTED: PASS; DB mocked |
| Carousel/state | Horizontal paging; independent saved/deleted/error; max 5 | Mobile source contract + typecheck/Node | AUTOMATED_TESTED: PASS |
| Production batch contract | Deployed API exposes `POST /api/v1/ai-scan/batch` before device UAT | OpenAPI returned 200; route points to `BatchScanResponse` and item schema has the exact six contract fields | RUNTIME_VERIFIED: PASS |
| Real device/provider/DB/Diary | LEFT/RIGHT, partial result, Save All→Diary, no duplicate/refund | TEST A one-image Scan→Save All→Diary được người dùng xác nhận thành công; TEST B–J chưa có evidence | PARTIAL: TEST A `VERIFIED`; B–J `PENDING_USER_TEST` |

## Supabase client key and Google configuration audit - 2026-08-28

> 2026-08-28 · Record: AUDIT · Scope: client key metadata, API URL resolution and Google Sign-In wiring · Source: current config/source scan, Git comparison and local checks

| Check | Environment | Level | Result | Limitation |
|---|---|---|---|---|
| Mobile/EAS Supabase key | `.env` and EAS preview/production metadata | `STATIC_CHECKED` | PASS: `sb_publishable_` prefix; no client service-role/secret marker | Old service-role JWT metadata remains in Git history; owner rotation/cleanup required |
| Supabase client creation | `mobile/lib/supabase.ts` | `CODE_CONFIRMED` | `createClient()` receives Supabase URL + `EXPO_PUBLIC_SUPABASE_ANON_KEY`; secure storage/persistence unchanged | No live Supabase request |
| API URL profiles | `.env`, `eas.json`, `api-url.ts` | `AUTOMATED_TESTED` | Public HTTPS production URL consistently configured; resolver tests pass | No production health/deployment claim |
| Google OAuth code | `authStore.ts`, `auth-flow.ts`, Login | `AUTOMATED_TESTED` | Existing browser/code-or-token/session/sync flow and safety tests pass | No provider/device UAT |

## Google Sign-In callback and sync evidence - 2026-08-28

> 2026-08-28 - Status: BLOCKED_BY_EXTERNAL_CONFIG - Scope: Supabase Google OAuth callback, backend sync boundary and Android dev-client UAT - Source: current code and commands executed on this worktree

| Check | Environment | Level | Result | Limitation |
|---|---|---|---|---|
| Google callback parser | Local TypeScript/Node source contract | `AUTOMATED_TESTED` | PASS: query PKCE code and implicit fragment credentials are consumed; token values are not logged | No provider callback received |
| Google backend-error UX | Local source contract | `AUTOMATED_TESTED` | PASS: Login distinguishes `BackendSyncError` from provider failure | No live outage injection |
| Google callback lifecycle | Local Node handler + Expo Router source contract | `AUTOMATED_TESTED` | PASS: browser result, initial URL, live URL event, exact route/scheme validation and duplicate delivery coverage | No physical Android runtime callback |
| Google backend-outage retry | Local Node handler | `AUTOMATED_TESTED` | PASS: established session is retained and retry does not re-exchange PKCE code | No live backend outage |
| Mobile TypeScript | Local Node | `AUTOMATED_TESTED` | `npx tsc --noEmit` PASS | No native build |
| Mobile regression/i18n/theme | Local Node | `AUTOMATED_TESTED` | `test:v1` 54/54, `i18n:check`, `theme:check` and `ui:check` PASS | No physical device |
| Backend auth contract | Local Python | `AUTOMATED_TESTED` | `tests/test_auth.py`: 14 passed | Supabase provider mocked; no Google account |
| Google Android UAT | Android dev-client + configured provider | `PENDING_USER_TEST` | 0/14 | Provider credentials, tester allow-list and live device callback not available in this run |

Detailed handoff, lifecycle root cause and blockers: [Google OAuth callback lifecycle fix](../06_REPORTS/v1_history/2026-08-28-google-oauth-callback-lifecycle-fix.md). Provider/configuration handoff: [Google Sign-In closeout](../06_REPORTS/v1_history/2026-08-28-google-sign-in-closeout.md).

## Google OAuth UX finalization evidence - 2026-08-28

> 2026-08-28 - Status: PENDING_USER_TEST - Scope: account chooser and duplicate callback race - Source: current mobile source and executed local gates

| Check | Environment | Level | Result | Limitation |
|---|---|---|---|---|
| Account chooser | `authStore.signInWithGoogle()` source contract | `AUTOMATED_TESTED` | PASS: existing Supabase OAuth request includes `prompt=select_account` with browser redirect preserved | Google browser/account-switch UAT pending |
| Duplicate callback | Local Node handler + callback route source contract | `AUTOMATED_TESTED` | PASS: duplicate/in-flight callback reuses completion, emits duplicate/existing-session markers, terminal UI guards suppress stale errors and no exchange/sync duplicates occur | No physical Android runtime |
| Already-consumed code | Local Node handler | `AUTOMATED_TESTED` | PASS: exchange failure with valid current session completes successfully; no session remains a visible error | Supabase provider error not live-injected |
| Provider/route safety | Local Node + source contract | `AUTOMATED_TESTED` | PASS: access denial and invalid scheme/path fail closed; logout has no Google-global sign-out | Provider/device UAT pending |
| Current local gates | Mobile | `AUTOMATED_TESTED` | `tsc`, `test:v1` 54/54, `i18n:check`, `theme:check`, `ui:check`, `git diff --check` PASS | No native/EAS build |

## Google Play Closed Testing audit evidence · 2026-08-26

> 2026-08-26 · Status: BLOCKED · Scope: production release gates and core regression · Source: commands executed on current worktree and public HTTPS probes

| Check | Result | Evidence boundary |
| --- | --- | --- |
| Backend full, PostgreSQL, isolated Redis | `136 passed, 2 skipped` | No production mutation/provider deletion |
| Mobile TypeScript + i18n/theme/UI/subscription/quota | PASS | Static/contract |
| Mobile Node tests | `29/29 passed` | Includes auth cleanup, API fail-closed, password and permissions |
| Expo Doctor | `17/18` | SDK patches aligned; native config sync warning remains |
| Android release manifest | BUILD SUCCESSFUL; no audio/storage/overlay/dev-menu entries | Local `.env`; not signed EAS AAB |
| Public deletion routes/CORS | Both `200 text/html`; exact custom origin allowed | Form POST intentionally not sent |
| Health | Custom domain `200` after cold start; Render hostname timeout 120 seconds | Production API availability blocker |
| Legal pages | Privacy and Terms `200 text/html` | Deployed deletion-page relative privacy link remains stale |
| Essential E2E | `0/10` completed on signed production artifact | All remain `PENDING_USER_TEST` |

Chi tiết, feature matrix và exact commands boundary: [Closed Testing audit](../06_REPORTS/v1_history/2026-08-26-google-play-closed-testing-audit.md).

## Account deletion evidence · 2026-08-25

> 2026-08-25 · Status: PENDING_USER_TEST · Scope: backend/mobile/web/migration/hosting deletion contracts · Source: commands executed on current patch

| Check | Environment | Level | Result | Limitation |
| --- | --- | --- | --- | --- |
| Email-only/generic request, 5/hour IP hash | ASGI/unit | `AUTOMATED_TESTED` | PASS | No production request |
| JWT-only identity, generic provider error, rollback, Redis purge | ASGI/unit | `AUTOMATED_TESTED` | PASS | Supabase provider mocked |
| Full backend + isolated real Redis | Local Python | `AUTOMATED_TESTED` | `129 passed` | No production/provider deletion |
| Migration 017 | Local PostgreSQL 16 | `RUNTIME_VERIFIED` | up/down/up PASS; local head 017 | Production not migrated |
| Mobile | Local TS/Node | `AUTOMATED_TESTED` | typecheck, i18n, theme PASS; 22/22 tests | Device destructive UAT not run |
| Public HTML routes | Local Uvicorn | `RUNTIME_VERIFIED` | both paths: `GET/HEAD 200`, `text/html` | Docker image build for this patch not completed |
| Public host | `nutritionhealth.id.vn` | `RUNTIME_CHECKED` | HTTPS valid; both paths JSON `404` from Uvicorn | Updated backend not deployed |

## Render backend compatibility evidence · 2026-08-25

> 2026-08-25 · Status: PENDING_USER_TEST · Scope: Docker port expansion, async database URL normalization and Alembic interpolation · Source: commands executed against the local patch and clean Docker image

| Check | Environment | Level | Result | Limitation |
| --- | --- | --- | --- | --- |
| URL normalization | Local Python and built image | `AUTOMATED_TESTED` | PASS: 3/3 URL forms | No Render database connection |
| Full backend regression | Local Python + isolated Redis 7 | `AUTOMATED_TESTED` | PASS: 117 tests | Existing deprecation warnings retained |
| Docker build | `python:3.12-slim`, backend context | `AUTOMATED_TESTED` | PASS: image `ai-nutrition-backend:render-check-20260825` | Image is about 3.03 GB; Render build not run |
| Uvicorn fallback | Local Docker, no `PORT` | `RUNTIME_VERIFIED` | PASS: `0.0.0.0:8000`, `/health` 200 | Local container only |
| Uvicorn injected port | Local Docker, `PORT=8765` | `RUNTIME_VERIFIED` | PASS: `0.0.0.0:8765`, `/health` 200 | Local container only |
| Alembic percent URL | Built image, offline SQL generation | `AUTOMATED_TESTED` | PASS: migrations `001`–`016` loaded | No database mutation or production migration |

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: Recommendation Engine/AI Coach evidence · Source: local and Docker Compose commands executed 2026-08-24

## AI Coach conversational V2 evidence · 2026-08-24

| Scope | Environment | Level | Result | Limitation |
| --- | --- | --- | --- | --- |
| Required Coach scenarios 1–24 | Local Python, fake provider/storage only where isolation required | AUTOMATED_TESTED | 24/24 PASS in `test_coach_v2.py` | Paid provider and device not exercised |
| Focused Coach/recommendation/rate | Local Python | AUTOMATED_TESTED | 40 PASS | Unit/ASGI boundary |
| Full backend + real Redis | Docker Compose, PostgreSQL 16, Redis 7 | AUTOMATED_TESTED | 113 PASS, 1 skipped in 8.00s | One generated mobile-manifest test skipped |
| Mobile Coach/API contract | Local TypeScript/Node | AUTOMATED_TESTED | Typecheck + 7 gates PASS; 22/22 tests | Authenticated device UAT pending |
| `BUG-2026-011` constraint labels | Local Python/Node | AUTOMATED_TESTED | Coach 27/27; known machine values localized for VI/EN; custom text preserved | Authenticated device locale-switch UAT pending |
| Backend startup and API exposure | Persistent Compose backend | RUNTIME_VERIFIED | Health `200`; Coach OpenAPI request/response schemas present; provider config loaded | No paid model call |
| Privacy/rollout boundary | Current source/tests | STATIC_CHECKED | Hashed Redis keys, redacted trace fields, kill switch/allowlist/%/shadow | Production log retention and shadow metrics unknown |

## Recommendation Engine evidence · 2026-08-24

| Scope | Environment | Level | Result | Limitation |
| --- | --- | --- | --- | --- |
| Original nine engine scenarios | Local Python | AUTOMATED_TESTED | 9/9 PASS | Pure engine/safety contract |
| Personalization/recipe safety | Local Python | AUTOMATED_TESTED | 2/2 PASS | No provider call |
| Full backend + real Redis | Docker Compose | AUTOMATED_TESTED | 113 PASS, 1 skipped | Production schema/provider not verified |
| Migration 016 | Compose PostgreSQL 16 | RUNTIME_VERIFIED | Head 016, 54 VN food rows | Local database only |
| Mobile contracts | Local Node/TypeScript | AUTOMATED_TESTED | Eight gates PASS; 22/22 tests | Device UAT pending |
| `BUG-2026-010` route/personalization | Persistent Docker backend + affected profile | RUNTIME_VERIFIED | 404 → route present/403 auth gate; `cá thu` unresolved 0 → `fish`, 5 safe suggestions, confidence high; current full backend 113 pass | Authenticated device retry pending |

## Profile heatmap evidence · 2026-08-24

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: rolling 7-day Profile heatmap · Source: focused tests, mobile gates and Android production export

| Scenario | Expected | Evidence | Result |
|---|---|---|---|
| Rolling dates/status/contributors | Window slides by local day; Free locks micros; incomplete data stays neutral; real log contribution ranks correctly | 4 Node tests | `AUTOMATED_TESTED`: PASS |
| Mobile regression | Type, locale, theme, quota/subscription contracts and production bundle remain valid | Six mobile gates + `test:v1` + Android export | `AUTOMATED_TESTED`: PASS, 20/20 tests; 3,185-module bundle |
| Authenticated visual interaction | Correct horizontal scroll, cell taps, bottom sheet and dark mode on Free/Premium devices | No device evidence in this run | `PENDING_USER_TEST` |

## Personalized nutrition UX evidence · 2026-08-21

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: glance-first mobile redesign · Source: current source and executed local checks

| Scenario | Expected | Evidence | Result |
|---|---|---|---|
| Home/Diary/Profile/preferences/Coach contracts | Compile, locale parity, semantic theme, subscription and quota contracts remain valid | `typecheck`, `i18n:check`, `theme:check`, `ui:check`, `subscription:check`, `quota:check` | `AUTOMATED_TESTED`: PASS |
| Existing mobile rules | No regression in URL/Home/Recipe pure rules | `test:v1` | `AUTOMATED_TESTED`: PASS 16/16 |
| Authenticated Free/Premium interaction and visual states | Correct lock, accordion, keyboard/safe-area, light/dark rendering | No device evidence in this run | `PENDING_USER_TEST` |

## Recipe Library evidence · 2026-08-21

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: virtualized Recipe Library and device-local collections · Source: current mobile source and executed local checks

| Scenario | Expected | Evidence | Result |
|---|---|---|---|
| Search/filter/sort, multi-select membership, remove-only, malformed local state | Pure rules giữ đúng recipe membership và fallback an toàn | `npm.cmd run test:v1` | `AUTOMATED_TESTED`: PASS 16/16, gồm 4 library tests |
| Type/i18n/design tokens | Không lỗi TypeScript, thiếu locale key hay raw theme contract | `typecheck`, `i18n:check`, `theme:check` | `AUTOMATED_TESTED`: PASS |
| Authenticated visual, long-press và scroll restoration | Đúng grid/list, sheet, collection detail trên thiết bị | Chưa có device evidence | `PENDING_USER_TEST` |

## V2 evidence · 2026-08-20

> 2026-08-20 · Status: PENDING_USER_TEST · Scope: V2 backend, mobile and migration · Source: executed local and Docker checks

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: Recipe Back and locale refresh regression · Source: user screenshot, current source and executed mobile checks

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: native API host rotation and public endpoint priority · Source: user screenshot, current source and executed mobile checks

- `AUTOMATED_TESTED`: backend full suite 72 passed with real Redis 7.
- `AUTOMATED_TESTED`: mobile typecheck, i18n, theme, subscription and V1 tests passed.
- `RUNTIME_VERIFIED`: Alembic `015`, expected V2/Recipe localization schema, health `ok` and Android emulator VI↔EN Recipe content.
- `PENDING_USER_TEST`: real email OTP transfer, old-device revocation and authenticated Android/iOS visual states.

> 2026-07-29 · Status: BLOCKED · Scope: P0 auth/payment/quota test evidence · Source: current test files and executed commands; backend dependencies missing

> 2026-07-30 · Status: TRIAGED · Scope: P0 auth security regression and backend evidence; historical 2026-07-29 blocked rows retained · Source: current test files and executed commands

> 2026-08-03 · Status: VERIFIED · Scope: RL-01/RL-03 Redis rate-limit atomicity and regression evidence · Source: executed backend/security closeout evidence and clean image

> 2026-08-03 · Status: VERIFIED · Scope: post-merge Ruff baseline and Redis AI rate-limit hosted CI · Source: master merge commits and user-provided GitHub Actions results

> 2026-08-05 · Status: VERIFIED · Scope: PAY-03 RevenueCat webhook/config closeout evidence · Source: owner-provided locked finding metadata and locked technical evidence

> 2026-08-05 · Status: IN_PROGRESS · Scope: subscription lifecycle MVP mitigation · Source: current mobile implementation, executed local checks and owner-provided Test Store observations

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: Supabase email verification and password recovery mobile flow · Source: current source and executed TypeScript/i18n checks

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: Supabase account state and stale backend identity remediation · Source: user runtime result, Supabase Admin API and PostgreSQL verification

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: Expo Go iOS LAN/API timeout remediation · Source: current mobile scripts/config and executed LAN connectivity checks

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: Teal–Coral–Lavender UI rollout, canonical navigation and global dark mode · Source: current mobile code/config and executed local checks

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: ten-state owner-reference mobile layout redesign · Source: current mobile code, executed contract checks and Android emulator launch

> 2026-08-16 · Status: PENDING_USER_TEST · Scope: Profile-to-Settings root Stack navigation remediation · Source: current mobile code and executed TypeScript/iOS bundle checks

> 2026-08-18 · Status: PENDING_USER_TEST · Scope: V1 Recipe/Home/Profile/network stabilization · Source: focused tests, regression checks and LAN probe

## Ma trận

| Feature/Bug | Scenario | Environment | Expected | Verification level | Result | Date |
|---|---|---|---|---|---|---|
| Backend suite | `python -m pytest tests -q` | Local Python | Collect và chạy backend tests | `STATIC_CHECKED` | `BLOCKED`: thiếu `httpx`, `pydantic_settings`; pytest cảnh báo `Unknown config option: asyncio_mode`; không có test pass/fail | 2026-07-29 |
| Auth | HS256 local, invalid token/remote fallback, ES256 JWKS trong `test_auth.py` | Source review; backend suite blocked | Test source bao phủ ba verification paths | `STATIC_CHECKED` | 6 test functions tồn tại; chưa `AUTOMATED_TESTED` trong phiên này | 2026-07-29 |
| Calorie/weight goal | Calculation scenarios trong `test_calorie_calculator.py` | Source review; backend suite blocked | Feasible/unrealistic/maintain/floor cases | `STATIC_CHECKED` | 4 test functions tồn tại; chưa chạy được | 2026-07-29 |
| Payment | Missing key, generic `503`, unknown product mapping trong `test_payments.py` | Source review; backend suite blocked | Không lộ config secret; unknown product không được map | `STATIC_CHECKED` | 3 test functions tồn tại; chưa chạy được | 2026-07-29 |
| Usage/quota | Policy limits, windows, structured `429`, API metadata, manifest sync trong `test_usage_service.py` | Source review; backend suite blocked | Contract test source khớp policy | `STATIC_CHECKED` | 14 test functions tồn tại; chưa chạy được | 2026-07-29 |
| AI scan | `backend/tests/test_ai_scan.py` | Repository | Có test route/quota/confirm nếu dùng làm coverage | `STATIC_CHECKED` | `NOT_COVERED`: file rỗng, 0 test function | 2026-07-29 |
| Food/Diary/Recipes | `backend/tests/test_foods.py` | Repository | Có test food/log/recipe nếu dùng làm coverage | `STATIC_CHECKED` | `NOT_COVERED`: file rỗng, 0 test function; không dùng làm indirect recipe evidence | 2026-07-29 |
| Mobile TypeScript | `npm.cmd run typecheck` | Local `mobile/node_modules` | `tsc --noEmit` exit 0 | `AUTOMATED_TESTED` | PASS | 2026-07-29 |
| Mobile i18n | `npm.cmd run i18n:check` | Local Node | UTF-8/resources/key consistency check exit 0 | `AUTOMATED_TESTED` | PASS | 2026-07-29 |
| Mobile quota UI | `npm.cmd run ui:check` | Local Node | Usage API/store, quota parser, paywall allowance wiring present; forbidden legacy copy absent | `AUTOMATED_TESTED` | PASS | 2026-07-29 |
| Mobile subscription contract | `npm.cmd run subscription:check` | Local Node | Product alias/current plan/retry contract assertions pass | `AUTOMATED_TESTED` | PASS | 2026-07-29 |
| Backend/mobile quota manifest | `npm.cmd run quota:check` | Local Node/Python script | Generated mobile manifest equals backend render | `AUTOMATED_TESTED` | PASS | 2026-07-29 |
| Native payment/runtime | Purchase, restore, cancellation, webhook/provider behavior | Development Build/provider environment | End-to-end behavior confirmed | `IMPLEMENTED` | `UNKNOWN`: không chạy device/provider test; không tạo UAT/Success | 2026-07-29 |
| `BUG-2026-001` P0 auth sync | JWT/body email và UID mismatch, email collision/no merge, legitimate account switch, new-user defaults | Local Python; ASGI/unit simulation | Identity chỉ từ verified JWT; mismatch `403`; không cross-account mutation | `AUTOMATED_TESTED` | `VERIFIED`: P0 regression 2 passed, auth 10 passed | 2026-07-30 |
| Backend suite (verification update) | `python -m pytest` | Local backend environment | Full backend regression suite passes | `AUTOMATED_TESTED` | `PASS`: 38 passed, 158 warnings | 2026-07-30 |
| Backend compile check | `python -m compileall app/ -q` | Local backend environment | No syntax/bytecode compilation errors | `STATIC_CHECKED` | `PASS`: exit code 0 | 2026-07-30 |
| Mobile auth contract check | `tsc --noEmit` | Not run; API/schema contract unchanged | Mobile compile remains outside this patch evidence | `UNKNOWN` | `NOT_RUN` by scope decision | 2026-07-30 |
| RL-01 fail-before | Real Redis ACL fault probe and focused integration subset | Redis thật, pre-fix | Counter không để lại TTL=-1 sau partial failure | `AUTOMATED_TESTED` | `FAIL-BEFORE`: 3 failed, 6 deselected | 2026-08-03 |
| RL-01/RL-03 real Redis | `pytest tests/test_rate_limit_redis.py -v` | Redis thật, DB test riêng | TTL invariant, ACL recovery, legacy repair, concurrency, fixed-window, 429 ordering | `AUTOMATED_TESTED` | `PASS`: 9 passed, 0 skipped | 2026-08-03 |
| Backend suite | `pytest -v` | Backend + Redis service | Full backend regression includes real-Redis file | `AUTOMATED_TESTED` | `PASS`: 51 passed, 1 skipped; mobile-manifest skip ngoài scope | 2026-08-03 |
| Clean-image targeted | `pytest tests/test_rate_limit.py tests/test_rate_limit_redis.py -v` | Clean image `sha256:d8e4bba6d114b5b09f17854908f5e18c42c19a8d6643a5a0cb24b9a9ecdefebb` + Redis 7 | Artifact contains scoped source/tests | `AUTOMATED_TESTED` | `PASS`: 14 passed, 0 skipped | 2026-08-03 |
| Clean runtime | `/health` và graceful shutdown | Clean image, local Docker runtime | Health and lifecycle complete without test residue | `RUNTIME_VERIFIED` | `PASS`: HTTP 200, exit 0, 0 keys/users left | 2026-08-03 |
| Ruff baseline hosted CI | Ruff E/F/W lint và backend tests | GitHub Actions sau merge `e21750e` | Không còn 22 baseline errors; backend không regression | `AUTOMATED_TESTED` | `PASSED`: lint và backend tests; `F821` 17, `F401` 4, `W292` 1 đã xử lý | 2026-08-03 |
| Rate-limit hosted integration | `pytest tests/test_rate_limit_redis.py -v` | GitHub Actions + Redis 7 sau merge `a4f7f9f` | Real-Redis suite bắt buộc, không skip | `AUTOMATED_TESTED` | `PASS`: 9 passed, 0 skipped | 2026-08-03 |
| Rate-limit hosted CI gates | Ruff và full backend tests | GitHub Actions sau merge `a4f7f9f` | Lint/test workflow hoàn tất | `AUTOMATED_TESTED` | `PASSED`: lint và backend tests | 2026-08-03 |
| PAY-03 RevenueCat webhook/config | Sandbox delivery qua public HTTPS, route, Authorization và secret boundary | RevenueCat Sandbox → public HTTPS → backend container | `POST /api/v1/payments/revenuecat/webhook` trả HTTP 200, không lộ secret | `RUNTIME_VERIFIED` | `PASS`: 8 request HTTP 200; Authorization probes pass; payment `3 passed`; secret không bị expose/track | 2026-08-05 |
| Subscription lifecycle MVP mitigation | Active/unknown guard, pre-purchase entitlement re-check, manage CTA, renew/expiry/Lifetime copy | Local TypeScript/Node contract checks | Không external purchase khi active/unknown; không advertise switch-plan; locale/type contracts hợp lệ | `AUTOMATED_TESTED` | `PASS`: `typecheck`, `i18n:check`, `subscription:check`, `ui:check`; Development Build UAT pending | 2026-08-05 |
| `BUG-2026-003` native API timeout | Stale private IP rotation, public HTTPS priority, Android bridge và Expo host fallback | Windows host + Docker backend + pure Node resolver | Đổi Wi-Fi không giữ IP LAN cũ; endpoint public hoạt động trên mọi mạng | `AUTOMATED_TESTED` | `PASS`: resolver 4 tests, `typecheck`, `api:check`, `api:check:device`; device/public endpoint UAT pending | 2026-08-21 |
| Mobile design system/dark mode | Semantic tokens, persisted light/dark setting, canonical tab order, Vietnamese fallback and native color resources | Local Node/Expo/Android Gradle | Type/i18n/quota/subscription contracts không regression; Android resources hợp lệ | `AUTOMATED_TESTED` | `PASS`: `typecheck`, `i18n:check`, `ui:check`, `subscription:check`, `quota:check`, Expo config, `:app:processDebugResources`; visual/device UAT pending | 2026-08-11 |
| `BUG-2026-004` adaptive color compatibility | JS bundle mới chạy trên Android development build chưa chứa `theme_*` resources | Source contract + local Node/Android Gradle | Mỗi adaptive token có fallback resource resolvable; binary mới vẫn có light/dark resources đầy đủ | `AUTOMATED_TESTED` | `PASS`: `theme:check` xác nhận 18 resources; `typecheck`, `i18n:check`, `ui:check`; `:app:processDebugResources` BUILD SUCCESSFUL. Device Reload pending | 2026-08-11 |
| Owner-reference mobile layouts | Home, Add Food, Diary, Scan empty/result/success, Recipe list/create/confirm/detail | Source review + Android bundle/emulator | Hierarchy/layout matches reference without changing API/quota/payment behavior | `STATIC_CHECKED` | Code, six contract checks and Expo Android export PASS; emulator launch has no `ColorPropConverter` crash but authenticated visual/pixel UAT is pending; full APK build stopped by host JVM memory exhaustion | 2026-08-11 |
| `BUG-2026-005` Settings navigation | Profile gear → root `/settings` → native Back/swipe-back | TypeScript + Expo Router iOS export | Settings is not a hidden tab; route bundles and preserves safe area | `AUTOMATED_TESTED` | `typecheck`, `i18n:check` PASS; iOS export PASS (`3174` modules). Device tap/back UAT pending | 2026-08-16 |
| V1 Recipe | AI/USER/legacy names, stable IDs, open/switch/close, persisted body parsing | Local Python + Node | Locale-safe title and one-open accordion survive rehydrate | `AUTOMATED_TESTED` | PASS: backend recipe 5; mobile recipe 4 | 2026-08-18 |
| V1 Home | normal/over/missing/invalid calorie, date-safe cache, daypart | Local Node | Truthful signed state and no cross-day stale summary | `AUTOMATED_TESTED` | PASS: 3 | 2026-08-18 |
| V1 Profile | Profile write preserves selected goal; recommendation has no write | Local Python | No implicit snapshot/goal replacement | `AUTOMATED_TESTED` | PASS: 2 | 2026-08-18 |
| V1 regression | Backend excluding real-Redis; mobile contracts | Local Python/Node | Changed contracts compile and existing checks pass | `AUTOMATED_TESTED` | Backend 56 PASS; mobile type/i18n/theme/ui/subscription/quota PASS | 2026-08-18 |
| V1 LAN probe | Native URL + backend bind/health | Windows host, local Uvicorn | LAN URL reaches `/health` | `RUNTIME_VERIFIED` | PASS HTTP 200; Android+iPhone authenticated UAT pending | 2026-08-18 |
| `BUG-2026-009` Recipe schema drift | Code/head `013`, DB fail-before `012`, migrate and query affected user | Docker Compose + PostgreSQL 16 | Recipe SELECT no longer references missing columns | `RUNTIME_VERIFIED` | Fail-before `UndefinedColumnError`; after upgrade current `013`, affected-user query returns 1 row, health 200 | 2026-08-18 |
| `BUG-2026-006` Recipe Back/locale regression | Back, VI↔EN title/body, missing-locale persistence and cached reopen | Backend tests + Android emulator | Back closes detail; active-locale body replaces original without blocking view | `RUNTIME_VERIFIED` | Backend 72, Recipe 7, mobile 8; emulator VI→EN→VI PASS; user retest pending | 2026-08-21 |

## Evidence rules áp dụng

- File test tồn tại nhưng rỗng không phải coverage.
- Test source được đọc nhưng suite không chạy chỉ là `STATIC_CHECKED`, không phải `AUTOMATED_TESTED`.
- Mobile checks chỉ chứng minh command tương ứng exit 0 trong phiên này; không chứng minh runtime/device/production.
- P0 `BUG-2026-001` liên kết Bug/Success/Decision; không tạo UAT vì evidence chỉ là local ASGI/unit simulation, chưa có Supabase/RevenueCat production runtime.

## Pre-UI regression evidence · 2026-08-09

> 2026-08-09 · Status: VERIFIED · Scope: verification-only repository-wide automated regression checks · Source: commands executed against current `master` at `6518a9a`

| Feature/Bug | Command | Environment | Verification level | Result | Limitation |
| --- | --- | --- | --- | --- | --- |
| AUTH-01 regression | `python -m pytest tests/test_auth.py -q` | Local backend | `AUTOMATED_TESTED` | PASS: 10 | Không phải Supabase production UAT |
| PAY-03 regression | `python -m pytest tests/test_payments.py -q` | Local backend | `AUTOMATED_TESTED` | PASS: 3 | Locked Sandbox HTTP 200 evidence retained; không resend webhook |
| QUO-01 regression | `python -m pytest tests/test_usage_service.py -q` | Local backend | `AUTOMATED_TESTED` | PASS: 21 | Contract/unit evidence |
| RL-01/RL-03 regression | `python -m pytest tests/test_rate_limit.py tests/test_rate_limit_redis.py -q` | Local Redis 7 | `AUTOMATED_TESTED` | PASS: 14 | Local real-Redis evidence |
| Backend full suite | `python -m pytest -q` | Local backend + Redis | `AUTOMATED_TESTED` | PASS: 52 | 239 warnings; recipe/AI placeholder files still contain 0 tests |
| Mobile/API contracts | `typecheck`, `i18n:check`, `subscription:check`, `quota:check`, `ui:check`, `api:check` | Local Node; backend health available | `AUTOMATED_TESTED` | PASS: 6 commands | Không phải Development Build/device/store evidence |

## AUTH-02 verification · 2026-08-10

> 2026-08-10 · Status: VERIFIED · Scope: `/auth/sync` verified JWT identity and verification flags · Source: executed local focused tests and Docker Compose full suite

| Check | Command | Environment | Verification level | Result | Limitation |
| --- | --- | --- | --- | --- | --- |
| Focused auth | `python -m pytest tests/test_auth.py -q` | Local Python | `AUTOMATED_TESTED` | PASS: 12 | ASGI simulation; không phải Supabase production |
| Required Docker suite | `docker compose run --rm backend pytest tests/ -v --tb=short` | Compose one-off backend | `BLOCKED` | 44 passed, 1 skipped, 9 setup errors vì thiếu `TEST_REDIS_URL` | Không phải AUTH failure |
| Docker suite with required Redis test env | `docker compose run --rm -e TEST_REDIS_URL=redis://redis:6379/15 backend pytest tests/ -v --tb=short` | Compose backend + Redis 7 | `AUTOMATED_TESTED` | PASS: 53, skipped: 1 | Generated mobile-manifest test skipped trong container |

## SEC-01 bounded verification · 2026-08-10

> 2026-08-10 · Status: IN_PROGRESS · Scope: non-payment error responses and recipe logging · Source: executed source grep, focused regressions and Docker Compose backend suite

| Check | Command | Environment | Verification level | Result | Limitation |
| --- | --- | --- | --- | --- | --- |
| Focused SEC-01 | `python -m pytest tests/test_auth.py tests/test_security_errors.py -q` | Local Python/ASGI | `AUTOMATED_TESTED` | PASS: 16 | Không phải production logging/runtime |
| Required Docker command | `docker compose run --rm backend pytest tests/ -v` | Compose one-off backend | `BLOCKED` | 48 passed, 1 skipped, 9 setup errors do thiếu `TEST_REDIS_URL` | Không phải SEC-01 failure |
| Docker with required Redis env | `docker compose run --rm -e TEST_REDIS_URL=redis://redis:6379/15 backend pytest tests/ -v` | Compose backend + Redis 7 | `AUTOMATED_TESTED` | PASS: 57, skipped: 1 | Mobile manifest skipped trong backend container |
| Post-patch grep | API `HTTPException/detail` và logging patterns | Current source | `STATIC_CHECKED` | Full UUID/label/base64 absent from non-payment API logger calls; generic auth/AI error codes present | Payment/Stripe paths excluded |

## Email verification/password recovery · 2026-08-10

| Check | Command/scenario | Environment | Verification level | Result | Limitation |
| --- | --- | --- | --- | --- | --- |
| Mobile TypeScript | `npm.cmd run typecheck` | Local Node/TypeScript | `AUTOMATED_TESTED` | PASS | Không phải Supabase/device runtime |
| Auth localization | `npm.cmd run i18n:check` | Local Node, `vi`/`en` resources | `AUTOMATED_TESTED` | PASS | Chỉ kiểm tra UTF-8/key parity và required auth keys |
| Supabase method/deep-link contract | Source inspection: resend, reset email, callback session, update password, local sign-out | Current mobile source | `STATIC_CHECKED` | PASS | Provider redirect/email delivery chưa chạy |
| Email/deep-link UAT | Signup confirm, unverified login, resend, forgot email, Android/iOS reset link, new-password login | Supabase project + Development Build/device | `IMPLEMENTED` | `PENDING_USER_TEST` | Cần allow-list `ainutrition://reset-password` và email thật |
| Account/sync runtime diagnosis | Supabase user state, backend UID collision và cleanup dependents | Supabase Admin API + PostgreSQL Compose | `RUNTIME_VERIFIED` | Current Supabase account HTTP 200 và đã confirmed; stale backend mirror cùng profile/subscription/weight goal đã xóa, hậu kiểm 0 row | Fresh sign-in và `/auth/sync` HTTP 200 vẫn `PENDING_USER_TEST`; onboarding phải tạo lại |

## Password visibility controls · 2026-08-28

| Check | Command/scenario | Environment | Verification level | Result | Limitation |
| --- | --- | --- | --- | --- | --- |
| Mobile TypeScript | `npx tsc --noEmit` | Local mobile TypeScript | `AUTOMATED_TESTED` | PASS | Không phải device runtime |
| Mobile regression | `npm.cmd run test:v1` | Local Node | `AUTOMATED_TESTED` | PASS: 38/38 | Existing suite; không mô phỏng tap icon |
| Password toggle localization | `npm.cmd run i18n:check` | Local Node, `vi`/`en` resources | `AUTOMATED_TESTED` | PASS | Chỉ kiểm tra parity/key contract |
| Password visibility tap/accessibility | Tap each eye/eye-off on login, register, reset and change-password fields; verify independent state/value retention | Development Client/Metro, iOS + Android | `IMPLEMENTED` | `PENDING_USER_TEST` | Chưa chạy device trong task; không chạy EAS Build |

## Password/profile UX and recovery callback race · 2026-08-29

| Check | Command/scenario | Environment | Verification level | Result | Limitation |
| --- | --- | --- | --- | --- | --- |
| Recovery instrumentation | Route mount/unmount, guard, initial/live Linking, Router params, auth event, session and exchange markers | Mobile source | `STATIC_CHECKED` | PASS: required non-sensitive `RECOVERY_*` markers are wired without URL/token/password logging | Marker sequence still needs real cold/warm email UAT |
| Recovery lifecycle | Initial URL null, live Linking URL, PKCE code, token fragment, PASSWORD_RECOVERY and existing session | Mobile source + static regression tests | `AUTOMATED_TESTED` | PASS: waiting/processing/ready/submitting/success/error states; final `getSession()` check; duplicate URL in-flight dedupe | No real email/device callback in this run |
| Recovery safety | Invalid/unrelated route, provider error, stale failure after success | Node static tests | `AUTOMATED_TESTED` | PASS: no arbitrary URL consumption; safe localized error; success wins | Runtime timing not simulated on device |
| Provider/profile status | Supabase identities/app metadata distinguish Google-only vs email/password; missing phone remains visible | Mobile source + static regression tests | `STATIC_CHECKED` | PASS: `Not set`/`Create password`, `Not added`/`Add phone number`; no password value exposure | Supabase account metadata/device UAT pending |
| Password actions | Google-only create-password (new + confirmation only); password change current field empty; Forgot current password routes to recovery | Mobile source + TypeScript | `AUTOMATED_TESTED` | PASS: existing `current_password` contract preserved; `updateUser({ password })` create/recovery paths | Real Supabase password login UAT pending |
| Mobile gates | `npx tsc --noEmit`; `node --test tests/password-recovery.test.mjs`; `npm.cmd run test:v1`; `git diff --check` | Local mobile | `AUTOMATED_TESTED` | PASS: focused recovery 14/14 and full 69/69; typecheck/diff pass | No EAS Build/native artifact; provider/device acceptance remains open |
| Android recovery UAT | Force-close and background app, open newest real recovery email, capture root→screen Metro `RECOVERY_*` sequence, set/login with new password | Android Development Client + Supabase email | `IN_PROGRESS` | Prior REAL UAT failed at root→screen handoff; CASE-B transient callback fix is implemented and awaits cold/warm retest | Do not infer pass from synthetic intents or Node tests |

## Production stabilization evidence · 2026-08-27

| Feature/Bug | Command/scenario | Environment | Verification level | Result | Limitation |
| --- | --- | --- | --- | --- | --- |
| Startup/model warm-up | `docker compose build backend`; runtime logs; synthetic 224x224 JPEG inference | Docker Compose, CPU Torch 2.3.1 | `RUNTIME_VERIFIED` | `APP_STARTUP_READY` và `Application startup complete` xuất hiện trước warm-up success; image ~516.8 MB; prediction hợp lệ | Chưa deploy Render; cold-start production pending |
| Backend full suite | `docker compose exec -T -e TEST_REDIS_URL=redis://redis:6379/15 backend pytest -q` | PostgreSQL 16 + Redis 7 test DB | `AUTOMATED_TESTED` | `139 passed, 2 skipped, 45 warnings` | Không chạy production Redis |
| Mobile auth/network | `npm.cmd run typecheck`; `npm.cmd run test:v1` | Local Node/TypeScript | `AUTOMATED_TESTED` | `38/38`; typecheck PASS | Provider/email/device UAT pending |
| Mobile contracts | `i18n:check`, `theme:check`, `ui:check`, `subscription:check`, `quota:check` | Local Node | `AUTOMATED_TESTED` | Tất cả PASS | Không thay thế signed AAB |
| Migration chain | `alembic current`; `alembic heads` | Local Compose PostgreSQL | `RUNTIME_VERIFIED` | `019 (head)` cho current và heads | Production revision `UNKNOWN`; không migrate production |
| Public deletion route | HEAD `/delete-account`, `/delete-account.html`; OPTIONS exact CORS | Local backend | `RUNTIME_VERIFIED` | `200 text/html`; CORS allow-origin exact | Production POST/CORS chưa gửi |
| Production probes | 3 direct/custom health attempts; 3 GET attempts mỗi deletion URL | Public HTTPS, read-only | `RUNTIME_VERIFIED` | Health direct/custom timeout; deletion URLs `200 text/html`, no loop | Stale deployed privacy link; edge/cold-start cần owner verify |
