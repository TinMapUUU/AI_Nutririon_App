# Audit trước Google Play Closed Testing · 2026-08-26

> 2026-08-26 · Record: REVIEW · Scope: backend, mobile, auth, AI, Premium, production, account deletion, security và release evidence · Source: current source/diff, Docker Compose, Node/TypeScript, Expo Doctor, Android release manifest, HTTPS probes

## A. Executive Summary

**Verdict: `NOT READY`.** Bản vá local xử lý các lỗi P0/P1 tìm được trong code, nhưng chưa đủ điều kiện công bố Closed Testing vì production API hostname dùng bởi mobile/web form timeout, migration production chưa được xác minh, cấu hình EAS/RevenueCat/Supabase provider chưa có bằng chứng và chưa chạy bất kỳ kịch bản nào end-to-end trên AAB ký thật.

| Mức | Đã xử lý | Còn mở trước Closed Testing |
| --- | --- | --- |
| P0 | AI scan bỏ mock food và fail closed; logout/delete xóa cache theo user; native release không fallback localhost | Direct Render API timeout 120 giây; essential E2E trên signed artifact đạt `0/10` |
| P1 | Change Password; session/backend-sync recovery; remote verification claims; profile/AI numeric validation | Retention-policy mismatch; production migration 017 chưa xác minh; EAS/provider/Premium production chưa runtime-verified |
| P2 | Generic auth UI errors; branding Mupy; Android permission minimization; legal link local; Expo SDK patch alignment | Deployed deletion page vẫn dùng relative privacy link hỏng; native/app.json sync warning; dependency advisory toolchain còn mở |
| P3 | Không tự mở rộng cosmetic scope | Node ESM và Gradle deprecation warnings |

Không deploy, push, submit Google Play, đổi secret, reset database hay chạy migration production trong audit này.

## B. Existing features

| Feature | Existing | Works/evidence | Missing | Priority |
| --- | --- | --- | --- | --- |
| Email registration/login | Có | Source + backend/mobile automated gates | Provider/device production UAT | P0 gate |
| Logout | Có | Local cache/session cleanup regression test | Device A→logout→B UAT | P0 gate |
| Session persistence/refresh | Có | Supabase refresh + backend sync logic; transient failure recovery patched | Killed-app/expired-token UAT | P0 gate |
| Email verification | Có | Deep-link/re-send implementation; verified JWT claims | Supabase production policy/link lifecycle UAT | P1 |
| Forgot/reset password | Có | Deep link + generic request response + 8-char validation | Real email, expired/reused link, cold-start UAT | P1 |
| Change password | Đã bổ sung | Authenticated Supabase update + UI/typecheck | Real user logout/login with new password | P1 |
| Google Sign-In | Code OAuth có | Không mock | OAuth client/provider/SHA/redirect + production device proof | Recommended; external blocked |
| Phone OTP | Không | Phone chỉ là profile field | Provider, abuse controls, disclosure | DEFERRED |
| Account deletion | Có | JWT-only delete, non-enumerating request queue, public HTML routes | Production migration/provider deletion/form POST test | P0 gate |
| Home/Diary/Profile/Recipe | Có | Backend full suite + mobile contract gates | Signed-device E2E/data refresh/timezone UAT | P0/P1 gate |
| AI Scan/Coach | Có | Validation/safety/rate-limit suites; mock scan removed | Live provider/camera/network UAT | P0 gate |
| RevenueCat Premium | Có | Mapping/webhook/purchase guard contract tests | Android production SDK key, Play sandbox purchase/restore | P0 gate |

## C. Features implemented

- Thêm Settings → Change Password với validation 8 ký tự, confirm, loading và localized feedback.
- Password recovery dùng chung validation và xóa session/cache sau đổi mật khẩu.
- Giữ Supabase session khi backend lỗi tạm thời, hiển thị retry thay vì spinner vô hạn; chỉ clear session khi xác nhận `401`.
- Logout luôn clear Food, Usage, Recipe Library, Subscription và backend-sync state kể cả remote sign-out lỗi.
- Remote Supabase verification map phone/email/phone confirmation claims đúng trust boundary.
- AI scan reject negative/NaN/Infinity/malformed micronutrients/confidence/quantity; AI bị tắt không trả món mock.
- Profile/goal reject số âm, NaN, Infinity; vẫn cho `0 kg/tuần` với goal maintain.
- Native release API resolver fail closed nếu không phải public HTTPS; EAS production tập trung API/legal URL.
- Đồng bộ branding Mupy, loại microphone/storage/overlay permission dư thừa và cập nhật Expo SDK 54 patch.
- Sửa privacy link trong hai bản source deletion page; bản production chưa deploy patch này.

## D. Deferred features

- SMS OTP, phone verification, 2FA, Apple Sign-In và social login khác: `DEFERRED`, không phải Definition of Done hiện tại.
- Google Sign-In: code hiện hữu nhưng `BLOCKED BY EXTERNAL CONFIGURATION`; cần bật Google provider trong Supabase, khai báo OAuth clients/SHA, allow redirect schemes và test cancel/first/returning login trên AAB production.
- Không thêm telemetry, retention worker, queue admin workflow hay notification system khi chưa có decision/approval.

## E. Bugs fixed

| ID | Severity | Area | Problem / root cause | Fix / files | Tests | Status |
| --- | --- | --- | --- | --- | --- | --- |
| BUG-2026-012 | P0 | AI Scan | Config disable trả food mock như kết quả thật | Fail closed; strict scan schema (`ai_service.py`, `ai_scan.py`) | Scan regressions + full backend | `FIXED` |
| BUG-2026-013 | P0 | Auth/privacy | Logout lỗi mạng có thể giữ cache user cũ | Shared user-scoped cleanup (`authStore.ts`) | Release-safety + mobile suite | `FIXED` |
| BUG-2026-014 | P1 | Auth/session | Backend sync lỗi tạm thời xóa session hoặc spinner vô hạn | Preserve session, 401-only clear, retry state | Typecheck + resolver/release gates | `FIXED` |
| BUG-2026-015 | P1 | Auth | Remote token fallback thiếu verified claims | Map confirmed identity fields | Auth regression | `FIXED` |
| BUG-2026-016 | P1 | Account recovery | Không có Change Password; reset chỉ yêu cầu 6 ký tự | UI/store flow + shared 8-char validator | 2 password tests + typecheck | `FIXED` |
| BUG-2026-017 | P1 | Validation | Profile/scan chấp nhận negative/non-finite/model payload nguy hiểm | Pydantic constraints/validators | Profile/scan + full backend | `FIXED` |
| BUG-2026-018 | P0 | Production network | Release có thể dùng localhost/private URL | Public HTTPS fail-closed resolver; EAS base URL tập trung | 6 resolver tests | `FIXED_LOCAL`; production host blocked |
| BUG-2026-019 | P2 | Android/privacy | Image-picker kéo audio/storage permissions; Settings lộ localhost | Manifest removal + release-safety test + UI cleanup | Merged release manifest + 29 tests | `FIXED` |

## F. Remaining blockers

1. `https://ai-nutrition-app.onrender.com/health` timeout 120 giây/0 byte trong lần kiểm tra cuối. Mobile EAS và deletion form đều trỏ hostname này; custom domain cùng backend chỉ phục hồi sau cold start.
2. Chưa có AAB ký bằng EAS production credentials và chưa cài từ Play Internal/Closed Testing. Local Gradle release compile không chứng minh signing; EAS sẽ inject signing config theo [Expo Android build process](https://docs.expo.dev/build-reference/android-builds/), nhưng remote credential thực tế chưa kiểm tra.
3. EAS production Supabase/RevenueCat Android env, Supabase email/Google provider và RevenueCat Play products/entitlement chưa được runtime-verified. Chỉ báo `SET/MISSING/UNKNOWN`, không đọc/in secret.
4. Alembic local ở `017 (head)`; production revision `UNKNOWN`. Migration cần chạy sau approval: `alembic upgrade 017` (hoặc `upgrade head` nếu runbook chuẩn), sau đó `alembic current`. Audit không tạo migration mới và không chạy production migration.
5. Privacy Policy nói giữ dữ liệu không quá một tháng sau đóng tài khoản. Code thực tế xóa dữ liệu/account ngay khi authenticated deletion thành công; public email request nằm trong `account_deletion_requests` và không có 30-day worker/TTL/SLA. Chọn một trong hai trước release: (a) triển khai retention job 30 ngày + monitoring/test + legal exceptions, hoặc (b) sửa policy mô tả immediate deletion, request queue, backup/provider/legal retention chính xác.
6. Deployed page trả HTML thật nhưng privacy link relative `/privacy-policy.html` đang 404; local đã đổi sang GitHub legal page nhưng chưa deploy.
7. Không POST production delete-request để tránh tạo queue record ngoài test account; provider deletion cũng chưa chạy trên test account.
8. Expo Doctor `17/18`: dependency versions đã khớp; còn warning app config không tự sync vì repo giữ native Android. Manifest native đã đối chiếu thủ công, nhưng cần giữ quy trình sync rõ ràng.
9. `npm audit fix` không-breaking đã chạy; còn 23 advisory (10 high, 13 moderate) trong Expo/Metro/build chain. `--force` yêu cầu Expo 57 nên không áp dụng trong task SDK 54; cần theo dõi upstream/upgrade riêng.

## G. Tests

| Check | Result | Boundary |
| --- | --- | --- |
| Backend full + PostgreSQL + real Redis test DB | `136 passed, 2 skipped` | Không dùng Redis production; 45 warnings |
| Mobile TypeScript | PASS | Static |
| Mobile Node | `29/29 passed` | Contract/helper/source regressions |
| i18n/theme/UI/subscription/quota gates | PASS | Static/contract |
| Expo Doctor | `17/18` | Native config sync warning còn mở |
| Android `processReleaseMainManifest` | BUILD SUCCESSFUL; 110 tasks | Local `.env`, không phải EAS AAB |
| Release permissions | Internet, Camera, Biometric, Billing, network/install-referrer; không audio/storage/overlay/dev menu | Merged manifest |
| Local deletion routes | `GET/HEAD 200 text/html` cho extensionless và `.html` | Docker/local |
| Production deletion routes | `200 text/html` cho cả hai; CORS exact origin PASS | Không POST form |
| Custom production health | `200`, production JSON sau cold start | Availability ban đầu timeout 45 giây |
| Direct Render health | timeout 120 giây, 0 byte | P0 blocker |
| Privacy/Terms | `200 text/html` | GitHub Pages |

### Essential E2E

`E2E verified: 0/10` trên signed production/Play artifact. Cả 10 scenario New User, Returning User, Forgot Password, Change Password, Scan Meal, Edit Meal, AI Personalization, Premium, Restore và Account Deletion đều có code/automated evidence ở mức khác nhau nhưng chưa được chạy trọn luồng với provider thật và test account; không giả PASS.

## H. Production readiness

### NOT READY

Không được nâng lên `READY FOR CLOSED TESTING` cho đến khi:

- direct production API hoặc API base thay thế được xác minh ổn định;
- migration 017 và production env/provider được xác minh theo approval;
- EAS tạo signed AAB, Play test track cài được và essential E2E đạt 10/10;
- purchase/restore và account deletion dùng test account PASS;
- retention policy/code thống nhất và deployed privacy link đúng.

URL chính xác dành cho Google Play Console sau khi đóng blockers:

`https://nutritionhealth.id.vn/delete-account`

## File scope

- Backend: `app/core/security.py`, `app/schemas/{ai_scan,user}.py`, `app/services/ai_service.py`, packaged deletion HTML và bốn test modules.
- Mobile: auth store/screens/layout/settings, API/password helpers, app/native/EAS/env config, locale files, package/lock, `.easignore` và regression tests.
- Docs: `docs/legal/delete-account.html`.
- Wiki: Release Status, Bugs, Risks, Test Matrix, User Acceptance, Reports index, Changelog và report này.

## I. Production stabilization follow-up · 2026-08-27

> 2026-08-27 · Record: REVIEW · Scope: backend startup, Render health, Supabase auth callbacks, mobile backend sync và release evidence · Source: current source, Docker Compose runtime, automated tests và read-only HTTPS probes

### Kết quả implementation

Các dòng trong mục G là snapshot của audit ngày 2026-08-26; bảng probe ở mục I là evidence mới hơn và supersede các claim availability/CORS production trước đó.

- Backend không còn chặn `lifespan` bằng việc load Torch/model đồng bộ. App tạo background warm-up sau `APP_STARTUP_READY`; `ensure_loaded()` dùng lock, chỉ thử một lần và chạy `load()`/prediction ngoài event loop. Log chỉ có marker và `error_type`, không có token, mật khẩu, email hay secret.
- `/health` giữ liveness nhẹ, không gọi model/OpenAI/DB business. Container local ghi nhận `Application startup complete` trước `LOCAL_MODEL_WARMUP_SUCCEEDED` (CPU Torch 2.3.1, khoảng 6 giây); synthetic inference trả prediction hợp lệ.
- `/auth/sync` mobile có timeout 15 giây mỗi lần và tối đa 3 lần retry chỉ cho network/timeout/5xx. 401/403/4xx không retry; session chỉ bị clear khi 401 theo logic hiện hữu. UI phân biệt lỗi provider với backend unavailable.
- Signup/resend/reset/Google dùng redirect tập trung từ `mobile/lib/auth-flow.ts`; production fail-closed ngoài scheme `ainutrition`. Callback hỗ trợ query PKCE, implicit fragment và Supabase `token_hash`; verify-email xử lý callback thật, không chỉ là form mock.

Follow-up files chính: `backend/app/main.py`, `backend/app/services/local_model_service.py`, `backend/app/api/v1/{ai_scan,recipes,auth}.py`, `backend/Dockerfile`, `backend/tests/test_startup.py`, `mobile/lib/{auth-flow,backend-sync,supabase,api}.ts`, `mobile/stores/authStore.ts`, auth screens/locales và regression tests.

### Test và probe mới nhất

| Check | Kết quả | Giới hạn |
| --- | --- | --- |
| Backend Compose + Redis test DB | `139 passed, 2 skipped, 45 warnings` với `TEST_REDIS_URL=redis://redis:6379/15` | Local only; 9 test Redis sẽ setup-error nếu bỏ biến bắt buộc |
| Mobile type/contract gates | `typecheck`, `i18n`, `theme`, `ui`, `subscription`, `quota` PASS; `test:v1` `38/38` PASS | Static/Node; chưa phải signed device |
| Alembic local | `current=017 (head)`, `heads=017` | Production revision vẫn `UNKNOWN`; không chạy production migration |
| Local routes/CORS | `/delete-account` và `.html` HEAD `200 text/html`; CORS exact origin `200` | Local Docker |
| Direct Render `/health` | 3 lần timeout 20 giây, 0 byte | Production API vẫn chưa chứng minh ổn định |
| Custom `/health` | 3 lần timeout (20 giây; lần TLS khoảng 13 giây) | Edge có thể cold-start; cần Render logs/health-check verification |
| Custom deletion pages | `/delete-account` và `.html` đều `200 text/html`, không redirect loop | GET only; form POST/CORS production chưa probe để tránh tạo queue record |

### Findings và blocker cập nhật

- Deployed deletion HTML vẫn có link tương đối `./privacy-policy.html` (quan sát qua GET); link này có thể 404 trên custom host. Source/docs local đã trỏ legal URL tuyệt đối nhưng chưa deploy.
- Form production vẫn gọi `https://ai-nutrition-app.onrender.com/api/v1/account/delete-request`; direct host đang timeout, nên HTML 200 không đồng nghĩa chức năng POST đã usable.
- Render Free service có sleep/cold-start; Render health check yêu cầu phản hồi 2xx/3xx trong 5 giây. Đây là rủi ro availability cần owner kiểm tra/deploy, không tự sửa bằng cách đổi service hay external config.
- Privacy policy vẫn mismatch: authenticated `DELETE /account` xóa ngay; `account_deletion_requests` chỉ lưu queue, không có worker/TTL/SLA 30 ngày, trong khi policy nói tối đa một tháng. Chọn (A) triển khai retention job có monitoring/legal exception, hoặc (B) sửa policy mô tả đúng immediate deletion, queue và retention của backup/provider/pháp lý.

### Cấu hình thủ công còn cần xác nhận

| Hạng mục | Trạng thái/evidence |
| --- | --- |
| Supabase Site URL | Cần owner đặt/xác nhận `https://nutritionhealth.id.vn` cho web/default redirect |
| Supabase Redirect URLs | Cần allow-list `ainutrition://verify-email`, `ainutrition://reset-password`, `ainutrition://auth/callback`, `ainutrition://transfer-device` và các dev-build URL chính xác |
| Supabase email templates | Kiểm tra template dùng `{{ .RedirectTo }}` thay vì URL localhost cố định |
| EAS | `eas.json` có production Render API + legal URL; Supabase/RevenueCat production env, signing credentials và Play products là `UNKNOWN` (không đọc secret) |
| Migration | Local `017 (head)`; production `UNKNOWN`; sau approval chạy `alembic upgrade 017` rồi `alembic current` |

### Verdict

`BLOCKED_BY_EXTERNAL_CONFIG`: local implementation và regression gates đạt; production API availability, deployed HTML/link, Supabase dashboard/provider/template, migration 017, EAS signed AAB, RevenueCat và 11 kịch bản UAT vẫn chưa được xác minh. Không nâng verdict thành `READY_FOR_PRODUCTION_UAT` hay `READY_FOR_CLOSED_TESTING`.
