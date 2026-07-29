> 2026-07-29 · Status: TRIAGED · Scope: legacy wiki page · Source: current repository review

# Quy Æ°á»›c vÃ  pattern

## Code style

| Layer | Pattern |
|---|---|
| Backend | Async FastAPI, SQLAlchemy 2.0 `Mapped`, Pydantic v2 schemas |
| Mobile | Functional components, Expo Router, Zustand, typed API contracts |
| UI | Web dashboard Æ°u tiÃªn panel rÃµ rÃ ng, khÃ´ng nhá»“i card lá»“ng card |
| Tests | Backend `pytest`; mobile `npm.cmd run typecheck` |

## Auth/security

- KhÃ´ng dÃ¡n secret vÃ o code.
- Frontend chá»‰ dÃ¹ng Supabase anon/public hoáº·c publishable key.
- Backend dÃ¹ng `SUPABASE_SERVICE_KEY` Ä‘á»ƒ verify token qua Supabase Auth endpoint.
- KhÃ´ng dÃ¹ng `service_role` á»Ÿ frontend.
- Náº¿u Supabase bÃ¡o `Invalid API key`, kiá»ƒm tra cáº·p `EXPO_PUBLIC_SUPABASE_URL` vÃ  `EXPO_PUBLIC_SUPABASE_ANON_KEY`.
- Náº¿u request backend tráº£ 401, kiá»ƒm tra `SUPABASE_URL`, `SUPABASE_SERVICE_KEY` vÃ  token browser.

## Database local

Docker PostgreSQL:

| Field | GiÃ¡ trá»‹ |
|---|---|
| Host | `localhost` |
| Port | `5433` |
| Database | `ai_nutrition` |
| User | `postgres` |

Náº¿u pgAdmin hiá»‡n schema cÅ© hoáº·c timestamp khÃ´ng timezone, kiá»ƒm tra láº¡i connection port/database vÃ  refresh tab.

## Cháº¡y local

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

Clear Metro cache khi web load mÃ£i:

```powershell
npm.cmd run web:clear
```

`Networking has been disabled` lÃ  log bÃ¬nh thÆ°á»ng do Expo cháº¡y `--offline`; nÃ³ khÃ´ng táº¯t `localhost`.

## ThÃªm/sá»­a model vÃ  migration

1. Sá»­a model trong `backend/app/models`.
2. Import model trong `backend/app/models/__init__.py`.
3. Táº¡o migration:

```powershell
cd backend
alembic revision --autogenerate -m "describe change"
alembic upgrade head
alembic check
```

4. Cáº­p nháº­t `wiki/02-database.md` vÃ  `wiki/07-changelog.md`.

Vá»›i PostgreSQL enum, luÃ´n kiá»ƒm tra tÃªn enum DB cÃ³ khá»›p model khÃ´ng.

## ThÃªm/sá»­a API

1. Route náº±m trong `backend/app/api/v1`.
2. Router má»›i pháº£i include trong `backend/app/api/router.py`.
3. Endpoint cáº§n user dÃ¹ng `get_current_user`.
4. Logic dÃ¹ng láº¡i Ä‘Æ°a vÃ o `backend/app/services`.
5. Cáº­p nháº­t schema trong `backend/app/schemas`.
6. Náº¿u frontend dÃ¹ng endpoint, cáº­p nháº­t `mobile/types/api.ts` vÃ  store.
7. Cáº­p nháº­t `wiki/03-api.md`, `wiki/04-flows.md`, `wiki/07-changelog.md`.

## UI/UX frontend

- Web demo hiá»‡n Æ°u tiÃªn layout dashboard panel.
- Home nÃªn hiá»ƒn thá»‹ cÃ¹ng lÃºc calories, macro, meals, recommendation, AI coach, weight progress.
- Profile lÃ  nÆ¡i chá»‰nh thÃ´ng tin/má»¥c tiÃªu; Settings lÃ  nÆ¡i account/app/logout.
- Text hiá»ƒn thá»‹ hiá»‡n dÃ¹ng tiáº¿ng Viá»‡t khÃ´ng dáº¥u Ä‘á»ƒ giá»¯ style ASCII trong code hiá»‡n táº¡i.
- Khi thÃªm mÃ n má»›i trong `(tabs)` nhÆ°ng khÃ´ng muá»‘n hiá»‡n bottom tab, khai bÃ¡o `Tabs.Screen` vá»›i `href: null`.

## Test/check

| Lá»‡nh | Má»¥c Ä‘Ã­ch |
|---|---|
| `npm.cmd run typecheck` trong `mobile` | Kiá»ƒm tra TypeScript |
| `docker compose run --rm backend pytest` | Test backend |
| `docker compose run --rm backend alembic upgrade head` | Cháº¡y migration |
| `docker compose run --rm backend alembic check` | Kiá»ƒm tra model/migration drift |

## Quy táº¯c Ä‘á»“ng bá»™ wiki

| Thay Ä‘á»•i | Wiki cáº§n cáº­p nháº­t |
|---|---|
| New/modified endpoint | `03-api.md` |
| New DB table/column/migration | `02-database.md` |
| Flow logic changed | `04-flows.md` |
| New service/module/screen | `05-modules.md` |
| New env var/run command/convention | `00-overview.md`, `06-conventions.md` |

Sau má»—i láº§n cáº­p nháº­t wiki, thÃªm má»™t dÃ²ng vÃ o `07-changelog.md`.

