# Release status

> 2026-07-29 · Status: DETECTED · Scope: release · Source: bootstrap

## Tổng quan

> 2026-07-30 · Record: REVIEW · Scope: project stage and P0 auth/security closeout · Source: current code/tests, user-provided verification evidence and strict wiki audit

> 2026-08-03 · Status: VERIFIED · Scope: post-merge Ruff baseline and bounded Redis AI rate limiting · Source: master merge commits `e21750e`/`a4f7f9f` and user-provided hosted GitHub Actions results

> 2026-08-05 · Status: VERIFIED · Scope: bounded PAY-03 RevenueCat Sandbox webhook/config closeout · Source: owner-provided locked finding metadata and locked technical evidence

> 2026-08-05 · Status: IN_PROGRESS · Scope: subscription lifecycle MVP mitigation and PAY-01 runtime boundary · Source: owner decision, current mobile implementation and executed local checks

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

## Bounded payment verification · PAY-03

| Area | Evidence | Status |
| --- | --- | --- |
| RevenueCat Sandbox webhook/config | Public HTTPS delivery đến `POST /api/v1/payments/revenuecat/webhook`; Authorization pass; 8 request HTTP 200; payment `3 passed`; không lộ secret/token | `VERIFIED` |
| Boundary | Chỉ PAY-03 webhook/config; không xác nhận purchase, restore, switch-plan, device UAT hay production readiness | `BOUNDED` |

## Subscription lifecycle mitigation · PAY-01 boundary

| Area | Evidence | Status |
| --- | --- | --- |
| Repurchase/switch guard | Active/unknown state fail closed trước RevenueCat purchase; paywall thay switch CTA bằng manage/retry | `AUTOMATED_TESTED` |
| Lifecycle UX | Recurring renew/expiration copy và Lifetime no-expiry copy dùng current store state | `AUTOMATED_TESTED` |
| Local gates | `typecheck`, `i18n:check`, `subscription:check`, `ui:check` PASS | `VERIFIED` |
| Runtime boundary | Development Build chưa test guard, manage/cancel, expiration unlock, first purchase và restore | `BLOCKED` |

Mitigation này không triển khai switch-plan và không đóng PAY-01. Xem [feasibility review](../06_REPORTS/2026-08-05-subscription-lifecycle-feasibility-review.md).

## Gate phát hành

| Area | Điều kiện | Evidence | Status |
|---|---|---|---|
| Core features | Existing implementation remains in stabilization scope | Current code; no new feature acceptance in this review | `IN_PROGRESS` |
| Critical/High bugs | P0 auth sync identity trust và PAY-03 webhook/config đã verified; other high risks remain open | `BUG-2026-001`, `PAY-03`, `RISKS.md` | `IN_PROGRESS` |
| Regression | Auth/backend gates và subscription lifecycle local checks đã pass | P0/auth; Ruff/Redis hosted checks; mobile `typecheck`, `i18n:check`, `subscription:check`, `ui:check` | `VERIFIED` |
| User acceptance | PAY-03 webhook verified; PAY-01 mitigation chưa có Development Build UAT cho guard/manage/cancel/expiration/purchase/restore | PAY-03 runtime HTTP 200; subscription mitigation chỉ `AUTOMATED_TESTED` | `BLOCKED` |
| Security/privacy | JWT trust boundary fixed; đúng 6 AI routes có limiter, nhưng broader rate limiting/anti-automation, upload limits và exception sanitization còn mở | `RISKS.md`, security review và RL-01/RL-03 closeout | `IN_PROGRESS` |
| Deployment/rollback | Production deployment and rollback evidence not supplied | Release infrastructure/runtime not verified in this review | `UNKNOWN` |
