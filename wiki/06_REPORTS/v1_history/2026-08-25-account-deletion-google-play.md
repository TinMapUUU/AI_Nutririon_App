# Báo cáo triển khai xóa tài khoản Mupy cho Google Play

> Superseded for current production status by [Closed Testing audit 2026-08-26](2026-08-26-google-play-closed-testing-audit.md). Nội dung dưới đây được giữ như point-in-time evidence ngày 2026-08-25.

> 2026-08-25 · Record: REVIEW · Scope: web request, authenticated deletion, mobile UX, migration 017, CORS, hosting và retention · Source: current code, local runtime, automated tests và kiểm tra HTTPS public domain

## Kết luận

Code xóa tài khoản và public FastAPI page đã hoàn thành, được kiểm chứng local. Web form chỉ tạo yêu cầu theo email; nó không tự xóa và luôn trả cùng một thông báo. Xóa thật chỉ đi qua `DELETE /api/v1/account`, lấy identity từ live Supabase session/JWT, không nhận `userId` làm quyết định. Migration mới là `017` nối trực tiếp `016`. Production migration, Render deploy và Render environment chưa được thay đổi. HTTPS public hiện hợp lệ và domain trỏ tới Uvicorn, nhưng bản production đang chạy chưa có route nên cả hai URL vẫn trả JSON `404`.

## File đã tạo và sửa

Tạo mới:

- Backend: `app/api/v1/account.py`, `app/models/account_deletion_request.py`, `app/schemas/account.py`, `app/services/account_service.py`, migration `017_account_deletion_requests.py`, `tests/test_account.py`.
- Public hosting: `app/main.py`, `app/static/delete-account.html`, `tests/test_public_pages.py`.
- Wiki: báo cáo hiện tại.

Sửa:

- Backend: `.env.example`, local `.env` (gitignored), `api/router.py`, `api/v1/auth.py`, `core/config.py`, `core/rate_limit.py`, `core/security.py`, `models/__init__.py`, `services/coach_state_service.py`.
- Mobile: `app/settings.tsx`, `lib/api.ts`, `lib/recipe-library-storage.ts`, `stores/authStore.ts`, `stores/foodStore.ts`, locale `en/vi/settings.json`.
- Web/runbook: `docs/legal/index.html`, `docs/legal/delete-account.html` (đồng bộ với bản packaged), `README.md`.
- Wiki owners: Overview, Release Status, Backend, API/Data/Frontend/System/Integration maps, Module/User/Test workflows, Test Matrix, Risks, Reports index và Changelog.

## 1. Phạm vi đã triển khai

- Backend thêm public request queue, authenticated hard-delete service, Supabase Admin deletion, Redis cleanup, rate limit 5 IP-hash request/giờ và generic errors.
- Mobile Settings thêm xác nhận hai bước, loading/disabled state, cảnh báo subscription, xóa cache theo user và chỉ đăng xuất sau server success.
- `docs/legal/delete-account.html` là form thật gọi production endpoint; API base nằm duy nhất trong meta config để đổi domain sau này.
- CORS source/default/local env cho phép `https://nutritionhealth.id.vn`; Render environment vẫn cần cập nhật thủ công.

## 2. API và trust boundary

| API | Auth/input | Hành vi | Privacy/error |
| --- | --- | --- | --- |
| `POST /api/v1/account/delete-request` | Public; body chỉ có `email` hợp lệ; extra field bị `422` | Upsert email chuẩn hóa vào hàng đợi `pending`; không tra cứu bảng `users`; không xóa account | Luôn `202` cùng thông báo cho email đã biết/chưa biết; Redis unavailable fail closed `503`; giới hạn 5/IP-hash/giờ |
| `DELETE /api/v1/account` | Live Supabase Bearer session; identity chỉ từ verified `sub`; body `userId` không được dùng | Dọn Redis, xóa dữ liệu DB theo JWT user, xóa Supabase Auth user, commit DB | `401` auth fail, `503` Redis cleanup fail, generic `502` provider/DB fail; log chỉ có hash user |

`/auth/sync` cũng dùng remote Supabase verification. JWT cũ của user đã bị Supabase xóa không thể tái tạo local `users` row.

## 3. Dữ liệu thực tế khi xóa trong app

PostgreSQL xóa `users` và các FK cascade: profile, weight goals, food logs, recipes, AI scans/base64 image, meal plans, subscriptions, usage logs, quota reservations và device sessions/challenges. `revenuecat_events` có `app_user_id` khớp được xóa riêng. Request queue có cùng email cũng được xóa. Redis xóa conversation/idempotency AI Coach cùng rate-limit keys theo user. Mobile xóa recipe-library SecureStore, food/usage/subscription stores và local Supabase session.

Không xóa/tự hủy:

- `foods` dùng chung được giữ lại với `created_by = NULL` theo FK `SET NULL` để không phá dữ liệu dùng chung;
- giao dịch/hồ sơ ở App Store, Google Play, RevenueCat hoặc nhà cung cấp ngoài chịu lifecycle/luật riêng;
- subscription store không tự hủy, user phải hủy riêng;
- email trong request queue được giữ tới khi vận hành xác minh/xử lý.

## 4. Migration cần chạy

- File: `backend/alembic/versions/017_account_deletion_requests.py`.
- Chain: `016 -> 017 (head)`.
- Tạo `account_deletion_requests`: UUID id, unique normalized email, status, requested/updated timestamps.
- Local PostgreSQL đã pass `016 -> 017`, `017 -> 016`, rồi `016 -> 017`.
- Production **chưa chạy**. Trước deploy cần backup, xác nhận current là `016`, rồi chạy `alembic upgrade 017` trong Render/release environment. Không downgrade production nếu hàng đợi đã có dữ liệu mà chưa backup.

## 5. Cấu hình production cần làm thủ công

Không có biến môi trường mới. Feature dùng các biến đã có: `DATABASE_URL`, `REDIS_URL`, `SUPABASE_URL`, `SUPABASE_SERVICE_KEY` và `CORS_ORIGINS`.

1. Render: thêm `https://nutritionhealth.id.vn` vào `CORS_ORIGINS`, giữ các origin hiện có, rồi redeploy.
2. Chạy migration 017 theo bước đã xác nhận riêng; task này không tự chạy production.
3. Deploy backend code; xác minh OPTIONS/POST từ đúng origin và không dùng email thật trong smoke test.
4. Không cần Apache/static host riêng: backend image chứa `app/static/delete-account.html` và FastAPI phục vụ trực tiếp. API base hiện là `https://ai-nutrition-app.onrender.com/api/v1`; khi có custom API domain, chỉ đổi meta `mupy-api-base-url` sang `https://api.nutritionhealth.id.vn/api/v1` ở cả file nguồn và bản packaged.

## 6. Kiểm tra hosting `nutritionhealth.id.vn`

Kiểm tra lại ngày 2026-08-25 cho thấy TLS được curl xác thực bình thường và response có `x-render-origin-server: uvicorn`. Cả `/delete-account` và `/delete-account.html` đều trả `404`, `Content-Type: application/json`; không còn dấu hiệu Apache redirect hoặc redirect loop.

Domain hiện trỏ trực tiếp vào FastAPI trên Render, nên không cần mapping `delete-account.html` hay rewrite ở host khác. Patch mới phục vụ cả extensionless và `.html` trực tiếp; local Uvicorn trả `200 text/html` cho `GET/HEAD` ở cả hai path. Production vẫn `404` vì patch chưa được deploy. Sau deploy phải chạy lại `curl -I` và `curl -L`; chỉ ghi nhận Google Play URL hoạt động khi response thật là `200 text/html` và form POST được xác minh.

## 7. Retention và Privacy Policy

Implementation hiện xóa dữ liệu local ngay khi authenticated flow thành công; request queue không có worker/scheduler hoặc TTL; external provider records và shared anonymized foods có thể còn. Privacy Policy lại nói dữ liệu không giữ quá một tháng sau termination. Đây là mismatch có thật; code không thực thi cam kết 30 ngày.

Đề xuất nhất quán theo một trong hai quyết định được owner/legal duyệt:

1. Giữ cam kết policy: thêm trạng thái/processed timestamp, worker xóa queue và dữ liệu đủ điều kiện trong 30 ngày, reconciliation job cho partial failure, audit không chứa PII và test deadline; hoặc
2. Sửa policy trước release để mô tả xóa local ngay, thời gian xử lý request queue, shared anonymized data, backup/provider/legal retention và subscription cancellation đúng thực tế.

Không được công bố phương án 1 là đã có cho tới khi worker, monitoring và runtime evidence tồn tại.

## 8. Evidence đã chạy

| Check | Kết quả | Boundary |
| --- | --- | --- |
| Backend full suite + Redis 7 cô lập | `129 passed` | Local Python; production/provider deletion không gọi |
| Public page + account focused | `12 passed` | ASGI/unit; kiểm tra đồng bộ HTML và GET/HEAD hai path |
| Mobile TypeScript | PASS | Static |
| Mobile Node | `22 passed` | Pure logic |
| i18n/theme | PASS | Contract/static |
| Migration up/down/up | PASS, current local `017` | Local DB only |
| Local public HTTP | Hai path `GET/HEAD 200`, `text/html; charset=utf-8` | Local Uvicorn |
| Docker build patch hiện tại | Chưa hoàn tất; dừng khi tải dependency ML lớn | Không dùng làm deployment evidence |
| Production URL | HTTPS hợp lệ; hai path JSON `404` từ Uvicorn | Updated backend chưa deploy |

## 9. Residual risks và release gate

- Supabase deletion và PostgreSQL commit không có distributed transaction; nếu provider đã xóa nhưng DB commit hiếm khi thất bại, cần operator reconciliation bằng hashed user evidence.
- Request queue chưa có admin workflow, notification SLA hoặc retention cleanup.
- Client IP semantics của limiter phía sau Render proxy chưa được production-verified; smoke test phải xác nhận không gom mọi visitor vào cùng một proxy identity.
- Render production migration/CORS/deploy, public HTML route và authenticated device deletion chưa được kiểm chứng.
- Privacy Policy vẫn trỏ tới data-request URL cũ và có cam kết retention chưa được code thực thi.

Verdict: `PENDING_USER_TEST`; riêng Google Play deletion URL là `BLOCKED` cho tới khi production deploy, migration 017, Render CORS, public HTML response và form POST đều được xác minh.

URL chính xác dự kiến dán vào Google Play Console → Data safety → Account deletion là:

`https://nutritionhealth.id.vn/delete-account`

Không dán URL này ở trạng thái hiện tại; chỉ dùng sau khi checklist hosting/production phía trên pass.

## Liên kết owner

- [Backend](../../02_ARCHITECTURE/BACKEND.md#account-deletion--2026-08-25)
- [API flow](../../02_ARCHITECTURE/API_FLOW.md#account-deletion-api--2026-08-25)
- [Data flow](../../02_ARCHITECTURE/DATA_FLOW.md#account-deletion-data--2026-08-25)
- [Frontend](../../02_ARCHITECTURE/FRONTEND.md#account-deletion-ui--2026-08-25)
- [User flow](../../03_WORKFLOWS/USER_FLOWS.md#xóa-tài-khoản--2026-08-25)
- [Test matrix](../../04_QUALITY/TEST_MATRIX.md#account-deletion-evidence--2026-08-25)
- [Risks](../../04_QUALITY/RISKS.md#account-deletion-risks--2026-08-25)
