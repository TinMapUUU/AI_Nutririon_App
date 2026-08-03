# Release status

> 2026-07-29 · Status: DETECTED · Scope: release · Source: bootstrap

## Tổng quan

> 2026-07-30 · Record: REVIEW · Scope: project stage and P0 auth/security closeout · Source: current code/tests, user-provided verification evidence and strict wiki audit

> 2026-08-03 · Status: VERIFIED · Scope: post-merge Ruff baseline and bounded Redis AI rate limiting · Source: master merge commits `e21750e`/`a4f7f9f` and user-provided hosted GitHub Actions results

**Current stage:** Stabilization / Security Hardening.

P0 `/auth/sync` cross-account identity trust is `FIXED` and `VERIFIED` by automated tests. This does not certify the whole security layer, production readiness, Supabase/RevenueCat runtime, or release acceptance.

## Trạng thái sau merge

| Patch | Implementation | Verification | Hosted CI | Boundary |
| --- | --- | --- | --- | --- |
| Backend Ruff baseline | `MERGED` vào `master` tại `e21750e` | `VERIFIED`: 22 lỗi đã xử lý (`F821` 17, `F401` 4, `W292` 1) | `PASSED`: lint và backend tests | Chỉ xác nhận baseline lint/backend regression |
| Redis AI rate limiting | `MERGED` vào `master` tại `a4f7f9f` | `VERIFIED`: đúng 6 routes, auth trước limiter, Redis lifecycle/fail-open và real-Redis `9 passed, 0 skipped` | `PASSED`: lint và backend tests | Chỉ xác nhận bounded patch; không phải whole-app release GO |

Hai patch trên đã merge và verified trong phạm vi nêu rõ. Toàn bộ ứng dụng vẫn ở giai đoạn Stabilization / Security Hardening và không mặc định được tuyên bố release-ready.

## Bounded remediation gate · RL-01/RL-03

| Area | Evidence | Status |
| --- | --- | --- |
| Redis counter/TTL atomicity | `MERGED` tại `a4f7f9f`; closeout `VERIFIED`; ACL fault state safe; legacy repair và concurrency pass | `GO` |
| Persistent real-Redis regression protection | Real Redis `9 passed, 0 skipped`; hosted GitHub Actions lint/test `PASSED` | `GO` |
| Remediation boundary | Only RL-01/RL-03; no claim for full rate limiting, anti-automation or application security | `BOUNDED` |

`GO` ở trên chỉ là remediation release decision cho RL-01/RL-03. Overall application release, production deployment/rollback, residual risks và user acceptance vẫn không được đóng bởi record này.

## Gate phát hành

| Area | Điều kiện | Evidence | Status |
|---|---|---|---|
| Core features | Existing implementation remains in stabilization scope | Current code; no new feature acceptance in this review | `IN_PROGRESS` |
| Critical/High bugs | P0 auth sync identity trust closed; other high risks remain open | `BUG-2026-001`, `RISKS.md` | `IN_PROGRESS` |
| Regression | Auth baseline và hai patch đã qua automated/hosted checks | P0/auth evidence; Ruff 22 lỗi đã xử lý; real Redis `9 passed, 0 skipped`; hosted lint/test `PASSED` | `VERIFIED` |
| User acceptance | Real Supabase/RevenueCat and device scenarios still required | ASGI/unit simulation only; no production runtime | `UNKNOWN` |
| Security/privacy | JWT trust boundary fixed; đúng 6 AI routes có limiter, nhưng broader rate limiting/anti-automation, upload limits và exception sanitization còn mở | `RISKS.md`, security review và RL-01/RL-03 closeout | `IN_PROGRESS` |
| Deployment/rollback | Production deployment and rollback evidence not supplied | Release infrastructure/runtime not verified in this review | `UNKNOWN` |
