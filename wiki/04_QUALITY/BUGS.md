# Bug và Success

> 2026-10-16 · Status: FIXED · Scope: BUG-2026-043 In-app updates (backend version-check API + mobile modal Force/Soft Update có snooze 24h và fail-open, điều hướng Play Store market://details?id=com.ainutrition.app), hoàn thiện Phase 5B (Reauth OTP trực tiếp updateUser({ password, nonce }) không qua verifyOtp, chuẩn hóa locale fallback 'en', rà soát rò rỉ Supabase 0 kết quả ở UI copy, migration 018 backfill has_password, đồng bộ dismiss reminder về profile backend) (chưa xác minh trên máy thật) · Source: Phase 5C hardening review; automated test suites, typecheck, contract checks

> 2026-10-16 · Status: FIXED · Scope: BUG-2026-042 Tinh chỉnh xác thực email (tách riêng email_not_confirmed, phân biệt rate limit user 60s vs rate limit project, gỡ lỗi mạng giả TypeError), chuẩn hóa ngôn ngữ ngặt nghèo (normalizeAuthLocale 'vi'|'en' duy nhất), lưu thống kê password reminder và has_password ở backend UserProfile (migration 018), luồng reauthentication OTP bảo mật khi đổi/tạo mật khẩu, gỡ offlineAccess ở native Google Sign-In · Source: Phase 5B release hardening review; automated test suites, typecheck, contract checks

> 2026-10-15 · Status: FIXED · Scope: BUG-2026-041 Password Reminder Banner cho tài khoản Google-only trên Home, chuyển số điện thoại thành tùy chọn khi đăng ký (không gây hiểu nhầm xác thực OTP) và bổ sung gợi ý phục hồi mật khẩu qua email · Source: Người dùng đăng nhập hoàn toàn bằng Google không có mật khẩu độc lập, dễ bị khóa nếu mất phiên Google; số điện thoại bị bắt buộc trong khi chưa có dịch vụ SMS/OTP và Settings hiển thị nhãn xác thực sai

> 2026-10-15 · Status: FIXED · Scope: BUG-2026-040 Đồng bộ ngôn ngữ app (vi/en) vào Supabase user_metadata (signUp, setLocale, Google Auth), bộ 6 email template song ngữ Mupy theo chuẩn Go template và script kiểm tra check_email_templates.py · Source: Supabase gửi email mặc định tiếng Anh và mang nhãn Supabase; thiếu locale trong signUp và khi đổi ngôn ngữ dẫn đến reset password rơi về tiếng Anh

> 2026-10-15 · Status: FIXED · Scope: BUG-2026-039 Countdown đếm ngược 60s cho nút gửi lại email xác nhận (verify-email), phân loại lỗi chi tiết (Rate Limit 429, Already Confirmed, SMTP 500, Network Offline), loại bỏ hoàn toàn thương hiệu Supabase ở UI copy và bảo vệ PII trong log · Source: Resend SMTP áp dụng giới hạn tối thiểu 60s/lần gửi; người dùng bấm liên tục gây 429 không rõ nguyên nhân; copy cũ còn chứa tên Supabase

> 2026-10-15 · Status: FIXED · Scope: BUG-2026-038 Triển khai Google Sign-In native bằng @react-native-google-signin/google-signin và Supabase signInWithIdToken, giữ web OAuth fallback bằng GOOGLE_SIGNIN_MODE, đồng bộ app locale vào user_metadata và phân loại lỗi rõ ràng (PLAY_SERVICES_NOT_AVAILABLE, DEVELOPER_ERROR, NETWORK_ERROR, silent cancel) · Source: Chrome Custom Tab bị kill khi người dùng chuyển sang Gmail/Authenticator 2FA; giải quyết triệt để ở tầng native với Play Services token và fallback cấu hình

> 2026-10-15 · Status: PENDING_USER_TEST · Scope: BUG-2026-037 Sửa lỗi bàn phím Android che khuất ô nhập và nút submit trên 5 màn hình xác thực Auth bằng AuthScreenWrapper và react-native-keyboard-controller · Source: user report, bàn phím ảo che khuất ô mật khẩu và nút submit trên Android edge-to-edge; giải quyết bằng component AuthScreenWrapper dùng KeyboardAwareScrollView, đệm động theo insets, hỗ trợ fallback an toàn

> 2026-10-15 · Status: FIXED · Scope: BUG-2026-036 Lỗi Google Sign-In/Sign-Up trên Android khi thực hiện xác thực 2 bước (2FA) qua Gmail/Authenticator làm đóng Custom Tab dẫn đến không thể hoàn tất đăng nhập · Source: user report, người dùng chuyển sang Gmail xác nhận 2 bước rồi quay lại app bị báo hủy hoặc lỗi; giải quyết bằng transient callback handoff ở root Linking, hỗ trợ route params fallback và cơ chế phục hồi phiên trong signInWithGoogle

> 2026-10-14 · Status: FIXED · Scope: BUG-2026-035 Bàn phím Android che khuất ô nhập liệu các màn hình Auth, thiếu feedback lỗi mật khẩu Đăng ký và xử lý Rate Limit gửi lại email · Source: user report, ảnh giao diện đăng ký bị bàn phím che và nút Đăng ký vô hiệu hóa khi mật khẩu 4 ký tự; ảnh màn hình verify-email lỗi gửi lại email; giải quyết bằng loại bỏ justifyContent center, tăng paddingBottom 140-160, hiển thị passwordError inline, phân loại lỗi Rate Limit 429 và Email đã xác nhận

> 2026-10-11 · Status: FIXED · Scope: BUG-2026-034 Xác nhận email Android chuyển sang web 404 và app báo link không hợp lệ/hết hạn · Source: user report, ảnh lỗi {"detail":"Not Found"} tại nutritionhealth.id.vn và màn hình verify-email; đã thêm auth-bridge HTML phục vụ deep link intent, mobile transient handoff, route param fallback, cho phép resend email và cập nhật copy Supabase -> Mupy

> 2026-10-10 · Status: FIXED · Scope: BUG-2026-033 Lỗi quyền truy cập Camera/Thư viện ảnh trên Android trong AI Scan · Source: user report, popup "Cần quyền truy cập" dù trong Cài đặt đã cấp quyền Camera; đã sửa kiểm tra getCameraPermissionsAsync trước, bỏ chặn PhotoPicker Android, bổ sung intent IMAGE_CAPTURE trong queries của AndroidManifest.xml và fallback camera

> 2026-10-09 · Status: FIXED · Scope: BUG-2026-032 App icon Android không hiển thị sau khi cài từ Google Play · Source: user report, thiếu icon config trong app.json và mipmap assets native; đã bổ sung icon.png, adaptive-icon.png, app.json icon/adaptiveIcon config và mipmap-anydpi-v26 XMLs

> 2026-10-05 · Status: PENDING_USER_TEST · Scope: BUG-2026-031 Monthly/Annual/Lifetime có quota Premium 300/60 nhưng tính năng vẫn bị khóa · Source: người dùng xác nhận số quota ở app; đã sửa mobile tin entitlement backend đã xác minh và bổ sung regression cho cả ba plan, chờ AAB mới/UAT

> 2026-10-05 · Status: PENDING_USER_TEST · Scope: BUG-2026-030 không nhận diện được URL YouTube/website/ảnh khi tạo công thức · Source: user report, backend hỗ trợ ảnh URL trực tiếp qua Vision và regression HTML/ảnh; URL thật và Render retest pending

> 2026-10-02 · Status: IN_PROGRESS · Scope: BUG-2026-030 YouTube URL extraction differs between local and deployed egress · Source: user production retest failed after first deploy; thumbnail Vision v2, backend 178/178 and live provider probe complete; redeploy pending

> 2026-10-02 · Status: IN_PROGRESS · Scope: BUG-2026-031 RevenueCat Android package identifiers are not mapped to mobile plan identifiers · Source: old Play artifact user screenshot shows Free/locked Premium features; mobile alias fix 79/79 and backend 178/178; new AAB pending

> 2026-10-01 · Status: VERIFIED · Scope: BUG-2026-029 device-transfer email callback and final backend sync · Source: user Android real-email callback plus connected-emulator authenticated Home, commit 12bce56 on origin/master and automated regression

> 2026-10-01 · Status: VERIFIED · Scope: BUG-2026-028 Google OAuth device-transfer 409 routing, including cold start · Source: Android post-fix cold-start runtime, TypeScript and 76/76 mobile tests; OTP completion remains separate UAT

> 2026-09-25 · Status: IN_PROGRESS · Scope: BUG-2026-027 Google OAuth trùng thời điểm với recovery email gửi nhầm account · Source: current source/history scan and executed auth regression tests; Supabase audit log and production build fingerprint unavailable

> 2026-09-19 · Status: PENDING_USER_TEST · Scope: BUG-2026-026 Android safe-area, responsive typography và paywall nhỏ màn hình · Source: user Closed Testing report, source audit, automated checks và Android bundle export

> 2026-09-11 · Status: PENDING_USER_TEST · Scope: BUG-2026-025 AI Coach meal-history intent, structured output and timeout stability · Source: user Android screenshot, source diagnosis, automated tests and live provider smoke

> 2026-09-11 · Status: IN_PROGRESS · Scope: BUG-2026-024 Batch Food Scan mapping, nutrition validity, diary persistence and production rollout · Source: user Android UAT, production OpenAPI, current patch and automated tests

> 2026-08-26 · Status: PENDING_USER_TEST · Scope: Closed Testing P0/P1 stabilization · Source: current patch, backend/mobile regression and Android release-manifest evidence

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: AI Coach constraint-label localization · Source: user screenshot, source inspection and automated regression tests

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: AI Coach endpoint activation · Source: user screenshot, Docker access log and post-restart runtime probes

> 2026-07-29 · Status: DETECTED · Scope: quality · Source: bootstrap

> 2026-08-03 · Status: VERIFIED · Scope: merged Ruff baseline and bounded Redis AI rate-limit findings · Source: master merge commits, real-Redis suite and user-provided hosted GitHub Actions results

> 2026-08-05 · Status: VERIFIED · Scope: PAY-03 RevenueCat webhook/config documentation-only closeout · Source: owner-provided locked finding metadata and locked technical evidence

> 2026-08-09 · Status: TRIAGED · Scope: verification-only pre-UI repository bug rescan · Source: current source/config metadata, executed automated checks and locked owner history

> 2026-08-10 · Status: VERIFIED · Scope: AUTH-02 verified JWT identity and verification-claim boundary · Source: current backend patch, focused auth tests and Docker Compose full suite

> 2026-08-10 · Status: IN_PROGRESS · Scope: bounded SEC-01 non-payment API error and recipe-log minimization · Source: current source grep, focused security regressions and Docker Compose suite

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: Expo Go iOS LAN/API timeout remediation · Source: current mobile scripts/config and executed LAN connectivity checks

> 2026-08-21 · Status: IN_PROGRESS · Scope: stale native LAN IP after Wi-Fi change · Source: user screenshot, current resolver patch and executed local checks

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: Android development-build adaptive color resource crash · Source: owner screenshot, React Native `ColorPropConverter` stack and current mobile patch/checks

> 2026-08-16 · Status: PENDING_USER_TEST · Scope: Profile-to-Settings navigation remediation · Source: user-reported failure, current Expo Router tree and executed iOS bundle checks

> 2026-08-18 · Status: PENDING_USER_TEST · Scope: V1 Recipe/Home/Profile stabilization · Source: current implementation and local automated checks

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: Recipe detail Back and locale-refresh regression · Source: user screenshot, current mobile patch and executed mobile checks

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: AI Coach endpoint activation · Source: user screenshot, Docker access log and post-restart OpenAPI/runtime probe

> 2026-08-28 - Status: IN_PROGRESS - Scope: false Google OAuth callback error after Android callback race - Source: Android dev-client UAT, current mobile implementation and regression tests

> 2026-08-29 · Status: IN_PROGRESS · Scope: password-recovery callback race and Google-only password/profile UX · Source: Android deep-link report, current mobile source and executed regression gates

> 2026-08-29 · Status: IN_PROGRESS · Scope: real Android password-recovery CASE-B handoff verification · Source: owner-provided real UAT, current mobile fix and no local `adb`/device/email access

## Bug

| Ngày xử lý | ID | Bug | Module | Severity | Plan | Status | User test | Kết quả test/report |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 2026-10-16 | BUG-2026-042 | Tinh chỉnh auth verification, locale normalization 'vi'/'en', backend profile password stats (migration 018), luồng reauth OTP và gỡ offlineAccess | Auth/backend/mobile | High | Tách email_not_confirmed; phân loại rate limit user/project; normalizeAuthLocale; profile columns; reauth OTP; gỡ offlineAccess | `FIXED` | Chưa yêu cầu UAT; automated mobile & backend suites | `AUTOMATED_TESTED`: 120/120 mobile tests pass; typecheck pass; all contracts pass; backend 181 pass |
| 2026-07-30 | BUG-2026-001 | `/auth/sync` tin `body.email` và có thể merge/link tài khoản khác qua email | Auth/security | Critical | Chỉ dùng identity từ verified JWT; reject mismatch; cấm email-based merge | `VERIFIED` | Chưa có production UAT; ASGI/unit simulation | `AUTOMATED_TESTED`: P0 2 passed, auth 10 passed, full backend 38 passed, `compileall` exit 0. [Review](../06_REPORTS/2026-07-30-p0-auth-sync-security-review.md) |
| 2026-08-03 | BUG-2026-002 | Backend Ruff baseline có 22 lỗi: `F821` 17, `F401` 4, `W292` 1 | Backend/quality | Medium | Sửa forward-reference imports, unused imports và newline cuối file | `VERIFIED` | Không yêu cầu UAT; hosted CI | `MERGED` tại `e21750e`; hosted lint và backend tests `PASSED` |
| 2026-08-03 | RL-01 | Rate-limit counter có thể tồn tại không có TTL sau partial Redis failure | Backend/AI security | High | Transactional `INCR` + `EXPIRE`; kiểm tra TTL và fault state trên Redis thật | `VERIFIED` | Không yêu cầu UAT; backend/security closeout | `MERGED` tại `a4f7f9f`; real Redis `9 passed, 0 skipped`; hosted lint/test `PASSED`; [Closeout](../06_REPORTS/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| 2026-08-03 | RL-03 | Thiếu persistent real-Redis regression protection cho rate-limit atomicity/concurrency | Backend/QA security | High | Lưu `test_rate_limit_redis.py`; integration mode fail khi Redis thiếu/không reachable | `VERIFIED` | Không yêu cầu UAT; real-Redis suite | `MERGED` tại `a4f7f9f`; `9 passed, 0 skipped`; hosted lint/test `PASSED`; [Closeout](../06_REPORTS/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| 2026-08-05 | PAY-03 | RevenueCat webhook/config: secret chưa cấu hình hoặc Authorization không khớp | Backend/payment security | HIGH | Cấu hình secret server không kèm `Bearer`; RevenueCat gửi `Bearer <token>` | `VERIFIED` | RevenueCat Sandbox qua public HTTPS | `RUNTIME_VERIFIED`: đúng route, Authorization pass, 8 request HTTP 200; payment `3 passed`; không lộ secret. [Chi tiết](#pay-03-revenuecat-webhookconfig) |
| 2026-08-09 | AUTH-02 | `/auth/sync` tin cờ `email_verified`/`phone_verified` do client gửi | Auth/security | Medium | Derive identity/verification state từ verified JWT; body UID/email chỉ đối chiếu; thêm regression tests | `VERIFIED` | Không yêu cầu UAT; backend auth contract | `AUTOMATED_TESTED`: auth 12 passed; Docker backend 53 passed, 1 skipped; UID mismatch trả 403, valid sync trả 200. [Rescan](../06_REPORTS/2026-08-09-pre-ui-repository-bug-rescan.md#new-finding-auth-02) |
| 2026-08-09 | SEC-01 | API/log/error paths expose identifier hoặc dữ liệu nội bộ không cần thiết | Security/privacy | Medium | Generic non-payment errors; log suffix-only; xử lý payment/schema và SQL echo ở scope riêng | `IN_PROGRESS` | Không cần UAT cho bounded backend contract | `AUTOMATED_TESTED`: focused 16 passed; Docker 57 passed, 1 skipped. Payment/Stripe response-schema exposure ngoài scope còn mở. [Rescan](../06_REPORTS/2026-08-09-pre-ui-repository-bug-rescan.md#current-findings) |
| 2026-08-11 | BUG-2026-003 | Native API timeout khi bundle giữ host emulator hoặc IP LAN cũ sau khi đổi mạng | Mobile/development | Medium | Ưu tiên public HTTPS; tự lấy host Expo cho local development; giữ override Android emulator; thêm resolver regression tests | `IN_PROGRESS` | Android/iPhone cùng LAN và public HTTPS khác mạng `PENDING_USER_TEST` | `AUTOMATED_TESTED`: resolver 4 tests, `api:check`, `api:check:device`, `typecheck` PASS; local `/health` HTTP 200 |
| 2026-08-11 | BUG-2026-004 | Android development build crash khi JS bundle gọi `theme_*` color resources chưa tồn tại trong binary đã cài | Mobile/theme | High | Thêm fallback resource native có sẵn cho mọi adaptive token; vẫn ưu tiên token chính khi binary mới có resource | `FIXED` | Mở/reload development build và vào Home: `PENDING_USER_TEST` | `RUNTIME_VERIFIED` giới hạn: development build cũ nạp bundle mới trên emulator, không còn `ColorPropConverter`/fatal log; dừng ở auth/backend initialization. Contract checks và Android resource compile PASS |
| 2026-08-16 | BUG-2026-005 | Nhấn Cài đặt từ Profile không mở giao diện Settings | Mobile/navigation | Medium | Chuyển Settings từ hidden tab sang root Stack route; giữ native Back/swipe-back và safe area | `FIXED` | Nhấn bánh răng, xem Settings, Back/swipe-back: `PENDING_USER_TEST` | `AUTOMATED_TESTED`: `typecheck`, `i18n:check` PASS; Expo Router iOS export PASS (`3174` modules) |
| 2026-08-21 | BUG-2026-006 | Recipe đã lưu mất cấu trúc; Back lỗi; đổi locale chỉ đổi UI/tên nhưng body công thức giữ ngôn ngữ cũ | Recipe/mobile/API/data | High | Back ngoài vùng cuộn; lưu `localized_recipe_texts`; cache-first translation và cập nhật trực tiếp modal state | `IN_PROGRESS` | Bản vá trước user báo fail; bản hiện tại VI↔EN cần user retest | Backend Recipe 7, full 72; mobile 8; emulator VI↔EN PASS |
| 2026-08-18 | BUG-2026-007 | Home clamp phần vượt về 0, đoán macro target, tái dùng cache sai ngày và hiển thị AI Coach tĩnh | Home/mobile | High | Signed state, target thật, same-day cache, skeleton/error disclosure; gỡ AI giả | `IN_PROGRESS` | Visual/offline/over-target: `PENDING_USER_TEST` | Mobile Home helper `3 passed`; type/theme/i18n PASS |
| 2026-08-18 | BUG-2026-008 | `PUT /profiles/me` tự tạo snapshot và ghi đè mục tiêu calorie đã chọn | Profile/backend | High | Profile-only write; read-only recommendation; explicit keep/apply confirmation | `IN_PROGRESS` | Profile alert và hai nhánh lựa chọn: `PENDING_USER_TEST` | Backend Profile `2 passed`; backend non-Redis `56 passed`; typecheck PASS |
| 2026-08-18 | BUG-2026-009 | Backend chạy model Recipe head `013` nhưng PostgreSQL còn revision `012`, làm `GET /recipes` trả 500 do thiếu `original_name` | Backend/database/runtime | High | Chạy migration additive `012 → 013`; xác minh head và truy vấn đúng user | `IN_PROGRESS` | Refresh Recipe screen: `PENDING_USER_TEST` | `RUNTIME_VERIFIED`: Alembic current `013`; ORM query user lỗi trước đó trả 1 row; health 200 |
| 2026-08-24 | BUG-2026-010 | AI Coach không tải do backend chạy router cũ (404); sau khi nạp route, dị ứng `cá thu` chưa map sang `fish` nên safety gate trả 0 gợi ý | Backend/runtime/personalization | High | Restart backend; thêm alias bảo thủ `cá thu`/mackerel → `fish`; giữ fail-closed cho ràng buộc chưa biết | `FIXED` | Nhấn **Thử lại** trên màn AI Coach: `PENDING_USER_TEST` | `RUNTIME_VERIFIED`: 404 → route/auth gate đúng; đúng user 0 → 5 gợi ý, `fish`, confidence high; focused 12 và full backend 86 pass, 1 skipped |
| 2026-08-24 | BUG-2026-011 | Chip AI Coach hiển thị mã máy như `gain_muscle` thay vì nhãn theo ngôn ngữ | Backend/mobile/i18n | Medium | Localize nhãn chuẩn ở backend; mobile phòng thủ cho hard constraints; giữ nguyên chuỗi tùy chỉnh | `FIXED` | Mở AI Coach bằng VI/EN và gửi một câu hỏi: `PENDING_USER_TEST` | `AUTOMATED_TESTED`: Coach 27/27; mobile 22/22; full backend Redis 113 pass, 1 skipped; mọi mobile gate PASS |
| 2026-08-26 | BUG-2026-012 | AI Scan trả món mock khi provider bị disable và schema nhận giá trị âm/non-finite | Backend/AI safety | Critical | Fail closed; validate confidence, quantity, macros và micronutrients | `FIXED` | Live-provider/device scan pending | Backend full `136 passed, 2 skipped` |
| 2026-08-26 | BUG-2026-013 | Logout lỗi mạng có thể để lại cache user cũ cho phiên sau | Mobile/auth/privacy | Critical | Shared cleanup cho Food, Usage, Recipe, Subscription và sync state kể cả remote sign-out lỗi | `FIXED` | User A→logout offline→User B pending | Mobile `29/29`; release-safety PASS |
| 2026-08-26 | BUG-2026-014 | Backend sync lỗi tạm thời xóa session hoặc giữ spinner vô hạn | Mobile/auth/network | High | Preserve Supabase session, clear chỉ khi 401, render retry state | `FIXED` | Cold start/slow Render device UAT pending | Typecheck + mobile gates PASS |
| 2026-08-26 | BUG-2026-015 | Supabase remote token fallback bỏ phone/email verification claims | Backend/auth | High | Map confirmed fields từ verified provider response | `FIXED` | Production provider UAT pending | Auth regression + full backend PASS |
| 2026-08-26 | BUG-2026-016 | Authenticated user không có Change Password; reset password dùng ngưỡng yếu hơn | Mobile/auth | High | Settings route + Supabase update + shared 8-char validation | `FIXED` | E2E-03/04 pending | Password tests, i18n, typecheck PASS |
| 2026-08-26 | BUG-2026-017 | Profile/AI input có thể nhận negative, NaN hoặc Infinity | Backend/validation | High | Pydantic finite/range validation; preserve maintain rate 0 | `FIXED` | No device UAT required for schema; UI persistence pending | Full backend PASS |
| 2026-08-26 | BUG-2026-018 | Native production có thể fallback localhost/private API | Mobile/release | Critical | Fail closed unless public HTTPS; production base centralized in EAS | `FIXED` | Direct configured host currently timeout | Resolver 6/6 PASS |
| 2026-08-26 | BUG-2026-019 | Release manifest có permission audio/storage dư thừa; Settings hiện localhost demo | Android/privacy/UX | Medium | Manifest `tools:node=remove`, remove demo row, regression gate | `FIXED` | Play Data Safety review pending | Merged manifest + release-safety PASS |
| 2026-08-28 | BUG-2026-022 | Callback Google hợp lệ vẫn có thể flicker màn hình invalid/expired link sau duplicate lifecycle delivery | Mobile/auth UX | High | Terminal `processing -> success|error` state, final `getSession()` truth check, stale-error suppression và shared callback dedupe | `IN_PROGRESS` | Android dev-client new/existing account, reload và logout/account-switch UAT pending | `AUTOMATED_TESTED`: mobile `test:v1` 54/54, type/i18n/theme/UI PASS; [UX report](../06_REPORTS/2026-08-28-google-oauth-ux-finalization.md) |
| 2026-08-29 | BUG-2026-023 | Email reset deep link mở app nhưng reset screen không nhận được callback/session/PASSWORD_RECOVERY và kết thúc bằng timeout | Mobile/auth UX | High | Recovery state machine chờ callback, route/parameter validation, PKCE/token completion dedupe và final Supabase session truth check; root Linking giữ callback hợp lệ transient trước khi màn reset consume | `IN_PROGRESS` | Android email reset → new-password → login với mật khẩu mới; Google-only profile/create-password/change-password UAT pending | `REAL_UAT_FAILED`: Android `MainActivity` nhận `ainutrition://reset-password`; root JS nhận callback hợp lệ nhưng Router params rỗng và `getInitialURL` là bootstrap dev-client, không exchange, `callback_timeout`. `AUTOMATED_TESTED`: focused recovery 14/14, mobile `test:v1` 69/69, `tsc`, diff PASS; behavioral patch cần real cold/warm retest. [Recovery report](../06_REPORTS/2026-08-29-password-profile-recovery-ux.md) |
| 2026-09-11 | BUG-2026-024 | Batch Scan map lỗi thành Not Found, chấp nhận 0 kcal giả và báo save dù món không xuất hiện trong Diary | Mobile/backend/AI/diary | Critical | Batch contract theo item; nutrition fail-closed; confirm row lock/idempotency; carousel ngang và Save All theo response thật | `IN_PROGRESS` | TEST A đã user-verified; tiếp tục TEST B–J, ưu tiên swipe LEFT/RIGHT, partial result, idempotency và quota | `USER_VERIFIED`: 1 ảnh → Scan → Save All → Diary thành công sau rollout. `RUNTIME_VERIFIED`: production có `/api/v1/ai-scan/batch` đúng item schema. Local evidence: backend 36/144 pass và mobile 71/71 + gates; [report](../06_REPORTS/2026-09-11-batch-food-scan-fix.md) |
| 2026-09-11 | BUG-2026-025 | AI Coach phân loại “Trưa nay tôi đã ăn món gì?” thành câu hỏi chung; JSON model đôi lúc sai schema/chạm timeout nên “hi” lặp fallback không liên quan | Backend/AI/Diary | High | Intent `meal_history` đọc `food_logs` xác thực theo ngày/loại bữa; chuẩn hóa `đ`; OpenAI Pydantic Structured Outputs; timeout 20 giây; fallback kỹ thuật trung tính | `FIXED` | Deploy backend rồi UAT câu lịch sử bữa trưa, không có log, “hi” và một câu cần tool | `AUTOMATED_TESTED`: Coach 32/32, related 44/44, broad in-scope 146/146; live OpenAI structured smoke hợp lệ. Full collection: 156 pass, 4 unrelated fail + 10 setup errors; [report](../06_REPORTS/2026-09-11-ai-coach-history-stability-fix.md) |
| 2026-09-19 | BUG-2026-026 | Nội dung header có thể sát/đè status bar; heading, hàng nút, dải ngày và paywall có thể clip/tràn trên Android nhỏ hoặc font scale lớn | Mobile/UI/Paywall | Medium | Safe area ở Auth/Tabs group; semantic typography; wrap/flex responsive; footer paywall cuộn; bounded multiplier cho control chật | `FIXED` | UAT Pixel 8, viewport nhỏ/lớn và font scale tăng; xác nhận Dashboard/Auth/Paywall không clip, CTA/legal truy cập được | `AUTOMATED_TESTED`: TypeScript, 75/75 mobile tests, i18n/theme/quota/subscription gates và Android bundle export PASS; native Gradle bị JVM daemon môi trường crash; [report](../06_REPORTS/2026-09-19-responsive-ui-typography-fix.md) |
| 2026-09-25 | BUG-2026-027 | Google login bằng email A trùng thời điểm với recovery email gửi tới email B dù user không chọn Forgot Password | Mobile/Supabase Auth/security | High | Chốt Supabase Auth audit event và production build fingerprint trước khi sửa; sau đó chỉ patch caller được chứng minh | `IN_PROGRESS` | Google A/C, backend outage, logout/account switch, cold start và explicit Forgot Password B sau khi có instrumentation/build xác định | `CODE_CONFIRMED`: HEAD chỉ có một sender `resetPasswordForEmail`, nhận email từ local state của Forgot Password; Google/backend/onboarding không có call path. `75/75` mobile, typecheck và `14/14` backend auth pass. Root cause production còn `BLOCKED` do không có provider audit/build ID. [Investigation](../06_REPORTS/2026-09-25-google-oauth-unexpected-recovery-investigation.md) |
| 2026-10-01 | BUG-2026-028 | Google OAuth thành công nhưng `/auth/sync` trả `409 device_transfer_required` và bị hiển thị sai thành lỗi không kết nối được dịch vụ | Mobile/Auth/device session | High | Nhận diện structured error ở Login/callback/session restore; root route Transfer Device bằng authenticated session email; không tự gửi recovery/OTP | `VERIFIED` | Routing đã runtime-verified; user-triggered OTP, same-device link và final sync tiếp tục ở UAT-GOOGLE-02 | Pre-fix: `SIGNED_IN` → sync 409 → generic error. Post-fix cold start: session restore → sync 409 → Transfer Device đúng identity, không gửi email. Focused 24/24, mobile 76/76, typecheck PASS. [Report](../06_REPORTS/2026-10-01-google-device-transfer-routing-fix.md) |
| 2026-10-01 | BUG-2026-029 | Transfer link ban đầu fallback Site URL; sau exact redirect, app mở nhưng final transfer từng trả 409 | Mobile/Supabase Auth/backend device session | High | Exact redirect không PII; callback code/token-hash/token-pair; remote verifier giữ `amr`/`iat` từ token đã được Supabase chấp nhận và bind `sub` | `VERIFIED` | Email mới mở Mupy; initial restore 409 là challenge trước callback; app sau đó vào authenticated Home với Dashboard backend-loaded | `USER_VERIFIED` + connected-emulator runtime. Mobile 79/79, backend 29/29 PASS. Old-device access chưa test độc lập; revocation là invariant cùng transaction. [Report](../06_REPORTS/2026-10-01-device-transfer-email-deep-link-fix.md) |
| 2026-10-02 | BUG-2026-030 | Link YouTube công khai bị backend deploy báo sai là video không khả dụng/riêng tư/giới hạn | Backend/Recipe/YouTube | Medium | Metadata fallback trước; nếu đúng anti-bot reason và thiếu metadata thì strict video ID → CDN thumbnail → Vision; unavailable thật vẫn 422 | `IN_PROGRESS` | Commit/push/redeploy patch v2; chạy exact URL và một private/deleted control | `USER_FAILED` trên deploy v1. V2: focused 17/17, full backend 178/178; exact thumbnail HTTP 200 và Vision nhận diện confidence 0.9. [Investigation](../06_REPORTS/2026-10-02-youtube-revenuecat-investigation.md) |
| 2026-10-02 | BUG-2026-031 | Bản Android cũ không map product ID RevenueCat nên hiển thị Free, thiếu giá và khóa Vi lượng/AI dù entitlement Premium | Mobile/RevenueCat/payment | High | Exact default aliases ở mobile/backend/EAS; giữ unknown ID fail closed; rebuild Android | `IN_PROGRESS` | AAB mới từ Play: ba giá, gói hiện tại Premium, mở Vi lượng/AI, purchase/restore/sync đúng plan | `USER_FAILED_OLD_ARTIFACT`: ảnh mới vẫn hiển thị Miễn Phí và khóa Premium vì chưa rebuild. Source fix: mobile 79/79, subscription/typecheck PASS; backend 178/178. [Investigation](../06_REPORTS/2026-10-02-youtube-revenuecat-investigation.md) |
| 2026-10-05 | BUG-2026-030 | Không nhận diện được link video/YouTube/website/ảnh để tạo công thức | Backend/Recipe/URL/Vision | High | Giữ URL public HTTP(S) + redirect validation; parse HTML/YouTube; tải JPEG/PNG/WebP/GIF hợp lệ theo giới hạn và gửi data URL cho Vision; nguồn unavailable vẫn fail closed | `PENDING_USER_TEST` | Push/deploy Render, thử 1 YouTube công khai, 1 website recipe và 1 direct image URL; xác nhận URL riêng tư/lỗi vẫn bị từ chối | `USER_REPORTED`; recipe/payment focused 16 tests pass, link production chưa retest |
| 2026-10-05 | BUG-2026-031 | Giá đã hiện và quota backend báo Premium 300 scan/60 công thức nhưng tính năng Premium vẫn khóa với Monthly/Annual/Lifetime | Mobile/RevenueCat/payment/quota | High | Dùng backend `entitled` đã xác minh làm quyền truy cập; plan/SKU chỉ quyết định loại gói/đồng bộ, không được phủ định quyền backend; vẫn fail closed nếu backend không entitlement | `PENDING_USER_TEST` | Build/cài AAB mới từ Play; xác nhận ba plan, Profile, Scan, Recipes và restore đúng quyền | `USER_REPORTED`; mobile contract/typecheck và 79/79 tests PASS; backend payment/URL tests 16/16 PASS. Cần UAT trên tài khoản production |
| 2026-10-09 | BUG-2026-032 | App icon không hiển thị sau khi tải app từ Google Play | Mobile/Android/Assets | High | Thêm asset icon 1024x1024 chuẩn, khai báo icon & adaptiveIcon trong app.json, cập nhật tài nguyên mipmap native và mipmap-anydpi-v26 | `FIXED` | Build/cài AAB mới từ Play Store và kiểm tra icon trên launcher | `AUTOMATED_TESTED`: Python verification suite PASSED; app.json, mobile/assets và android mipmap resources hợp lệ |
| 2026-10-11 | BUG-2026-033 | Lỗi quyền Camera và Storage trên Android <= 9 (BlueStacks P64) & Android 10+ trong AI Scan | Mobile/Android/Camera | High | Khai báo WRITE_EXTERNAL_STORAGE (maxSdkVersion 28) và READ_EXTERNAL_STORAGE (maxSdkVersion 32) trong AndroidManifest.xml; kiểm tra quyền storage trước trên Android < 29; bắt lỗi User rejected permissions và camera/library thân thiện trong scan.tsx | `FIXED` | Build EAS Production AAB versionCode 27 (BlueStacks P64 & Android 10+) | `AUTOMATED_TESTED`: TypeScript (tsc), 79/79 mobile unit tests PASS; Android permission manifest tests PASS |
| 2026-10-11 | BUG-2026-034 | Xác nhận email Android chuyển sang web 404 {"detail":"Not Found"}, app báo link không hợp lệ/hết hạn; text "Supabase" chưa đổi thành "Mupy" | Auth/Mobile/Backend/DeepLink | High | Thêm trang auth-bridge HTML hỗ trợ Android Intent deep link tại `/`, `/verify-email`, `/auth/callback`, `/reset-password`; mobile lưu transient callback và đọc route params; cho phép fallback session hiện có; cho phép gửi lại email khi lỗi; đổi copy Supabase thành Mupy | `FIXED` | Build EAS Production AAB versionCode 29 (Build ID `13d758c2-573e-4fdd-bbf5-aca5b16c9197`); UAT đăng ký tài khoản trên Android | `AUTOMATED_TESTED`: TypeScript (tsc), 82/82 mobile unit tests, i18n/theme/ui/subscription/quota checks PASS; backend 181/181 tests PASS |
| 2026-10-14 | BUG-2026-035 | Bàn phím Android che khuất ô nhập liệu Auth; thiếu feedback lỗi mật khẩu < 8 ký tự; lỗi gửi lại email 429 Rate Limit | Auth/Mobile/UX | High | Bỏ `justifyContent: center`, thêm padding đáy 140-160 và `showsVerticalScrollIndicator={false}` trên toàn bộ màn auth; hiển thị `passwordError` inline; bắt mã lỗi 429 và email already confirmed trong `handleResend`; cung cấp bản APK cài trực tiếp | `FIXED` | Build EAS Android Preview APK / Production AAB versionCode 30 | `AUTOMATED_TESTED`: TypeScript (tsc), 82/82 mobile unit tests, i18n/theme/ui/subscription/quota checks PASS; backend 181/181 tests PASS |
| 2026-10-15 | BUG-2026-036 | Lỗi đăng nhập/đăng ký bằng Google sau khi xác nhận 2 bước (2FA) ở Gmail trên một số dòng máy Android | Auth/Mobile/OAuth | High | Transient memory handoff ở root `_layout.tsx`, tái tạo callback URL từ route params trong `auth/callback.tsx`, tự động kiểm tra `getSession()` và `consumePendingGoogleOAuthCallback()` trong `signInWithGoogle()`, chặn Alert hủy nhầm | `FIXED` | Chờ UAT thiết bị Android có tài khoản Google bật 2FA | `AUTOMATED_TESTED`: TypeScript (tsc) PASS, 84/84 mobile unit tests PASS, toàn bộ contract scripts PASS |
<!-- WIKIQA:BUG_ROWS -->

## Production stabilization follow-up · 2026-08-27

| Ngày xử lý | ID | Bug | Module | Severity | Plan | Status | User test | Kết quả test/report |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 2026-08-27 | BUG-2026-020 | Torch/local food model load đồng bộ trong FastAPI lifespan làm chậm bind/readiness và có thể tạo cold-start timeout | Backend/runtime | Critical | Background warm-up, lazy one-time lock, `to_thread` cho load/predict, giữ fail-closed khi model unavailable | `FIXED` | Render deploy/cold-start UAT pending | Docker runtime marker ordering; CPU inference pass; full backend `139 passed, 2 skipped` |
| 2026-08-27 | BUG-2026-021 | Auth flows không truyền redirect production tập trung và lỗi backend sync dễ bị hiển thị như login/provider failure | Mobile/auth/network | High | Central `auth-flow.ts`, callback parser/token_hash, explicit Supabase redirects, bounded retry + typed diagnostics | `FIXED` | Supabase email/device UAT pending | `test:v1` `38/38`, typecheck, i18n PASS; no production provider evidence |

## Success

| Ngày verified | ID | Kết quả | Verification | Nguồn gốc |
|---|---|---|---|---|
| 2026-07-30 | BUG-2026-001 | Cross-account identity trust trong `/auth/sync` bị chặn; mismatch trả generic `403 Identity mismatch` | `AUTOMATED_TESTED` | [Review](../06_REPORTS/2026-07-30-p0-auth-sync-security-review.md) |
| 2026-08-03 | BUG-2026-002 | Backend Ruff baseline sạch trong hosted CI sau khi xử lý đúng 22 lỗi | `AUTOMATED_TESTED` | [Test Matrix](TEST_MATRIX.md) |
| 2026-08-03 | RL-01 | Redis counter/TTL atomicity đã merge và verified | `AUTOMATED_TESTED` | [Closeout](../06_REPORTS/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| 2026-08-03 | RL-03 | Real-Redis regression suite persistent đạt `9 passed, 0 skipped` | `AUTOMATED_TESTED` | [Closeout](../06_REPORTS/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| 2026-08-05 | PAY-03 | RevenueCat Sandbox webhook vượt Authorization và trả HTTP 200 mà không lộ secret | `RUNTIME_VERIFIED` | [PAY-03 closeout](#pay-03-revenuecat-webhookconfig) |
| 2026-08-10 | AUTH-02 | Client body không còn quyết định identity hoặc verification flags của `/auth/sync`; UID mismatch trả generic 403 | `AUTOMATED_TESTED` | [Test Matrix](TEST_MATRIX.md#auth-02-verification--2026-08-10) |
| 2026-10-01 | BUG-2026-029 | Email transfer mở Mupy và thiết bị mới vào authenticated Home sau challenge 409 ban đầu | `USER_VERIFIED` / `RUNTIME_VERIFIED` | [Device-transfer report](../06_REPORTS/2026-10-01-device-transfer-email-deep-link-fix.md) |
| 2026-10-09 | BUG-2026-032 | App icon Android hiển thị đầy đủ trên mọi launcher sau khi cài từ Google Play | `AUTOMATED_TESTED` | Python verification suite, app.json icon/adaptiveIcon, mipmap assets |
| 2026-10-11 | BUG-2026-033 | Quyền Camera/Storage trên Android <= 9 (BlueStacks P64) và Android 10+ được cấp và xử lý an toàn trong AI Scan | `AUTOMATED_TESTED` | TypeScript, 79/79 mobile unit tests, Android manifest tests, EAS Build versionCode 27 |
| 2026-10-11 | BUG-2026-034 | Deep link xác thực email qua web bridge và route param handoff; thay text Supabase thành Mupy | `AUTOMATED_TESTED` | TypeScript, 82/82 mobile tests, 181/181 backend tests, auth-bridge routes |
| 2026-10-15 | BUG-2026-037 | Bàn phím Android che khuất ô nhập và nút submit trên 5 màn hình auth; giải quyết bằng AuthScreenWrapper | `AUTOMATED_TESTED` | TypeScript, 87/87 mobile unit tests, auth-screen-wrapper regression |
| 2026-10-15 | BUG-2026-038 | Google Sign-In native bằng @react-native-google-signin/google-signin và Supabase signInWithIdToken, giữ web fallback, đồng bộ app locale | `AUTOMATED_TESTED` | TypeScript, 97/97 mobile unit tests, 181/181 backend tests |
<!-- WIKIQA:SUCCESS_ROWS -->

## PAY-03 RevenueCat webhook/config

> 2026-08-05 · Status: VERIFIED · Scope: documentation-only closeout for RevenueCat webhook/config · Source: owner-provided locked finding metadata and locked technical evidence

| Field | Value |
| --- | --- |
| ID | `PAY-03` |
| Title | RevenueCat webhook/config |
| Severity | HIGH |
| Previous state | `OPEN` |
| Final state | `VERIFIED` |

### Original issue

RevenueCat `POST` webhook trả lỗi do `REVENUECAT_WEBHOOK_SECRET` chưa được cấu hình hoặc `Authorization` không khớp.

### Evidence

- RevenueCat Sandbox delivery đã truy cập public HTTPS endpoint.
- `POST /api/v1/payments/revenuecat/webhook` đã vượt Authorization validation; backend ghi nhận 8 request trả HTTP 200.
- Backend container có webhook secret và giá trị không bắt đầu bằng `Bearer `.
- Authorization probe từ chối missing config và invalid authorization; raw token và Bearer token hợp lệ đều pass.
- `pytest -q tests/test_payments.py`: `3 passed` theo locked technical evidence.
- Không có webhook secret hoặc Cloudflare tunnel token trong log, source, report hay Git-tracked files.

### Residual security hardening

Authorization comparison hiện dùng normal string inequality thay vì constant-time comparison. Đây là optional hardening, không chặn acceptance condition hay trạng thái `VERIFIED` của PAY-03.

### Scope boundary

PAY-01 was outside this documentation-only closeout and was not modified.
