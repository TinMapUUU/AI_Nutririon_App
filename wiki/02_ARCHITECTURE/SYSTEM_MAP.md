# Kiến trúc hệ thống

> 2026-08-26 · Status: BLOCKED · Scope: production release verification boundary · Source: system inspection, local build and HTTPS probes

## Release verification boundary · 2026-08-26

```text
Mupy Android (EAS production config)
  → direct Render API base (currently timeout in audit environment)
  → FastAPI / PostgreSQL / Redis / Supabase / RevenueCat / AI provider

Public deletion custom domain
  → same FastAPI routes (health, HTML and CORS verified)
  → form still targets direct Render API base
```

Local code/build evidence không thay thế EAS signing, Play installation, production migrations hay provider E2E. Current verdict và external gates nằm tại [Release Status](../01_PROJECT/RELEASE_STATUS.md).

## Account deletion path · 2026-08-25

Public web → CORS-protected FastAPI request endpoint → Redis IP-hash limiter → PostgreSQL request queue. Authenticated mobile → live Supabase token verification → Redis cleanup + PostgreSQL FK deletion + Supabase Admin deletion → device-local cache/session cleanup. App Store/Google Play/RevenueCat subscription cancellation remains a separate user/provider action.

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: Recommendation Engine/AI Coach system map · Source: current services, API contracts and mobile callers

## Recommendation path · 2026-08-24

Mobile Coach/Preferences → Premium nutrition/profile API → personalization safety + scientific rules + recommendation engine → PostgreSQL profile/diary and VN food macros. Recipe optimization may call OpenAI only after structured context exists; generated ingredients pass the shared safety gate before response completion.

> 2026-07-29 · Status: TRIAGED · Scope: P1 current system boundaries · Source: user-approved P1, current backend/mobile/config/migrations

> 2026-08-03 · Status: VERIFIED · Scope: merged Redis rate-limit and backend CI boundaries · Source: current master, merge `a4f7f9f` and user-provided hosted GitHub Actions results

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: mobile Supabase email verification and password recovery entry points · Source: current mobile code and executed local checks

> 2026-08-18 · Status: PENDING_USER_TEST · Scope: V1 Recipe/Home/Profile and LAN development boundaries · Source: current code and local automated/runtime checks

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: mobile API public/LAN resolution boundary · Source: current resolver and executed local checks

## Component map

```mermaid
flowchart LR
  M[Expo mobile/web] -->|Supabase session| SA[Supabase Auth]
  M -->|Bearer + Accept-Language| API[FastAPI /api/v1]
  API -->|async SQLAlchemy| PG[(PostgreSQL 16)]
  API --> LM[Local .pth classifier]
  API --> OA[OpenAI]
  M --> RC[RevenueCat SDK]
  API -->|subscriber REST| RC
  RC -->|webhook| API
  API --> ST[Stripe]
  R[(Redis 7)] -->|fixed-window counters / TTL| API
  CI[Backend GitHub Actions] -->|migrate/real-Redis/full test/lint| API
```

## Boundary và trách nhiệm

| Component | Owns | Does not own |
|---|---|---|
| Expo app | Navigation, localized presentation, local form validation, client state, media upload, native purchase orchestration | JWT trust, entitlement or quota enforcement |
| Supabase Auth | Session/token issuance and external identity | Application profile, nutrition or payment data |
| FastAPI | Auth boundary, API schemas/errors, calorie/deadline rules, AI orchestration, payment sync, quota reservations | Store purchase UI or device lifecycle |
| PostgreSQL | Users/profile/goals, food/diary, scans, recipes, subscriptions, usage/reservations, language packs | Provider truth outside synchronized records |
| Local model | Local food/dish classification when loaded and confidence is sufficient | Entitlement, persistence or remote AI availability |
| OpenAI | Remote food analysis and recipe generation/optimization | User identity or quota accounting |
| RevenueCat | Native product/customer state | Backend plan mapping and quota policy |
| Stripe | Web checkout/webhook path | Native purchase/restore |
| Redis | Shared fixed-window rate-limit counters và TTL cho AI routes | Không phải cache/queue/worker; startup policy và outage policy ngoài RL-01/RL-03 |
| Backend CI | Migration, Redis 7 integration suite, full backend tests và Ruff trên `master` | Không chứng minh device/provider runtime hoặc whole-app release readiness |

## Entry points

| Entry | Path | Responsibility |
|---|---|---|
| Mobile root | `mobile/app/_layout.tsx` | Initialize i18n/auth/subscription; guard login, verification, recovery, onboarding and tabs routes |
| Mobile tabs/paywall | `mobile/app/(tabs)/*`, `mobile/app/paywall.tsx` | Dashboard, diary, scan, recipes, profile/settings and native purchase UI |
| Mobile API transport | `mobile/lib/api-url.ts`, `mobile/lib/api.ts` | Prefer public HTTPS across networks; otherwise derive current Expo LAN host or use the Android emulator bridge |
| API application | `backend/app/main.py` | Lifespan local-model load, CORS, `/health`, mount `/api/v1` |
| API router | `backend/app/api/router.py` | Mount auth/profile/food/scan/recipe/subscription/payment/usage/language groups |
| Database evolution | `backend/alembic/versions/001_*.py` … `019_*.py` | Ordered PostgreSQL schema intent |
| Local infrastructure | `docker-compose.yml` | PostgreSQL, Redis and backend containers |

## External dependencies

- Required for basic backend boot: a valid `DATABASE_URL`; provider paths additionally depend on their named configuration.
- Supabase verification supports HS256, JWKS and remote fallback as documented in [API Flow](API_FLOW.md).
- A local FastAPI host remains LAN-scoped; arbitrary-network mobile access requires a deployed public HTTPS endpoint configured through `EXPO_PUBLIC_API_URL_PUBLIC`.
- RevenueCat, Stripe and OpenAI failures are translated at API boundaries; no provider runtime success is asserted.
- `ANTHROPIC_API_KEY` và S3 settings vẫn là declarations chưa có consumer; Redis có consumer là `backend/app/core/rate_limit.py`.

## Mapping đến feature

| Feature | Mobile owner | Backend owner | Data/provider |
|---|---|---|---|
| Auth/onboarding | `authStore`, `(auth)/*`, root guard | `auth.py`, `auth_service.py`, `security.py` | Supabase, `users`, `user_profiles`, `weight_goals` |
| Profile/deadline | Profile/onboarding screens | `profile.py`, `profiles.py`, calorie/weight-goal services | Profile write + read-only recommendation; explicit goal snapshot only |
| Diary/food | `foodStore`, Dashboard/Diary | `foods.py`, `food_logs.py` | `foods`, `food_database_vn`, `food_logs` |
| AI scan | Scan screen | `ai_scan.py`, `ai_service.py`, local model, usage service | local `.pth`/OpenAI, `ai_scans`, quota data |
| Recipes | Recipes screen + shared name/step helpers | `recipes.py`, usage service | URL fetch/OpenAI/local model, localized recipe metadata, `food_logs` |
| Subscription/quota | Paywall/Profile, subscription/usage stores | payments/subscriptions/usage services | RevenueCat/Stripe, subscription/usage tables |
| Localization | i18n module + Settings | language routes | bundled resources + `language_packs` |

Mọi mapping trên là static/code-confirmed. Deployment topology, provider health và production data remain `UNKNOWN`.

## Nguồn legacy được bảo toàn

- `legacy-2026-07-29/01-architecture.md` (Legacy architecture, Git history) là provenance cho sơ đồ cũ. Boundary hiện hành và các điểm drift được sở hữu bởi trang này.
