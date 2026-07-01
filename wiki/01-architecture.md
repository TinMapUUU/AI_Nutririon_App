# Kiến trúc

## Sơ đồ layer

```mermaid
flowchart TD
  Mobile[Expo React Native app] -->|Bearer Supabase access token| API[FastAPI /api/v1]
  Mobile -->|email/password, Google OAuth| Supabase[Supabase Auth]
  API -->|JWT verify via SUPABASE_JWT_SECRET| Supabase
  API --> DB[(PostgreSQL)]
  API --> Redis[(Redis)]
  API --> OpenAI[OpenAI GPT-4o Vision]
  API --> Stripe[Stripe Checkout/Webhook]
  API -.future.-> RevenueCat[RevenueCat mobile IAP]
  API -.future.-> Anthropic[Claude coach]
```

## Service/module lõi và trách nhiệm

| Module | Vai trò |
|---|---|
| `backend/app/main.py` | Khởi tạo FastAPI, CORS, `/health`, mount router `/api/v1` |
| `backend/app/core/config.py` | Load env bằng Pydantic Settings |
| `backend/app/core/database.py` | Async engine/session, transaction commit/rollback theo request |
| `backend/app/core/security.py` | Decode Supabase JWT HS256, audience `authenticated` |
| `backend/app/core/dependencies.py` | Dependency lấy current user và kiểm tra premium |
| `backend/app/api/v1/*.py` | Route FastAPI theo domain: auth, profile, food, log, scan, recipe, subscription |
| `backend/app/services/auth_service.py` | Sync user, tạo profile/subscription free, tính calorie goal khi onboarding |
| `backend/app/services/ai_service.py` | Encode ảnh base64, gọi GPT-4o và chuẩn hóa kết quả dinh dưỡng |
| `backend/app/services/subscription_service.py` | Tạo Stripe checkout, xử lý webhook subscription |
| `mobile/stores/authStore.ts` | Supabase auth, sync backend, onboarding state |
| `mobile/stores/foodStore.ts` | Daily summary, food search/log, AI scan/confirm, recipes |
| `mobile/lib/api.ts` | Axios client, tự inject Bearer token từ Supabase session |

## Mẫu giao tiếp giữa module

| Pattern | Mô tả |
|---|---|
| Mobile -> Backend | Axios dùng `EXPO_PUBLIC_API_URL`; interceptor thêm `Authorization: Bearer <Supabase access_token>` |
| Backend auth | `get_current_user` verify JWT, lấy `sub`, query bảng `users`; nếu user chưa sync trả 404 |
| Backend DB | Route nhận `AsyncSession` từ `get_db`; dependency commit khi success, rollback khi exception |
| AI scan | Route nhận multipart image, encode data URL, gọi OpenAI, lưu `ai_scans.ai_result` JSONB |
| Subscription | Checkout session lưu `metadata.user_id` và `metadata.plan`; webhook update dòng `subscriptions` |
| Mobile route guard | `mobile/app/_layout.tsx` chuyển hướng login/onboarding/tabs dựa vào session và profile |

## Cách sử dụng database

PostgreSQL là source of truth cho user mirror, profile, food catalog, logs, scans, recipes, meal plans và subscriptions. Supabase chỉ là identity provider; user phải được sync qua `POST /api/v1/auth/sync` trước khi gọi endpoint cần `get_current_user`.

SQLAlchemy models nằm trong `backend/app/models/`; Alembic import tất cả model ở `backend/alembic/env.py` để autogenerate metadata. Migration hiện tại là `backend/alembic/versions/001_initial_schema.py`.

Redis được khai báo trong `docker-compose.yml`, nhưng chưa có module backend sử dụng cache/queue.

## Dịch vụ bên ngoài

| Service | Hiện trạng |
|---|---|
| Supabase Auth | Đang dùng trong mobile và backend JWT middleware |
| OpenAI GPT-4o | Đang dùng cho food image scan trong `ai_service.py` |
| Anthropic Claude | Có env/dependency, chưa có service gọi |
| Stripe | Có checkout và webhook backend; profile mobile hiện báo payment chưa bật |
| RevenueCat | Có env/dependency định hướng, chưa có backend/mobile integration thật |
| S3/AWS | Có env dự phòng, chưa có storage service |

## Hạ tầng

| Thành phần | File | Ghi chú |
|---|---|---|
| Docker backend | `backend/Dockerfile` | Python 3.12 slim, install requirements, expose 8000 |
| Compose | `docker-compose.yml` | Postgres 16, Redis 7, backend reload; backend phụ thuộc DB healthy |
| Backend CI | `.github/workflows/backend-ci.yml` | Setup Python 3.12, Postgres service, Alembic upgrade, pytest, ruff |
| Mobile CI | `.github/workflows/mobile-ci.yml` | File tồn tại nhưng đang trống |
