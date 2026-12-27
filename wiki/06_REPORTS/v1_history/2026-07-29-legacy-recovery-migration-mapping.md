# Recovery review và mapping migration legacy wiki

> 2026-07-29 · Record: MAPPING · Scope: legacy-recovery-migration-review · Source: user constraints, commit 4845020, current code/config/migrations/tests, legacy wiki, canonical wiki skeleton

## Kết luận điều hành

- Baseline được xác nhận tại `HEAD=4845020958d8c62858518b02c0d751cafe6af47e`; working tree sạch trước review.
- Đã đọc đủ 10 trang legacy được yêu cầu và toàn bộ cấu trúc `wiki/00_INDEX.md`, `wiki/01_PROJECT/` đến `wiki/06_REPORTS/`.
- Wiki mới hiện chủ yếu là skeleton/owner pages. Chưa có bằng chứng để coi nội dung legacy đã được merge vào các owner page.
- Drift nghiêm trọng nhất nằm ở quota AI, migration `009`/`012`, auth verification, API usage, payment/subscription fields và coverage test.
- Không suy ra lịch sử chấp thuận, quyết định sản phẩm, runtime success, user acceptance hay production state từ code.
- Không chạy bootstrap, không chạy migration inventory tự động, không archive/xóa/merge và không sửa application code.

## Quy ước phân loại

| Nhãn | Nghĩa trong report này |
|---|---|
| `PRESERVE` | Giữ nguyên như bằng chứng lịch sử/ngữ cảnh; không tự nâng thành trạng thái hiện hành. |
| `CODE_CONFIRMED` | Code/config/migration hoặc test hiện tại xác nhận tĩnh; không đồng nghĩa runtime/user/production verified. |
| `UPDATE` | Có phần đúng nhưng thiếu hoặc cần viết lại theo hiện trạng. |
| `STALE` | Không còn mô tả đúng trạng thái hiện hành. |
| `CONFLICT` | Mâu thuẫn trực tiếp với code/config/migration/test hiện tại hoặc trạng thái recovery do người dùng cung cấp. |
| `UNKNOWN` | Cần runtime, dữ liệu DB, quyết định đã chấp thuận hoặc user acceptance; không thể suy ra từ repository. |

Khi một heading chứa nhiều loại claim, report tách thành các dòng con. `CODE_CONFIRMED` chỉ là static evidence.

## Bằng chứng hiện trạng

### Code, config và migration

- Stack và local infra: `docker-compose.yml`, `backend/Dockerfile`, `backend/requirements.txt`, `mobile/package.json`, `mobile/app.json`, `mobile/eas.json`.
- Auth: `backend/app/core/security.py` hỗ trợ HS256 local, ES256/RS256 JWKS và remote fallback; không còn chỉ có một đường verify bằng service key.
- API router hiện có thêm `profile/validate-deadline`, `payments/usage` và `usage/summary`: `backend/app/api/router.py`, `backend/app/api/v1/profile.py`, `payments.py`, `usage.py`.
- Alembic có chuỗi `001`–`012`. `009` thêm RevenueCat/usage; `012` thêm atomic quota reservations và `subscriptions.current_period_start`.
- Quota hiện do `backend/app/policies/quota_manifest.py` và `backend/app/services/usage_service.py` quản lý. Không còn `AI_SCAN_FREE_LIMIT_ENABLED` hoặc `AI_SCAN_DAILY_FREE_LIMIT` trong config.
- Mobile có `usageStore.ts`, `lib/quota.ts` và manifest quota sinh từ backend; Profile, Scan, Recipes và Paywall cùng dùng contract quota mới.

### Tests và mức xác minh

| Nguồn | Kết quả review |
|---|---|
| `backend/tests/test_auth.py` | Có 6 test functions; bao phủ health/unauth và ba đường verify token ở mức source. |
| `backend/tests/test_calorie_calculator.py` | Có 4 test functions cho calorie/weight-goal calculation. |
| `backend/tests/test_payments.py` | Có 3 test functions cho lỗi cấu hình và product mapping. |
| `backend/tests/test_usage_service.py` | Có 14 test functions; bao phủ policy, reset windows, structured 429, API metadata và manifest sync. |
| `backend/tests/test_ai_scan.py` | File rỗng; không có test case. |
| `backend/tests/test_foods.py` | File rỗng; không có test case. |
| `python -m pytest tests -q` | Không collect được do local Python thiếu `httpx`, `pydantic_settings` và plugin asyncio; không có kết quả pass/fail của suite. |
| Mobile checks | `typecheck`, `i18n:check`, `ui:check`, `subscription:check`, `quota:check` đều pass trong phiên review. |

Không chạy Docker/backend runtime, Alembic against database, Expo runtime, camera, purchase/restore hay user test.

## Mapping chi tiết 10 trang legacy

### `wiki/00-overview.md`

| Section | Phân loại | Canonical owner đề xuất | Căn cứ và cách merge |
|---|---|---|---|
| `Tên dự án` | `CODE_CONFIRMED` | `01_PROJECT/OVERVIEW.md` | Tên khớp `README.md` và `mobile/app.json`. |
| `Mục đích` — phạm vi chức năng | `UPDATE` | `01_PROJECT/OVERVIEW.md`, `01_PROJECT/FEATURES.md` | Auth, onboarding, dashboard, diary, scan, recipes, profile và subscription có implementation; “định hướng AI coach” là ý định sản phẩm, không được suy ra là kế hoạch đã chấp thuận. |
| `Mục đích` — các claim “hoạt động/chạy” ngày 2026-07-23 | `UNKNOWN` | `04_QUALITY/USER_ACCEPTANCE.md`, `RELEASE_STATUS.md` | Static code không xác nhận runtime, device, store hoặc user acceptance. Giữ ngày và nguồn nếu nhập làm historical evidence. |
| `Tech stack` | `UPDATE` | `OVERVIEW.md`, `SYSTEM_MAP.md`, `INTEGRATIONS.md` | Phần lớn đúng; auth đã có local/JWKS; local `.pth` đang được load/use chứ không chỉ “giai đoạn sau”; Redis chỉ có infra, chưa thấy consumer trong app; quota/usage mới chưa có. |
| `Cấu trúc thư mục cấp cao` | `UPDATE` | `SYSTEM_MAP.md` | Sơ đồ chỉ nói migration `001`–`003`, trong khi hiện có `001`–`012`; thiếu policies/usage/quota và mobile quota modules. |
| `Cách chạy local / Backend bằng Docker` | `CODE_CONFIRMED` | `OVERVIEW.md`, `BACKEND.md` | Command, service names và port khớp `docker-compose.yml`. Runtime chưa được chạy trong review. |
| `Cách chạy local / Database Docker trong pgAdmin` | `CODE_CONFIRMED` | `DATA_FLOW.md` hoặc runbook liên kết từ `OVERVIEW.md` | Host port/database/user khớp Compose; không xác nhận dữ liệu DB đang chạy. |
| `Cách chạy local / Frontend web` | `CODE_CONFIRMED` | `FRONTEND.md` | `web`/`web:clear` gọi `mobile/scripts/start-web.js`, default port 3000. |
| `Biến môi trường quan trọng / Backend` | `CONFLICT` | `BACKEND.md`, `INTEGRATIONS.md`, `RISKS.md` | `SUPABASE_JWT_SECRET` hiện là đường verify hợp lệ; hai biến `AI_SCAN_FREE_LIMIT_*` không còn trong `Settings`; thiếu RevenueCat product aliases và quota policy hiện hành. |
| `Biến môi trường quan trọng / Frontend` | `UPDATE` | `FRONTEND.md`, `INTEGRATIONS.md` | Cần thêm `EXPO_PUBLIC_API_URL_NATIVE` và RevenueCat product aliases; `EXPO_PUBLIC_APP_SCHEME` không có consumer hiện tại, scheme nằm trong `app.json`. |

### `wiki/01-architecture.md`

| Section | Phân loại | Canonical owner đề xuất | Căn cứ và cách merge |
|---|---|---|---|
| `Sơ đồ layer` | `UPDATE` | `02_ARCHITECTURE/SYSTEM_MAP.md` | Boundary tổng thể còn đúng; Supabase verify cần biểu diễn local/JWKS/remote; local PTH không còn “future”; thêm quota policy/reservation/usage; Redis là deployed dependency nhưng app usage chưa xác nhận. |
| `Trách nhiệm chính` | `UPDATE` | `SYSTEM_MAP.md`, `FRONTEND.md`, `BACKEND.md`, `DATA_FLOW.md` | Thiếu `usageStore`, quota policy, `UsageLog`, `QuotaReservation`, RevenueCat events và endpoint usage. |
| `Mẫu giao tiếp / Auth` | `CONFLICT` | `API_FLOW.md` | Backend không luôn gọi `/auth/v1/user`; có local JWT/JWKS trước remote fallback. |
| `Mẫu giao tiếp / DB transaction` | `CODE_CONFIRMED` | `DATA_FLOW.md`, `BACKEND.md` | `get_db` commit/rollback theo request. Quota service có các transaction ngắn và commit riêng cần ghi thêm. |
| `Mẫu giao tiếp / Dashboard` | `CODE_CONFIRMED` | `FRONTEND.md`, `USER_FLOWS.md` | Home lấy daily summary và profile. |
| `Mẫu giao tiếp / Profile update` | `STALE` | `API_FLOW.md`, `USER_FLOWS.md` | Profile hiện dùng `PUT /profiles/me`, `PUT /profile/weight-goal`, deadline validation; chỉ onboarding dùng `POST /auth/onboarding`. |
| `Mẫu giao tiếp / Settings` | `CODE_CONFIRMED` | `FRONTEND.md`, `USER_FLOWS.md` | Hidden tab route và entry từ Profile còn đúng. |
| `Mẫu giao tiếp / Native payment` | `UPDATE` | `API_FLOW.md`, `INTEGRATIONS.md`, `USER_FLOWS.md` | Purchase/restore/sync có code; cần thêm product mapping, fail-closed quota plan và refresh usage. Device outcome vẫn `UNKNOWN`. |
| `Mẫu giao tiếp / Web payment` | `CODE_CONFIRMED` | `FRONTEND.md`, `INTEGRATIONS.md` | Web checkout URL helper và Scan `PaywallModal` vẫn tồn tại. |
| `Module lõi` | `UPDATE` | `SYSTEM_MAP.md`, `BACKEND.md`, `FRONTEND.md`, `MODULE_WORKFLOWS.md` | Thiếu `usage.py`, `usage_service.py`, `quota_manifest.py`, `usageStore.ts`, `lib/quota.ts`; mô tả Profile cũ. |
| `Dịch vụ bên ngoài` | `UPDATE` | `INTEGRATIONS.md`, `RISKS.md` | Integration code xác nhận Supabase/OpenAI/Stripe/RevenueCat; “đang dùng thật” và merchant suitability không được code xác nhận; Anthropic/S3 chỉ có dependency/config, chưa có service consumer. |
| `Hạ tầng local` | `CODE_CONFIRMED` | `SYSTEM_MAP.md`, `BACKEND.md`, `TEST_WORKFLOW.md` | Compose, Dockerfile, launcher và CI file tồn tại; CI không được chạy trong review. |

### `wiki/02-database.md`

| Section | Phân loại | Canonical owner đề xuất | Căn cứ và cách merge |
|---|---|---|---|
| `Cập nhật 011 - i18n và bảo mật user` | `CODE_CONFIRMED` | `DATA_FLOW.md`, `BACKEND.md` | Migration/model xác nhận phone, verification flags, locale và `language_packs`. |
| `Tổng quan` — PostgreSQL/Supabase ownership | `CODE_CONFIRMED` | `DATA_FLOW.md` | Identity và business DB boundary khớp code. |
| `Tổng quan` — bảng migration hiện tại | `UPDATE` | `DATA_FLOW.md`, `BACKEND.md` | Thiếu `009_revenuecat_usage_limits.py`, `011` trong bảng tổng, và `012_atomic_ai_quota_reservations.py`. |
| `Bảng chính` | `UPDATE` | `DATA_FLOW.md` | Thiếu `language_packs`, `revenuecat_events`, `usage_logs`, `quota_reservations`; “54 món đã seed” chỉ xác nhận được CSV/script 54 rows, không xác nhận DB runtime. |
| `Cột quan trọng` | `UPDATE` | `DATA_FLOW.md` | Thiếu user security fields, RevenueCat period/product/store fields và toàn bộ usage/reservation fields. |
| `Quan hệ` | `UPDATE` | `DATA_FLOW.md` | Quan hệ legacy còn đúng; thiếu ownership/cascade của usage logs, quota reservations và RevenueCat events/subscription data. |
| `Enum` | `UPDATE` | `DATA_FLOW.md` | Thiếu `grace_period`, `billing_issue`, `subscription_store`, `usage_action_type`, `usage_pool_type`, `quota_reservation_status`. |
| `Index đáng chú ý` | `UPDATE` | `DATA_FLOW.md` | Thiếu các index của subscriptions RevenueCat, revenuecat events, usage logs, quota reservations và language packs. |
| `Lưu ý drift` — computed totals, scan tracking, weight goals, recipe log, recipe redo, Docker | `CODE_CONFIRMED` | `DATA_FLOW.md`, `MODULE_WORKFLOWS.md` | Các invariant này còn được code/model/migration xác nhận. |
| `Lưu ý drift` — DB thực tế đã seed/đã migrate | `UNKNOWN` | `TEST_MATRIX.md`, release/run report | Repository chỉ xác nhận dataset/script/migrations, không xác nhận state của database đang chạy. |
| `Lưu ý drift` — coverage sau migration 008 | `UPDATE` | `DATA_FLOW.md`, `RISKS.md` | Cần bổ sung `009`–`012`, atomic reservations và fail-closed unknown product mapping. |

### `wiki/03-api.md`

| Section | Phân loại | Canonical owner đề xuất | Căn cứ và cách merge |
|---|---|---|---|
| `Base URL` | `CODE_CONFIRMED` | `API_FLOW.md` | Prefix `/api/v1`, backend port và mobile env base URL khớp code/config. |
| `i18n và ngôn ngữ` | `UPDATE` | `API_FLOW.md`, `INTEGRATIONS.md` | Header/AI locale flow đúng; hai language endpoints hiện public, trái cột `Auth: Có`; response identify có thêm local recognition fields. |
| `Xác thực` | `UPDATE` | `API_FLOW.md`, `BACKEND.md` | Bearer injection đúng; verify phải mô tả HS256, JWKS và remote fallback thay vì chỉ service-key endpoint. |
| `Endpoint theo nhóm` | `UPDATE` | `API_FLOW.md` | Thiếu `POST /profile/validate-deadline`, `GET /payments/usage`, `GET /usage/summary`; language auth sai; quota semantics của scan/recipes đã đổi. |
| `Request/response đáng chú ý` | `UPDATE` | `API_FLOW.md` | Các child contract phần lớn đúng nhưng thiếu quota, usage và các field mới. |
| `RevenueCat entitlement và sync` | `CODE_CONFIRMED` | `API_FLOW.md`, `INTEGRATIONS.md` | ID match, 403/502/503 và sync flow có code; response subscription hiện giàu field hơn. Runtime RevenueCat là `UNKNOWN`. |
| `POST /auth/sync` | `CODE_CONFIRMED` | `API_FLOW.md` | Body, phone normalization/masking và UID match khớp schema/route. |
| `POST /auth/onboarding` | `UPDATE` | `API_FLOW.md`, `USER_FLOWS.md` | Core behavior đúng; request hiện có detailed activity fields và validation/calculation path mới. |
| `PUT /profiles/me` | `CODE_CONFIRMED` | `API_FLOW.md` | Age/locale/profile update và recalculate behavior có code. |
| `PUT /profile/weight-goal` | `UPDATE` | `API_FLOW.md` | Cần thêm detailed activity fields và deadline-validation relationship. |
| `GET /profile/weight-goal/active` | `UPDATE` | `API_FLOW.md` | Không chỉ 404: endpoint có thể rebuild active snapshot từ profile đủ dữ liệu. |
| `GET /profile/weight-goal/history` | `CODE_CONFIRMED` | `API_FLOW.md` | Owner filter và `calculated_at DESC` khớp code. |
| `GET /foods/search` | `CODE_CONFIRMED` | `API_FLOW.md`, `DATA_FLOW.md` | Search, dedup, limit và `vn-*` result khớp code. |
| `GET /food-logs/daily` | `CODE_CONFIRMED` | `API_FLOW.md`, `DATA_FLOW.md` | SUM computed totals và UTC+7 boundary khớp code. |
| `GET /food-logs/dates-with-logs` | `CODE_CONFIRMED` | `API_FLOW.md` | Group theo `Asia/Ho_Chi_Minh` và ratio khớp code. |
| `POST /food-logs` | `CODE_CONFIRMED` | `API_FLOW.md` | Backend compute totals từ nutrition per 100g. |
| `POST /food-logs/from-recipe` | `CODE_CONFIRMED` | `API_FLOW.md`, `DATA_FLOW.md` | Option B đang được implement: calories theo serving, macros bằng 0. Đây là code outcome, không phải bằng chứng quyết định sản phẩm đã chấp thuận. |
| `POST /ai-scan/` | `CONFLICT` | `API_FLOW.md`, `BACKEND.md`, `RISKS.md` | Inference local→GPT còn đúng; quota flag, premium unlimited, `999`, daily `ai_scans` counting và environment-based mock không còn là contract hiện hành. Current path dùng atomic reservation, policy plan và structured 429. |
| `POST /ai-scan/confirm` | `CODE_CONFIRMED` | `API_FLOW.md`, `DATA_FLOW.md` | Resolve/reuse food, scan tracking, log totals và owner check còn đúng. |
| `/recipes` | `UPDATE` | `API_FLOW.md`, `MODULE_WORKFLOWS.md` | CRUD/generation/optimization/pin còn đúng; thiếu shared quota pool/reservations, local identify response, nutrition reference và richer optimize request/response. |
| `Lỗi chung` | `UPDATE` | `API_FLOW.md` | Nhiều lỗi vẫn dùng `detail`, nhưng quota 429 có structured object; không thể mô tả mọi lỗi là một string. |
| `Quota` | `CONFLICT` | `BACKEND.md`, `API_FLOW.md`, `DATA_FLOW.md`, `RISKS.md` | Toàn bộ cờ enable/disable và unlimited premium đã bị thay bởi manifest version `2026-07-29`, plan windows, usage logs và reservations. |

### `wiki/04-flows.md`

| Section | Phân loại | Canonical owner đề xuất | Căn cứ và cách merge |
|---|---|---|---|
| `Auth và sync user / Mô tả` | `UPDATE` | `USER_FLOWS.md`, `API_FLOW.md` | Boundary đúng; verify mechanism và stale-email merge cần cập nhật. |
| `Auth và sync user / Bước chính` | `UPDATE` | `USER_FLOWS.md` | Core flow đúng; security step không còn remote-only; auth service còn recover duplicate/stale user references. |
| `Auth và sync user / Edge cases` | `UPDATE` | `USER_FLOWS.md`, `RISKS.md` | Service key không bắt buộc cho local/JWKS success path; phone/email conflict recovery chưa có. |
| `Onboarding và cập nhật Profile / Mô tả` | `UPDATE` | `USER_FLOWS.md` | Onboarding và Profile cùng thay đổi goal nhưng dùng endpoint khác nhau. |
| `Onboarding và cập nhật Profile / Bước chính` | `STALE` | `USER_FLOWS.md`, `MODULE_WORKFLOWS.md` | Profile không còn gọi `completeOnboarding`; dùng profile/weight-goal APIs. |
| `Onboarding và cập nhật Profile / File liên quan` | `UPDATE` | `MODULE_WORKFLOWS.md` | Cần thêm `profile.py`, `profiles.py`, `weight_goal_service.py`, `calorie_calculator.py`. |
| `Home Dashboard / Mô tả` | `UPDATE` | `FRONTEND.md`, `USER_FLOWS.md` | Dashboard là responsive Expo screen, không nên mô tả chỉ là web layout. |
| `Home Dashboard / Panel hiện có` | `CODE_CONFIRMED` | `FRONTEND.md` | Calories, macros, meals, coach copy, weight và recommendation data paths tồn tại; recommendation vẫn local copy. |
| `Home Dashboard / Bước chính` | `CODE_CONFIRMED` | `USER_FLOWS.md` | Daily summary/profile combination và navigation khớp code. |
| `Food Logging / Mô tả` | `CODE_CONFIRMED` | `USER_FLOWS.md`, `DATA_FLOW.md` | Diary/Scan write và Home read flow còn đúng. |
| `Food Logging / Bước chính` | `CODE_CONFIRMED` | `MODULE_WORKFLOWS.md` | Search/create/sum/delete paths khớp current code. |
| `Food Logging / Edge cases` | `CODE_CONFIRMED` | `TEST_MATRIX.md` | Validation/ownership behavior có static code; automated coverage trong `test_foods.py` hiện không có. |
| `AI Scan / Mô tả` | `UPDATE` | `USER_FLOWS.md`, `API_FLOW.md` | Local/GPT flow đúng; quota phải thay bằng policy/reservation. |
| `AI Scan / Bước chính` | `CONFLICT` | `MODULE_WORKFLOWS.md`, `DATA_FLOW.md` | Steps về feature flag, daily count và dev mock không còn đúng; cần thêm reserve→complete/refund và usage refresh. |
| `AI Scan / Confirm scan và tích lũy DB` | `CODE_CONFIRMED` | `DATA_FLOW.md`, `MODULE_WORKFLOWS.md` | Persistence/log refresh core còn đúng. |
| `AI Scan / Edge cases` | `UPDATE` | `RISKS.md`, `TEST_MATRIX.md` | Cần thay quota/error contract và tách config-disabled mock khỏi `ENVIRONMENT=development`. |
| `AI Scan / Kết quả test C1-9 ngày 2026-07-06` | `PRESERVE` | point-in-time report hoặc archive sau merge | Giữ nguyên như legacy reported evidence có ngày; không dùng làm current verification hay user acceptance. |
| `Profile và Settings / Mô tả` | `CODE_CONFIRMED` | `USER_FLOWS.md`, `FRONTEND.md` | Boundary UI còn đúng. |
| `Profile và Settings / Bước chính` | `STALE` | `USER_FLOWS.md` | Profile save không còn đi qua một `POST /auth/onboarding`; hiện có nhiều update paths và usage panel. |
| `Subscription / Mô tả` | `UPDATE` | `USER_FLOWS.md`, `INTEGRATIONS.md` | Single paywall/native-vs-web còn đúng; allowance và current-plan behavior đã mở rộng. |
| `Subscription / Native purchase` | `CODE_CONFIRMED` | `USER_FLOWS.md`, `API_FLOW.md` | Store orchestration có code; purchase success trên thiết bị vẫn `UNKNOWN`. |
| `Subscription / Entry point và web` | `UPDATE` | `FRONTEND.md`, `USER_FLOWS.md` | Entry points còn đúng; Recipes cũng xử lý structured quota và usage refresh. |
| `Subscription / Giới hạn kiểm thử` | `PRESERVE` | `TEST_MATRIX.md`, `USER_ACCEPTANCE.md` | Giữ cảnh báo device test; các claim pass lịch sử không thay thế kết quả phiên này. |

### `wiki/05-modules.md`

| Section | Phân loại | Canonical owner đề xuất | Căn cứ và cách merge |
|---|---|---|---|
| `Backend core` | `UPDATE` | `BACKEND.md`, `MODULE_WORKFLOWS.md` | Core modules đúng; security responsibility remote-only đã stale. |
| `Backend API/service / i18n, Settings, Account Security` | `UPDATE` | `BACKEND.md`, `FRONTEND.md`, `API_FLOW.md` | Flow chính đúng; language endpoints public và AI/local recognition contract cần bổ sung. |
| `Backend API/service` | `UPDATE` | `BACKEND.md`, `API_FLOW.md`, `MODULE_WORKFLOWS.md` | Thiếu usage API/service, quota policy/reservation, deadline endpoint và richer payment mapping. |
| `Backend models` | `UPDATE` | `DATA_FLOW.md` | Thiếu `LanguagePack`, `RevenueCatEvent`, `UsageLog`, `QuotaReservation`; Subscription fields/status mới chưa có. |
| `Mobile stores/libs` | `UPDATE` | `FRONTEND.md`, `MODULE_WORKFLOWS.md` | Thiếu `usageStore.ts`, `lib/quota.ts`, generated quota policy và native API URL resolution. |
| `Mobile screens` | `UPDATE` | `FRONTEND.md`, `USER_FLOWS.md` | Nhiều mô tả còn đúng; Profile/Paywall/Scan/Recipes cần quota usage/current-plan updates. |
| `Recent onboarding update` | `CODE_CONFIRMED` | `FRONTEND.md`, `MODULE_WORKFLOWS.md` | Deadline validation và activity calculation paths tồn tại trong backend/mobile. |
| `UI components` | `UPDATE` | `FRONTEND.md` | Component list đúng; `CalendarPicker` hiện dùng `markingType="period"`, không phải chỉ dot; cần phản ánh i18n hiện tại. |
| `Payment/Paywall` | `CONFLICT` | `FRONTEND.md`, `INTEGRATIONS.md`, `RISKS.md` | Metadata `100/100+100/60+300` không còn là source trình bày; Paywall dùng generated quota policy với scan/recipe allowances theo plan. Các rule store price/lock/legal link còn đúng. |

### `wiki/06-conventions.md`

| Section | Phân loại | Canonical owner đề xuất | Căn cứ và cách merge |
|---|---|---|---|
| `Code style` | `UPDATE` | `TEST_WORKFLOW.md`, `BACKEND.md`, `FRONTEND.md` | Stack patterns đúng; test/check set hiện rộng hơn typecheck; “web dashboard” không nên là convention toàn frontend. |
| `Auth/security` | `CONFLICT` | `BACKEND.md`, `RISKS.md` | Câu “backend dùng service key để verify” thiếu local/JWKS; secret boundary vẫn đúng. |
| `Database local` | `CODE_CONFIRMED` | `DATA_FLOW.md` hoặc runbook | Compose values khớp source. |
| `Chạy local` | `CODE_CONFIRMED` | `OVERVIEW.md`, `TEST_WORKFLOW.md` | Commands/launcher khớp source; runtime chưa được xác minh. |
| `Thêm/sửa model và migration` — workflow kỹ thuật | `CODE_CONFIRMED` | `TEST_WORKFLOW.md`, `BACKEND.md` | Model import/Alembic commands phù hợp repo. |
| `Thêm/sửa model và migration` — wiki owner legacy | `STALE` | IA mới | Không tiếp tục mặc định owner là `02-database.md`/`07-changelog.md` sau migration. |
| `Thêm/sửa API` — workflow kỹ thuật | `CODE_CONFIRMED` | `TEST_WORKFLOW.md`, `BACKEND.md` | Router/dependency/service/schema/client contract phù hợp. |
| `Thêm/sửa API` — wiki owner legacy | `STALE` | `API_FLOW.md`, feature/Test Matrix owners | Mapping flat wiki không còn là target architecture. |
| `UI/UX frontend` | `UPDATE` | `FRONTEND.md` | Profile/Settings/tab rule còn đúng; code hiện dùng i18n Unicode, nên convention “tiếng Việt không dấu/ASCII” đã stale. |
| `Test/check` | `UPDATE` | `TEST_WORKFLOW.md`, `TEST_MATRIX.md` | Commands legacy còn hữu ích; cần thêm mobile i18n/UI/subscription/quota checks và ghi rõ hai backend test files rỗng. |
| `Quy tắc đồng bộ wiki` | `STALE` | `AGENTIC_WORKFLOW.md`, `TEST_WORKFLOW.md` | Phải thay flat-page mapping bằng owner-based Wiki Gate; không tự append legacy changelog cho mọi update. |

### `wiki/07-changelog.md`

| Section | Phân loại | Canonical owner đề xuất | Căn cứ và cách merge |
|---|---|---|---|
| Toàn bộ bảng đến 2026-07-23 | `PRESERVE` | historical report/archive sau khi link được bảo toàn | Đây là nguồn lịch sử legacy. Không suy ra các dòng “verified/pass/hoạt động” thành UAT hoặc current verification. |
| Độ phủ hiện trạng sau 2026-07-23 | `UPDATE` | report migration; sau duyệt có thể link từ owner pages | Chưa ghi các thay đổi quota/subscription/auth/migration `012` ngày 2026-07-29. Không append trong task này. |

### `wiki/08-d1-redo-recipes-spec.md`

| Section | Phân loại | Canonical owner đề xuất | Căn cứ và cách merge |
|---|---|---|---|
| Intro và `Mục tiêu` — mô tả “D1 hiện tại” | `STALE` | historical report/archive | Schema/routes/screens thủ công mô tả pre-redo, không phải current state. |
| `Mục tiêu` — target redo | `CODE_CONFIRMED` | `FEATURES.md`, `DATA_FLOW.md`, `API_FLOW.md`, `FRONTEND.md` | Phần lớn target đã có implementation; current feature đã tiếp tục phát triển vượt spec. |
| `File đã đọc` | `PRESERVE` | historical provenance | Giữ như provenance của handoff; một số old mobile routes/components không còn tồn tại. |
| `Ràng buộc quan trọng` | `UPDATE` | `RISKS.md`, `DEPRECATED.md` | Weight-goal invariants và Option B outcome còn đúng; “recipe service chưa có” và migration head `007` đã stale. |
| `Backend target design / Model Recipe` | `CODE_CONFIRMED` | `DATA_FLOW.md` | Current model khớp các cột target. |
| `Backend target design / Schemas` | `UPDATE` | `API_FLOW.md` | Current schemas giàu hơn: locale, ingredients, nutrition reference, recognition source và optimization fields. |
| `Backend target design / API` | `UPDATE` | `API_FLOW.md` | CRUD/pin/generate/optimize đúng; thêm identify/generate-name/quota reservation và richer contracts. |
| `Backend target design / GPT service` | `STALE` | `BACKEND.md`, `DEPRECATED.md` | Gợi ý tách `recipe_ai_service.py` không được implement; OpenAI/prompt helpers vẫn ở `recipes.py`. Không biến đề xuất cũ thành quyết định. |
| `Backend target design / Optimize profile context` | `CODE_CONFIRMED` | `MODULE_WORKFLOWS.md`, `API_FLOW.md` | `build_profile_context` dùng profile và active goal, không block khi thiếu. |
| `Frontend target design / File strategy` | `CODE_CONFIRMED` | `FRONTEND.md`, `DEPRECATED.md` | Current app giữ tab `recipes.tsx`; old create/detail/RecipeForm không còn trong repo. Lý do product vẫn `UNKNOWN`. |
| `Frontend target design / API client/types` | `UPDATE` | `FRONTEND.md`, `API_FLOW.md` | Core types/helpers có; current contract thêm ingredients, locale, identify/name generation, quota errors. |
| `Frontend target design / Recipes screen state` | `UPDATE` | `FRONTEND.md`, `MODULE_WORKFLOWS.md` | Current state machine giàu hơn spec với identify/confirm/ingredient suggestion/usage refresh. |
| `Frontend target design / UX rules` | `UPDATE` | `FRONTEND.md` | Nhiều rule đã implement; copy/i18n/quota/current UI phải lấy từ code hiện tại, không từ spec cũ. |
| `Compatibility decision before coding` — technical outcome | `CODE_CONFIRMED` | `DATA_FLOW.md`, `DEPRECATED.md` | Current code thực hiện Option B: recipe log chỉ calories, macros 0. |
| `Compatibility decision before coding` — decision acceptance | `UNKNOWN` | `DECISIONS.md` | Code outcome không chứng minh ai đã chấp thuận quyết định, ngày quyết định hay rationale cuối cùng. |
| `Verification checklist` | `UNKNOWN` | `TEST_MATRIX.md`, `USER_ACCEPTANCE.md` | Không có bằng chứng tất cả checklist đã chạy. Phiên này mobile static checks pass; backend suite không collect; manual/device chưa chạy. |
| `Wiki updates after implementation` | `STALE` | owner pages mới | Đây là checklist cho flat wiki; migration sang owner pages chưa được thực hiện. |

### `wiki/README.md`

| Section | Phân loại | Canonical owner đề xuất | Căn cứ và cách merge |
|---|---|---|---|
| `Mục lục Wiki` | `PRESERVE` | `00_INDEX.md` với link “Legacy sources” tạm thời | Vẫn điều hướng đúng 9 legacy pages, nhưng không còn là canonical IA; “cập nhật lần cuối 2026-07-09” đã stale. |
| `Cách dùng với skill/agent khác` | `STALE` | `AGENTIC_WORKFLOW.md`, `00_INDEX.md` | Quy tắc đọc flat index và luôn append `07-changelog.md` mâu thuẫn owner-based Wiki Gate. |

## Đánh giá cấu trúc wiki mới

| Trang/nhóm | Phân loại | Nhận xét |
|---|---|---|
| `wiki/00_INDEX.md / Điều hướng` | `CODE_CONFIRMED` | Link đến owner pages tồn tại. |
| `wiki/00_INDEX.md / Mapping chức năng` | `CONFLICT` | `test_ai_scan.py` và `test_foods.py` được dùng như evidence nhưng đều rỗng; các status implementation chưa kèm verification level nhất quán. |
| `wiki/00_INDEX.md / cuối trang` | `STALE` | Hai link `Wiki README` và `Migration inventory` bị lặp. |
| `wiki/01_PROJECT/OVERVIEW.md`, `FEATURES.md` | `UNKNOWN` | Skeleton chưa có project facts/feature records. |
| `IDEAS_BACKLOG.md`, `ROADMAP.md` | `UNKNOWN` | Trống là đúng an toàn; không được điền ý tưởng/kế hoạch từ code. |
| `RELEASE_STATUS.md` | `UNKNOWN` | Chưa có runtime/regression/UAT/deployment evidence. |
| `wiki/02_ARCHITECTURE/*` | `UNKNOWN` | Owner structure đúng nhưng nội dung nghiệp vụ hầu như trống; chưa merge legacy. |
| `USER_FLOWS.md`, `MODULE_WORKFLOWS.md` | `UNKNOWN` | Chưa có mapping project cụ thể. |
| `AGENTIC_WORKFLOW.md`, `TEST_WORKFLOW.md` | `PRESERVE` | Có workflow khung hợp lệ; chưa phải evidence rằng project đã thực hiện các gate. |
| `wiki/04_QUALITY/*` | `UNKNOWN` | Bug/Success/Test/UAT/Risks chưa có records; không được backfill acceptance từ changelog/code. |
| `wiki/05_DECISIONS/*` | `UNKNOWN` | Không có decision records; không chuyển spec/options thành accepted decision nếu thiếu bằng chứng người dùng. |
| `wiki/06_REPORTS/README.md` | `UPDATE` | Report index còn trống; task này không sửa vì chỉ cho phép tạo report mới. |
| `2026-07-29-wiki-migration-inventory.md` | `STALE` | Inventory tự động không liệt kê 10 legacy pages và chưa đủ dùng cho merge. |
| `2026-07-29-project-review-classification.md` | `CONFLICT` | Câu `docs/wiki/*` “đã được hợp nhất” mâu thuẫn với trạng thái recovery do người dùng cung cấp: mới có skeleton, chưa merge tài liệu. Việc skeleton đã được tạo là quan sát riêng, không chứng minh content migration. Cần supersede bằng report này, không sửa/xóa lịch sử. |

## Mapping nguồn legacy sang owner

| Legacy source | Owner chính | Owner liên quan |
|---|---|---|
| `00-overview.md` | `01_PROJECT/OVERVIEW.md` | `SYSTEM_MAP.md`, `BACKEND.md`, `FRONTEND.md`, `INTEGRATIONS.md` |
| `01-architecture.md` | `02_ARCHITECTURE/SYSTEM_MAP.md` | `FRONTEND.md`, `BACKEND.md`, `API_FLOW.md`, `DATA_FLOW.md`, `INTEGRATIONS.md` |
| `02-database.md` | `02_ARCHITECTURE/DATA_FLOW.md` | `BACKEND.md`, `API_FLOW.md`, `RISKS.md` |
| `03-api.md` | `02_ARCHITECTURE/API_FLOW.md` | `BACKEND.md`, `DATA_FLOW.md`, `INTEGRATIONS.md`, `TEST_MATRIX.md` |
| `04-flows.md` | `03_WORKFLOWS/USER_FLOWS.md` | `MODULE_WORKFLOWS.md`, `API_FLOW.md`, `TEST_MATRIX.md`, `RISKS.md` |
| `05-modules.md` | `03_WORKFLOWS/MODULE_WORKFLOWS.md` | `FRONTEND.md`, `BACKEND.md`, `DATA_FLOW.md` |
| `06-conventions.md` | `03_WORKFLOWS/TEST_WORKFLOW.md` | `AGENTIC_WORKFLOW.md`, architecture owners |
| `07-changelog.md` | historical report/archive sau duyệt | Link từ feature/decision/bug owner tương ứng, không chép nguyên bảng |
| `08-d1-redo-recipes-spec.md` | historical report/archive sau duyệt | `FEATURES.md`, `DEPRECATED.md`, `DECISIONS.md` chỉ với decision evidence |
| `README.md` | `00_INDEX.md` | `AGENTIC_WORKFLOW.md` |

## Đề xuất merge theo ưu tiên để người dùng duyệt

### P0 — Sửa contract có nguy cơ gây hiểu sai triển khai

1. Merge lại quota/payment/usage vào `BACKEND.md`, `API_FLOW.md`, `DATA_FLOW.md`, `FRONTEND.md`, `INTEGRATIONS.md` và `RISKS.md` từ `quota_manifest.py`, `usage_service.py`, migrations `009`/`012`, `usageStore.ts` và `lib/quota.ts`.
2. Thay mô tả auth remote-only bằng ba đường HS256/JWKS/remote fallback; sửa auth flag của language endpoints.
3. Ghi đúng test evidence: bỏ mapping `test_ai_scan.py`/`test_foods.py` như coverage cho đến khi có test; đưa backend collection blocker và mobile checks đã chạy vào `TEST_MATRIX.md`.

### P1 — Tạo nguồn sự thật hiện hành theo owner

4. Merge schema/migration đầy đủ `001`–`012` vào `DATA_FLOW.md`; tách rõ repository evidence và live-DB `UNKNOWN`.
5. Merge endpoint/contracts hiện hành vào `API_FLOW.md`, gồm deadline, usage, structured quota error và recipe contracts mới.
6. Merge architecture/module/user flow vào `SYSTEM_MAP.md`, `BACKEND.md`, `FRONTEND.md`, `MODULE_WORKFLOWS.md`, `USER_FLOWS.md`.
7. Merge project overview, stack, env names và run commands đã code-confirm vào `OVERVIEW.md`; không đưa runtime success vào overview.

### P2 — Bảo toàn lịch sử và hoàn thiện điều hướng

8. Giữ `07-changelog.md` và `08-d1-redo-recipes-spec.md` làm historical sources; chỉ archive sau khi owner pages có link ngược và audit không còn dependent link.
9. Không tạo decision/UAT/Success từ code. Chỉ nhập vào `DECISIONS.md` hoặc `USER_ACCEPTANCE.md` khi người dùng cung cấp ngày, quyết định/kết quả và evidence.
10. Sau khi merge được duyệt, cập nhật `00_INDEX.md`, xóa link lặp, thêm report index và đánh dấu report cũ là superseded theo hướng append-only.

## Chờ duyệt

Không có merge, archive, delete hay chỉnh sửa wiki hiện hữu nào được thực hiện. Bước tiếp theo cần người dùng duyệt thứ tự P0 → P1 → P2 hoặc chọn từng owner page để merge có kiểm soát.

## P0 execution record — append-only

> 2026-07-29 · Record: MIGRATION · Scope: P0 quota-payment-usage-auth-test-evidence · Source: user-approved P0, current owner pages, current code/config/migrations/tests

- Trạng thái “Không có merge” và phần “Chờ duyệt” phía trên được supersede cho riêng P0 bởi các owner pages: [BACKEND](../../02_ARCHITECTURE/BACKEND.md), [API_FLOW](../../02_ARCHITECTURE/API_FLOW.md), [DATA_FLOW](../../02_ARCHITECTURE/DATA_FLOW.md), [FRONTEND](../../02_ARCHITECTURE/FRONTEND.md), [INTEGRATIONS](../../02_ARCHITECTURE/INTEGRATIONS.md), [RISKS](../../04_QUALITY/RISKS.md), [TEST_MATRIX](../../04_QUALITY/TEST_MATRIX.md).
- [Project review classification cũ](2026-07-29-project-review-classification.md) được giữ nguyên như provisional historical report; các kết luận P0 mâu thuẫn trong report đó được supersede bởi mapping và owner links ở trên.
- P1 và P2 vẫn chưa merge. Legacy pages chưa được archive, delete hoặc sửa.

## P2 execution record — append-only

> 2026-07-29 · Record: MIGRATION · Scope: P2 legacy provenance, navigation, report supersession and archive proposal · Source: user-approved P2, canonical owners, preserved legacy sources and strict audit

- P2 đã thêm backlink từ owner pages đến nguồn legacy còn giá trị, cập nhật Index/report navigation và loại `08-d1-redo-recipes-spec.md` khỏi vị trí Decision.
- [Migration inventory cũ](2026-07-29-wiki-migration-inventory.md) và [project review cũ](2026-07-29-project-review-classification.md) dùng `Record:` metadata, có append-only superseded link về report này và vẫn được giữ làm historical point-in-time records.
- `wiki/07-changelog.md`, `wiki/08-d1-redo-recipes-spec.md` và tám trang legacy còn lại không bị sửa, di chuyển, xóa hoặc archive trong P2.
- Các câu “P1 và P2 vẫn chưa merge” và “bước tiếp theo cần duyệt P0 → P1 → P2” phía trên được supersede bởi execution records P0 và P2 cùng các owner page đã đồng bộ ở P1. Không có Decision, Success hay UAT mới được tạo.

### Bảng đề xuất ARCHIVE cho legacy pages

| Legacy page | Giá trị cần bảo toàn | Owner/backlink hiện hành | Đề xuất sau khi duyệt |
|---|---|---|---|
| `wiki/README.md` | Mục lục và workflow flat-wiki theo thời điểm | [00_INDEX](../../00_INDEX.md), [OVERVIEW](../../01_PROJECT/OVERVIEW.md) | `ARCHIVE` → `wiki/_archive/legacy/README.md` |
| `wiki/00-overview.md` | Tổng quan, stack và runbook legacy | [OVERVIEW](../../01_PROJECT/OVERVIEW.md) | `ARCHIVE` → `wiki/_archive/legacy/00-overview.md` |
| `wiki/01-architecture.md` | Sơ đồ/boundary kiến trúc legacy | [SYSTEM_MAP](../../02_ARCHITECTURE/SYSTEM_MAP.md) | `ARCHIVE` → `wiki/_archive/legacy/01-architecture.md` |
| `wiki/02-database.md` | Schema và drift notes trước migration `012` | [DATA_FLOW](../../02_ARCHITECTURE/DATA_FLOW.md) | `ARCHIVE` → `wiki/_archive/legacy/02-database.md` |
| `wiki/03-api.md` | Contract API legacy để so sánh drift | [API_FLOW](../../02_ARCHITECTURE/API_FLOW.md) | `ARCHIVE` → `wiki/_archive/legacy/03-api.md` |
| `wiki/04-flows.md` | Luồng nghiệp vụ/evidence theo thời điểm | [USER_FLOWS](../../03_WORKFLOWS/USER_FLOWS.md) | `ARCHIVE` → `wiki/_archive/legacy/04-flows.md` |
| `wiki/05-modules.md` | Mapping module legacy | [MODULE_WORKFLOWS](../../03_WORKFLOWS/MODULE_WORKFLOWS.md) | `ARCHIVE` → `wiki/_archive/legacy/05-modules.md` |
| `wiki/06-conventions.md` | Runbook và quy ước trước owner-based Wiki Gate | [TEST_WORKFLOW](../../03_WORKFLOWS/TEST_WORKFLOW.md) | `ARCHIVE` → `wiki/_archive/legacy/06-conventions.md` |
| `wiki/07-changelog.md` | Historical timeline; không nâng claim thành UAT/Success | [00_INDEX](../../00_INDEX.md), [OVERVIEW](../../01_PROJECT/OVERVIEW.md) | `ARCHIVE` → `wiki/_archive/legacy/07-changelog.md`, giữ nguyên nội dung |
| `wiki/08-d1-redo-recipes-spec.md` | Historical design/checklist; không phải accepted Decision | [00_INDEX](../../00_INDEX.md), [MODULE_WORKFLOWS](../../03_WORKFLOWS/MODULE_WORKFLOWS.md) | `ARCHIVE` → `wiki/_archive/legacy/08-d1-redo-recipes-spec.md`, giữ nguyên nội dung |

Mọi dòng `ARCHIVE` ở trên chỉ là đề xuất. Chưa thực hiện move/delete. Trước thao tác tương lai cần người dùng duyệt rõ, retarget toàn bộ backlink sang vị trí archive, xác nhận không còn dependent link và chạy lại strict audit.

## Controlled-archive execution record — append-only

> 2026-07-29 · Record: MIGRATION · Scope: controlled archive of 10 legacy root pages · Source: user-authorized archive, recovery mapping, current canonical owners, relative-link review and content hashes

Điều kiện archive đã được kiểm tra lại theo từng section trong recovery mapping. Nội dung hiện hành nằm ở canonical owner; phần lịch sử còn lại có backlink/provenance rõ ràng. Mười file được `git mv` nguyên trạng sang `wiki/_archive/legacy-2026-07-29/`.

| Legacy root page | Owner/provenance xác nhận | Kết quả |
|---|---|---|
| `wiki/README.md` | [00_INDEX](../../00_INDEX.md), [OVERVIEW](../../01_PROJECT/OVERVIEW.md) | `ARCHIVED` → `legacy-2026-07-29/README.md` (README, Git history) |
| `wiki/00-overview.md` | [OVERVIEW](../../01_PROJECT/OVERVIEW.md) | `ARCHIVED` → `legacy-2026-07-29/00-overview.md` (00-overview, Git history) |
| `wiki/01-architecture.md` | [SYSTEM_MAP](../../02_ARCHITECTURE/SYSTEM_MAP.md) | `ARCHIVED` → `legacy-2026-07-29/01-architecture.md` (01-architecture, Git history) |
| `wiki/02-database.md` | [DATA_FLOW](../../02_ARCHITECTURE/DATA_FLOW.md) | `ARCHIVED` → `legacy-2026-07-29/02-database.md` (02-database, Git history) |
| `wiki/03-api.md` | [API_FLOW](../../02_ARCHITECTURE/API_FLOW.md) | `ARCHIVED` → `legacy-2026-07-29/03-api.md` (03-api, Git history) |
| `wiki/04-flows.md` | [USER_FLOWS](../../03_WORKFLOWS/USER_FLOWS.md) | `ARCHIVED` → `legacy-2026-07-29/04-flows.md` (04-flows, Git history) |
| `wiki/05-modules.md` | [MODULE_WORKFLOWS](../../03_WORKFLOWS/MODULE_WORKFLOWS.md) | `ARCHIVED` → `legacy-2026-07-29/05-modules.md` (05-modules, Git history) |
| `wiki/06-conventions.md` | [TEST_WORKFLOW](../../03_WORKFLOWS/TEST_WORKFLOW.md) | `ARCHIVED` → `legacy-2026-07-29/06-conventions.md` (06-conventions, Git history) |
| `wiki/07-changelog.md` | [00_INDEX](../../00_INDEX.md), [OVERVIEW](../../01_PROJECT/OVERVIEW.md) | `ARCHIVED` → `legacy-2026-07-29/07-changelog.md` (07-changelog, Git history) |
| `wiki/08-d1-redo-recipes-spec.md` | [00_INDEX](../../00_INDEX.md), [MODULE_WORKFLOWS](../../03_WORKFLOWS/MODULE_WORKFLOWS.md) | `ARCHIVED` → `legacy-2026-07-29/08-d1-redo-recipes-spec.md` (08-d1-redo-recipes-spec, Git history) |

- `BLOCKED`: không có.
- Nội dung legacy không được sửa; SHA-256 của cả 10 file khớp trước và sau `git mv`.
- Application code, Decision, Success và UAT không thuộc thay đổi này.
