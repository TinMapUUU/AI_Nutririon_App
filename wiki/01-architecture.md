> 2026-07-29 · Status: TRIAGED · Scope: legacy wiki page · Source: current repository review

# Kiáº¿n trÃºc

## SÆ¡ Ä‘á»“ layer

```mermaid
flowchart TD
  Client[Expo Mobile / React Native Web] -->|Axios + Bearer token| API[FastAPI localhost:8000 /api/v1]
  Client -->|email/password, OAuth| Supabase[Supabase Auth]
  Client -->|Native SDK purchase/restore| RevenueCat[RevenueCat]
  API -->|GET /auth/v1/user + service key| Supabase
  API -->|Subscriber sync / webhook| RevenueCat
  API --> DB[(PostgreSQL 16 ai_nutrition)]
  API --> Redis[(Redis 7)]
  API --> OpenAI[OpenAI GPT-4o Vision]
  API --> Stripe[Stripe Checkout/Webhook]
  API -.future.-> PTH[Local .pth food classifier]
```

## TrÃ¡ch nhiá»‡m chÃ­nh

| Lá»›p | TrÃ¡ch nhiá»‡m |
|---|---|
| Mobile/Web | Auth UI, route guard, dashboard, diary, scan, recipes, profile, settings |
| Zustand stores | Giá»¯ auth/session/backend user, daily summary, food logs, scan, recipes vÃ  RevenueCat entitlement |
| API client | Inject Bearer token tá»« Supabase session vÃ o request backend |
| FastAPI | Verify token, sync user, xá»­ lÃ½ nghiá»‡p vá»¥, tráº£ JSON API |
| PostgreSQL | Source of truth cho user mirror, profile, subscription, food, logs, scan, recipes |
| Supabase | Identity provider; khÃ´ng thay tháº¿ DB nghiá»‡p vá»¥ local |
| OpenAI | Nháº­n diá»‡n mÃ³n Äƒn tá»« áº£nh á»Ÿ luá»“ng AI scan |

## Máº«u giao tiáº¿p

| Pattern | MÃ´ táº£ |
|---|---|
| Auth | Frontend Ä‘Äƒng nháº­p Supabase, sau Ä‘Ã³ gá»i `POST /auth/sync` Ä‘á»ƒ mirror user vÃ o PostgreSQL |
| API auth | Backend nháº­n Bearer token, gá»i Supabase Auth endpoint Ä‘á»ƒ láº¥y user id tháº­t |
| DB transaction | `get_db` commit khi request thÃ nh cÃ´ng, rollback khi exception |
| Dashboard | Home gá»i `GET /food-logs/daily`, káº¿t há»£p `backendUser.profile` Ä‘á»ƒ hiá»ƒn thá»‹ má»¥c tiÃªu |
| Profile update | Profile gá»i láº¡i `POST /auth/onboarding` Ä‘á»ƒ cáº­p nháº­t má»¥c tiÃªu vÃ  tÃ­nh láº¡i calorie/macro |
| Settings | Trang áº©n trong tab route, vÃ o tá»« Profile, khÃ´ng hiá»‡n á»Ÿ bottom tab |
| Native payment | `/paywall` chá»n package tá»« Current Offering; Development Build purchase/restore qua RevenueCat, sau Ä‘Ã³ sync backend |
| Web payment | Giá»¯ `PaywallModal` vÃ  RevenueCat web checkout URL; khÃ´ng dÃ¹ng native SDK |

## Module lÃµi

| Module | Vai trÃ² |
|---|---|
| `backend/app/main.py` | Táº¡o FastAPI app, CORS, `/health`, mount `/api/v1` |
| `backend/app/core/security.py` | Verify Supabase token báº±ng `SUPABASE_SERVICE_KEY` |
| `backend/app/services/auth_service.py` | Sync user, táº¡o profile/subscription, onboarding/profile update |
| `backend/app/api/v1/food_logs.py` | Táº¡o/xÃ³a log vÃ  tráº£ daily summary |
| `backend/app/api/v1/ai_scan.py` | AI scan quota, upload, confirm scan |
| `mobile/stores/authStore.ts` | Supabase auth, backend sync, onboarding state |
| `mobile/stores/foodStore.ts` | Daily summary, food search/log, scan, recipes |
| `mobile/stores/subscriptionStore.ts` | RevenueCat initialization, offering, purchase/restore, entitlement vÃ  backend sync |
| `mobile/services/revenueCatService.ts` | Native SDK adapter, Expo Go detection, Current Offering vÃ  package helpers |
| `mobile/app/paywall.tsx` | Single paywall vá»›i ba package selector, shared detail pane vÃ  shared CTA |
| `mobile/app/(tabs)/index.tsx` | Web dashboard Home |
| `mobile/app/(tabs)/profile.tsx` | Profile editable form vÃ  subscription panel |
| `mobile/app/(tabs)/settings.tsx` | Settings/account/logout |

## Dá»‹ch vá»¥ bÃªn ngoÃ i

| Service | Hiá»‡n tráº¡ng |
|---|---|
| Supabase Auth | Äang dÃ¹ng tháº­t cho register/login vÃ  token verification |
| OpenAI GPT-4o | Backend Ä‘Ã£ cÃ³ service scan áº£nh |
| Anthropic | CÃ³ env, chÆ°a cÃ³ service dÃ¹ng trá»±c tiáº¿p |
| Stripe | CÃ³ checkout/webhook backend; chÆ°a phÃ¹ há»£p merchant Viá»‡t Nam náº¿u khÃ´ng cÃ³ tÃ i khoáº£n há»— trá»£ |
| RevenueCat | Native SDK Ä‘Ã£ tÃ­ch há»£p; Development Build dÃ¹ng Test Store, Expo Go preview-only, backend cÃ³ entitlement sync/webhook |
| S3/R2 | CÃ³ env dá»± phÃ²ng, chÆ°a cÃ³ storage service |

## Háº¡ táº§ng local

| ThÃ nh pháº§n | File | Ghi chÃº |
|---|---|---|
| Docker Compose | `docker-compose.yml` | DB host port `5433`, backend `8000`, Redis `6379` |
| Backend image | `backend/Dockerfile` | Python 3.12 |
| Frontend launcher | `mobile/scripts/start-web.js` | Cháº¡y Expo web port `3000`, offline mode |
| Backend CI | `.github/workflows/backend-ci.yml` | Alembic, pytest, ruff |

