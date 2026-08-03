# Release status

> 2026-07-29 · Status: DETECTED · Scope: release · Source: bootstrap

## Tổng quan

> 2026-07-30 · Record: REVIEW · Scope: project stage and P0 auth/security closeout · Source: current code/tests, user-provided verification evidence and strict wiki audit

**Current stage:** Stabilization / Security Hardening.

P0 `/auth/sync` cross-account identity trust is `FIXED` and `VERIFIED` by automated tests. This does not certify the whole security layer, production readiness, Supabase/RevenueCat runtime, or release acceptance.

## Bounded remediation gate · RL-01/RL-03

| Area | Evidence | Status |
| --- | --- | --- |
| Redis counter/TTL atomicity | Backend/security closeout `VERIFIED`; ACL fault state safe; legacy repair and concurrency pass | `GO` |
| Persistent real-Redis regression protection | `9 passed, 0 skipped`; clean-image targeted `14 passed, 0 skipped` | `GO` |
| Remediation boundary | Only RL-01/RL-03; no claim for full rate limiting, anti-automation or application security | `BOUNDED` |

`GO` ở trên chỉ là remediation release decision cho RL-01/RL-03. Overall application release, production deployment/rollback, residual risks và user acceptance vẫn không được đóng bởi record này.

## Gate phát hành

| Area | Điều kiện | Evidence | Status |
|---|---|---|---|
| Core features | Existing implementation remains in stabilization scope | Current code; no new feature acceptance in this review | `IN_PROGRESS` |
| Critical/High bugs | P0 auth sync identity trust closed; other high risks remain open | `BUG-2026-001`, `RISKS.md` | `IN_PROGRESS` |
| Regression | Backend auth/full suite and compile checks pass | 2 P0 tests, 10 auth tests, 38 backend tests, `compileall` exit 0 | `VERIFIED` |
| User acceptance | Real Supabase/RevenueCat and device scenarios still required | ASGI/unit simulation only; no production runtime | `UNKNOWN` |
| Security/privacy | JWT trust boundary fixed; rate limiting, upload limits and exception sanitization remain | `RISKS.md`, security review report | `IN_PROGRESS` |
| Deployment/rollback | Production deployment and rollback evidence not supplied | Release infrastructure/runtime not verified in this review | `UNKNOWN` |
