# Batch Food Scan bug fix và result UX

> 2026-09-11 · Record: REVIEW · Scope: Batch Food Scan API, nutrition validity, quota, result carousel, diary save and rollout · Source: user Android UAT, production OpenAPI, current source and executed local tests

## 1. Root Causes

### Not Found

Trước patch, worktree không có `POST /api/v1/ai-scan/batch` và mobile cũng không có batch caller/state. Patch thêm route cùng ordered contract `image_index/status/scan_id/model_used/result/error`. Android Development Build trỏ tới `https://nutritionhealth.id.vn/api/v1`; UAT đầu tiên bị chặn vì production cũ chưa có route. Sau khi `master` fast-forward tới `c6a813f`, probe lúc 10:41 ngày 2026-09-11 xác nhận OpenAPI trả 200, route batch đã xuất hiện và dùng `BatchScanResponse` với đúng sáu item fields. Nguyên nhân deployment mismatch đã được xử lý; AI/quota/Diary vẫn chờ authenticated UAT.

### 0 kcal

ai_service dùng data.get(field, 0) cho calories/protein/carbs/fat, còn AIScanResult cho phép calories bằng 0. Field thiếu/null vì vậy bị biến thành một result hợp lệ và UI render 0 kcal. Patch bắt buộc các field macro phải hiện diện, calories phải dương, chặn scan legacy invalid khi confirm và cập nhật lại AI food chưa verified bằng nutrition hợp lệ mới.

### Save → Diary failure

Current worktree chỉ có single confirm; không tồn tại handleConfirmAllBatch hay batch Save All để trace. Confirm cũ cũng không khóa AIScan và không xử lý repeat theo is_confirmed, nên double tap có thể tạo duplicate. Patch thêm confirmScans dùng endpoint hiện có, giữ outcome từng item, refresh Daily Summary/calendar sau response thật; backend khóa row, trả log cũ khi đã lưu và chỉ báo success sau FoodLog flush.

## 2. Architecture / Flow

Upload 1–5 ảnh → Queue preview/remove → Confirm Scan → client quota precheck → backend atomic quota reservation N → Batch API → ordered Results → horizontal Carousel → Delete local/no refund hoặc retry failed item → Save All valid/unsaved → confirm API → FoodLog flush/transaction commit → Daily Summary + calendar refresh → Food Diary.

Partial success không rollback hoặc ẩn các item success. Upload invalid không gọi AI cho item đó. Quota không đủ chặn toàn bộ AI request.

## 3. Files Changed

Production code:

- backend/app/api/v1/ai_scan.py
- backend/app/schemas/ai_scan.py
- backend/app/services/ai_service.py
- backend/app/services/usage_service.py
- mobile/app/(tabs)/scan.tsx
- mobile/lib/api.ts
- mobile/stores/foodStore.ts
- mobile/types/api.ts

Regression:

- backend/tests/test_ai_scan.py
- backend/tests/test_usage_service.py
- mobile/tests/batch-scan-flow.test.mjs

Wiki owners:

- wiki/01_PROJECT/FEATURES.md
- wiki/02_ARCHITECTURE/API_FLOW.md
- wiki/02_ARCHITECTURE/BACKEND.md
- wiki/02_ARCHITECTURE/FRONTEND.md
- wiki/02_ARCHITECTURE/DATA_FLOW.md
- wiki/03_WORKFLOWS/USER_FLOWS.md
- wiki/03_WORKFLOWS/MODULE_WORKFLOWS.md
- wiki/03_WORKFLOWS/TEST_WORKFLOW.md
- wiki/04_QUALITY/BUGS.md
- wiki/04_QUALITY/TEST_MATRIX.md
- wiki/04_QUALITY/USER_ACCEPTANCE.md
- wiki/06_REPORTS/README.md
- wiki/06_REPORTS/2026-09-11-batch-food-scan-fix.md
- wiki/07-changelog.md

## 4. Exact Fixes

- Batch endpoint giới hạn 1–5 file, validate trước quota và trả status riêng cho từng ảnh.
- Batch reserve request_count=N dưới advisory lock; completion tạo N UsageLog để số lượt không co về 1.
- Not recognized, upload, AI, timeout và request-level network/server/quota không còn gom thành Not Found.
- AI parser không còn null/missing → 0; frontend cũng từ chối result có calories không dương.
- Retry chỉ gửi lại item lỗi và tính một lượt; success item không bị gửi lại.
- Confirm dùng SELECT FOR UPDATE và is_confirmed để chống duplicate; scan legacy confirmed nhưng thiếu log có thể tạo log thật một lần.
- Save All bỏ qua failed, deleted và saved item; mỗi failure giữ unsaved và hiển thị lỗi thật.
- Daily Summary và calendar được refresh sau confirm success.
- Không thay TDEE, age, Premium policy hoặc bottom tab.

## 5. UX Changes

Queue hiển thị tối đa 5 thumbnail, cho remove trước Scan. Result dùng FlatList horizontal với pagingEnabled, giữ current index và dot indicator. Mỗi slide gồm đúng một ảnh và một AI result/error, có serving, meal, macro, Premium micronutrients, trạng thái saved và delete confirmation.

Swipe LEFT/RIGHT, not vertical.

Sticky Lưu tất cả nằm ngay trên existing Bottom Tab Navigation, disabled khi không có valid unsaved result và loading chống double tap. Xóa item cuối quay về item trước; xóa item duy nhất hiển thị empty state.

## 6. Quota Behavior

- Free = 5 scans/day.
- Premium = existing quota policy; không đổi limit/window.
- Maximum batch = 5 cho cả Free và Premium.
- 1 image = 1 usage.
- Charge tại Confirm Scan; chọn/preview/remove queue không charge.
- Insufficient quota = no AI request, no deduction.
- Retry failed item = 1 usage cho đúng một ảnh gửi lại.
- Delete result = NO REFUND.

## 7. Test Results

| Test | Expected | Actual | Status |
| --- | --- | --- | --- |
| A | 1 image → Save All → 1 Diary entry | Lần đầu fail vì production thiếu route; sau rollout người dùng xác nhận toàn flow thành công | PASS: USER_VERIFIED |
| B | 2 success; LEFT/RIGHT đúng mapping | Horizontal paging và image_index contract pass; chưa swipe device | NOT RUN DEVICE |
| C | 1 success + 1 not recognized; chỉ save success | Backend partial response test pass; Save All filter source test pass | PASS automated |
| D | Delete confirmation; quota unchanged | Alert/local deleted state; không có refund call | PASS static |
| E | Save All hai lần không duplicate | Confirm idempotency test trả FoodLog cũ | PASS automated; DB mocked |
| F | 5 images → 5 slides | Max 5 và request_count=5 contract pass; chưa render device | PARTIAL |
| G | 6 images blocked before scan | Backend 422 before quota/AI; client selection capped 5 | PASS automated |
| H | Remaining 1, send 2 → no AI/deduction | Quota denial test confirms AI not called và remaining=1 | PASS automated |
| I | Missing calories không hiện 0 kcal valid | Missing macro/calorie matrix, zero schema và legacy confirm tests pass | PASS automated |
| J | Edit age recalculates via existing TDEE | Không đổi Age/TDEE; không chạy lại device UAT trong task | NOT RUN |

Executed evidence: backend focused 36 passed; backend broad 144 passed after excluding known unrelated account/OCR files and real-Redis suite; mobile typecheck, test:v1 71/71, i18n and theme pass. Sau UAT failure, focused backend rerun đạt 12 passed và mobile batch contract đạt 2 passed. Local source/TestClient expose `/`, `/batch` and `/confirm`. Production OpenAPI trước rollout thiếu `/batch`; sau `master` commit `c6a813f`, route và exact response schema đã `RUNTIME_VERIFIED`.

## 8. Remaining Issues

- Docker Desktop daemon không chạy, nên chưa có PostgreSQL/Redis/provider runtime cho Save All → commit → Diary GET.
- Không dùng client fallback gọi lặp single-scan vì sẽ làm yếu bảo đảm quota batch nguyên tử khi quota thay đổi đồng thời.
- Android TEST A một ảnh và Save All→Diary đã user-verified sau rollout; carousel LEFT/RIGHT nhiều ảnh, partial failure, delete, idempotency và quota TEST B–J vẫn cần chạy.
- Full backend command có 4 unrelated pre-existing failures trong account/OCR, 9 real-Redis setup errors vì thiếu TEST_REDIS_URL, và một temp permission error khi không override TEMP. Broad in-scope run với workspace TEMP đạt 144 pass.
- Strict wiki audit vẫn fail do 2 orphan report, record type AUDIT_FIX và 10 stale records đã tồn tại trước task; không sửa ngoài scope. Link và metadata của các trang batch mới đều hợp lệ.
- BUG-2026-024 giữ IN_PROGRESS: UAT-BATCH-SCAN-01/TEST A đã VERIFIED, UAT-BATCH-SCAN-02/TEST B–J còn pending.

## Liên kết owner

- [Bug](../../04_QUALITY/BUGS.md)
- [API flow](../../02_ARCHITECTURE/API_FLOW.md)
- [User flow](../../03_WORKFLOWS/USER_FLOWS.md)
- [Test matrix](../../04_QUALITY/TEST_MATRIX.md)
- [User acceptance](../../04_QUALITY/USER_ACCEPTANCE.md)
