# Success đã xác minh

> 2026-07-29 · Status: DETECTED · Scope: success · Source: bootstrap

> 2026-08-03 · Status: VERIFIED · Scope: merged Ruff baseline and bounded Redis rate-limit outcomes · Source: canonical bug records, merge commits and hosted CI evidence

## Chức năng và kết quả verified

| Ngày | ID | Kết quả | Verification | Feature/Bug nguồn |
|---|---|---|---|---|
| 2026-07-30 | BUG-2026-001 | Verified JWT là nguồn identity duy nhất; không merge theo client email | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [security review](../06_REPORTS/2026-07-30-p0-auth-sync-security-review.md) |
| 2026-08-03 | BUG-2026-002 | Backend Ruff baseline sạch sau khi xử lý 22 lỗi và merge vào `master` | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [Test Matrix](TEST_MATRIX.md) |
| 2026-08-03 | RL-01 | Redis counter/TTL atomicity đã merge và verified | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [closeout](../06_REPORTS/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| 2026-08-03 | RL-03 | Persistent real-Redis regression protection đạt `9 passed, 0 skipped` | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [closeout](../06_REPORTS/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| 2026-10-01 | BUG-2026-029 | Device-transfer email mở Mupy và thiết bị mới vào authenticated Home sau challenge 409 ban đầu | `USER_VERIFIED` / `RUNTIME_VERIFIED` | [BUGS](BUGS.md), [report](../06_REPORTS/2026-10-01-device-transfer-email-deep-link-fix.md) |
<!-- WIKIQA:VERIFIED_ROWS -->
