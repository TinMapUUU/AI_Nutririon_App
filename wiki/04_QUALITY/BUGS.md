# Bug và Success

> 2026-07-29 · Status: DETECTED · Scope: quality · Source: bootstrap

> 2026-08-03 · Status: VERIFIED · Scope: merged Ruff baseline and bounded Redis AI rate-limit findings · Source: master merge commits, real-Redis suite and user-provided hosted GitHub Actions results

## Bug

| Ngày xử lý | ID | Bug | Module | Severity | Plan | Status | User test | Kết quả test/report |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 2026-07-30 | BUG-2026-001 | `/auth/sync` tin `body.email` và có thể merge/link tài khoản khác qua email | Auth/security | Critical | Chỉ dùng identity từ verified JWT; reject mismatch; cấm email-based merge | `VERIFIED` | Chưa có production UAT; ASGI/unit simulation | `AUTOMATED_TESTED`: P0 2 passed, auth 10 passed, full backend 38 passed, `compileall` exit 0. [Review](../06_REPORTS/2026-07-30-p0-auth-sync-security-review.md) |
| 2026-08-03 | BUG-2026-002 | Backend Ruff baseline có 22 lỗi: `F821` 17, `F401` 4, `W292` 1 | Backend/quality | Medium | Sửa forward-reference imports, unused imports và newline cuối file | `VERIFIED` | Không yêu cầu UAT; hosted CI | `MERGED` tại `e21750e`; hosted lint và backend tests `PASSED` |
| 2026-08-03 | RL-01 | Rate-limit counter có thể tồn tại không có TTL sau partial Redis failure | Backend/AI security | High | Transactional `INCR` + `EXPIRE`; kiểm tra TTL và fault state trên Redis thật | `VERIFIED` | Không yêu cầu UAT; backend/security closeout | `MERGED` tại `a4f7f9f`; real Redis `9 passed, 0 skipped`; hosted lint/test `PASSED`; [Closeout](../06_REPORTS/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| 2026-08-03 | RL-03 | Thiếu persistent real-Redis regression protection cho rate-limit atomicity/concurrency | Backend/QA security | High | Lưu `test_rate_limit_redis.py`; integration mode fail khi Redis thiếu/không reachable | `VERIFIED` | Không yêu cầu UAT; real-Redis suite | `MERGED` tại `a4f7f9f`; `9 passed, 0 skipped`; hosted lint/test `PASSED`; [Closeout](../06_REPORTS/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
<!-- WIKIQA:BUG_ROWS -->

## Success

| Ngày verified | ID | Kết quả | Verification | Nguồn gốc |
|---|---|---|---|---|
| 2026-07-30 | BUG-2026-001 | Cross-account identity trust trong `/auth/sync` bị chặn; mismatch trả generic `403 Identity mismatch` | `AUTOMATED_TESTED` | [Review](../06_REPORTS/2026-07-30-p0-auth-sync-security-review.md) |
| 2026-08-03 | BUG-2026-002 | Backend Ruff baseline sạch trong hosted CI sau khi xử lý đúng 22 lỗi | `AUTOMATED_TESTED` | [Test Matrix](TEST_MATRIX.md) |
| 2026-08-03 | RL-01 | Redis counter/TTL atomicity đã merge và verified | `AUTOMATED_TESTED` | [Closeout](../06_REPORTS/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| 2026-08-03 | RL-03 | Real-Redis regression suite persistent đạt `9 passed, 0 skipped` | `AUTOMATED_TESTED` | [Closeout](../06_REPORTS/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
<!-- WIKIQA:SUCCESS_ROWS -->
