# Audit TDEE, AI và OCR · 2026-09-04

> 2026-09-04 · Record: AUDIT · Scope: TDEE/BMR/MET, activity flows, OpenAI, OCR, React Native UI và validation · Source: current source, focused tests, mobile regression and TypeScript diagnostics

## A. Audit Report

### 1. Inventory

| Hạng mục | Phát hiện | Bằng chứng |
|---|---|---|
| Frontend | Expo Router, React Native, TypeScript | `mobile/app`, `mobile/package.json` |
| Backend | FastAPI, SQLAlchemy async, Alembic | `backend/app/main.py`, `backend/app/models` |
| Database | PostgreSQL; Redis cho quota/state | `docker-compose.yml`, `backend/app/core/database.py` |
| Auth | Supabase JWT và remote verification fallback | `backend/app/core/security.py` |
| AI | OpenAI server-side cho food scan/recipe/Coach | `backend/app/services/ai_service.py`, `backend/app/api/v1/recipes.py` |
| OCR recipe | Vision OCR pipeline | `recipes.py:scan_recipe_with_ocr` |
| Calculation | Mifflin-St Jeor + legacy activity factors | `backend/app/services/calorie_calculator.py:172`, `:238` |
| Navigation/state | Expo Router, Zustand stores | `mobile/app`, `mobile/stores` |
| Safe area/keyboard | `SafeAreaProvider` và `KeyboardAvoidingView` có dùng | `mobile/app/_layout.tsx`, auth screens |

### 2. TDEE/BMR/MET

- Confirmed: backend có một calculation owner là `calculate_weight_goal` → `calculate_bmr` → `calculate_tdee`.
- Confirmed: BMR dùng Mifflin-St Jeor với kg/cm và male/female branch; `other` rơi vào branch non-female.
- Unified 2026-09-04: Đã thống nhất bộ `IntensityFactor` giữa Profile/TDEE legacy và Activity MET flow. Bỏ hoàn toàn hệ số legacy (0.85, 1.0, 1.1, 1.2), sử dụng duy nhất hệ số của Activity MET flow (`light`: 0.75, `moderate`: 1.0, `hard`: 1.3, `intense`: 1.6) đồng bộ từ `activity_calculator.py` sang `calorie_calculator.py` và mobile `ActivityHabitPicker.tsx`.
- Fixed: mobile không còn tự tính BMR; onboarding/Profile gọi `POST /activity/bmr`, còn activity values gọi `POST /activity/calculate`.
- Đã triển khai cho activity flow: MET catalog local, custom-name lookup, AI-only-MET fallback và deterministic session/EEEdaily calculation trong `activity_calculator.py`.
- Pickleball thuộc nhóm `sports`, dùng local MET `4.5` và có nhãn VI/EN.

### 3. Activity flows

`sedentary` được nhận diện, reset session/minute về `0`, ẩn các picker session/minutes/intensity ở mobile; `/activity/calculate` trả `EEEdaily = 0` và `TDEE = BMR * 1.2`. Activity `other` hiển thị input tên, gọi `/activity/calculate`, lookup local trước và fallback AI khi không có. Nhóm `sports` có Pickleball.

### 4. AI/OpenAI

OpenAI key được đọc từ backend settings; không có key trong mobile source. Food scan trước đây dựng model từ `dict.get` và `json.loads` không kiểm soát. Đã sửa: timeout `AI_SCAN_TIMEOUT_SECONDS`, `AIScanResult.model_validate`, bắt malformed/empty/wrong-shape payload; route chuyển lỗi provider thành `502 analysis_unavailable`. Recipe request có JSON parsing/schema ở các boundary hiện có. Fallback provider là local model cho food scan; không có fallback MET vì feature chưa tồn tại.

### 5. OCR recipe

Đã triển khai `scan_recipe_with_ocr`: image → OpenAI vision transcription (`raw_text`) → `RecipeOCRTextResponse` validation → recipe JSON parse → `RecipeGeneratedResponse` validation → review UI. Empty/malformed OCR hoặc recipe JSON trả lỗi 422 có kiểm soát.

### 6. React Native UI/UX

`SafeAreaProvider`, `useSafeAreaInsets` và `KeyboardAvoidingView` đã hiện diện ở các flow chính. Chưa có device UAT trong run này cho Android insets, keyboard, rotation hoặc visual scroll behavior; chỉ static/type/mobile contract evidence.

## B. Changes Made

- `backend/app/core/security.py`: thêm `Authorization: Bearer <service key>` cho Supabase Admin delete request.
- `backend/app/core/config.py`: thêm timeout `AI_SCAN_TIMEOUT_SECONDS` mặc định 15 giây.
- `backend/app/services/ai_service.py`: truyền timeout vào OpenAI client; parse và validate bằng `AIScanResult.model_validate`; fail closed cho payload lỗi.
- `backend/tests/test_ai_scan.py`: thêm 2 case malformed/incomplete response.
- `backend/tests/test_activity_flows.py`: thêm test Pickleball local MET; tổng focused activity `6 passed`.
- `backend/app/schemas/activity.py`, `backend/app/services/activity_calculator.py`, `backend/app/api/v1/activity.py`: MET catalog, deterministic calculator, validated AI fallback và endpoint.
- `backend/app/schemas/recipe.py`, `backend/app/api/v1/recipes.py`: OCR schemas/pipeline/endpoint.
- `backend/tests/test_activity_flows.py`, `backend/tests/test_recipe_ocr.py`: test riêng cho bốn flow bắt buộc.
- `mobile/components/ui/ActivityHabitPicker.tsx`, `mobile/app/(auth)/onboarding.tsx`, `mobile/lib/api.ts`, `mobile/app/(tabs)/recipes.tsx`: custom activity wiring và OCR scan UI.
- `backend/.env.example`: công bố biến timeout không chứa secret.

## C. Validation

- `tests/test_account.py::test_supabase_delete_encodes_identity_and_accepts_idempotent_not_found`: `1 passed`.
- `tests/test_ai_scan.py`: `5 passed`.
- `mobile npm.cmd run test:v1`: `69 passed`.
- `mobile npx.cmd tsc --noEmit`: pass.
- Diagnostics của bốn file backend/test sửa: không có lỗi.
- Full backend: không đạt clean run; Redis integration bị 7 setup errors do thiếu `TEST_REDIS_URL`. Baseline cũng có 1 failure header, đã được sửa và regression pass.

## D. Remaining Issues

1. Profile snapshot vẫn dùng legacy `calculate_tdee`; cần business approval nếu muốn chuyển toàn bộ profile calculation sang MET engine mới.
2. OCR transcription dùng OpenAI vision, chưa có native OCR engine độc lập; cần quyết định nếu sản phẩm bắt buộc Tesseract/on-device OCR.
3. `backend/.env` trong working tree từng chứa secret thực tế. Cần owner rotate/revoke key và xác nhận file không bị commit/lộ trong history.
4. Cần chạy Redis integration với isolated `TEST_REDIS_URL` và device/UAT cho keyboard, safe area và live provider.

## E. Updated Technical Report

Implementation status hiện tại: BMR/TDEE legacy đã triển khai; activity MET engine và cả bốn flow bắt buộc đã có code và test riêng pass. Chưa có bằng chứng production/provider/device đủ để nâng UAT thành verified.

| Feature | Status | Evidence | Verified by |
|---|---|---|---|
| BMR | Hoàn thành | `calculate_bmr`, `/activity/bmr` | `test_calorie_calculator.py`, TypeScript pass |
| TDEE | Implemented, legacy factor | `calculate_tdee` | `test_calorie_calculator.py` |
| MET/EEEdaily | Hoàn thành | `calculate_activity_tdee` | `test_activity_flows.py` |
| No exercise | Hoàn thành | `ActivityHabitPicker`, `/activity/calculate` | `test_no_exercise_sets_zero_eee_and_bmr_based_tdee` |
| Custom activity | Hoàn thành | `lookup_activity_met`, custom input | `test_custom_activity_uses_local_lookup_without_ai` |
| AI MET fallback | Hoàn thành | `resolve_activity_met` | `test_custom_activity_uses_validated_ai_met_and_engine` + invalid case |
| AI food scan | Implemented with validation | `analyze_food_image` | `test_ai_scan.py` 5/5 |
| OCR recipe | Hoàn thành | `extract_recipe_ocr_text`, `parse_recipe_ocr_text`, `/recipes/scan-ocr` | `test_ocr_pipeline_extracts_text_then_validates_recipe` + error cases |
| Safe Area | Implemented in code | `SafeAreaProvider`, insets | Type/source checks |
| Keyboard | Implemented in code | `KeyboardAvoidingView` | Type/source checks |
| Error handling | Partial, improved AI boundary | route 502 + schema validation | Focused tests |