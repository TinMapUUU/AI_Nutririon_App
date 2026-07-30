# Risks

> 2026-07-29 · Status: DETECTED · Scope: P0 quota/payment/auth/test risks · Source: current code/config/migrations/tests and executed checks

> 2026-07-30 · Status: TRIAGED · Scope: P0 auth closeout plus remaining security, integration and concurrency risks · Source: user-provided P0 evidence, current code/tests and explicit remaining-risk list

## Risk register

| ID | Ngày | Risk | Area | Mức độ | Mitigation | Status | Link |
| --- | --- | --- | --- | --- | --- | --- | --- |
| RISK-2026-001 | 2026-07-29 | Backend pytest không collect được trong môi trường local vì thiếu `httpx`, `pydantic_settings`; pytest đồng thời cảnh báo `Unknown config option: asyncio_mode` | Quality/backend | High | Dependencies đã được bổ sung trong môi trường xác minh (local mitigation); tiếp tục giữ CI/Docker parity | `VERIFIED` | [Test Matrix](TEST_MATRIX.md) |
| RISK-2026-002 | 2026-07-29 | `backend/tests/test_ai_scan.py` và `backend/tests/test_foods.py` là file rỗng; scan, food/diary và recipe không có coverage từ hai file này | Quality/core flows | High | Tạo test thực sự ở task riêng; không coi file tồn tại là evidence | `DETECTED` | [Test Matrix](TEST_MATRIX.md) |
| RISK-2026-003 | 2026-07-29 | Entitled RevenueCat product chưa map làm quota/payment trả `503` theo fail-closed policy | Payment/quota | High | Giữ exact product/alias mapping ở backend, kiểm tra contract trước deploy, không fallback sang plan đoán | `DETECTED` | [Integrations](../02_ARCHITECTURE/INTEGRATIONS.md) |
| RISK-2026-004 | 2026-07-29 | Không thấy worker/scheduler cleanup reservation; expired reservations được refund lazy khi có lần reserve sau | Quota/data | Medium | Theo dõi growth của `quota_reservations`; chỉ thêm cleanup job sau khi có yêu cầu/decision riêng | `DETECTED` | [Data Flow](../02_ARCHITECTURE/DATA_FLOW.md) |
| RISK-2026-005 | 2026-07-29 | Auth remote fallback phụ thuộc `SUPABASE_URL` và `SUPABASE_SERVICE_KEY`; JWKS/issuer/audience sai có thể làm request auth thất bại | Auth/security | High | Giữ HS256/JWKS/remote paths có test, validate environment không lộ secret, chạy backend suite trong môi trường đủ dependency | `DETECTED` | [API Flow](../02_ARCHITECTURE/API_FLOW.md) |
| RISK-2026-006 | 2026-07-29 | Payment/webhook integration, native purchase/restore/cancellation và provider state chưa có runtime/device evidence trong phiên sync | Payment/release | High | Chưa tạo Success/UAT; giữ `UNKNOWN` cho đến khi có Development Build/provider test và evidence người dùng | `DETECTED` | [Test Matrix](TEST_MATRIX.md) |
| RISK-2026-007 | 2026-07-30 | `email_verified` và `phone_verified` vẫn nhận từ request body; đây là claim không thuộc identity source JWT | Auth/security | High | Tách verification claims khỏi client payload hoặc xác minh server-side trong task riêng | `DETECTED` | [API Flow](../02_ARCHITECTURE/API_FLOW.md) |
| RISK-2026-008 | 2026-07-30 | Legacy `_merge_stale_email_user` vẫn tồn tại nhưng hiện không được gọi bởi sync flow | Auth/maintenance | Medium | Xóa hoặc cô lập helper trong decision/task riêng; không dùng lại làm account recovery mặc định | `DETECTED` | [Backend](../02_ARCHITECTURE/BACKEND.md) |
| RISK-2026-009 | 2026-07-30 | AI routes chưa có rate limiting độc lập ngoài quota/account controls hiện có | AI/security | High | Thiết kế rate limit theo user/IP/provider trước production hardening | `DETECTED` | [Risks](RISKS.md) |
| RISK-2026-010 | 2026-07-30 | Upload/image payload limits và resource abuse boundary chưa được xác nhận đầy đủ | Upload/security | High | Chốt byte/pixel/content-type/time limits và test rejection trong task riêng | `DETECTED` | [Test Matrix](TEST_MATRIX.md) |
| RISK-2026-011 | 2026-07-30 | Exception sanitization chưa được kiểm chứng end-to-end cho mọi auth/payment/AI path | API/security | High | Bổ sung error contract tests, bảo đảm không lộ stack trace/provider detail | `DETECTED` | [API Flow](../02_ARCHITECTURE/API_FLOW.md) |
| RISK-2026-012 | 2026-07-30 | Chưa có đủ quota concurrency tests dưới tranh chấp request đồng thời | Quota/data | High | Bổ sung integration tests với PostgreSQL advisory lock và concurrent reservations | `DETECTED` | [Test Matrix](TEST_MATRIX.md) |

## Evidence boundary

- Các risk trên được ghi từ static code/config/migration và lệnh kiểm tra ngày 2026-07-29.
- Không risk nào được coi là bug đã xác nhận ở production.
- Không tạo Success, UAT hoặc Decision từ các risk này.
