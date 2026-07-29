# Quy ước và pattern

## Code style

| Layer | Pattern |
|---|---|
| Backend | Async FastAPI, SQLAlchemy 2.0 `Mapped`, Pydantic v2 schemas |
| Mobile | Functional components, Expo Router, Zustand, typed API contracts |
| UI | Web dashboard ưu tiên panel rõ ràng, không nhồi card lồng card |
| Tests | Backend `pytest`; mobile `npm.cmd run typecheck` |

## Auth/security

- Không dán secret vào code.
- Frontend chỉ dùng Supabase anon/public hoặc publishable key.
- Backend dùng `SUPABASE_SERVICE_KEY` để verify token qua Supabase Auth endpoint.
- Không dùng `service_role` ở frontend.
- Nếu Supabase báo `Invalid API key`, kiểm tra cặp `EXPO_PUBLIC_SUPABASE_URL` và `EXPO_PUBLIC_SUPABASE_ANON_KEY`.
- Nếu request backend trả 401, kiểm tra `SUPABASE_URL`, `SUPABASE_SERVICE_KEY` và token browser.

## Database local

Docker PostgreSQL:

| Field | Giá trị |
|---|---|
| Host | `localhost` |
| Port | `5433` |
| Database | `ai_nutrition` |
| User | `postgres` |

Nếu pgAdmin hiện schema cũ hoặc timestamp không timezone, kiểm tra lại connection port/database và refresh tab.

## Chạy local

Backend:

```powershell
cd "D:\Work\Do An\ai-nutrition-app"
docker compose up -d db redis backend
```

Frontend:

```powershell
cd "D:\Work\Do An\ai-nutrition-app\mobile"
npm.cmd run web
```

Clear Metro cache khi web load mãi:

```powershell
npm.cmd run web:clear
```

`Networking has been disabled` là log bình thường do Expo chạy `--offline`; nó không tắt `localhost`.

## Thêm/sửa model và migration

1. Sửa model trong `backend/app/models`.
2. Import model trong `backend/app/models/__init__.py`.
3. Tạo migration:

```powershell
cd backend
alembic revision --autogenerate -m "describe change"
alembic upgrade head
alembic check
```

4. Cập nhật `wiki/02-database.md` và `wiki/07-changelog.md`.

Với PostgreSQL enum, luôn kiểm tra tên enum DB có khớp model không.

## Thêm/sửa API

1. Route nằm trong `backend/app/api/v1`.
2. Router mới phải include trong `backend/app/api/router.py`.
3. Endpoint cần user dùng `get_current_user`.
4. Logic dùng lại đưa vào `backend/app/services`.
5. Cập nhật schema trong `backend/app/schemas`.
6. Nếu frontend dùng endpoint, cập nhật `mobile/types/api.ts` và store.
7. Cập nhật `wiki/03-api.md`, `wiki/04-flows.md`, `wiki/07-changelog.md`.

## UI/UX frontend

- Web demo hiện ưu tiên layout dashboard panel.
- Home nên hiển thị cùng lúc calories, macro, meals, recommendation, AI coach, weight progress.
- Profile là nơi chỉnh thông tin/mục tiêu; Settings là nơi account/app/logout.
- Text hiển thị hiện dùng tiếng Việt không dấu để giữ style ASCII trong code hiện tại.
- Khi thêm màn mới trong `(tabs)` nhưng không muốn hiện bottom tab, khai báo `Tabs.Screen` với `href: null`.

## Test/check

| Lệnh | Mục đích |
|---|---|
| `npm.cmd run typecheck` trong `mobile` | Kiểm tra TypeScript |
| `docker compose run --rm backend pytest` | Test backend |
| `docker compose run --rm backend alembic upgrade head` | Chạy migration |
| `docker compose run --rm backend alembic check` | Kiểm tra model/migration drift |

## Quy tắc đồng bộ wiki

| Thay đổi | Wiki cần cập nhật |
|---|---|
| New/modified endpoint | `03-api.md` |
| New DB table/column/migration | `02-database.md` |
| Flow logic changed | `04-flows.md` |
| New service/module/screen | `05-modules.md` |
| New env var/run command/convention | `00-overview.md`, `06-conventions.md` |

Sau mỗi lần cập nhật wiki, thêm một dòng vào `07-changelog.md`.
