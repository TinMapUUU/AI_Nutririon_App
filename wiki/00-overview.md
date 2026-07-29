> 2026-07-29 · Status: TRIAGED · Scope: legacy wiki page · Source: current repository review

# Tá»•ng quan dá»± Ã¡n

## TÃªn dá»± Ã¡n

AI Nutrition App

## Má»¥c Ä‘Ã­ch

á»¨ng dá»¥ng theo dÃµi dinh dÆ°á»¡ng cÃ³ Ä‘Äƒng nháº­p Supabase, onboarding má»¥c tiÃªu cÃ¡ nhÃ¢n, dashboard calorie/macro, nháº­t kÃ½ bá»¯a Äƒn, scan mÃ³n Äƒn báº±ng AI, recipe, profile, subscription vÃ  Ä‘á»‹nh hÆ°á»›ng AI coach.

Hiá»‡n tráº¡ng 2026-07-23:

- ÄÄƒng kÃ½/Ä‘Äƒng nháº­p Supabase hoáº¡t Ä‘á»™ng.
- User má»›i Ä‘Æ°á»£c sync vÃ o PostgreSQL qua backend.
- Docker PostgreSQL dÃ¹ng database `ai_nutrition`.
- Web demo cháº¡y á»Ÿ `http://localhost:3000`.
- Home Ä‘Ã£ lÃ  dashboard panel cho web.
- Profile chá»‰nh sá»­a Ä‘Æ°á»£c má»¥c tiÃªu cÃ¡ nhÃ¢n.
- Settings Ä‘Ã£ tÃ¡ch thÃ nh trang riÃªng.
- Native paywall dÃ¹ng RevenueCat Test Store trong Development Build; Expo Go chá»‰ cho xem/chá»n gÃ³i.

## Tech stack

| Layer | CÃ´ng nghá»‡ |
|---|---|
| Backend | FastAPI, Python 3.12, SQLAlchemy 2.0 async, Alembic, Pydantic v2, asyncpg |
| Database/cache | PostgreSQL 16, Redis 7 |
| Auth | Supabase Auth; backend verify access token qua Supabase Auth endpoint báº±ng `SUPABASE_SERVICE_KEY` |
| Frontend | Expo SDK 54, React Native 0.81, React Native Web, TypeScript, Expo Router 6, Zustand, Axios |
| UI | `lucide-react-native`, custom `Button`, `Card`, `Input`, `MacroRing` |
| AI | OpenAI GPT-4o Vision cho scan; local `.pth` Ä‘á»‹nh hÆ°á»›ng giai Ä‘oáº¡n sau |
| Payments | RevenueCat native IAP + Test Store, web checkout link riÃªng; Stripe backend cÅ© váº«n cÃ²n |
| Infra | Docker, Docker Compose, GitHub Actions backend CI |

## Cáº¥u trÃºc thÆ° má»¥c cáº¥p cao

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
|   |-- components/          UI vÃ  food components
|   |-- lib/                 Axios, Supabase, storage
|   |-- stores/              Zustand stores
|   |-- types/               API TypeScript contracts
|   `-- scripts/start-web.js Expo web launcher port 3000
|-- wiki/                    Bá»™ wiki nÃ y
`-- docker-compose.yml       PostgreSQL, Redis, backend
```

## CÃ¡ch cháº¡y local

### Backend báº±ng Docker

```powershell
cd "D:\Work\Do An\ai-nutrition-app"
docker compose up -d db redis backend
```

Endpoint kiá»ƒm tra:

| URL | Má»¥c Ä‘Ã­ch |
|---|---|
| `http://localhost:8000/health` | Health check |
| `http://localhost:8000/docs` | Swagger UI khi `ENVIRONMENT=development` |

### Database Docker trong pgAdmin

| Field | GiÃ¡ trá»‹ |
|---|---|
| Host | `localhost` |
| Port | `5433` |
| Database | `ai_nutrition` |
| Username | `postgres` |
| Password | `password` |

LÆ°u Ã½: náº¿u cháº¡y backend local báº±ng terminal thÃ¬ `backend/.env DATABASE_URL` nÃªn trá» vá» `localhost:5433/ai_nutrition`. Docker backend override báº±ng `db:5432/ai_nutrition`.

### Frontend web

```powershell
cd "D:\Work\Do An\ai-nutrition-app\mobile"
npm.cmd run web
```

Khi Metro cache lá»—i hoáº·c web load mÃ£i:

```powershell
npm.cmd run web:clear
```

Web demo: `http://localhost:3000`

## Biáº¿n mÃ´i trÆ°á»ng quan trá»ng

Backend:

| Biáº¿n | Báº¯t buá»™c | Má»¥c Ä‘Ã­ch |
|---|---:|---|
| `DATABASE_URL` | CÃ³ | SQLAlchemy async URL Ä‘áº¿n PostgreSQL |
| `SUPABASE_URL` | CÃ³ | Supabase project URL |
| `SUPABASE_SERVICE_KEY` | CÃ³ | Backend gá»i Supabase Auth `/auth/v1/user` Ä‘á»ƒ verify token |
| `SUPABASE_JWT_SECRET` | KhÃ´ng cÃ²n lÃ  Ä‘Æ°á»ng verify chÃ­nh | Giá»¯ trong config nhÆ°ng auth hiá»‡n dÃ¹ng service key |
| `OPENAI_API_KEY` | CÃ³ cho AI scan | Gá»i GPT-4o Vision |
| `ANTHROPIC_API_KEY` | ChÆ°a dÃ¹ng | Dá»± phÃ²ng AI coach |
| `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET` | CÃ³ náº¿u báº­t Stripe | Checkout/webhook |
| `REVENUECAT_API_KEY` | CÃ³ cho payment sync | Backend Ä‘á»c RevenueCat subscriber khi gá»i `/payments/sync` |
| `REVENUECAT_WEBHOOK_SECRET` | CÃ³ náº¿u báº­t webhook | XÃ¡c thá»±c `POST /payments/revenuecat/webhook` |
| `CORS_ORIGINS` | CÃ³ cho web local | NÃªn gá»“m `http://localhost:3000` |
| `AI_SCAN_FREE_LIMIT_ENABLED` | KhÃ´ng | `false` Ä‘á»ƒ táº¯t quota scan free trong demo/dev; `true` Ä‘á»ƒ báº­t cháº·n theo ngÃ y |
| `AI_SCAN_DAILY_FREE_LIMIT` | KhÃ´ng | Quota free scan máº·c Ä‘á»‹nh |
| `S3_*`, `AWS_*` | ChÆ°a dÃ¹ng | Dá»± phÃ²ng storage |

Frontend:

| Biáº¿n | Má»¥c Ä‘Ã­ch |
|---|---|
| `EXPO_PUBLIC_API_URL` | Base URL API, vÃ­ dá»¥ `http://localhost:8000/api/v1` |
| `EXPO_PUBLIC_SUPABASE_URL` | Supabase project URL |
| `EXPO_PUBLIC_SUPABASE_ANON_KEY` | Supabase anon/public hoáº·c publishable key |
| `EXPO_PUBLIC_APP_SCHEME` | Deep link scheme |
| `EXPO_PUBLIC_REVENUECAT_TEST_API_KEY` | RevenueCat Test Store key dÃ¹ng trong `__DEV__`/Development Build |
| `EXPO_PUBLIC_REVENUECAT_IOS_API_KEY`, `EXPO_PUBLIC_REVENUECAT_ANDROID_API_KEY` | Production SDK key; chÆ°a báº¯t buá»™c trong phase Test Store |
| `EXPO_PUBLIC_REVENUECAT_ENTITLEMENT_ID` | Entitlement ID, máº·c Ä‘á»‹nh `premium` |
| `EXPO_PUBLIC_REVENUECAT_PLUS_URL`, `EXPO_PUBLIC_REVENUECAT_PRO_URL`, `EXPO_PUBLIC_REVENUECAT_LIFETIME_URL` | Web checkout hiá»‡n cÃ³ theo product |
| `EXPO_PUBLIC_TERMS_OF_USE_URL`, `EXPO_PUBLIC_PRIVACY_POLICY_URL` | Link phÃ¡p lÃ½ má»Ÿ tá»« footer paywall; náº¿u trá»‘ng UI bÃ¡o chÆ°a cáº¥u hÃ¬nh |

