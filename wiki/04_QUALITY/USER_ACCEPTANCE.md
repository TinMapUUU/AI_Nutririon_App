# User acceptance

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
| 2026-08-26 | UAT-PLAY-01 | E2E-01…10: auth, recovery, meal, AI, Premium/restore, deletion | EAS production AAB installed from Play test track | `0/10` completed; automated component evidence is not device/provider acceptance | `PENDING_USER_TEST` | [Closed Testing audit](../06_REPORTS/2026-08-26-google-play-closed-testing-audit.md#essential-e2e) |
| 2026-08-10 | UAT-AUTH-EMAIL-01 | Email verification và `/auth/sync` | Development Build + Supabase + backend Compose | Tài khoản Supabase hiện tại đã confirmed nên không cần email xác nhận; `403` đến từ backend mirror UID cũ. Mirror cũ đã xóa, đăng nhập mới chưa được người dùng thử lại. | PENDING_USER_TEST | Supabase UID suffix `f8f6d982`: HTTP 200, confirmed; backend UID suffix `f7313ee4` và dependents: 0 row sau transaction |
| 2026-08-11 | UAT-MOBILE-CONN-01 | Native API connectivity | Android/iPhone + Windows backend | User retest 2026-08-21 vẫn fail do IP `192.168.1.9` bị cố định; resolver đã chuyển sang Expo auto-host và hỗ trợ public HTTPS ưu tiên | PENDING_USER_TEST | Resolver 4 tests, `api:check`, `api:check:device`, `typecheck` PASS; cần retest sau `npm run start:clear` và test public endpoint nếu khác mạng |
| 2026-08-16 | UAT-SETTINGS-NAV-01 | Profile → Settings | Expo Go/Development Build | User báo nhấn Cài đặt không mở giao diện; route đã chuyển từ hidden tab sang root Stack | PENDING_USER_TEST | `typecheck`, `i18n:check`, iOS export PASS; cần xác nhận tap, render và Back/swipe-back |
| 2026-08-28 | UAT-GOOGLE-01 | Google Sign-In TEST 1-14: provider, callback, sync, onboarding/Home, restart/logout, same-email and auth regressions | Configured Supabase + Google OAuth + Android dev-client | `0/14` executed in this session; lifecycle/duplicate/account-chooser regressions are automated, but provider/device credentials are still required | `PENDING_USER_TEST` | [UX finalization](../06_REPORTS/2026-08-28-google-oauth-ux-finalization.md); [Callback lifecycle fix](../06_REPORTS/2026-08-28-google-oauth-callback-lifecycle-fix.md) |
| 2026-08-29 | UAT-AUTH-PASSWORD-01 | Forgot/reset password callback; Google-only status/create password; change password | Android Development Client/Metro + real Supabase email | Real reset-link run proved Android → `MainActivity` → root JS callback (`scheme=ainutrition`, `path=reset-password`) but Router params were empty and `getInitialURL` returned `expDevClient`; no exchange/session, then `callback_timeout`. CASE-B transient root handoff is now implemented; cold and warm reruns must prove the existing processing path and new-password login. Profile/password subflows remain pending. | `IN_PROGRESS` | [Password/profile recovery report](../06_REPORTS/2026-08-29-password-profile-recovery-ux.md) |
| 2026-09-11 | UAT-BATCH-SCAN-01 | BUG-2026-024 TEST A–J | Android Development Build + `https://nutritionhealth.id.vn/api/v1` | Lần TEST A đầu thất bại trước AI vì production thiếu batch route. Sau khi `master` lên `c6a813f`, OpenAPI đã có route và đúng response schema; authenticated scan/Save All→Diary chưa rerun | `PENDING_USER_TEST` | `REAL_UAT_FAILED` được giữ làm lịch sử; `RUNTIME_VERIFIED` route/schema mới. Người dùng chạy lại từ TEST A. [Report](../06_REPORTS/2026-09-11-batch-food-scan-fix.md) |
<!-- WIKIQA:UAT_ROWS -->
