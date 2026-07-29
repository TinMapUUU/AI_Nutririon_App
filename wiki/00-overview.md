# Tổng quan dự án

## Tên dự án

AI Nutrition App

## Mục đích

Ứng dụng theo dõi dinh dưỡng có đăng nhập Supabase, onboarding mục tiêu cá nhân, dashboard calorie/macro, nhật ký bữa ăn, scan món ăn bằng AI, recipe, profile, subscription và định hướng AI coach.

Hiện trạng 2026-07-23:

- Đăng ký/đăng nhập Supabase hoạt động.
- User mới được sync vào PostgreSQL qua backend.
- Docker PostgreSQL dùng database `ai_nutrition`.
- Web demo chạy ở `http://localhost:3000`.
- Home đã là dashboard panel cho web.
- Profile chỉnh sửa được mục tiêu cá nhân.
- Settings đã tách thành trang riêng.
- Native paywall dùng RevenueCat Test Store trong Development Build; Expo Go chỉ cho xem/chọn gói.

## Tech stack

| Layer | Công nghệ |
|---|---|
| Backend | FastAPI, Python 3.12, SQLAlchemy 2.0 async, Alembic, Pydantic v2, asyncpg |
| Database/cache | PostgreSQL 16, Redis 7 |
| Auth | Supabase Auth; backend verify access token qua Supabase Auth endpoint bằng `SUPABASE_SERVICE_KEY` |
| Frontend | Expo SDK 54, React Native 0.81, React Native Web, TypeScript, Expo Router 6, Zustand, Axios |
| UI | `lucide-react-native`, custom `Button`, `Card`, `Input`, `MacroRing` |
| AI | OpenAI GPT-4o Vision cho scan; local `.pth` định hướng giai đoạn sau |
| Payments | RevenueCat native IAP + Test Store, web checkout link riêng; Stripe backend cũ vẫn còn |
| Infra | Docker, Docker Compose, GitHub Actions backend CI |

## Cấu trúc thư mục cấp cao

```text
ai-nutrition-app/
|-- .github/workflows/       Backend CI
|-- backend/
|   |-- alembic/             Migration 001, 002, 003
|   |-- app/
|   |   |-- api/v1/          FastAPI routes
|   |   |-- core/            Config, DB, auth dependencies
|   |   |-- models/          SQLAlchemy models
|   |   |-- schemas/         Pydantic schemas
|   |   `-- services/        Auth, AI, subscription services
|   `-- tests/               Pytest smoke tests
|-- mobile/
|   |-- app/                 Expo Router screens
|   |-- components/          UI và food components
|   |-- lib/                 Axios, Supabase, storage
|   |-- stores/              Zustand stores
|   |-- types/               API TypeScript contracts
|   `-- scripts/start-web.js Expo web launcher port 3000
|-- wiki/                    Bộ wiki này
`-- docker-compose.yml       PostgreSQL, Redis, backend
```

## Cách chạy local

### Backend bằng Docker

```powershell
cd "D:\Work\Do An\ai-nutrition-app"
docker compose up -d db redis backend
```

Endpoint kiểm tra:

| URL | Mục đích |
|---|---|
| `http://localhost:8000/health` | Health check |
| `http://localhost:8000/docs` | Swagger UI khi `ENVIRONMENT=development` |

### Database Docker trong pgAdmin

| Field | Giá trị |
|---|---|
| Host | `localhost` |
| Port | `5433` |
| Database | `ai_nutrition` |
| Username | `postgres` |
| Password | `password` |

Lưu ý: nếu chạy backend local bằng terminal thì `backend/.env DATABASE_URL` nên trỏ về `localhost:5433/ai_nutrition`. Docker backend override bằng `db:5432/ai_nutrition`.

### Frontend web

```powershell
cd "D:\Work\Do An\ai-nutrition-app\mobile"
npm.cmd run web
```

Khi Metro cache lỗi hoặc web load mãi:

```powershell
npm.cmd run web:clear
```

Web demo: `http://localhost:3000`

## Biến môi trường quan trọng

Backend:

| Biến | Bắt buộc | Mục đích |
|---|---:|---|
| `DATABASE_URL` | Có | SQLAlchemy async URL đến PostgreSQL |
| `SUPABASE_URL` | Có | Supabase project URL |
| `SUPABASE_SERVICE_KEY` | Có | Backend gọi Supabase Auth `/auth/v1/user` để verify token |
| `SUPABASE_JWT_SECRET` | Không còn là đường verify chính | Giữ trong config nhưng auth hiện dùng service key |
| `OPENAI_API_KEY` | Có cho AI scan | Gọi GPT-4o Vision |
| `ANTHROPIC_API_KEY` | Chưa dùng | Dự phòng AI coach |
| `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET` | Có nếu bật Stripe | Checkout/webhook |
| `REVENUECAT_API_KEY` | Có cho payment sync | Backend đọc RevenueCat subscriber khi gọi `/payments/sync` |
| `REVENUECAT_WEBHOOK_SECRET` | Có nếu bật webhook | Xác thực `POST /payments/revenuecat/webhook` |
| `CORS_ORIGINS` | Có cho web local | Nên gồm `http://localhost:3000` |
| `AI_SCAN_FREE_LIMIT_ENABLED` | Không | `false` để tắt quota scan free trong demo/dev; `true` để bật chặn theo ngày |
| `AI_SCAN_DAILY_FREE_LIMIT` | Không | Quota free scan mặc định |
| `S3_*`, `AWS_*` | Chưa dùng | Dự phòng storage |

Frontend:

| Biến | Mục đích |
|---|---|
| `EXPO_PUBLIC_API_URL` | Base URL API, ví dụ `http://localhost:8000/api/v1` |
| `EXPO_PUBLIC_SUPABASE_URL` | Supabase project URL |
| `EXPO_PUBLIC_SUPABASE_ANON_KEY` | Supabase anon/public hoặc publishable key |
| `EXPO_PUBLIC_APP_SCHEME` | Deep link scheme |
| `EXPO_PUBLIC_REVENUECAT_TEST_API_KEY` | RevenueCat Test Store key dùng trong `__DEV__`/Development Build |
| `EXPO_PUBLIC_REVENUECAT_IOS_API_KEY`, `EXPO_PUBLIC_REVENUECAT_ANDROID_API_KEY` | Production SDK key; chưa bắt buộc trong phase Test Store |
| `EXPO_PUBLIC_REVENUECAT_ENTITLEMENT_ID` | Entitlement ID, mặc định `premium` |
| `EXPO_PUBLIC_REVENUECAT_PLUS_URL`, `EXPO_PUBLIC_REVENUECAT_PRO_URL`, `EXPO_PUBLIC_REVENUECAT_LIFETIME_URL` | Web checkout hiện có theo product |
| `EXPO_PUBLIC_TERMS_OF_USE_URL`, `EXPO_PUBLIC_PRIVACY_POLICY_URL` | Link pháp lý mở từ footer paywall; nếu trống UI báo chưa cấu hình |
