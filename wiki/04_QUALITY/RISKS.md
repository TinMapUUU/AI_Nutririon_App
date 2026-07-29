# Risks

> 2026-07-29 · Status: DETECTED · Scope: P0 quota/payment/auth/test risks · Source: current code/config/migrations/tests and executed checks

## Risk register

| ID | Ngày | Risk | Area | Mức độ | Mitigation | Status | Link |
|---|---|---|---|---|---|---|---|
| RISK-2026-001 | 2026-07-29 | Backend pytest không collect được trong môi trường local vì thiếu `httpx`, `pydantic_settings`; pytest đồng thời cảnh báo `Unknown config option: asyncio_mode` | Quality/backend | High | Cài đúng `backend/requirements.txt` trong Python 3.12 hoặc chạy CI/Docker test environment, sau đó ghi kết quả mới | `BLOCKED` | [Test Matrix](TEST_MATRIX.md) |
| RISK-2026-002 | 2026-07-29 | `backend/tests/test_ai_scan.py` và `backend/tests/test_foods.py` là file rỗng; scan, food/diary và recipe không có coverage từ hai file này | Quality/core flows | High | Tạo test thực sự ở task riêng; không coi file tồn tại là evidence | `DETECTED` | [Test Matrix](TEST_MATRIX.md) |
| RISK-2026-003 | 2026-07-29 | Entitled RevenueCat product chưa map làm quota/payment trả `503` theo fail-closed policy | Payment/quota | High | Giữ exact product/alias mapping ở backend, kiểm tra contract trước deploy, không fallback sang plan đoán | `DETECTED` | [Integrations](../02_ARCHITECTURE/INTEGRATIONS.md) |
| RISK-2026-004 | 2026-07-29 | Không thấy worker/scheduler cleanup reservation; expired reservations được refund lazy khi có lần reserve sau | Quota/data | Medium | Theo dõi growth của `quota_reservations`; chỉ thêm cleanup job sau khi có yêu cầu/decision riêng | `DETECTED` | [Data Flow](../02_ARCHITECTURE/DATA_FLOW.md) |
| RISK-2026-005 | 2026-07-29 | Auth remote fallback phụ thuộc `SUPABASE_URL` và `SUPABASE_SERVICE_KEY`; JWKS/issuer/audience sai có thể làm request auth thất bại | Auth/security | High | Giữ HS256/JWKS/remote paths có test, validate environment không lộ secret, chạy backend suite trong môi trường đủ dependency | `DETECTED` | [API Flow](../02_ARCHITECTURE/API_FLOW.md) |
| RISK-2026-006 | 2026-07-29 | Native purchase/restore/cancellation và provider webhooks chưa có runtime/device evidence trong phiên sync | Payment/release | High | Chưa tạo Success/UAT; giữ `UNKNOWN` cho đến khi có Development Build/provider test và evidence người dùng | `DETECTED` | [Test Matrix](TEST_MATRIX.md) |

## Evidence boundary

- Các risk trên được ghi từ static code/config/migration và lệnh kiểm tra ngày 2026-07-29.
- Không risk nào được coi là bug đã xác nhận ở production.
- Không tạo Success, UAT hoặc Decision từ các risk này.
