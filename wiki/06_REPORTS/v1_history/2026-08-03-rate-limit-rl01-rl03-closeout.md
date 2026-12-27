# Rate limiting RL-01/RL-03 closeout

> 2026-08-03 · Record: REVIEW · Scope: merged bounded RL-01/RL-03 rate-limit remediation · Source: merge `a4f7f9f`, backend/security evidence, real-Redis tests and user-provided hosted GitHub Actions results

## Kết luận

RL-01 và RL-03 đã được `VERIFIED` trong đúng remediation scope. Hồ sơ bug dùng trạng thái `VERIFIED`; report closeout được đồng bộ nên lifecycle của remediation là `CLOSED`. Kết luận này chỉ bao phủ Redis counter/TTL atomicity và persistent real-Redis regression protection, không xác nhận toàn bộ rate limiting, anti-automation hoặc application security.

Implementation đã `MERGED` vào `master` tại `a4f7f9f`; verification là `VERIFIED`; hosted GitHub Actions lint và backend tests đều `PASSED`.

| Finding | Bug status | Closeout state | Scope |
| --- | --- | --- | --- |
| RL-01 | `VERIFIED` | `CLOSED` | Redis counter/TTL atomicity |
| RL-03 | `VERIFIED` | `CLOSED` | Persistent real-Redis regression protection |

## Remediation

- `backend/app/core/rate_limit.py` thực hiện `INCR` và `EXPIRE` trong cùng Redis transaction, kiểm tra kết quả expiry và giữ nguyên fail-open policy, key format, fixed-window bucket và HTTP 429 contract.
- `backend/tests/test_rate_limit.py` giữ unit coverage và cập nhật fake pipeline tương ứng.
- `backend/tests/test_rate_limit_redis.py` là suite persistent dùng Redis thật; thiếu hoặc không kết nối được `TEST_REDIS_URL` sẽ fail, không skip.

## Evidence

| Check | Result |
| --- | --- |
| Fail-before | `3 failed, 6 deselected` với TTL defect |
| Unit | `5 passed` |
| Real Redis | `9 passed, 0 skipped` |
| Full backend | `51 passed, 1 skipped`; skip duy nhất là mobile-manifest ngoài scope |
| Clean-image targeted | `14 passed, 0 skipped` |
| Clean build | Exit `0` |
| Runtime health | HTTP `200` |
| Graceful shutdown | Exit `0` |
| Redis cleanup | 0 test keys, 0 temporary ACL users |
| Clean image | `sha256:d8e4bba6d114b5b09f17854908f5e18c42c19a8d6643a5a0cb24b9a9ecdefebb` |
| Merge | `MERGED` vào `master` tại `a4f7f9f` |
| Hosted GitHub Actions | Lint `PASSED`; backend tests `PASSED`; real Redis `9 passed, 0 skipped` |

ACL fault proof dùng admin Redis client và ghi nhận hậu trạng thái `exists=0`, `GET=null`, `TTL=-2`; sau khi restore ACL, cùng client phục hồi với counter `1` và TTL `60`. Concurrency đạt `10 allowed / 40 limited`. Fixed-window không bị kéo dài thành sliding window.

Integration evidence xác nhận đúng sáu AI routes và thứ tự `verified authentication → rate limiter → quota/provider/business`. Limiter dùng shared Redis client từ app lifespan; client được đóng khi shutdown. Redis operational failure giữ fail-open behavior đã xác minh.

## Bounded security and release boundary

Security verdict là `VERIFIED`; remediation release decision là `GO` chỉ cho RL-01/RL-03. Không tuyên bố GO hoặc release-ready cho toàn application, không tạo risk acceptance và không đóng residual risks ngoài scope.

## Remaining risks

Các residual-risk records riêng nằm trong [Risk register](../../04_QUALITY/RISKS.md): RL-02, RL-04, account farming, token sharing, IP rotation, unauthenticated IP fallback không reachable, AI cost exposure khi Redis outage do fail-open, raw identity trong Redis key và recipe logs ngoài limiter.

## Liên kết owner

- [Bug register](../../04_QUALITY/BUGS.md)
- [Backend](../../02_ARCHITECTURE/BACKEND.md)
- [API flow](../../02_ARCHITECTURE/API_FLOW.md)
- [Test matrix](../../04_QUALITY/TEST_MATRIX.md)
- [Test workflow](../../03_WORKFLOWS/TEST_WORKFLOW.md)
- [Release status](../../01_PROJECT/RELEASE_STATUS.md)
