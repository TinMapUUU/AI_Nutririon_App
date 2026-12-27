# Test workflow

> 2026-10-05 · Status: PENDING_USER_TEST · Scope: Regression entitlement ba plan, website recipe và direct image URL · Source: mobile gate/typecheck/79 tests, backend recipe/payment 16 tests; chờ AAB/Render UAT

> 2026-10-01 · Status: PENDING_USER_TEST · Scope: Google OAuth device-transfer regression and Android retest · Source: real-email callback runtime, current mobile/backend patches and executed local checks; backend deploy pending

## Kiểm tra entitlement Premium RevenueCat và recipe URL · 2026-10-05

- Mobile: trong `mobile/`, chạy `npm.cmd run subscription:check`, `npm.cmd run typecheck` và `npm.cmd run test:v1`; kết quả hiện tại PASS, PASS và 79/79.
- Backend: trong `backend/`, chạy `python -m pytest tests/test_recipe_urls.py tests/test_payments.py -q`; focused hiện tại 16/16.
- Play UAT: cài AAB mới, kiểm tra lần lượt Monthly/Annual/Lifetime có entitlement Production, xác nhận Profile, Scan, Recipes, restore và usage/quota khớp; xác nhận account Free vẫn khóa.
- Sau Render deploy, thử YouTube public, website recipe HTML và direct JPEG/PNG/WebP/GIF URL; xác nhận private/unavailable URL và ảnh sai/oversize vẫn bị từ chối an toàn.
- RevenueCat Test Store không thay bằng chứng entitlement Play Production. Không đóng BUG-2026-030/031 trước khi retest URL/account/thiết bị thành công.

## Google device-transfer verification · 2026-10-01

- Automated: from `mobile/`, run `npm.cmd run typecheck` and `npm.cmd run test:v1`; current evidence is 79/79 tests. From `backend/`, auth/account/device-session focused suite is 29/29.
- Static invariant: direct Login, callback and restored-session root guard route `device_transfer_required` to `/(auth)/transfer-device`, using only `session.user.email`; none may call password recovery.
- Cold-start runtime: restore the existing Supabase session while backend returns 409. Expected and verified on 2026-10-01: Transfer Device replaces the generic Tabs Retry screen and shows the current Google identity.
- Provider prerequisite: Supabase Redirect URLs contains exact `ainutrition://transfer-device`; mobile `emailRedirectTo` must be that exact URL without email/query PII; a custom Magic Link template must preserve `ConfirmationURL`/`RedirectTo` rather than force `SiteURL`.
- No email may be sent before the user explicitly requests the transfer link. Real-email UAT now proves app handoff and token-pair callback. After backend deploy, generate a new link; expected live verification preserves `amr`/`iat`, challenge completes and backend sync reaches Onboarding/Home. Do not classify it as password recovery.

## AI Coach history/stability verification · 2026-09-11

- Chạy `pytest -q tests/test_coach_v2.py tests/test_personalization_safety.py tests/test_recommendation_engine.py`: expected 44 PASS.
- Smoke provider thật phải parse được `CoachModelResponse`; không log API key, raw context hoặc hidden IDs.
- Sau deploy, tạo một Diary lunch có tên/khẩu phần biết trước; hỏi “Trưa nay tôi đã ăn món gì?” và đối chiếu chính xác. Tiếp tục kiểm tra ngày không log, “hi” và một câu cần nutrition tool.
- Full suite cần Redis test riêng và workspace temp; các lỗi account/OCR đã tồn tại không được tính là evidence của BUG-2026-025.

## Batch Food Scan verification · 2026-09-11

> 2026-09-11 · Status: PENDING_USER_TEST · Scope: batch API, nutrition validity, quota, carousel and diary save · Source: executed local checks; Docker/device unavailable

- Backend focused: python -m pytest tests/test_ai_scan.py tests/test_usage_service.py -q → 36 passed.
- Backend broad excluding known unrelated account/OCR and real-Redis files: 144 passed.
- Mobile: typecheck, test:v1 71/71, i18n:check, theme:check pass.
- OpenAPI route probe confirms one route each for /, /batch, /confirm.
- Required UAT: real 1/2/5-image scans, LEFT/RIGHT gesture, partial success, delete/no-refund, insufficient quota, Save All twice and Food Diary persistence. Docker Desktop was not running, so PostgreSQL/Redis/provider/device E2E is not claimed.

## Real password-recovery callback and CASE-B handoff · 2026-08-29

> 2026-08-29 · Status: IN_PROGRESS · Scope: Android recovery deep-link root-to-screen handoff · Source: owner-provided real UAT, current mobile fix, local checks and missing device/`adb`

The root layout and reset route emit non-sensitive `RECOVERY_*` metadata at mount/unmount, root/screen Linking handoff, Router params, auth guard, `PASSWORD_RECOVERY`, session truth and PKCE/token exchange. CASE-B keeps one valid root callback in JS memory and the reset route consumes it once; the unrelated dev-client bootstrap cannot replace it. Capture the complete sequence from Metro for both a force-closed (cold-start) and backgrounded (warm-start) app using a real newest recovery email. Never use a synthetic intent as UAT evidence. The required pass remains: root callback → one `preparePasswordRecovery` call → session/ready state, followed by new-password login and old-password rejection.

## Password/profile auth UX and recovery callback checks · 2026-08-29

The mobile regression run covers the recovery route state machine (null initial URL, initial/live callback, duplicate delivery, transient root handoff, dev-client bootstrap precedence, PKCE/token forms, `PASSWORD_RECOVERY`, final session truth and stale-error suppression), Google-only provider detection, missing-phone disclosure, create-password fields and the empty current-password contract. Device UAT is still required for the real email link and new-password login.

Executed from `mobile/`: `npx.cmd tsc --noEmit`, focused password-recovery tests (14/14), `npm.cmd run test:v1` (69/69) and `git diff --check` all pass. No EAS Build/native config change was made; the real cold/warm email UAT remains the release gate.

> 2026-08-26 · Status: BLOCKED · Scope: Closed Testing automated and signed-artifact gates · Source: executed commands and UAT boundary

## Closed Testing gate · 2026-08-26

```text
docker compose run --rm -e TEST_REDIS_URL=redis://redis:6379/15 backend pytest -q
npm run typecheck
npm run test:v1
npm run i18n:check
npm run theme:check
npm run ui:check
npm run subscription:check
npm run quota:check
npx expo-doctor
android/gradlew.bat :app:processReleaseMainManifest --no-daemon
```

Không chạy backend integration tests nếu `TEST_REDIS_URL` trỏ production. Sau automated gates phải build signed EAS production AAB, cài từ Play test track và chạy đủ E2E-01…10 với test accounts. Không chuyển automated/component evidence thành UAT.

## Account deletion verification · 2026-08-25

Run backend account/auth/rate tests, full Docker suite with real Redis, mobile typecheck/Node/i18n/theme gates, then migration `016 → 017 → 016 → 017` only on local PostgreSQL. Local smoke must verify health, CORS origin and one disposable queued email, then remove that test row. Production migration/deletion and real email use require separate owner approval. Hosting acceptance requires valid TLS plus HTTP 200 for `/delete-account` and a generic `202` form response; a redirect-to-root is failure.

## Render backend verification · 2026-08-25

> 2026-08-25 · Status: PENDING_USER_TEST · Scope: Render-compatible backend startup and database URL configuration · Source: focused pytest, full backend suite, local Docker runtime and Alembic offline command

- Run `python -B -m pytest tests/test_config.py -q` for the three supported PostgreSQL URL schemes.
- Build from `backend/` with `docker build -t <tag> .`; verify `/health` once without `PORT` and once with a non-default `PORT`.
- Run Alembic only in offline SQL mode with a non-secret percent-encoded test URL when checking interpolation. Production migration is a separate deploy step.
- Full regression requires an isolated Redis 7 through `TEST_REDIS_URL`; the 2026-08-25 run passed all 117 backend tests.

## Recommendation/Coach verification · 2026-08-24

- Focused: `test_coach_v2.py` covers all 24 required Coach cases; recommendation/personalization/V2 nutrition/profile/recipe regressions remain included.
- Full backend with real Redis: docker compose one-off backend with TEST_REDIS_URL on database 15.
- Mobile gates: typecheck, i18n, theme, UI, subscription, quota, API connectivity and test:v1.
- UAT required: authenticated Premium conversation/follow-ups, VI/EN, Android/iOS accessibility, paid provider behavior, shadow metrics and recipe optimizer rejection.

## Profile heatmap checks · 2026-08-24

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: rolling dates, safe nutrient status and contributor ranking · Source: executed local mobile checks and Android export

- PASS: 4 focused heatmap tests; full `test:v1` 20/20.
- PASS: typecheck, i18n, theme, quota UI, subscription, quota sync and Android production export (3,185 modules).
- Pending: authenticated Free/Premium device taps, horizontal scroll, sheet and dark-mode visual UAT.

## Personalized nutrition UX checks · 2026-08-21

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: Home, Diary/Add Food, Profile, preferences and AI Coach · Source: executed local mobile checks

- PASS: `npm.cmd run typecheck`, `i18n:check`, `theme:check`, `ui:check`, `subscription:check`, `quota:check`.
- PASS: `npm.cmd run test:v1` — 16/16 tests.
- Pending: authenticated Free/Premium device UAT, accordion gestures, keyboard/safe-area and light/dark visual review.

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: Recipe VI/EN persisted content · Source: backend/mobile tests, Alembic runtime and Android emulator

## V2 implementation evidence · 2026-08-20

> 2026-08-20 · Status: PENDING_USER_TEST · Scope: migration `014`, nutrition contracts, Premium enforcement and device transfer · Source: executed local/Docker checks

- Backend full suite with Redis 7: 72 passed.
- Mobile typecheck, i18n, theme, subscription and seven V1 regression tests passed.
- Docker PostgreSQL is at Alembic `015`; V2 preference/device schema and Recipe localized-content JSONB exist. Health is `ok`; Android emulator VI→EN→VI Recipe detail passes.
- Supabase OTP delivery/deep-link transfer and authenticated Android/iOS visuals remain pending user test.

> 2026-07-29 · Status: DETECTED · Scope: testing · Source: bootstrap

## Developer → Agent → User

1. Agent xác định acceptance criteria.
2. Developer/agent thay đổi và chạy kiểm tra tập trung.
3. Bug giữ `OPEN` hoặc chuyển `IN_PROGRESS` nếu cần người dùng xác nhận; ghi `PENDING_USER_TEST` ở phần evidence, không dùng làm status.
4. Người dùng trả kết quả và môi trường.
5. Skill chuyển `VERIFIED` khi pass hoặc `IN_PROGRESS` khi fail/cần xử lý tiếp.
6. Skill đồng bộ đúng trang liên quan.
7. Chỉ dùng `CLOSED` cho lifecycle page/report sau audit; bug giữ `VERIFIED` hoặc `WONT_FIX`.

## Handoff format

## Evidence update · 2026-07-30

> 2026-07-30 · Status: VERIFIED · Scope: P0 `/auth/sync` regression and backend test evidence · Source: executed pytest/compileall and user-provided scenario boundary

- `BUG-2026-001` is `VERIFIED` with verification level `AUTOMATED_TESTED`: P0 regression `2 passed`, auth tests `10 passed`, full backend suite `38 passed`, `python -m compileall app/ -q` exit `0`.
- Manual scenarios were verified through local ASGI/unit simulation only. No real Supabase, RevenueCat, device, production or user-acceptance evidence is claimed.
- Mobile TypeScript was not run because the auth sync request/response contract did not change.

## AUTH-02 evidence update · 2026-08-10

> 2026-08-10 · Status: VERIFIED · Scope: `/auth/sync` verified JWT trust boundary regression · Source: focused local auth tests and Docker Compose full backend suite

- JWT user A với body user B trả generic `403`; request hợp lệ trả `200`; body verification flags không quyết định state được lưu.
- `python -m pytest tests/test_auth.py -q`: `12 passed`.
- Docker Compose với required real-Redis test environment: `53 passed, 1 skipped`; không phải Supabase production/UAT evidence.

## SEC-01 bounded evidence update · 2026-08-10

> 2026-08-10 · Status: IN_PROGRESS · Scope: non-payment error sanitization and recipe-log minimization · Source: source grep, focused tests and Docker Compose full suite

- Focused auth/security regression: `16 passed`; covers generic auth/scan detail, safe 404 and recipe log suffix/no-label contract.
- Docker command without `TEST_REDIS_URL`: 48 passed, 1 skipped, 9 setup errors; rerun with required Redis test environment: `57 passed, 1 skipped`.
- Payment/Stripe response paths were inspected but not modified; SEC-01 remains `IN_PROGRESS`.

## Email verification/password recovery evidence · 2026-08-10

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: Supabase confirmation resend and forgot/reset password mobile flow · Source: current implementation and executed local mobile gates

- `npm.cmd run typecheck`: PASS; Expo Router routes, recovery callback parsing and Zustand method contracts compile.
- `npm.cmd run i18n:check`: PASS; required auth keys exist in Vietnamese and English and both locale trees match.
- Source contract confirms `resend({ type: "signup", email })`, `resetPasswordForEmail(email, { redirectTo })`, callback code/token session establishment and `updateUser({ password })`; no runtime email/token is logged.
- Real Supabase email delivery, redirect allow-list, Android/iOS deep-link opening and sign-in with the new password remain `PENDING_USER_TEST`.

## Auth account remediation evidence · 2026-08-10

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: confirmed Supabase account and stale backend identity reset · Source: user runtime result, Supabase Admin API and transactional PostgreSQL checks

- Supabase UID suffix `f8f6d982` vẫn tồn tại, trả HTTP 200, đã confirmed và có một identity; tài khoản này không còn chờ signup confirmation.
- `/auth/sync` `403` là fail-closed đúng contract khi JWT UID hiện tại đụng email của backend mirror UID cũ; không nới lỏng identity guard và không merge theo email.
- Theo phương án reset được owner chọn, backend UID suffix `f7313ee4` cùng 1 profile, 1 subscription và 1 weight goal đã bị xóa trong transaction. Hậu kiểm tất cả dependent count và user cũ đều bằng 0.
- Fresh sign-in, `/auth/sync` HTTP 200 và việc tạo lại onboarding/profile/subscription vẫn `PENDING_USER_TEST`.

## Expo Go iOS connectivity evidence · 2026-08-11

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: Expo Go iOS Metro LAN and backend API reachability · Source: current mobile config/scripts and executed local commands

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: stale native LAN IP after network change · Source: user screenshot, pure resolver tests and local connectivity checks

- Fail-before configuration dùng `npm start` cho Web và `EXPO_PUBLIC_API_URL_NATIVE=http://10.0.2.2:8000/api/v1`; `10.0.2.2` chỉ hợp lệ với Android emulator.
- `npm start` và `start:clear` hiện khởi động đúng Expo Go target bằng LAN mode. `api:check:device` fail sớm nếu physical-device URL dùng localhost, wildcard hoặc `10.0.2.2`.
- `npm.cmd run api:check:device`: PASS; backend LAN `/health` HTTP 200. `npm.cmd run typecheck`: PASS; Expo SDK 54 public config parse thành công.
- Mở project bằng Expo Go trên iPhone, cho phép Local Network và thực hiện một API request vẫn `PENDING_USER_TEST`.
- User retest ngày 2026-08-21 fail vì bundle dùng IP private cố định `192.168.1.9`; resolver hiện thay IP private cũ bằng host Expo mới khi đổi Wi-Fi.
- `npm.cmd run test:v1`: PASS 12, gồm 4 case stale LAN/public HTTPS/Android bridge/Expo host; `typecheck`, `api:check`, `api:check:device` PASS.
- UAT cùng LAN cần đăng nhập thành công sau `npm run start:clear`; UAT khác mạng cần cấu hình `EXPO_PUBLIC_API_URL_PUBLIC` tới backend HTTPS thật và chạy `api:check:public`.

## Evidence update · 2026-08-03

> 2026-08-03 · Status: VERIFIED · Scope: RL-01/RL-03 rate-limit remediation and real-Redis regression protection · Source: executed backend/security closeout evidence

- RL-01/RL-03 được ghi `VERIFIED` trong [Bug register](../04_QUALITY/BUGS.md); closeout report đã đồng bộ nên remediation lifecycle là `CLOSED`.
- Evidence: fail-before `3 failed, 6 deselected`; unit `5 passed`; real Redis `9 passed, 0 skipped`; full backend `51 passed, 1 skipped`; clean-image targeted `14 passed, 0 skipped`.
- Clean build exit `0`, clean runtime health HTTP `200`, graceful shutdown exit `0`, Redis cleanup 0 test keys và 0 temporary ACL users.
- Skip duy nhất là mobile-manifest test ngoài real-Redis suite và ngoài remediation scope. Không có user UAT hoặc production GO được suy ra từ các kết quả này.

## Post-merge evidence · 2026-08-03

> 2026-08-03 · Status: VERIFIED · Scope: backend Ruff baseline and bounded Redis AI rate limiting after merge · Source: master merge commits and user-provided hosted GitHub Actions results

- Ruff baseline đã `MERGED` tại `e21750e`; 22 lỗi (`F821` 17, `F401` 4, `W292` 1) đã được xử lý; hosted lint và backend tests `PASSED`.
- Redis rate-limiting patch đã `MERGED` tại `a4f7f9f`; đúng sáu AI routes, thứ tự `verified authentication → rate limiter → quota/provider/business`, shared Redis lifecycle và fail-open behavior đều `VERIFIED`.
- Real-Redis integration suite đạt `9 passed, 0 skipped`; hosted GitHub Actions lint và backend tests `PASSED`.
- Evidence này đóng verification của hai patch, không đóng release gate của toàn ứng dụng và không tạo UAT/production evidence.

## Subscription lifecycle mitigation evidence · 2026-08-05

> 2026-08-05 · Status: IN_PROGRESS · Scope: active/unknown subscription purchase guard and lifecycle UX · Source: current mobile implementation, executed local checks and owner-provided Test Store observations

- `npm.cmd run typecheck`, `i18n:check`, `subscription:check` và `ui:check` đều PASS.
- Contract check xác nhận active/unknown guards nằm trước `purchaseRevenueCatPackage`, active entitlement được re-check và paywall không còn `paywall.switchPlan`.
- Evidence là `AUTOMATED_TESTED`, không phải RevenueCat/device runtime. Development Build cần test active Monthly/Annual/Lifetime, unknown state, manage/cancel, expiration unlock, first purchase và restore.
- PAY-01 giữ runtime verification boundary chưa đóng; không tạo Success record.

## Settings navigation evidence · 2026-08-16

> 2026-08-16 · Status: PENDING_USER_TEST · Scope: Profile-to-Settings root Stack navigation · Source: user-reported failure, current Expo Router tree and executed local checks

- Settings được chuyển khỏi hidden tab sang root `/settings`; Profile gear push route này và root Stack giữ slide/swipe-back trên iOS.
- Settings áp dụng safe-area top/bottom; vùng chạm bánh răng tăng lên 48×48.
- `npm.cmd run typecheck` và `npm.cmd run i18n:check`: PASS. Expo iOS export: PASS, `3174` modules.
- Nhấn bánh răng, xác nhận giao diện hiển thị và thử Back/swipe-back trên thiết bị vẫn `PENDING_USER_TEST`.

## V1 stabilization evidence · 2026-08-18

> 2026-08-18 · Status: PENDING_USER_TEST · Scope: Recipe/Home/Profile/network · Source: executed local tests and LAN health check

- `python -m pytest -q --disable-warnings --ignore=tests/test_rate_limit_redis.py`: 56 passed. Full run had the same 56 passes plus 9 setup errors because `TEST_REDIS_URL` was absent.
- Focused backend Recipe/Profile: 7 passed; compile/migration-chain checks passed. Live Alembic upgrade was not run because the local CLI/package and Docker daemon were unavailable.
- Mobile `test:v1`: 7 passed. `typecheck`, `i18n:check`, `theme:check`, `ui:check`, `subscription:check`, `quota:check` passed.
- Temporary Uvicorn bind `0.0.0.0:8000` and `api:check:device` reached LAN `/health` with HTTP 200. Authenticated Android+iPhone concurrency remains `PENDING_USER_TEST`.

## Nguồn legacy được bảo toàn

- `legacy-2026-07-29/06-conventions.md` (Legacy conventions, Git history) là historical workflow/runbook source. Wiki Gate và test evidence hiện hành phải theo owner pages, không theo mapping flat-wiki cũ.

## Production stabilization runbook · 2026-08-27

1. Chạy backend Compose với Redis test DB riêng: `docker compose exec -T -e TEST_REDIS_URL=redis://redis:6379/15 backend pytest -q`.
2. Chạy mobile `typecheck`, `test:v1`, `i18n:check`, `theme:check`, `ui:check`, `subscription:check`, `quota:check`.
3. Probe local `/health`, `/delete-account`, `.html` và exact-origin CORS; probe production direct/custom health độc lập, không POST deletion khi chưa có test account/approval.
4. Ghi rõ migration `017 (head)` local và production `UNKNOWN`; chỉ owner chạy `alembic upgrade 017` sau phê duyệt rồi verify `alembic current`.
5. Chỉ tạo UAT/Success sau signed AAB + provider/device evidence; không dùng HTML 200 hoặc source contract để claim deletion POST/Closed Testing.
