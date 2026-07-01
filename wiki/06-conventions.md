# Quy ước và pattern

## Phong cách code

| Layer | Pattern |
|---|---|
| Backend | Async FastAPI route functions, SQLAlchemy 2.0 `Mapped`/`mapped_column`, Pydantic v2 schemas |
| Mobile | Functional components, Expo Router file routes, Zustand stores, typed API contracts |
| Tests | `pytest` + `pytest-asyncio`, `httpx.AsyncClient` với `ASGITransport` cho API smoke tests |

## Quy ước đặt tên

| Loại | Quy ước |
|---|---|
| Backend files | snake_case theo domain: `food_logs.py`, `ai_scan.py` |
| API prefixes | plural resource khi phù hợp: `/foods`, `/food-logs`, `/subscriptions` |
| DB tables | plural snake_case: `user_profiles`, `food_logs`, `ai_scans` |
| Python models | PascalCase: `FoodLog`, `SubscriptionPlan` |
| TS types | PascalCase trong `mobile/types/api.ts` |
| Mobile routes | Expo Router folders `(auth)`, `(tabs)` |

## Pattern xử lý lỗi

Backend route raise `HTTPException` với `detail` string. Common status:

| Status | Trường hợp |
|---:|---|
| 400 | Stripe webhook signature invalid |
| 401 | JWT invalid/missing subject |
| 403 | UID mismatch, premium required |
| 404 | User/profile/food/log/recipe/scan/subscription không tồn tại |
| 413 | Ảnh AI scan > 10MB |
| 415 | Định dạng ảnh không hỗ trợ |
| 429 | Free AI scan vượt giới hạn ngày |
| 502 | OpenAI/Stripe upstream lỗi |
| 503 | Stripe checkout chưa config |

Mobile dùng `getApiErrorMessage` trong `mobile/lib/api.ts` để lấy `detail` hoặc `message`, sau đó set store error và/hoặc hiển thị `Alert`.

## Pattern logging

Chưa có logging app-level rõ ràng. SQLAlchemy bật `echo=True` khi `ENVIRONMENT=development`. Nếu thêm logging, ưu tiên structured logs ở service boundary: auth sync, AI scan, webhook, payment status.

## Cách thêm model mới

1. Tạo model trong `backend/app/models/<domain>.py` kế thừa `Base`.
2. Import model trong `backend/app/models/__init__.py`.
3. Đảm bảo `backend/alembic/env.py` import module model để metadata có bảng mới.
4. Tạo schema Pydantic trong `backend/app/schemas/` nếu model có API.
5. Chạy `cd backend` rồi `alembic revision --autogenerate -m "add <table>"`.
6. Review migration, rồi chạy `alembic upgrade head`.
7. Cập nhật `wiki/02-database.md` và `wiki/07-changelog.md`.

## Cách thêm API endpoint mới

1. Thêm route vào file domain trong `backend/app/api/v1/` hoặc tạo file mới.
2. Nếu tạo router mới, include trong `backend/app/api/router.py`.
3. Dùng `get_current_user` cho endpoint cần auth; dùng `get_premium_user` nếu cần paywall.
4. Tách logic lặp lại vào `backend/app/services/`.
5. Thêm/điều chỉnh schema trong `backend/app/schemas/`.
6. Cập nhật mobile `mobile/types/api.ts` và store/lib nếu endpoint được mobile dùng.
7. Cập nhật `wiki/03-api.md`, flow liên quan trong `wiki/04-flows.md`, và changelog.

## Cách thêm migration mới

```bash
cd backend
alembic revision --autogenerate -m "short description"
alembic upgrade head
```

Migration cần có downgrade hợp lý. Với enum PostgreSQL, kiểm tra tạo/xóa type để tránh drift giữa model và DB.

## Chạy Expo Web và xử lý web load mãi

Frontend web chạy qua launcher `mobile/scripts/start-web.js`, không gọi trực tiếp `expo start` trong script `package.json`.

| Lệnh | Khi dùng | Ghi chú |
|---|---|---|
| `npm.cmd run web` | Chạy web hằng ngày | Mở `http://localhost:3000`, dùng `--offline`, không clear cache mặc định |
| `npm.cmd run web:clear` | Khi Metro cache lỗi hoặc web load mãi | Thêm `--clear`, lần đầu rebuild có thể mất 1-2 phút |

`Networking has been disabled` là log bình thường khi Expo chạy với `--offline`; nó chỉ tắt Expo cloud/tunnel, không tắt `localhost`.

Nếu browser đứng ở màn load:

1. Kiểm tra terminal có dòng `Web is waiting on http://localhost:3000`.
2. Không mở nhiều terminal frontend cùng lúc trên cùng port `3000`.
3. Nếu port đã chạy sẵn, `start-web.js` chỉ mở lại browser thay vì khởi động Expo lần hai.
4. Chỉ dùng `npm.cmd run web:clear` khi bundle/cache bị kẹt; không dùng `--clear` mặc định vì làm Metro rebuild lâu.
5. Kiểm tra bundle bằng cách mở `http://localhost:3000`; nếu HTML trả `200` nhưng UI vẫn trắng, đợi Metro build JS bundle xong hoặc chạy `web:clear`.

## Quy ước test

| Mục | Hiện trạng |
|---|---|
| Backend tests | `backend/tests/test_auth.py` có health và unauthenticated `/auth/me` smoke tests |
| Empty tests | `test_ai_scan.py`, `test_foods.py` đang trống |
| Pytest config | `backend/pytest.ini` đặt `asyncio_mode=auto`, `testpaths=tests` |
| CI | `.github/workflows/backend-ci.yml` chạy Alembic upgrade, pytest, ruff |
| Mobile checks | `mobile/package.json` có `npm run typecheck`; mobile CI file đang trống |

Khi thêm logic có DB hoặc payment/AI branching, nên thêm test service-level hoặc API-level mock external provider.

## Quy tắc đồng bộ wiki

| Loại thay đổi code | Wiki cần cập nhật |
|---|---|
| New/modified endpoint | `03-api.md` |
| New DB table/column/migration | `02-database.md` |
| Flow logic changed | `04-flows.md` |
| New service/module | `05-modules.md` |
| New env var | `00-overview.md` |
| New convention | `06-conventions.md` |

Sau mọi cập nhật wiki, thêm một dòng vào `07-changelog.md`.
