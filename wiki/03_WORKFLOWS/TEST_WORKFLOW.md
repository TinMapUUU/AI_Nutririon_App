# Test workflow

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

## Nguồn legacy được bảo toàn

- [Legacy conventions](../_archive/legacy-2026-07-29/06-conventions.md) là historical workflow/runbook source. Wiki Gate và test evidence hiện hành phải theo owner pages, không theo mapping flat-wiki cũ.
