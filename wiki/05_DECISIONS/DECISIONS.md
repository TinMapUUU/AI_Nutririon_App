# Decisions

> 2026-07-29 · Status: DETECTED · Scope: decisions · Source: bootstrap

> 2026-08-05 · Status: IN_PROGRESS · Scope: subscription lifecycle MVP mitigation · Source: owner decision, current mobile implementation and executed local checks

## Decision index

| Ngày | ID | Quyết định | Scope | Status | Record |
|---|---|---|---|---|---|
| 2026-07-30 | DEC-2026-001 | `/auth/sync` chỉ được chọn/mutate account theo `sub` và email từ verified JWT; body mismatch trả generic `403`; không email-based merge | Auth/security trust boundary | `VERIFIED` | [Decision record](#dec-2026-001), [review](../06_REPORTS/2026-07-30-p0-auth-sync-security-review.md) |
| 2026-08-05 | DEC-2026-002 | MVP không hỗ trợ switch-plan khi Premium active; active/unknown state fail closed trước purchase | Subscription/payment lifecycle | `IN_PROGRESS` | [Decision record](#dec-2026-002), [review](../06_REPORTS/2026-08-05-subscription-lifecycle-feasibility-review.md) |
<!-- WIKIQA:DECISION_ROWS -->

## DEC-2026-001

> 2026-07-30 · Status: VERIFIED · Scope: `/auth/sync` identity trust boundary · Source: current `auth.py`, `auth_service.py`, `test_auth.py`, executed pytest/compileall

- **Decision:** Verified JWT/Supabase identity is authoritative. `supabase_uid` and `email` in the request body are consistency checks only; mismatch is rejected with generic `403 Identity mismatch`.
- **Rationale:** Prevent cross-account lookup, merge, relink or mutation based solely on client-controlled identity fields.
- **Contract:** No request/response schema change; legitimate new-user sync and account switching remain supported.
- **Evidence:** P0 regression tests `2 passed`, auth tests `10 passed`, full backend suite `38 passed`, `python -m compileall app/ -q` exit `0`.
- **Boundary:** This decision covers the `/auth/sync` trust boundary only. It does not certify production security, provider runtime, rate limiting, upload limits, exception sanitization or quota concurrency.

## DEC-2026-002

> 2026-08-05 · Status: IN_PROGRESS · Scope: subscription lifecycle MVP mitigation · Source: owner decision `IMPLEMENT_MVP_MITIGATION_FIRST`, current mobile source and executed local checks

- **Decision:** Khi Premium active, không cho phép mua lại hoặc switch-plan; UI hiển thị current plan/lifecycle và `Quản lý gói`. Khi state không xác định, purchase fail closed và chỉ cho retry verification.
- **Rationale:** Tránh tạo giao dịch mới khi app không thể cam kết switch-plan hoặc phản ánh đúng final provider state.
- **Contract:** Không đổi backend API/schema, RevenueCat config, quota hay restore behavior. Purchase chỉ mở khi verified state không có active Premium.
- **Evidence:** `typecheck`, `i18n:check`, `subscription:check` và `ui:check` đều PASS.
- **Boundary:** Implementation đã `AUTOMATED_TESTED` nhưng chưa có Development Build/store UAT; PAY-01 không được đóng.
