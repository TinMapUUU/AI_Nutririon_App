# User acceptance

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
<!-- WIKIQA:UAT_ROWS -->
