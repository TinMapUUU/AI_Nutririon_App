# P0 `/auth/sync` security review

> 2026-07-30 · Record: REVIEW · Scope: P0 cross-account identity trust closeout · Source: current backend code/tests, user-provided verification evidence and executed commands

## Kết luận

`BUG-2026-001` được ghi nhận `FIXED` và lifecycle `VERIFIED` ở mức `AUTOMATED_TESTED`. Patch giữ nguyên API contract, lấy identity từ verified JWT, trả generic `403 Identity mismatch` khi UID/email không khớp và không merge account theo client email.

Kết luận này chỉ dành cho trust boundary của `/auth/sync`; không phải chứng nhận toàn bộ security layer, production readiness hoặc provider runtime.

## Root cause và thay đổi

- `sync_user` trước đây truyền `body.email` vào `get_or_create_user`.
- `auth_service.py` tra cứu theo email và có thể gọi `_merge_stale_email_user`, chuyển references rồi xóa account stale.
- Bản vá dùng token `sub`/`email`, reject mismatch trước mutation, và biến email collision thành lỗi an toàn; helper merge cũ còn tồn tại nhưng không còn được gọi trong sync flow.

## Evidence

- P0 regression: `2 passed, 6 deselected`.
- Auth tests: `10 passed`.
- Full backend suite: `38 passed, 158 warnings`.
- `python -m compileall app/ -q`: exit code `0`.
- ASGI/unit simulation xác minh login A, email B, mismatch, user mới và chuyển A → B.
- Không chạy mobile TypeScript vì contract không đổi; không có Supabase/RevenueCat production runtime hoặc UAT.

## Remaining risks

`email_verified`/`phone_verified` vẫn đến từ request body; `_merge_stale_email_user` còn unused; AI rate limiting; upload limits; exception sanitization; payment/webhook integration; quota concurrency tests.

## Liên kết owner

- [Bug/Success](../../04_QUALITY/BUGS.md)
- [Test Matrix](../../04_QUALITY/TEST_MATRIX.md)
- [Risks](../../04_QUALITY/RISKS.md)
- [Decision](../../05_DECISIONS/DECISIONS.md)
- [Release Status](../../01_PROJECT/RELEASE_STATUS.md)
