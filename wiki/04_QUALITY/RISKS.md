# Risks

## Password recovery/profile UX residual risk · 2026-08-29

> 2026-08-29 · Status: PENDING_USER_TEST · Scope: real Supabase email deep-link timing and account-method metadata on Android · Source: current mobile implementation and local regression gates

| ID | Date | Risk | Area | Severity | Mitigation | Status | Link |
|---|---|---|---|---|---|---|---|
| RISK-2026-038 | 2026-08-29 | Android may deliver the reset route, Linking event and `PASSWORD_RECOVERY` event in different orders; Supabase provider metadata for a newly created password needs device confirmation | Mobile/auth UX | High | Wait for callback/session, validate route/params, dedupe completion, final `getSession()` truth check, provider-based status and explicit UAT checklist | `PENDING_USER_TEST` | [Password/profile recovery report](../06_REPORTS/v1_history/2026-08-29-password-profile-recovery-ux.md) |

## Android Google OAuth callback lifecycle · 2026-08-28

> 2026-08-28 · Status: VERIFIED · Scope: Android dev-client callback delivery after JS runtime reload · Source: source inspection and mobile regression A-F

| ID | Date | Risk | Area | Severity | Mitigation | Status | Link |
|---|---|---|---|---|---|---|---|
| RISK-2026-036 | 2026-08-28 | `openAuthSessionAsync()` promise could be lost when the Android dev-client recreated the JS runtime, leaving a valid Google callback unconsumed | Mobile/auth lifecycle | High | `/auth/callback` consumes initial/live URLs through the shared validated idempotent completer; session/backend retry behavior is covered by regression tests | `PENDING_USER_TEST` | [Lifecycle report](../06_REPORTS/v1_history/2026-08-28-google-oauth-callback-lifecycle-fix.md) |

## Google OAuth UX race and account reuse - 2026-08-28

> 2026-08-28 - Status: PENDING_USER_TEST - Scope: provider account chooser and duplicate callback UI before Closed Testing - Source: current mobile source, regression tests and local quality gates

| ID | Date | Risk | Area | Severity | Mitigation | Status | Link |
|---|---|---|---|---|---|---|---|
| RISK-2026-037 | 2026-08-28 | Browser account reuse after Mupy logout and duplicate Android callback could select the wrong Google account or show a false expired-link screen | Mobile/auth UX | High | Send `prompt=select_account`; use idempotent callback completion and current Supabase session truth before visible error; keep provider errors fail-closed | `PENDING_USER_TEST` | [UX finalization](../06_REPORTS/v1_history/2026-08-28-google-oauth-ux-finalization.md) |

## Supabase client-key exposure audit - 2026-08-28

> 2026-08-28 · Status: BLOCKED · Scope: mobile/EAS Supabase client key and Git history exposure · Source: current key metadata scan, HEAD comparison and local auth/mobile tests

| ID | Date | Risk | Area | Severity | Mitigation | Status | Link |
|---|---|---|---|---|---|---|---|
| RISK-2026-035 | 2026-08-28 | Legacy `service_role` JWT metadata remains in Git history under old `mobile/eas.json` preview/production `EXPO_PUBLIC_SUPABASE_ANON_KEY`; current working-tree values are publishable | Security/configuration | Critical | Revoke/rotate the exposed service credential, verify no client/EAS service-role value remains, and perform approved history cleanup before release | `BLOCKED` | [Client-key audit](../06_REPORTS/v1_history/2026-08-28-supabase-key-google-config-audit.md) |

## Closed Testing residual risks · 2026-08-26

> 2026-08-26 · Status: BLOCKED · Scope: production network, signed build, providers, dependency and privacy gates · Source: current audit and runtime evidence

| ID | Ngày | Risk | Area | Mức độ | Mitigation | Status | Link |
| --- | --- | --- | --- | --- | --- | --- | --- |
| RISK-2026-029 | 2026-08-26 | Direct Render API hostname dùng bởi mobile/form timeout 120 giây; custom domain chỉ phục hồi sau cold start | Production/network | Critical | Điều tra Render/DNS/routing; chỉ đổi centralized API base sau owner approval; probe từ thiết bị/mạng thật | `BLOCKED` | [Audit](../06_REPORTS/v1_history/2026-08-26-google-play-closed-testing-audit.md#f-remaining-blockers) |
| RISK-2026-030 | 2026-08-26 | Chưa có signed EAS AAB/Play install và essential E2E hiện `0/10` | Release/UAT | Critical | Build bằng production profile/remote credentials, cài từ test track và chạy đủ 10 scenario với test accounts | `BLOCKED` | [Audit](../06_REPORTS/v1_history/2026-08-26-google-play-closed-testing-audit.md#essential-e2e) |
| RISK-2026-031 | 2026-08-26 | Production migration 017, EAS env, Supabase providers và RevenueCat Android products chưa có runtime evidence | Config/integration | High | Verify SET/MISSING không lộ secret; migrate chỉ sau approval; sandbox purchase/restore/webhook UAT | `BLOCKED` | [Audit](../06_REPORTS/v1_history/2026-08-26-google-play-closed-testing-audit.md#f-remaining-blockers) |
| RISK-2026-032 | 2026-08-26 | Expo/Metro dependency tree còn 23 npm advisories; non-breaking fixes đã hết, force sẽ nâng Expo 57 | Supply chain | High | Không force major; theo dõi SDK-compatible upstream patches, rerun audit và threat-model build-time exposure | `IN_PROGRESS` | [Audit](../06_REPORTS/v1_history/2026-08-26-google-play-closed-testing-audit.md#f-remaining-blockers) |

## Account deletion risks · 2026-08-25

> 2026-08-25 · Status: TRIAGED · Scope: deletion release/privacy/operations · Source: current implementation, policy text and public host probe

| ID | Ngày | Risk | Area | Mức độ | Mitigation | Status | Link |
| --- | --- | --- | --- | --- | --- | --- | --- |
| RISK-2026-025 | 2026-08-25 | Privacy Policy cam kết tối đa một tháng nhưng không có retention worker/TTL cho queue hoặc dữ liệu đủ điều kiện | Privacy/legal | High | Owner/legal chọn: triển khai 30-day worker + monitoring/test, hoặc sửa policy đúng implementation trước release | `BLOCKED` | [Report](../06_REPORTS/v1_history/2026-08-25-account-deletion-google-play.md#7-retention-và-privacy-policy) |
| RISK-2026-026 | 2026-08-25 | Public deletion page từng 404; hiện routes/CORS đã hoạt động nhưng deployed privacy link còn 404 và form trỏ direct Render đang timeout | Release/web | High | Deploy local legal-link fix; ổn định/đổi centralized API base theo approval; test form bằng test account | `IN_PROGRESS` | [Current audit](../06_REPORTS/v1_history/2026-08-26-google-play-closed-testing-audit.md#f-remaining-blockers) |
| RISK-2026-027 | 2026-08-25 | Supabase Auth delete và PostgreSQL commit không có distributed transaction; rare post-provider commit failure cần reconcile | Auth/data | High | Alert/hashed correlation + operator reconciliation; cân nhắc durable deletion job/outbox trong task riêng | `DETECTED` | [Report](../06_REPORTS/v1_history/2026-08-25-account-deletion-google-play.md#9-residual-risks-và-release-gate) |
| RISK-2026-028 | 2026-08-25 | Email request queue chưa có admin workflow, SLA hoặc cleanup; production migration chưa xác minh | Operations/privacy | High | Chốt runbook/admin handling/retention; verify revision và migrate 017 chỉ theo approval. CORS exact origin đã runtime-verified 2026-08-26 | `IN_PROGRESS` | [Current audit](../06_REPORTS/v1_history/2026-08-26-google-play-closed-testing-audit.md) |

## Production stabilization follow-up · 2026-08-27

| ID | Ngày | Risk | Area | Mức độ | Mitigation | Status | Link |
| --- | --- | --- | --- | --- | --- | --- | --- |
| RISK-2026-033 | 2026-08-27 | Direct Render và custom `/health` đều timeout trong probe mới; deletion HTML 200 không chứng minh API POST usable | Production/network | Critical | Owner kiểm tra Render service/health-check path/logs, cold-start và deployment; không đổi base URL hoặc service trong task này | `BLOCKED` | [Stabilization follow-up](../06_REPORTS/v1_history/2026-08-26-google-play-closed-testing-audit.md#i-production-stabilization-follow-up--2026-08-27) |
| RISK-2026-034 | 2026-08-27 | Source đã sửa privacy URL nhưng deployed deletion page còn relative link và chưa xác minh CORS/POST production | Release/web/privacy | High | Deploy sau approval; GET/HEAD/OPTIONS và POST bằng test account; chốt retention-policy/code trước Google Play | `BLOCKED` | [Stabilization follow-up](../06_REPORTS/v1_history/2026-08-26-google-play-closed-testing-audit.md#i-production-stabilization-follow-up--2026-08-27) |

> 2026-08-24 · Status: TRIAGED · Scope: Recommendation Engine residual health-data/privacy risks · Source: current data model, runtime evidence and explicit data limitations

## Recommendation residual risks · 2026-08-24

| ID | Ngày | Risk | Area | Mức độ | Mitigation | Status | Link |
| --- | --- | --- | --- | --- | --- | --- | --- |
| RISK-2026-022 | 2026-08-24 | Health conditions/notes are sensitive JSONB profile data; specialist privacy/security review and production retention/access policy are not evidenced | Privacy/security | High | V2 minimizes model context and logs categories/counts only; complete specialist review before release | IN_PROGRESS | [V2 review](../06_REPORTS/v1_history/2026-08-24-ai-coach-conversational-v2.md) |
| RISK-2026-023 | 2026-08-24 | VN candidate data has macros but no sodium/micronutrients, limiting disease-context ranking | Nutrition/data | Medium | Keep Health Fit neutral, disclose missing data, add sourced nutrient data before stronger claims | IN_PROGRESS | [Data Flow](../02_ARCHITECTURE/DATA_FLOW.md#personalization-and-recommendation-data--2026-08-24) |
| RISK-2026-024 | 2026-08-24 | Paid model quality/cost/latency, provider tool selection and safety-fallback rate lack live/shadow evidence | AI/release | High | Start shadow mode on allowlist, monitor versioned redacted traces, then staged percentage rollout | DETECTED | [V2 review](../06_REPORTS/v1_history/2026-08-24-ai-coach-conversational-v2.md) |

> 2026-07-29 · Status: DETECTED · Scope: P0 quota/payment/auth/test risks · Source: current code/config/migrations/tests and executed checks

> 2026-07-30 · Status: TRIAGED · Scope: P0 auth closeout plus remaining security, integration and concurrency risks · Source: user-provided P0 evidence, current code/tests and explicit remaining-risk list

> 2026-08-03 · Status: TRIAGED · Scope: RL-01/RL-03 remediation closeout and residual rate-limiting risks · Source: backend/security closeout evidence and current owner pages

> 2026-08-03 · Status: TRIAGED · Scope: post-merge residual risk boundary · Source: merge `a4f7f9f`, verified six-route coverage and hosted CI evidence

> 2026-08-10 · Status: VERIFIED · Scope: RISK-2026-007/AUTH-02 client verification-claim boundary · Source: current auth route, focused regression and Docker Compose full suite

> 2026-08-10 · Status: IN_PROGRESS · Scope: bounded SEC-01 error/log exposure remediation · Source: API/log grep, current patch and executed regressions

## Risk register

| ID | Ngày | Risk | Area | Mức độ | Mitigation | Status | Link |
| --- | --- | --- | --- | --- | --- | --- | --- |
| RISK-2026-001 | 2026-07-29 | Backend pytest không collect được trong môi trường local vì thiếu `httpx`, `pydantic_settings`; pytest đồng thời cảnh báo `Unknown config option: asyncio_mode` | Quality/backend | High | Dependencies đã được bổ sung trong môi trường xác minh (local mitigation); tiếp tục giữ CI/Docker parity | `VERIFIED` | [Test Matrix](TEST_MATRIX.md) |
| RISK-2026-002 | 2026-07-29 | `backend/tests/test_ai_scan.py` và `backend/tests/test_foods.py` là file rỗng; scan, food/diary và recipe không có coverage từ hai file này | Quality/core flows | High | Tạo test thực sự ở task riêng; không coi file tồn tại là evidence | `DETECTED` | [Test Matrix](TEST_MATRIX.md) |
| RISK-2026-003 | 2026-07-29 | Entitled RevenueCat product chưa map làm quota/payment trả `503` theo fail-closed policy | Payment/quota | High | Giữ exact product/alias mapping ở backend, kiểm tra contract trước deploy, không fallback sang plan đoán | `DETECTED` | [Integrations](../02_ARCHITECTURE/INTEGRATIONS.md) |
| RISK-2026-004 | 2026-07-29 | Không thấy worker/scheduler cleanup reservation; expired reservations được refund lazy khi có lần reserve sau | Quota/data | Medium | Theo dõi growth của `quota_reservations`; chỉ thêm cleanup job sau khi có yêu cầu/decision riêng | `DETECTED` | [Data Flow](../02_ARCHITECTURE/DATA_FLOW.md) |
| RISK-2026-005 | 2026-07-29 | Auth remote fallback phụ thuộc `SUPABASE_URL` và `SUPABASE_SERVICE_KEY`; JWKS/issuer/audience sai có thể làm request auth thất bại | Auth/security | High | Giữ HS256/JWKS/remote paths có test, validate environment không lộ secret, chạy backend suite trong môi trường đủ dependency | `DETECTED` | [API Flow](../02_ARCHITECTURE/API_FLOW.md) |
| RISK-2026-006 | 2026-07-29 | Payment/webhook integration, native purchase/restore/cancellation và provider state chưa có runtime/device evidence trong phiên sync | Payment/release | High | Chưa tạo Success/UAT; giữ `UNKNOWN` cho đến khi có Development Build/provider test và evidence người dùng | `DETECTED` | [Test Matrix](TEST_MATRIX.md) |
| RISK-2026-007 | 2026-07-30 | `email_verified` và `phone_verified` nhận từ request body thay vì verified JWT | Auth/security | High | Route bỏ qua body flags, lấy claims từ verified JWT; phone verified còn yêu cầu phone claim khớp | `VERIFIED` | [API Flow](../02_ARCHITECTURE/API_FLOW.md) |
| RISK-2026-008 | 2026-07-30 | Legacy `_merge_stale_email_user` vẫn tồn tại nhưng hiện không được gọi bởi sync flow | Auth/maintenance | Medium | Xóa hoặc cô lập helper trong decision/task riêng; không dùng lại làm account recovery mặc định | `DETECTED` | [Backend](../02_ARCHITECTURE/BACKEND.md) |
| RISK-2026-009 | 2026-07-30 | Rate limiting đã bảo vệ đúng 6 AI routes nhưng chưa chứng minh toàn bộ rate limiting hoặc multidimensional anti-automation | AI/security | High | Giữ bounded six-route limiter; xử lý coverage/user-IP-device/provider controls ở task riêng trước production hardening | `DETECTED` | [RL-01/RL-03 closeout](../06_REPORTS/v1_history/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| RISK-2026-010 | 2026-07-30 | Upload/image payload limits và resource abuse boundary chưa được xác nhận đầy đủ | Upload/security | High | Chốt byte/pixel/content-type/time limits và test rejection trong task riêng | `DETECTED` | [Test Matrix](TEST_MATRIX.md) |
| RISK-2026-011 | 2026-07-30 | Exception sanitization chưa được kiểm chứng end-to-end cho mọi auth/payment/AI path | API/security | High | Auth/non-payment AI đã dùng generic codes; payment/Stripe paths cần task riêng | `IN_PROGRESS` | [API Flow](../02_ARCHITECTURE/API_FLOW.md) |
| RISK-2026-012 | 2026-07-30 | Chưa có đủ quota concurrency tests dưới tranh chấp request đồng thời | Quota/data | High | Bổ sung integration tests với PostgreSQL advisory lock và concurrent reservations | `DETECTED` | [Test Matrix](TEST_MATRIX.md) |

## RL-01/RL-03 residual-risk records

RL-01 và RL-03 đã `MERGED` tại `a4f7f9f`, `VERIFIED` trong remediation scope và có hosted GitHub Actions lint/test `PASSED`. Các record dưới đây vẫn `DETECTED`, không được coi là risk acceptance và cần task/decision riêng.

RISK-2026-009 vẫn là broad risk về coverage/rate limiting ngoài bounded RL-01/RL-03; không dùng closeout này để chuyển toàn bộ risk đó thành `VERIFIED`.

| ID | Ngày | Risk | Area | Mức độ | Mitigation | Status | Link |
| --- | --- | --- | --- | --- | --- | --- | --- |
| RISK-2026-013 | 2026-08-03 | RL-02: Docker startup policy và Redis dependency readiness chưa là remediation scope | Infrastructure/release | High | Task riêng cho startup/readiness policy; không thay đổi trong RL-01/RL-03 | `DETECTED` | [RL-01/RL-03 closeout](../06_REPORTS/v1_history/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| RISK-2026-014 | 2026-08-03 | RL-04: broad `except Exception` có thể che lỗi logic ngoài operational Redis errors | Backend/security | Medium | Review/patch riêng; remediation này không thay đổi exception policy | `DETECTED` | [RL-01/RL-03 closeout](../06_REPORTS/v1_history/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| RISK-2026-015 | 2026-08-03 | Account farming có thể vượt qua per-account limit | Anti-automation/AI cost | High | Account/device/risk-signal controls riêng; không claim full anti-automation | `DETECTED` | [RL-01/RL-03 closeout](../06_REPORTS/v1_history/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| RISK-2026-016 | 2026-08-03 | Token sharing làm nhiều client dùng chung identity đã verify | Anti-automation/identity | High | Session/token sharing controls riêng; không thay đổi identity policy | `DETECTED` | [RL-01/RL-03 closeout](../06_REPORTS/v1_history/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| RISK-2026-017 | 2026-08-03 | IP rotation làm suy yếu dimension IP khi account limit bị abuse | Anti-automation/network | Medium | Multidimensional throttling/risk detection riêng; không dùng IP-only claim | `DETECTED` | [RL-01/RL-03 closeout](../06_REPORTS/v1_history/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| RISK-2026-018 | 2026-08-03 | Unauthenticated IP fallback không reachable trong flow hiện tại | API/anti-automation | Medium | Xác minh reachability và policy trong task riêng; không coi fallback là control đã có | `DETECTED` | [RL-01/RL-03 closeout](../06_REPORTS/v1_history/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| RISK-2026-019 | 2026-08-03 | AI cost exposure khi Redis outage do fail-open | AI/cost/availability | High | Giữ nguyên fail-open policy; policy decision và cost fallback riêng | `DETECTED` | [Security closeout](../06_REPORTS/v1_history/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| RISK-2026-020 | 2026-08-03 | Raw identity trong Redis key có thể tạo privacy/cardinality exposure | Backend/privacy | Medium | Key-format redesign/PII minimization riêng; không thay đổi trong RL-01/RL-03 | `DETECTED` | [Security closeout](../06_REPORTS/v1_history/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| RISK-2026-021 | 2026-08-03 | Recipe logs ngoài limiter chưa được review redaction | Observability/privacy | Medium | Recipe logs dùng `user_id_suffix`, bỏ label/dish name và không log image/base64 | `VERIFIED` | [Test Matrix](TEST_MATRIX.md#sec-01-bounded-verification--2026-08-10) |

## Evidence boundary

- Các risk trên được ghi từ static code/config/migration và lệnh kiểm tra ngày 2026-07-29.
- Không risk nào được coi là bug đã xác nhận ở production.
- Không tạo Success, UAT hoặc Decision từ các risk này.
