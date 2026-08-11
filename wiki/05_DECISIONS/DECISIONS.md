# Decisions

> 2026-07-29 · Status: DETECTED · Scope: decisions · Source: bootstrap

> 2026-08-05 · Status: IN_PROGRESS · Scope: subscription lifecycle MVP mitigation · Source: owner decision, current mobile implementation and executed local checks

## Decision index

| Ngày | ID | Quyết định | Scope | Status | Record |
| --- | --- | --- | --- | --- | --- |
| 2026-07-30 | DEC-2026-001 | `/auth/sync` chỉ được chọn/mutate account theo `sub` và email từ verified JWT; body mismatch trả generic `403`; không email-based merge | Auth/security trust boundary | `VERIFIED` | [Decision record](#dec-2026-001), [review](../06_REPORTS/2026-07-30-p0-auth-sync-security-review.md) |
| 2026-08-05 | DEC-2026-002 | MVP không hỗ trợ switch-plan khi Premium active; active/unknown state fail closed trước purchase | Subscription/payment lifecycle | `IN_PROGRESS` | [Decision record](#dec-2026-002), [review](../06_REPORTS/2026-08-05-subscription-lifecycle-feasibility-review.md) |
| 2026-08-11 | DEC-2026-003 | Chốt baseline redesign mobile: tab order, locale Việt, Back header, semantic teal/Lavender và global dark theme | Mobile UI/design system | `PENDING_USER_TEST` | [Decision record](#dec-2026-003) |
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

## DEC-2026-003

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: mobile navigation, localization and color/theme baseline · Source: owner-approved direction, current implementation, static WCAG calculation and executed local checks

- **Decision:** Giữ tab order `Home → Diary → Scan → Recipe → Profile`; locale mặc định là tiếng Việt; bỏ hamburger, dùng Back cho màn hình con và không hiển thị Back giả ở tab gốc; chữ teal nhỏ dùng `primaryCTA #08615C`; dark mode là theme toàn cục do Settings điều khiển.
- **Dark tokens:** `background #0F1719`, `surface #161F21`, `border #223033`, `textPrimary #EBF1F2`, `textSecondary #9FAFB3`, `primary/primaryCTA #3FB7BB`. Giữ nguyên Coral `#FF8A73`, Lavender `#CBB8E8`, Error `#E2685C`, Warning background `#4A3417`, Warning text `#F4C572`.
- **Accessibility correction:** Trên Lavender solid light mode, dùng `textPrimary #152625` (`6.96:1`) thay vì chữ trắng (`2.26:1`) hoặc `primary #0E8A82` (`1.87:1`). Trên CTA dark `#3FB7BB`, dùng `dark.background #0F1719` (`7.52:1`) thay vì chữ trắng (`2.41:1`).
- **Evidence:** Code mobile đã triển khai semantic theme, Settings persistence, tab order và locale fallback; `typecheck`, `i18n:check`, `ui:check`, `subscription:check`, `quota:check`, Expo config và Android resource compile đều PASS.
- **Boundary:** Chưa có screenshot comparison, device visual UAT hoặc xác nhận của người dùng cho light/dark trên iOS/Android; không nâng lên `VERIFIED`.
