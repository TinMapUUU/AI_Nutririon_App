# User acceptance

> 2026-07-29 · Status: DETECTED · Scope: uat · Source: bootstrap

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: Supabase email/auth sync diagnosis and stale backend identity reset · Source: user runtime result, Supabase Admin API and PostgreSQL verification

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: Expo Go iOS LAN/API timeout remediation · Source: user-reported timeout and executed local connectivity checks

> 2026-08-16 · Status: PENDING_USER_TEST · Scope: Profile-to-Settings navigation remediation · Source: user-reported failure and executed TypeScript/iOS bundle checks

## Kết quả kiểm thử người dùng

| Ngày | UAT ID | Feature/Bug | Environment | Kết quả | Status | Evidence |
|---|---|---|---|---|---|---|
| 2026-08-10 | UAT-AUTH-EMAIL-01 | Email verification và `/auth/sync` | Development Build + Supabase + backend Compose | Tài khoản Supabase hiện tại đã confirmed nên không cần email xác nhận; `403` đến từ backend mirror UID cũ. Mirror cũ đã xóa, đăng nhập mới chưa được người dùng thử lại. | PENDING_USER_TEST | Supabase UID suffix `f8f6d982`: HTTP 200, confirmed; backend UID suffix `f7313ee4` và dependents: 0 row sau transaction |
| 2026-08-11 | UAT-MOBILE-CONN-01 | Expo Go iOS connectivity | iPhone Expo Go + Windows LAN backend | User báo timeout với Web-only start/Android-emulator API host; cấu hình đã chuyển sang Metro LAN và computer LAN API | PENDING_USER_TEST | Local `api:check:device`, `typecheck` PASS; cần xác nhận lại trên iPhone |
| 2026-08-16 | UAT-SETTINGS-NAV-01 | Profile → Settings | Expo Go/Development Build | User báo nhấn Cài đặt không mở giao diện; route đã chuyển từ hidden tab sang root Stack | PENDING_USER_TEST | `typecheck`, `i18n:check`, iOS export PASS; cần xác nhận tap, render và Back/swipe-back |
<!-- WIKIQA:UAT_ROWS -->
