# Pre-UI repository-wide bug rescan

> 2026-08-09 · Status: TRIAGED · Scope: verification-only repository-wide bug rescan before global UI work · Source: current Git/source/config metadata, executed automated checks, locked owner history

## Kết luận

**Verdict: `PARTIALLY_READY_FOR_GLOBAL_UI`.** Có thể tiếp tục UI cho Home, Diary, Scan, Recipe và Calendar. Chưa final Auth, Paywall hoặc Security/API-contract UI cho đến khi xử lý các mục `MUST_FIX_BEFORE_GLOBAL_UI`.

| State | Count |
| --- | ---: |
| `OPEN` | 2 |
| `FIXED` | 4 |
| `NOT_REPRODUCED` | 4 |
| `BLOCKED` | 2 |

Không phát hiện regression. Có 1 bug mới và 3 auth feature gap. Application Security Review skill không khả dụng; security scan dùng fallback bằng current source, response schemas, logging paths, configuration metadata và automated checks.

## Repository baseline

| Field | Evidence |
| --- | --- |
| Branch / HEAD | `master` / `6518a9adaa36cdc9b64841df4ee9acd5975d2c51` |
| Upstream | `origin/master`; ahead 0, behind 0 |
| Baseline worktree | Clean; không staged, unstaged hoặc untracked file |
| Revert boundary | Reflog không có reset/revert sau `5a69048`; `6518a9a` chỉ thay copy active-subscription từ switch-unavailable sang manage-plan guidance. Current source vẫn có active/unknown purchase guard và pre-purchase entitlement re-check. Direct cancel-renewal CTA, app-resume cancellation refresh, expiration notification và subscription-management UI mới không có source evidence nên không được tính implemented. |

## Verified / completed

| ID | Title | Previous state | Current state | Evidence | Regression result |
| --- | --- | --- | --- | --- | --- |
| `AUTH-01` | `/auth/sync` account identity vulnerability | `FIXED/VERIFIED` | `FIXED` | `AUTOMATED_TESTED`: auth 10 passed; full backend 52 passed; verified JWT identity and mismatch rejection remain | PASS |
| `RL-01/RL-03` | Redis rate-limit atomicity và real-Redis protection | `FIXED/VERIFIED` | `FIXED` | `AUTOMATED_TESTED`: real Redis targeted 14 passed; full backend 52 passed; auth → limiter → quota and `Retry-After` remain | PASS |
| `PAY-03` | RevenueCat webhook/config | `FIXED/VERIFIED` | `FIXED` | `TEST_STORE_CONFIRMED` locked evidence: correct POST route, Authorization pass, 8 HTTP 200; current payment tests 3 passed | PASS |

PAY-03 remains verified. Normal string comparison instead of constant-time comparison is optional hardening, not a PAY-03 regression.

## Current findings

| ID | Nhóm | State | Severity | Evidence | User impact | Next step |
| --- | --- | --- | --- | --- | --- | --- |
| `AUTH-02` | Auth/security | `OPEN` | MEDIUM | `STATIC_CONFIRMED`: `/auth/sync` persists body-supplied `email_verified`/`phone_verified` after only UID/email identity checks | Authenticated client can make account verification flags inaccurate | Derive flags from verified provider claims/lookup; ignore body values; add regression tests |
| `SEC-01` | Security/privacy | `OPEN` | MEDIUM | `STATIC_CONFIRMED`: raw user IDs/recipe labels in logs; entitlement response exposes internal IDs unused by mobile; raw provider error may reach UI; development SQL echo enabled | Unnecessary identifier/error disclosure and larger privacy surface | Minimize logs/schema, sanitize provider errors, review development SQL logging |
| `PAY-01` | Payment lifecycle | `BLOCKED` | HIGH | `AUTOMATED_TESTED` guard exists, but no current Development Build/store lifecycle evidence | Store lifecycle and restore behavior remain unproven | Development Build and Google Play sandbox UAT; do not implement plan switching for MVP |
| `AI-02` | Recipe create/optimize | `BLOCKED` | MEDIUM | Runtime functional/E2E evidence absent; recipe test placeholders contain 0 tests | Core recipe runtime behavior not accepted | Add/run bounded functional E2E evidence |
| `PAY-02` | Payment presentation | `NOT_REPRODUCED` | LOW | Product mapping/retry contracts pass | No current impact observed | Recheck during UI work |
| `PAY-04` | RevenueCat aborted flow | `NOT_REPRODUCED` | LOW | No failing source/test/runtime evidence | No current impact observed | Device UAT only if reproduced |
| `QUO-01` | Quota/counter/reset | `NOT_REPRODUCED` | MEDIUM | Quota targeted 21 passed; manifest/contract check pass | No current regression observed | Keep regression suite |
| `AI-01` | AI auth/429/integrity | `NOT_REPRODUCED` | HIGH | Rate-limit targeted 14 passed; full backend 52 passed | No current regression observed | Keep real-Redis regression gate |

## New finding: AUTH-02

- **Category:** Auth/security; **state:** `OPEN`; **severity:** MEDIUM; **qualifier:** `STATIC_CONFIRMED`.
- **Reproduction:** authenticate as the same UID/email, call `/auth/sync` with `email_verified=true` or `phone_verified=true`; service persists the client claim.
- **Acceptance:** verification flags are derived only from trusted Supabase claims/provider state; request flags are ignored; false-claim and legitimate-sync tests pass.
- **Recommendation:** fix before final Auth navigation/UI because these fields are account-lifecycle state.

## Feature gaps

| Gap | Classification | Recommendation |
| --- | --- | --- |
| Email verification lifecycle/resend | `FEATURE_GAP` | MVP required before final production Auth UI |
| Forgot/reset password and reset deep link | `FEATURE_GAP` | MVP required before final production Auth UI |
| Phone verification | `FEATURE_GAP` | Defer after MVP unless phone becomes a trusted requirement; consider making phone optional |

## Pre-UI gate

1. **MUST_FIX_BEFORE_GLOBAL_UI:** `AUTH-02`; `SEC-01`; define email verification and password-recovery architecture before final Auth UI.
2. **CAN_FIX_DURING_UI:** safe error/copy/loading/accessibility presentation and non-transactional state consistency.
3. **DEFER / DEVICE UAT:** `PAY-01` Development Build/Google Play purchase, restore, Monthly/Annual/Lifetime, cancellation/renewal/expiration; `AI-02` runtime functional evidence; optional phone verification.

## Test results

| Command | Result | Environment / limitation |
| --- | --- | --- |
| `python -m pytest tests/test_auth.py -q` | PASS: 10 | Local backend |
| `python -m pytest tests/test_payments.py -q` | PASS: 3 | Local backend; no new RevenueCat delivery |
| `python -m pytest tests/test_usage_service.py -q` | PASS: 21 | Local backend |
| `python -m pytest tests/test_rate_limit.py tests/test_rate_limit_redis.py -q` | PASS: 14 | Local Redis 7 |
| `python -m pytest -q` | PASS: 52 | Local backend + Redis; warnings only |
| `npm.cmd run typecheck`, `i18n:check`, `subscription:check`, `quota:check`, `ui:check`, `api:check` | PASS | Local mobile/contract checks; not device/store evidence |

## Security notes

- `backend/.env` is ignored and not Git-tracked; `.env.example` contains placeholders, not the webhook secret.
- No webhook secret, Authorization token or tunnel token is recorded in this report.
- Webhook comparison using normal inequality remains `HARDENING` only.
- Redis keys still include raw identity under the existing risk record; no token/secret logging path was found.

## Canonical links

- [Bug register](../../04_QUALITY/BUGS.md)
- [Test matrix](../../04_QUALITY/TEST_MATRIX.md)
- [Release status](../../01_PROJECT/RELEASE_STATUS.md)
- [PAY-03 closeout](../../04_QUALITY/BUGS.md#pay-03-revenuecat-webhookconfig)

## Documentation QA

- Quick validation: `PASS` — 43 wiki files; 0 missing required files, broken links, orphan pages, invalid statuses or missing metadata.
- Wiki gate: `NO_WIKI_IMPACT` — changed worktree files are documentation-only; no durable source/config delta requires another owner page.
- Strict audit: `PASS` — 43 files, 0 errors.
- `git diff --check`: `PASS`.
- Changed-document high-risk token scan: 0 match; `backend/.env` is ignored and not tracked.
