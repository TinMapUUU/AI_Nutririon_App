# Bug và Success

> 2026-07-29 · Status: DETECTED · Scope: quality · Source: bootstrap

## Bug

| Ngày xử lý | ID | Bug | Module | Severity | Plan | Status | User test | Kết quả test/report |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 2026-07-30 | BUG-2026-001 | `/auth/sync` tin `body.email` và có thể merge/link tài khoản khác qua email | Auth/security | Critical | Chỉ dùng identity từ verified JWT; reject mismatch; cấm email-based merge | `VERIFIED` | Chưa có production UAT; ASGI/unit simulation | `AUTOMATED_TESTED`: P0 2 passed, auth 10 passed, full backend 38 passed, `compileall` exit 0. [Review](../06_REPORTS/2026-07-30-p0-auth-sync-security-review.md) |
<!-- WIKIQA:BUG_ROWS -->

## Success

| Ngày verified | ID | Kết quả | Verification | Nguồn gốc |
|---|---|---|---|---|
| 2026-07-30 | BUG-2026-001 | Cross-account identity trust trong `/auth/sync` bị chặn; mismatch trả generic `403 Identity mismatch` | `AUTOMATED_TESTED` | [Review](../06_REPORTS/2026-07-30-p0-auth-sync-security-review.md) |
<!-- WIKIQA:SUCCESS_ROWS -->
