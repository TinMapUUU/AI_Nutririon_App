# User acceptance

> 2026-10-02 · Status: IN_PROGRESS · Scope: BUG-2026-030/031 YouTube redeploy và Play RevenueCat entitlement gates · Source: user failure on backend v1/old Android artifact, v2 implementation and automated evidence

> 2026-10-01 · Status: VERIFIED · Scope: BUG-2026-028/029 Google OAuth device-transfer routing, email callback and final sync · Source: user real-email callback plus connected-emulator authenticated Home, commit 12bce56 and automated regression

> 2026-09-19 · Status: PENDING_USER_TEST · Scope: BUG-2026-026 responsive UI trên Android và accessibility font scale · Source: local implementation, automated checks and Android bundle export

> 2026-09-11 · Status: PENDING_USER_TEST · Scope: BUG-2026-025 AI Coach meal history and provider stability · Source: user Android failure, local fix, automated tests and live provider smoke

> 2026-09-11 · Status: PENDING_USER_TEST · Scope: Batch Food Scan 1–5 images, carousel and Food Diary persistence · Source: implementation and automated evidence; Docker/device/provider unavailable

> 2026-08-29 · Status: IN_PROGRESS · Scope: verify CASE-B Android password-recovery root-to-screen handoff · Source: owner-provided real UAT, current mobile fix and no local `adb`/device/email access

Required operator evidence: use an existing Supabase password account, force-close then request a reset, open the newest real email and capture the complete `RECOVERY_*` sequence from Metro; repeat with the app backgrounded for warm-start delivery. Record whether DevLauncher or MainActivity handled the intent. Do not substitute synthetic intents, manually built URLs or automated tests for this UAT.

> 2026-08-29 · Status: PENDING_USER_TEST · Scope: Android password recovery and Google-only profile/password UX · Source: local mobile implementation and automated regression gates; physical device/email provider unavailable

> 2026-08-28 - Status: PENDING_USER_TEST - Scope: Google Sign-In end-to-end Android dev-client matrix - Source: local code/tests pass; provider and device execution unavailable

> 2026-08-26 · Status: PENDING_USER_TEST · Scope: Google Play signed-artifact essential E2E · Source: automated audit completed; no physical-device/provider E2E executed

> 2026-07-29 · Status: DETECTED · Scope: uat · Source: bootstrap

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: Supabase email/auth sync diagnosis and stale backend identity reset · Source: user runtime result, Supabase Admin API and PostgreSQL verification

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: Expo Go iOS LAN/API timeout remediation · Source: user-reported timeout and executed local connectivity checks

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: native API auto-host after network change · Source: user screenshot and current automated evidence

> 2026-08-16 · Status: PENDING_USER_TEST · Scope: Profile-to-Settings navigation remediation · Source: user-reported failure and executed TypeScript/iOS bundle checks

## Kết quả kiểm thử người dùng

| Ngày | UAT ID | Feature/Bug | Environment | Kết quả | Status | Evidence |
|---|---|---|---|---|---|---|
| 2026-08-26 | UAT-PLAY-01 | E2E-01…10: auth, recovery, meal, AI, Premium/restore, deletion | EAS production AAB installed from Play test track | `0/10` completed; automated component evidence is not device/provider acceptance | `PENDING_USER_TEST` | [Closed Testing audit](../06_REPORTS/v1_history/2026-08-26-google-play-closed-testing-audit.md#essential-e2e) |
| 2026-08-10 | UAT-AUTH-EMAIL-01 | Email verification và `/auth/sync` | Development Build + Supabase + backend Compose | Tài khoản Supabase hiện tại đã confirmed nên không cần email xác nhận; `403` đến từ backend mirror UID cũ. Mirror cũ đã xóa, đăng nhập mới chưa được người dùng thử lại. | PENDING_USER_TEST | Supabase UID suffix `f8f6d982`: HTTP 200, confirmed; backend UID suffix `f7313ee4` và dependents: 0 row sau transaction |
| 2026-08-11 | UAT-MOBILE-CONN-01 | Native API connectivity | Android/iPhone + Windows backend | User retest 2026-08-21 vẫn fail do IP `192.168.1.9` bị cố định; resolver đã chuyển sang Expo auto-host và hỗ trợ public HTTPS ưu tiên | PENDING_USER_TEST | Resolver 4 tests, `api:check`, `api:check:device`, `typecheck` PASS; cần retest sau `npm run start:clear` và test public endpoint nếu khác mạng |
| 2026-08-16 | UAT-SETTINGS-NAV-01 | Profile → Settings | Expo Go/Development Build | User báo nhấn Cài đặt không mở giao diện; route đã chuyển từ hidden tab sang root Stack | PENDING_USER_TEST | `typecheck`, `i18n:check`, iOS export PASS; cần xác nhận tap, render và Back/swipe-back |
| 2026-08-28 | UAT-GOOGLE-01 | Google Sign-In TEST 1-14: provider, callback, sync, onboarding/Home, restart/logout, same-email and auth regressions | Configured Supabase + Google OAuth + Android dev-client | `0/14` executed in this session; lifecycle/duplicate/account-chooser regressions are automated, but provider/device credentials are still required | `PENDING_USER_TEST` | [UX finalization](../06_REPORTS/v1_history/2026-08-28-google-oauth-ux-finalization.md); [Callback lifecycle fix](../06_REPORTS/v1_history/2026-08-28-google-oauth-callback-lifecycle-fix.md) |
| 2026-08-29 | UAT-AUTH-PASSWORD-01 | Forgot/reset password callback; Google-only status/create password; change password | Android Development Client/Metro + real Supabase email | Real reset-link run proved Android → `MainActivity` → root JS callback (`scheme=ainutrition`, `path=reset-password`) but Router params were empty and `getInitialURL` returned `expDevClient`; no exchange/session, then `callback_timeout`. CASE-B transient root handoff is now implemented; cold and warm reruns must prove the existing processing path and new-password login. Profile/password subflows remain pending. | `IN_PROGRESS` | [Password/profile recovery report](../06_REPORTS/v1_history/2026-08-29-password-profile-recovery-ux.md) |
| 2026-09-11 | UAT-BATCH-SCAN-01 | BUG-2026-024 TEST A: 1 ảnh → Scan → Save All → Diary | Android Development Build + `https://nutritionhealth.id.vn/api/v1` | Người dùng xác nhận test thành công sau khi batch route được rollout | `VERIFIED` | `USER_VERIFIED`; lần fail trên deployment cũ vẫn được giữ trong report lịch sử. [Report](../06_REPORTS/v1_history/2026-09-11-batch-food-scan-fix.md) |
| 2026-09-11 | UAT-BATCH-SCAN-02 | BUG-2026-024 TEST B–J | Android Development Build + production backend | Chưa có evidence swipe nhiều ảnh, partial failure, delete/no-refund, Save All lặp, max/quota và age regression | `PENDING_USER_TEST` | TEST A không được suy rộng thành toàn bộ matrix. [Test matrix](TEST_MATRIX.md#batch-food-scan-evidence--2026-09-11) |
| 2026-09-11 | UAT-AI-COACH-01 | BUG-2026-025 lịch sử món ăn + chat chung | Android Development Build + backend chứa patch hiện tại | Patch chưa deploy; cần hỏi “Trưa nay tôi đã ăn món gì?”, thử ngày không có log, gửi “hi”, rồi một câu hỏi dinh dưỡng chung | `PENDING_USER_TEST` | Expected: món/khẩu phần lấy đúng từ Diary; không còn fallback “không có lựa chọn xác minh” cho greeting. [Report](../06_REPORTS/v1_history/2026-09-11-ai-coach-history-stability-fix.md) |
| 2026-09-19 | UAT-RESPONSIVE-01 | BUG-2026-026 safe area, typography và Premium paywall | Android dev-client/Closed Testing: Pixel 8, một máy/viewport nhỏ, một viewport lớn; font scale mặc định và tăng | Mở Dashboard, từng tab, Login/Onboarding và Paywall; xoay không cần vì app portrait. Kiểm tra greeting/status bar, dải ngày, nút, ba plan, giá, supporting/legal text và cuộn tới CTA | `PENDING_USER_TEST` | Expected: không clip/overflow ngang, hierarchy rõ, CTA/legal luôn truy cập được; ghi model/resolution/font scale và screenshot nếu fail. [Report](../06_REPORTS/v1_history/2026-09-19-responsive-ui-typography-fix.md) |
| 2026-10-01 | UAT-GOOGLE-02 | BUG-2026-028/029 Google account đã gắn thiết bị khác | Android dev-client Pixel emulator + production API + real email | Link mới mở Mupy. `SESSION_RESTORE` dùng session cũ nên nhận challenge 409 trước callback; app sau đó vào authenticated Home và hiển thị Dashboard backend-loaded. | `VERIFIED` | Current-device transfer PASS. Old-device access chưa thử độc lập; backend revokes active device trong cùng successful transaction. [Report](../06_REPORTS/v1_history/2026-10-01-device-transfer-email-deep-link-fix.md) |
| 2026-10-02 | UAT-RECIPE-YOUTUBE-01 | BUG-2026-030 URL `https://youtu.be/-mKcsFwkrD4` và một private/deleted control | Production Android build + backend chứa patch v2 | Deploy v1 vẫn báo unavailable. V2 phải tạo được preview/công thức từ public thumbnail; control unavailable vẫn lỗi có kiểm soát | `IN_PROGRESS` | `USER_FAILED` trên v1; v2 local/provider evidence PASS, chờ redeploy. [Report](../06_REPORTS/v1_history/2026-10-02-youtube-revenuecat-investigation.md) |
| 2026-10-02 | UAT-PAYWALL-01 | BUG-2026-031 giá, Premium gates, purchase, restore và backend sync | AAB mới cài từ Google Play test track + RevenueCat Current Offering Android | Ba gói hiện localized price; Gói hiện tại là Premium; Vi lượng/AI mở; giao dịch/restore sync đúng plan | `IN_PROGRESS` | `USER_FAILED_OLD_ARTIFACT`: bản chưa rebuild hiển thị Miễn Phí, quota Free và khóa Premium. Source mapping/gates PASS; AAB mới chưa chạy. [Report](../06_REPORTS/v1_history/2026-10-02-youtube-revenuecat-investigation.md) |
<!-- WIKIQA:UAT_ROWS -->
