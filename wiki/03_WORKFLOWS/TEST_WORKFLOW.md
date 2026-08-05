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

## Nguồn legacy được bảo toàn

- [Legacy conventions](../_archive/legacy-2026-07-29/06-conventions.md) là historical workflow/runbook source. Wiki Gate và test evidence hiện hành phải theo owner pages, không theo mapping flat-wiki cũ.
