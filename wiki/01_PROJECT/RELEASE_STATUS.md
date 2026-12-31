# Release status

## Mupy v2.0.0 Production Release Readiness (Phase 7) · 2027-01-01

> 2027-01-01 · Status: READY_FOR_DEPLOY (chờ cấu hình Cloud & Store signing bên ngoài) · Scope: Hoàn tất Phase 6 (`9b31ecf` đã push `origin/develop-v2`) và tạo trọn bộ hạ tầng phát hành Phase 7: `render.yaml` Blueprint (Starter Singapore, Docker `765 MB`, `SQL_ECHO=false`), `.github/workflows/android-release.yml` (full gates + AAB/split-APK + ký tạm `if: always()` cleanup), `mobile_flutter/android/key.properties.example`, nâng cấp `.github/workflows/ios-unsigned-ipa.yml` (truyền thêm vars tùy chọn cho bản preview), và runbook [`PRODUCTION_RELEASE_CHECKLIST.md`](../02_ARCHITECTURE/v2_greenhouse/PRODUCTION_RELEASE_CHECKLIST.md) · Source: GitHub Actions YAML validation, Flutter gates & Phase 6 release profiling (`25.33–28.68 MB` split APKs)

| Hạng mục | Trạng thái kỹ thuật | Bước hành động tiếp theo |
| --- | --- | --- |
| 1. Render Backend Blueprint | Đã có [`render.yaml`](../../render.yaml) (`mupy-api`, `rootDir: backend`, `plan: starter`, `region: singapore`, `/health`, 8 biến `sync: false`) | Kết nối Blueprint trên Render Dashboard & điền 8 biến mật |
| 2. Supabase Postgres & Upstash Redis | Auth `qhqqptqqhyldfofkoxxc.supabase.co` đã chạy `JWKS_OK` + Admin `200`; Postgres production chưa migrate | Chạy `alembic upgrade head` (`021`) + `seed_vn_foods.py` (`54/54`) trên Supabase Postgres; tạo Upstash Redis Free (`rediss://...`) |
| 3. Android Release CI/CD & Signing | Đã có [`.github/workflows/android-release.yml`](../../.github/workflows/android-release.yml) + [`key.properties.example`](../../mobile_flutter/android/key.properties.example), R8 minify/shrink, `allowBackup="false"`, `usesCleartextTraffic="false"` | Di chuyển `mupy-upload.jks` ra ngoài repo, nạp 4 secret `ANDROID_KEYSTORE_*`/`ANDROID_KEY_*`, thêm SHA-1 vào Google OAuth |
| 4. iOS Build & TestFlight | Đã nâng cấp [`.github/workflows/ios-unsigned-ipa.yml`](../../.github/workflows/ios-unsigned-ipa.yml) truyền thêm `GOOGLE_WEB_CLIENT_ID`, `REVENUECAT_IOS_API_KEY`, `SENTRY_DSN`, `ENABLE_3D_VIEWER` khi có vars | Bản `.ipa` unsigned đã test Auth + Scan trên iPhone thật qua LAN; lên Store/TestFlight cần Apple Developer (`$99/năm`) |
| 5. Store Compliance & UAT 10 luồng | Đã ghi đầy đủ bảng Google Play Data Safety, Apple Privacy Labels, Release Notes `v2.0.0` (VI/EN) và ma trận 10 luồng UAT | Chạy UAT thiết bị thật Android + iOS trên API HTTPS Render trước khi rollout rộng |

## EAS Project Migration & Android Keystore Audit · 2026-10-19

> 2026-10-19 · Status: VERIFIED · Scope: Chuyển đổi tài khoản EAS sang tổ chức mới `tinmapumaps-team` (Project ID: `0af378c9-e5b2-4116-b77a-5cfc6a61659c`), xác thực cấu hình `mobile/app.json`, đánh giá tác động Keystore / SHA-1 fingerprint tới Google Native Sign-In và remote secrets RevenueCat · Source: EAS CLI verification (`npx eas whoami`, `npx eas project:info`, `npx eas config`), quality gates, contract checks

| Hạng mục | Trạng thái kỹ thuật | Hướng dẫn thực thi & Tác động |
| --- | --- | --- |
| 1. EAS Account & Project | Khớp 100% tài khoản `tinmapumap` (`mapndm2.2.0.4@gmail.com`), tổ chức `tinmapumaps-team` | `mobile/app.json` đã cập nhật đúng `projectId: "0af378c9-e5b2-4116-b77a-5cfc6a61659c"` và `"owner": "tinmapumaps-team"`. Lệnh `npx eas project:info` và `npx eas config -p android --profile preview` xác thực thành công. |
| 2. Android Keystore & SHA-1 | Keystore EAS mới độc lập với Keystore cũ và `debug.keystore` cục bộ | Khi build preview lần đầu trên tài khoản mới, EAS sẽ sinh Keystore mới với SHA-1 mới. Bắt buộc tra cứu SHA-1 bằng `npx eas credentials -p android` (hoặc Expo Dashboard) và thêm vào OAuth 2.0 Android Client ID trong Google Cloud Console (`com.ainutrition.app`) để tránh lỗi `DEVELOPER_ERROR` (code 10). |
| 3. Biến môi trường EAS | Đã nạp biến RevenueCat trên preview; biến client cốt lõi đã nhúng trong `mobile/eas.json` | Cấu hình `preview` trong `eas.json` đã chứa đủ API URL, Supabase, Google Client ID, AdMob. Biến `EXPO_PUBLIC_REVENUECAT_ANDROID_API_KEY` đã được nạp thành công trên environment `preview` qua `eas env:create`. |
| 4. Quy trình Build Preview | Profile `preview` sinh APK độc lập | Chạy lệnh `npx eas build -p android --profile preview` tại thư mục `mobile/`. |

## Backend Deploy Preparation & Preview Build Verification (Phase 10) · 2026-10-18

> 2026-10-18 · Status: READY_FOR_DEPLOY · Scope: Chuẩn bị triển khai Backend, kiểm tra an toàn Git, script post-migration 018-019 và kịch bản smoke test 15 phút · Source: Phase 10 hardening (BUG-2026-055)

| Hạng mục | Trạng thái kỹ thuật | Hướng dẫn thực thi |
| --- | --- | --- |
| 1. Git Push | Nhánh `feature/mupy-release-hardening` sạch sẽ | Chạy lệnh `git push -u origin feature/mupy-release-hardening`. Không push master, không dùng force. |
| 2. Backend Env (Render) | `DATABASE_URL` bắt buộc khởi động | Cấu hình `DATABASE_URL`, `REDIS_URL`, `SUPABASE_URL`, `SUPABASE_SERVICE_KEY`, `SUPABASE_JWT_SECRET`, `OPENAI_API_KEY`, cùng các cờ: `AI_COACH_V2_ENABLED=True`, `AI_COACH_PROMPT_VERSION=coach-v2.1`, `APP_MIN_VERSION=1.0.0`, `APP_LATEST_VERSION=1.0.0`, `APP_UPDATE_URL_ANDROID=market://details?id=com.ainutrition.app`, `APP_UPDATE_CHECK_ENABLED=True`. |
| 3. DB Migration (018-019) | Alembic revision chain 017 -> 018 -> 019 | Chạy `alembic upgrade head` trên database production / staging. |
| 4. Post-Migration Check | File `docs/deploy/post-migration-checks.sql` | Chạy 7 câu lệnh SELECT trong Supabase Dashboard SQL Editor để xác nhận head '019' và cấu trúc cột mới. |
| 5. Post-Deploy Probe | Endpoints `/health`, `/version-check`, `/coach/chat` | Chạy lệnh curl kiểm tra HTTP 200, semver và phản hồi coach song ngữ vi/en. |
| 6. Preview Build (EAS) | Profile `preview` sinh APK độc lập | Chạy `npx eas build -p android --profile preview` trong thư mục `mobile/`. |
| 7. Smoke Test (15 phút) | 8 bước kiểm thử thiết bị Android | Thực hiện lần lượt 8 bước smoke test kèm kiểm tra logcat theo checklist. |

## AdMob Production Activation Checklist (Phase 6/6B) · 2026-10-16

> 2026-10-16 · Status: PENDING_DEPLOY · Scope: Quy trình bắt buộc khi chuyển từ ID Test sang ID AdMob thật · Source: Phase 6B hardening review

| Bước | Hành động | Chi tiết kỹ thuật & Lý do |
| --- | --- | --- |
| 1. Sửa tay AndroidManifest.xml | **Sửa trực tiếp `APPLICATION_ID`** trong `mobile/android/app/src/main/AndroidManifest.xml` | `EXPO_PUBLIC_*` không thể inject vào native manifest, và trong bare workflow EAS Build KHÔNG chạy `prebuild` (config plugin `app.json` không ghi vào native). Phải sửa tay thẻ `<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="ca-app-pub-THẬT~THẬT"/>`. Nếu quên, app vẫn chạy bằng ID test của Google và không có doanh thu. |
| 2. Đăng ký Test Device ID | **Thêm thiết bị dev vào danh sách test** | Tuyệt đối không click hoặc request ad thật trên thiết bị cá nhân để tránh bị Google khóa tài khoản AdMob vĩnh viễn vì vi phạm lưu lượng không hợp lệ. Đăng ký Test Device ID trong AdMob Console hoặc qua cấu hình `testDeviceIdentifiers`. |
| 3. Chặn danh mục nhạy cảm | **Chặn danh mục Giảm cân & Y tế trong AdMob** | Mupy là ứng dụng dinh dưỡng & sức khỏe khoa học. Trong Google AdMob Console -> Blocking Controls -> Sensitive Categories: chặn "Giảm cân / Dieting", "Thuốc & Thực phẩm chức năng giảm cân", "Phẫu thuật thẩm mỹ", "Nội dung y tế nhạy cảm". |
| 4. Khai báo độ tuổi Play Console | **Xác nhận Target Audience trong Google Play Console** | Vào Play Console -> Chính sách ứng dụng (App Content) -> Target audience and content: xác nhận độ tuổi mục tiêu (từ 18 tuổi trở lên, hoặc 13+), đảm bảo quảng cáo phục vụ phù hợp với chính sách Google Play Families Policy. |
| 5. Cấu hình biến môi trường EAS | **Đặt biến môi trường trên EAS** | Cung cấp `EXPO_PUBLIC_ADMOB_BANNER_ID`, `EXPO_PUBLIC_ADMOB_INTERSTITIAL_ID`, và chỉ đặt `EXPO_PUBLIC_ADS_ENABLED=true` khi đã sẵn sàng bật quảng cáo. Code đã fail-closed: nếu cờ bật mà ad unit ID rỗng thì tự động không hiện quảng cáo. |

## YouTube và RevenueCat rollout gate · 2026-10-02

> 2026-10-02 · Status: IN_PROGRESS · Scope: BUG-2026-030 second backend patch và BUG-2026-031 Android Play artifact · Source: user production retest failure, commit 44ad33c, thumbnail/Vision fallback v2 and automated evidence

| Area | Evidence | Status |
| --- | --- | --- |
| Backend deployment v1 | Người dùng xác nhận deploy; `GET /health` trả HTTP 200 nhưng exact public URL vẫn báo unavailable | `USER_FAILED` |
| Backend patch v2 | Anti-bot response không metadata chuyển sang strict CDN thumbnail + Vision; full backend 178/178 | `AUTOMATED_TESTED` |
| YouTube UAT | Cần redeploy patch v2 rồi thử exact public URL và một private/deleted control | `PENDING_USER_TEST` |
| RevenueCat Offering | Product aliases đã nằm trong source/EAS profile; Current Offering và ba Android packages chưa được runtime-verified | `PENDING_USER_TEST` |
| Android source | Commit `44ad33c` chứa RevenueCat alias fix đã đồng bộ với `origin/master`; mobile source không đổi trong patch v2 | `AUTOMATED_TESTED` |
| Android artifact | Bản cũ hiển thị Free và khóa Vi lượng/AI dù người dùng báo account Premium; Production AAB chứa alias fix chưa build/submit | `USER_FAILED` |

Release sequence: commit/push và redeploy backend patch v2 → xác minh YouTube → kiểm tra RevenueCat Current Offering → EAS production build → upload Play test track → cài/update qua Play và UAT giá, feature gates, purchase, restore, backend sync.

## Batch Food Scan production rollout gate · 2026-09-11

> 2026-09-11 · Status: PENDING_USER_TEST · Scope: BUG-2026-024 production Batch Food Scan and Android UAT · Source: commit c6a813f on master, user Android screenshot and production OpenAPI probes

| Area | Evidence | Status |
| --- | --- | --- |
| Local implementation | Source exposes `POST /api/v1/ai-scan/batch`; focused rerun: backend 12 passed, mobile batch contract 2 passed | `AUTOMATED_TESTED` |
| Production API contract | After `master` fast-forward to `c6a813f`, OpenAPI returned 200 with `/api/v1/ai-scan/batch` and the exact six item fields | `RUNTIME_VERIFIED` |
| Android UAT | TEST A one-image Scan→Save All→Diary succeeded after rollout | `USER_VERIFIED` |
| Release action | Continue TEST B–J for multi-image paging, partial failure, delete, idempotency and quota | `PENDING_USER_TEST` |

No compatibility fallback to repeated single-image requests was added because that path would weaken the batch endpoint's atomic quota precheck. Production route and TEST A are verified; remaining multi-image/quota cases still require user UAT.

## Password/profile auth UX and recovery callback fix - 2026-08-29

> 2026-08-29 · Status: PENDING_USER_TEST · Scope: password recovery deep-link lifecycle and Google-only account security UX · Source: current mobile source and local regression gates

| Area | Evidence | Status |
|---|---|---|
| Recovery root cause | Reset route consumed `null` initial URL before Linking/PASSWORD_RECOVERY/session restore | `FIXED` in source |
| Recovery lifecycle | `ainutrition://reset-password` validation, PKCE/token/token-hash completion, shared dedupe and final `getSession()` truth | `AUTOMATED_TESTED` |
| Profile/password UX | Supabase provider metadata distinguishes Google-only/password-enabled; create-password has no current field; missing phone remains visible | `AUTOMATED_TESTED` |
| Local gates | `tsc`, `test:v1` 63/63, i18n/theme/UI and diff checks pass | `VERIFIED` locally |
| Device/native boundary | Real email-link Android UAT, provider metadata confirmation and new-password login remain pending; scheme unchanged | `PENDING_USER_TEST` |

This TS/TSX/tests/i18n-only change requires no native rebuild and does not alter backend, Supabase/Google dashboards, secrets, deployment or EAS Build state. See [password/profile recovery report](../06_REPORTS/v1_history/2026-08-29-password-profile-recovery-ux.md).

## Android Google OAuth callback lifecycle fix - 2026-08-28

> 2026-08-28 · Status: PENDING_USER_TEST · Scope: callback delivery after Android dev-client reload · Source: current mobile implementation and local regression gates

| Area | Evidence | Status |
|---|---|---|
| Root cause | Browser-only `openAuthSessionAsync()` promise could be lost when Android recreated the JS runtime; no `/auth/callback` route existed | `FIXED` in source |
| Lifecycle handling | Expo Router `/auth/callback` consumes `useURL`, `getInitialURL` and URL events through shared completer | `AUTOMATED_TESTED` |
| Session/backend safety | PKCE/token fallback, callback dedupe, existing backend sync dedupe and retry-safe session preservation | `AUTOMATED_TESTED` |
| Local gates | Mobile `tsc`, `test:v1` 54/54, i18n/theme/UI checks; backend unchanged in this UX patch | `VERIFIED` locally |
| Native/provider boundary | `ainutrition` scheme already exists; Google dashboard and real Android dev-client callback not exercised | `PENDING_USER_TEST` |

This bounded TS/TSX/router patch does not require a native rebuild and does not change Supabase Auth, password/recovery flows, backend API contracts or deployment state. See [callback lifecycle report](../06_REPORTS/v1_history/2026-08-28-google-oauth-callback-lifecycle-fix.md).

## Google OAuth UX finalization - 2026-08-28

> 2026-08-28 - Status: PENDING_USER_TEST - Scope: account chooser and duplicate callback race before Closed Testing - Source: current mobile source and local regression gates

| Area | Evidence | Status |
|---|---|---|
| Account selection | Existing Supabase OAuth options include `queryParams.prompt=select_account`; no Google-global logout added | `AUTOMATED_TESTED` |
| Callback race | Shared completer and callback route use terminal `processing -> success|error` guards, current Supabase session truth and stale-error suppression for duplicate/already-consumed callbacks | `AUTOMATED_TESTED` |
| Failure boundary | Provider/invalid-route errors still fail closed without session; backend outage keeps session and retry path | `AUTOMATED_TESTED` |
| Local gates | `tsc`, `test:v1` 54/54, i18n/theme/UI and diff checks pass | `VERIFIED` locally |
| Device/native boundary | `ainutrition` scheme unchanged; no signed Android/provider UAT in this run | `PENDING_USER_TEST` |

This TS/TSX-only UX patch does not require a native rebuild and does not change Supabase Auth, backend contracts, recovery, verification, change-password, deletion or deployment state. See [Google OAuth UX report](../06_REPORTS/v1_history/2026-08-28-google-oauth-ux-finalization.md).

## Supabase client-key and Google configuration audit - 2026-08-28

> 2026-08-28 · Record: AUDIT · Scope: client-facing Supabase key, API URL profiles and Google Sign-In release gate · Source: current metadata scan, Git comparison, source inspection and local tests

| Area | Evidence | Status |
|---|---|---|
| Mobile/EAS client key | Current `.env` and EAS preview/production values use `sb_publishable_`; no client service-role marker | `AUTOMATED_TESTED` |
| Git history secret exposure | Old `mobile/eas.json` preview/production values decode as `service_role` JWT metadata | `BLOCKED` |
| API URL | Local dev-client and EAS preview/production use `https://nutritionhealth.id.vn/api/v1`; resolver rejects unsafe production fallback | `AUTOMATED_TESTED` |
| Google Sign-In code | Existing Supabase browser callback, query/fragment restore and `/auth/sync` path pass local tests | `READY_FOR_UAT` |
| Provider/device | Google Cloud/Supabase dashboard state and Android dev-client login not exercised | `PENDING_USER_TEST` |

Current audit verdict: `SECURITY_BLOCKER` until the legacy service credential is revoked/rotated and approved history cleanup is complete. This record does not authorize dashboard changes, credential rotation, deployment or EAS Build.

## Google Play Closed Testing audit · 2026-08-26

> 2026-08-26 · Status: BLOCKED · Scope: signed Android release, core E2E, production API, auth, AI, Premium and deletion · Source: [full audit](../06_REPORTS/v1_history/2026-08-26-google-play-closed-testing-audit.md), automated/local runtime checks and public HTTPS probes

| Area | Evidence | Status |
| --- | --- | --- |
| Backend regression | Docker Compose + PostgreSQL + isolated real Redis: `136 passed, 2 skipped` | `AUTOMATED_TESTED` |
| Mobile regression | TypeScript/gates PASS; Node `29/29`; Android release manifest build PASS | `AUTOMATED_TESTED` |
| Public deletion URL | Extensionless và `.html` hiện trả `200 text/html`; exact-origin CORS PASS | `RUNTIME_VERIFIED` |
| Production API | Custom health phục hồi sau cold start; direct Render hostname timeout 120 giây | `BLOCKED` |
| Signed artifact / core E2E | Chưa có EAS AAB/Play install; `0/10` essential E2E hoàn tất | `BLOCKED` |
| Migration/config/providers | Local head 017; production revision, EAS env/signing, Supabase/RevenueCat provider state chưa xác minh | `BLOCKED` |
| Privacy/retention | Policy cam kết một tháng nhưng code không có retention worker; deployed privacy link còn hỏng | `BLOCKED` |

Verdict hiện tại: `NOT READY`. Không deploy hoặc chạy migration production trong audit này. URL dự kiến cho Play Console vẫn là `https://nutritionhealth.id.vn/delete-account`, nhưng chỉ submit sau khi đóng các gate trên.

## Account deletion release gate · 2026-08-25

> 2026-08-25 · Status: BLOCKED · Scope: Google Play deletion URL and authenticated account deletion · Source: implementation report, local automated/runtime evidence and public host probe

| Area | Evidence | Status |
| --- | --- | --- |
| Backend/mobile/web implementation | JWT-only delete, non-enumerating email request, real web form, two-step mobile UX | `AUTOMATED_TESTED` |
| Migration | Local PostgreSQL up/down/up `016 ↔ 017` passed | `RUNTIME_VERIFIED_LOCAL` |
| Regression | Backend `129 passed`; mobile type/i18n/theme and 22 Node tests pass | `AUTOMATED_TESTED` |
| Production backend | Domain reaches Render/Uvicorn; migration 017, CORS/env update, new deployment and provider deletion not executed | `PENDING_USER_TEST` |
| Public Google Play URL | HTTPS valid, but deployed `/delete-account` and `.html` return JSON `404` | `BLOCKED` |
| Retention policy | Privacy Policy promises at most one month; no retention worker exists | `BLOCKED` |

Do not submit the deletion URL to Google Play until the updated backend is deployed and extensionless HTML, form POST, Render CORS and production migration are all verified.

## Render backend compatibility gate · 2026-08-25

> 2026-08-25 · Status: PENDING_USER_TEST · Scope: backend Docker startup and PostgreSQL configuration for Render · Source: current patch, full local regression, clean image build and two local container probes

| Area | Evidence | Status |
| --- | --- | --- |
| Render port contract | Uvicorn binds `0.0.0.0`; fallback `8000` and injected `8765` both returned `/health` 200 | `RUNTIME_VERIFIED` |
| Render PostgreSQL URL | Three schemes normalized to asyncpg; percent-encoded Alembic offline chain `001`–`016` passed | `AUTOMATED_TESTED` |
| Backend regression | Full suite with isolated Redis 7: 117 passed | `AUTOMATED_TESTED` |
| Production boundary | Render service, environment values, migration, health check and rollback not executed | `PENDING_USER_TEST` |
| Build cost risk | Local image build passed but produced an approximately 3.03 GB image because current PyTorch dependencies include CUDA packages | `IN_PROGRESS` |

The backend compatibility patch is locally verified, but this record does not declare the application deployed or production-ready.

## V2 implementation gate · 2026-08-20

> 2026-08-20 · Status: PENDING_USER_TEST · Scope: nutrition depth, Premium insights and one-device session · Source: code, automated tests and local Docker runtime

Migrations through `015`, nutrition/Premium APIs, server-side one-device enforcement, localized Recipe content, Diary/Scan/Recipe surfaces, separate food preferences, Coach and weekly report are implemented locally. Backend full suite passes 72 tests with real Redis; mobile checks and Android emulator VI↔EN Recipe runtime pass. Release remains blocked on user/device visual UAT and real Supabase email-OTP transfer. Streak remains deferred.

> 2026-07-29 · Status: DETECTED · Scope: release · Source: bootstrap

## Tổng quan

> 2026-07-30 · Record: REVIEW · Scope: project stage and P0 auth/security closeout · Source: current code/tests, user-provided verification evidence and strict wiki audit

> 2026-08-03 · Status: VERIFIED · Scope: post-merge Ruff baseline and bounded Redis AI rate limiting · Source: master merge commits `e21750e`/`a4f7f9f` and user-provided hosted GitHub Actions results

> 2026-08-05 · Status: VERIFIED · Scope: bounded PAY-03 RevenueCat Sandbox webhook/config closeout · Source: owner-provided locked finding metadata and locked technical evidence

> 2026-08-05 · Status: IN_PROGRESS · Scope: subscription lifecycle MVP mitigation and PAY-01 runtime boundary · Source: owner decision, current mobile implementation and executed local checks

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: Supabase email verification and password recovery · Source: current mobile implementation and executed TypeScript/i18n checks

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: confirmed Supabase account and stale backend identity reset · Source: user runtime result, Supabase Admin API and PostgreSQL verification

> 2026-08-18 · Status: PENDING_USER_TEST · Scope: V1 Recipe/Home/Profile/network stabilization · Source: current patch, automated checks and LAN health probe

**Current stage:** Stabilization / Security Hardening.

P0 `/auth/sync` cross-account identity trust is `FIXED` and `VERIFIED` by automated tests. This does not certify the whole security layer, production readiness, Supabase/RevenueCat runtime, or release acceptance.

## Trạng thái sau merge

| Patch | Implementation | Verification | Hosted CI | Boundary |
| --- | --- | --- | --- | --- |
| Backend Ruff baseline | `MERGED` vào `master` tại `e21750e` | `VERIFIED`: 22 lỗi đã xử lý (`F821` 17, `F401` 4, `W292` 1) | `PASSED`: lint và backend tests | Chỉ xác nhận baseline lint/backend regression |
| Redis AI rate limiting | `MERGED` vào `master` tại `a4f7f9f` | `VERIFIED`: đúng 6 routes, auth trước limiter, Redis lifecycle/fail-open và real-Redis `9 passed, 0 skipped` | `PASSED`: lint và backend tests | Chỉ xác nhận bounded patch; không phải whole-app release GO |

Hai patch trên đã merge và verified trong phạm vi nêu rõ. Toàn bộ ứng dụng vẫn ở giai đoạn Stabilization / Security Hardening và không mặc định được tuyên bố release-ready.

## Bounded remediation gate · RL-01/RL-03

| Area | Evidence | Status |
| --- | --- | --- |
| Redis counter/TTL atomicity | `MERGED` tại `a4f7f9f`; closeout `VERIFIED`; ACL fault state safe; legacy repair và concurrency pass | `GO` |
| Persistent real-Redis regression protection | Real Redis `9 passed, 0 skipped`; hosted GitHub Actions lint/test `PASSED` | `GO` |
| Remediation boundary | Only RL-01/RL-03; no claim for full rate limiting, anti-automation or application security | `BOUNDED` |

`GO` ở trên chỉ là remediation release decision cho RL-01/RL-03. Overall application release, production deployment/rollback, residual risks và user acceptance vẫn không được đóng bởi record này.

## Bounded payment verification · PAY-03

| Area | Evidence | Status |
| --- | --- | --- |
| RevenueCat Sandbox webhook/config | Public HTTPS delivery đến `POST /api/v1/payments/revenuecat/webhook`; Authorization pass; 8 request HTTP 200; payment `3 passed`; không lộ secret/token | `VERIFIED` |
| Boundary | Chỉ PAY-03 webhook/config; không xác nhận purchase, restore, switch-plan, device UAT hay production readiness | `BOUNDED` |

## Subscription lifecycle mitigation · PAY-01 boundary

| Area | Evidence | Status |
| --- | --- | --- |
| Repurchase/switch guard | Active/unknown state fail closed trước RevenueCat purchase; paywall thay switch CTA bằng manage/retry | `AUTOMATED_TESTED` |
| Lifecycle UX | Recurring renew/expiration copy và Lifetime no-expiry copy dùng current store state | `AUTOMATED_TESTED` |
| Local gates | `typecheck`, `i18n:check`, `subscription:check`, `ui:check` PASS | `VERIFIED` |
| Runtime boundary | Development Build chưa test guard, manage/cancel, expiration unlock, first purchase và restore | `BLOCKED` |

Mitigation này không triển khai switch-plan và không đóng PAY-01. Xem [feasibility review](../06_REPORTS/v1_history/2026-08-05-subscription-lifecycle-feasibility-review.md).

## Auth email verification/recovery boundary

| Area | Evidence | Status |
| --- | --- | --- |
| Email confirmation | Post-signup verification screen, unverified-login message and Supabase signup resend implemented | `IMPLEMENTED` |
| Password recovery | Forgot screen, reset email redirect, recovery-session callback, password update and local sign-out implemented | `IMPLEMENTED` |
| Local gates | `npm.cmd run typecheck`, `npm.cmd run i18n:check` PASS | `AUTOMATED_TESTED` |
| Current account diagnosis | Supabase current UID exists, is email-confirmed and has one identity; no signup-confirmation email is expected for this account | `RUNTIME_VERIFIED` |
| Stale backend mirror reset | Old UID mirror plus profile/subscription/weight goal deleted transactionally; post-delete counts are 0 | `RUNTIME_VERIFIED` |
| Runtime boundary | Fresh sign-in and `/auth/sync` HTTP 200, real new-account email delivery, redirect allow-list, device deep link and new-password login not yet confirmed | `PENDING_USER_TEST` |

Backend JWT verification and `/auth/sync` were not changed by this feature. The auth feature is implemented locally but is not provider/device verified.

## Gate phát hành

| Area | Điều kiện | Evidence | Status |
|---|---|---|---|
| Core features | Existing implementation remains in stabilization scope | Current code; no new feature acceptance in this review | `IN_PROGRESS` |
| Critical/High bugs | P0 auth sync identity trust và PAY-03 webhook/config đã verified; other high risks remain open | `BUG-2026-001`, `PAY-03`, `RISKS.md` | `IN_PROGRESS` |
| Regression | Auth/backend gates, auth recovery compile/i18n and subscription lifecycle local checks đã pass | P0/auth; Ruff/Redis hosted checks; mobile `typecheck`, `i18n:check`, `subscription:check`, `ui:check` | `VERIFIED` |
| User acceptance | PAY-03 webhook verified; PAY-01 and Supabase email/deep-link flows still need Development Build/provider UAT | PAY-03 runtime HTTP 200; auth recovery/subscription mitigation only local evidence | `BLOCKED` |
| Security/privacy | JWT trust boundary fixed; đúng 6 AI routes có limiter, nhưng broader rate limiting/anti-automation, upload limits và exception sanitization còn mở | `RISKS.md`, security review và RL-01/RL-03 closeout | `IN_PROGRESS` |
| Deployment/rollback | Production deployment and rollback evidence not supplied | Release infrastructure/runtime not verified in this review | `UNKNOWN` |

## Pre-UI repository rescan · 2026-08-09

> 2026-08-09 · Status: TRIAGED · Scope: verification-only repository-wide bug rescan · Source: current source/config metadata and executed backend/mobile checks

| Area | Current evidence | Status |
| --- | --- | --- |
| Verdict | 0 OPEN, 1 IN_PROGRESS, 5 FIXED, 4 NOT_REPRODUCED, 2 BLOCKED; 0 regression, 1 new bug, 3 feature gaps | `PARTIALLY_READY_FOR_GLOBAL_UI` |
| Automated regression | Backend Docker 53 passed, 1 skipped; auth 12 passed; prior payment/quota/rate-limit/mobile contract evidence retained | `VERIFIED` |
| Auth/security foundation | `AUTH-02` verified; email confirmation/resend/password recovery implemented with local gates; Supabase email/device deep-link UAT and remaining SEC-01 scope are open | `BLOCKED` for final Auth/Security UI |
| Payment safety | Current source retains active/unknown purchase guard and pre-purchase entitlement re-check; PAY-01 still lacks Development Build/store lifecycle UAT | `BLOCKED` for final Paywall |
| Other global UI | No confirmed regression blocks Home, Diary, Scan, Recipe or Calendar UI work | `GO` within bounded UI scope |

## V1 stabilization gate · 2026-08-18

| Area | Evidence | Status |
| --- | --- | --- |
| Recipe/Home/Profile implementation | Focused backend 7 passed; mobile V1 7 passed; all local mobile contract checks pass | `AUTOMATED_TESTED` |
| Backend regression | 56 passed excluding mandatory real-Redis integration file | `AUTOMATED_TESTED` |
| Development LAN | Native URL health HTTP 200 through host LAN | `RUNTIME_VERIFIED` |
| Database/runtime boundary | Local PostgreSQL upgraded `012 → 013`; affected Recipe query returns 1 row; real Redis not rerun | `RUNTIME_VERIFIED` |
| Device acceptance | Android Emulator + iPhone Expo Go concurrent authenticated flows not run | `BLOCKED` |

V1 code and local migration are implemented, but the application release remains blocked on device/UAT. No V2 capability is counted as delivered.

The current Git history contains no reset/revert after the subscription mitigation commit. The later commit only changed active-subscription copy. Direct cancel-renewal CTA, app-resume cancellation refresh, expiration notification and a new subscription-management UI have no current source evidence and are not counted as implemented. See the [pre-UI rescan](../06_REPORTS/v1_history/2026-08-09-pre-ui-repository-bug-rescan.md).

## Production stabilization follow-up · 2026-08-27

| Area | Evidence | Status |
| --- | --- | --- |
| Backend startup | Background local-model warm-up; app emits `APP_STARTUP_READY` before model success; CPU image build ~516.8 MB (old image ~3.03 GB) | `AUTOMATED_TESTED` / local runtime |
| Auth/network | Central redirect builder, callback parser, bounded `/auth/sync` retry and failure classification | `AUTOMATED_TESTED`; provider/device UAT pending |
| Local regression | Backend `139 passed, 2 skipped`; mobile `38/38`; type/i18n/theme/UI/subscription/quota PASS | `VERIFIED` local |
| Production availability | Direct Render health timed out 3/3; custom health timed out 3/3; deletion HTML returned 200 but deployed privacy link is stale | `BLOCKED` |
| Release gate | No deploy, production migration, EAS AAB or Play E2E in this task | `NOT_READY` |

See [stabilization follow-up](../06_REPORTS/v1_history/2026-08-26-google-play-closed-testing-audit.md#i-production-stabilization-follow-up--2026-08-27). No production mutation was performed.

## Device-transfer auth release candidate · 2026-10-01

> 2026-10-01 · Status: IN_PROGRESS · Scope: Google OAuth device transfer on Android and backend OTP proof verification · Source: real-device callback evidence, current source and executed local regression

| Area | Evidence | Status |
| --- | --- | --- |
| Mobile callback | Email link opens Mupy; app accepts the transfer route and establishes the Supabase session without putting email in the redirect | `RUNTIME_VERIFIED` |
| Backend proof handling | Live Supabase verification is retained; `amr`/`iat` from the same JWT are forwarded only after `sub` matches the provider identity | `AUTOMATED_TESTED` |
| Source delivery | Commit `12bce56` is pushed to `origin/master`; repository history indicates this branch is the deployment source, but no Render deployment ID is available | `VERIFIED` |
| Production availability | Post-push `GET https://nutritionhealth.id.vn/health` returned HTTP 200 through Render/Uvicorn; the response does not identify the running commit | `RUNTIME_VERIFIED` (availability only) |
| Production acceptance | A newly issued email opened Mupy; the initial restored-session sync returned expected challenge `409`, then the app reached authenticated Home with backend-loaded Dashboard data | `RUNTIME_VERIFIED` |

No database migration is required. `BUG-2026-029` is verified for the current-device transfer flow. A separate old-device access attempt was not run; revocation remains code-backed by the same successful transfer transaction rather than independently runtime-observed.
