# Tổng quan dự án

## Tên dự án

AI Nutrition App

## Mục đích / Vấn đề giải quyết

Ứng dụng dinh dưỡng subscription-based: người dùng đăng nhập bằng Supabase, onboarding mục tiêu cá nhân, scan ảnh bữa ăn bằng AI, ghi nhật ký món ăn, xem daily macro/calorie summary và nâng cấp premium để mở giới hạn scan.

## Tech stack phát hiện từ code

| Layer | Công nghệ |
|---|---|
| Backend | FastAPI, Python 3.12, SQLAlchemy 2.0 async, Alembic, Pydantic v2, asyncpg |
| Database/cache | PostgreSQL 16, Redis 7 |
| Auth | Supabase Auth JWT, `python-jose` |
| Mobile | Expo SDK 51, React Native 0.74, TypeScript, Expo Router, Zustand, Axios |
| AI | OpenAI GPT-4o Vision trong `backend/app/services/ai_service.py`; Anthropic key mới ở config, chưa có service dùng trực tiếp |
| Payments | Stripe checkout/webhook ở backend; RevenueCat env/config dự phòng cho mobile IAP, chưa có endpoint xử lý |
| Infra | Docker, Docker Compose, GitHub Actions backend CI |

## Cấu trúc thư mục cấp cao

```text
ai-nutrition-app/
|-- .github/
|   `-- workflows/          Backend CI; mobile CI hiện là file trống
|-- backend/
|   |-- alembic/            Alembic env và migration schema ban đầu
|   |-- app/                FastAPI app: api, core, models, schemas, services
|   `-- tests/              Pytest async, hiện có health/auth smoke tests
|-- mobile/
|   |-- app/                Expo Router screens: auth, tabs, root guard
|   |-- components/         UI và food components
|   |-- lib/                Axios client, Supabase client, secure storage
|   |-- stores/             Zustand auth/food stores
|   `-- types/              TypeScript API contracts
|-- wiki/                   Bộ wiki này
|-- docker-compose.yml      Postgres, Redis, backend
`-- README.md              Setup ngắn và danh sách endpoint
```

## Cách chạy local

Backend theo `README.md` và `docker-compose.yml`:

```bash
cp backend/.env.example backend/.env
docker compose up db redis -d
cd backend
pip install -r requirements.txt
alembic upgrade head
uvicorn app.main:app --reload
```

Endpoint kiểm tra:

| URL | Mục đích |
|---|---|
| `http://localhost:8000/health` | Health check |
| `http://localhost:8000/docs` | Swagger UI trong môi trường development |

Mobile theo `mobile/package.json`:

```bash
cd mobile
npm install
npm run start
```

## Biến môi trường quan trọng

Backend từ `backend/.env.example` và `backend/app/core/config.py`:

| Biến | Bắt buộc | Mục đích |
|---|---:|---|
| `DATABASE_URL` | Có | SQLAlchemy async URL đến PostgreSQL |
| `SUPABASE_URL` | Có | Supabase project URL |
| `SUPABASE_SERVICE_KEY` | Có khi dùng admin/server-side Supabase | Có trong config nhưng hiện chưa được gọi |
| `SUPABASE_JWT_SECRET` | Có | Verify JWT Supabase trong `core/security.py` |
| `OPENAI_API_KEY` | Có cho AI scan | Gọi GPT-4o trong `ai_service.py` |
| `ANTHROPIC_API_KEY` | Không | Dự phòng Claude coach, chưa có implementation |
| `STRIPE_SECRET_KEY` | Có cho checkout/webhook | Tạo Stripe checkout và verify webhook |
| `STRIPE_WEBHOOK_SECRET` | Có cho webhook | Verify Stripe signature |
| `STRIPE_PREMIUM_PRICE_ID` | Có cho premium checkout | Price ID plan premium |
| `STRIPE_FAMILY_PRICE_ID` | Có cho family checkout | Price ID plan family |
| `REVENUECAT_API_KEY` | Không | Dự phòng mobile IAP |
| `ENVIRONMENT` | Không | `development` bật `/docs` và SQL echo |
| `CORS_ORIGINS` | Không | Danh sách origin phân tách bằng dấu phẩy |
| `AI_SCAN_DAILY_FREE_LIMIT` | Không | Mặc định 5 scan/ngày |
| `S3_BUCKET`, `S3_REGION`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` | Không | Storage dự phòng, chưa có module dùng |

Mobile từ `mobile/.env.example`:

| Biến | Mục đích |
|---|---|
| `EXPO_PUBLIC_API_URL` | Base URL API, mặc định `http://localhost:8000/api/v1` |
| `EXPO_PUBLIC_SUPABASE_URL` | Supabase URL cho mobile client |
| `EXPO_PUBLIC_SUPABASE_ANON_KEY` | Supabase anon key |
| `EXPO_PUBLIC_APP_SCHEME` | Deep link scheme, mặc định `ainutrition` |
