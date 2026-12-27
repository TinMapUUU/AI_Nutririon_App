# Tổng thể project

> 2026-08-26 · Status: BLOCKED · Scope: Google Play Closed Testing stabilization · Source: current code, automated/local runtime evidence and production probes

## Closed Testing stabilization · 2026-08-26

Mupy hiện có mobile Expo/React Native, FastAPI, PostgreSQL, Redis, Supabase Auth, RevenueCat, AI Scan/Coach và account deletion. Audit local đã harden auth/session/cache, password recovery/change, profile/AI validation, production URL và Android permissions. Automated evidence PASS nhưng release vẫn `BLOCKED` bởi direct production API timeout, migration/provider/EAS state chưa xác minh và signed-artifact E2E `0/10`. Xem [full audit](../06_REPORTS/v1_history/2026-08-26-google-play-closed-testing-audit.md).

## Account deletion capability · 2026-08-25

> 2026-08-25 · Status: PENDING_USER_TEST · Scope: Google Play account deletion across public web, authenticated mobile/backend and data cleanup · Source: current code, migration 017, local runtime/tests and public-domain HTTP probe

Mupy now has two distinct paths: a public email form that only queues a verification request, and an in-app authenticated flow that deletes the JWT owner. FastAPI serves the packaged form at `GET/HEAD /delete-account` and `/delete-account.html`; local runtime and regression tests pass. Production migration/CORS/deploy are not executed. The public domain now has valid HTTPS and reaches Uvicorn, but the deployed version still returns JSON `404`, so it is not yet a valid Google Play URL.

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: personalized recommendation and Coach capability · Source: current backend/mobile code, migration 016 and tests

## Recommendation capability · 2026-08-24

The Premium nutrition flow now turns profile, diary and recent history into safe next-meal choices through a deterministic engine. LLM is not the recommendation authority. Production migration, provider runtime, privacy review and device UAT remain open.

> 2026-07-29 · Status: TRIAGED · Scope: P1 project stack/config/runbook · Source: user-approved P1, current code, dependency manifests, env examples, Docker/CI config and README

> 2026-08-03 · Status: VERIFIED · Scope: merged backend CI baseline and Redis integration gate · Source: master merge commits `e21750e`/`a4f7f9f`, current workflow and user-provided hosted CI results

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: Supabase email confirmation and password recovery · Source: current mobile routes/store and executed TypeScript/i18n checks

> 2026-08-18 · Status: PENDING_USER_TEST · Scope: V1 Recipe/Home/Profile/network stabilization · Source: current implementation, automated checks and LAN health probe

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: native API host rotation and public HTTPS configuration · Source: user screenshot, current implementation and local automated checks

## Mục tiêu

- Ứng dụng dinh dưỡng có tài khoản, hồ sơ mục tiêu, nhật ký món ăn, AI food scan, recipe AI và subscription/quota.
- Mobile là client chính; FastAPI giữ business rules, entitlement, quota và persistence. Các mô tả này là `CODE_CONFIRMED`, không phải production/UAT evidence.

## Người dùng

- Current code phục vụ user có Supabase session; backend mirror identity vào `users`, tạo `user_profiles` và Free `subscriptions`.
- Không suy ra persona, market acceptance hoặc release readiness từ repository.

## Phạm vi hiện tại

- Auth email/password và Google qua Supabase; email confirmation/resend, forgot/reset password qua deep link; backend sync/onboarding giữ nguyên.
- Profile, non-mutating calorie recommendation, explicit weight-goal replacement, deadline/calorie/macro calculation và activity details.
- Food search, daily diary, scan/confirm, recipe create/optimize/save/pin/log-to-diary.
- Stripe web subscription path; RevenueCat native purchase/restore/sync; server-side usage/quota.
- Bundled `vi`/`en` và database-backed language packs.

## Ngoài phạm vi

- Không có code-confirmed coach/meal-plan API dù `ANTHROPIC_API_KEY`, package `anthropic` và bảng `meal_plans` tồn tại.
- Redis hiện có consumer code-confirmed là fixed-window rate limiter của backend; S3 settings vẫn chưa có consumer, không mô tả chúng là storage đang hoạt động.
- Production deployment, live provider state, app-store acceptance và user acceptance đều `UNKNOWN`.

## Công nghệ chính

| Layer | CODE_CONFIRMED stack | Evidence |
|---|---|---|
| Backend runtime | Python 3.12, FastAPI 0.111, Uvicorn 0.30, Pydantic 2.7 | `backend/Dockerfile`, `backend/requirements.txt` |
| Persistence | PostgreSQL 16, SQLAlchemy 2.0 async, asyncpg, Alembic 1.13 | `docker-compose.yml`, `backend/app/core/database.py`, migrations `001`–`019` |
| Mobile | Expo 54, React Native 0.81, React 19, Expo Router 6, TypeScript 5.9, Zustand 4.5 | `mobile/package.json`, `mobile/app.json` |
| Identity/i18n | Supabase JS 2.45, backend JWT verification, i18next/react-i18next | mobile dependencies, `security.py`, `mobile/lib/i18n.ts` |
| AI | OpenAI client 1.30 + GPT-4o flows; Torch/Torchvision local `.pth` classifier | `ai_service.py`, `recipes.py`, `local_model_service.py`, requirements |
| Payment | RevenueCat React Native SDK 10.4 + backend REST/webhook; Stripe 9.9 web path | mobile services/stores, `payment_service.py`, `subscription_service.py` |
| Local infrastructure | Docker Compose: PostgreSQL, Redis, backend | `docker-compose.yml`; Redis phục vụ backend rate limiter |
| CI | Backend GitHub Actions trên `master`: migration, real-Redis integration, full pytest, Ruff | `.github/workflows/backend-ci.yml`; hosted lint/test `PASSED`; `mobile-ci.yml` is empty |

## Environment names

Chỉ ghi tên biến; không ghi hoặc xác nhận giá trị secret.

| Boundary | Names declared in current config/examples |
|---|---|
| Backend core/auth/AI | `DATABASE_URL`, `SUPABASE_URL`, `SUPABASE_SERVICE_KEY`, `SUPABASE_JWT_SECRET`, `OPENAI_API_KEY`, `ANTHROPIC_API_KEY`, `ENVIRONMENT`, `CORS_ORIGINS`, `AI_SCAN_OPENAI_FALLBACK_ENABLED`, `LOCAL_MODEL_CONFIDENCE_THRESHOLD` |
| Backend payment | `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`, `STRIPE_PREMIUM_PRICE_ID`, `STRIPE_FAMILY_PRICE_ID`, `REVENUECAT_API_KEY`, `REVENUECAT_WEBHOOK_SECRET`, `REVENUECAT_MONTHLY_PRODUCT_ALIASES`, `REVENUECAT_ANNUAL_PRODUCT_ALIASES`, `REVENUECAT_LIFETIME_PRODUCT_ALIASES` |
| Backend storage placeholders | `S3_BUCKET`, `S3_REGION`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` |
| Mobile API/auth | `EXPO_PUBLIC_API_URL_PUBLIC`, `EXPO_PUBLIC_API_URL`, `EXPO_PUBLIC_API_URL_NATIVE`, `EXPO_PUBLIC_SUPABASE_URL`, `EXPO_PUBLIC_SUPABASE_ANON_KEY`, `EXPO_PUBLIC_APP_SCHEME` |
| Mobile RevenueCat | `EXPO_PUBLIC_REVENUECAT_TEST_API_KEY`, `EXPO_PUBLIC_REVENUECAT_IOS_API_KEY`, `EXPO_PUBLIC_REVENUECAT_ANDROID_API_KEY`, `EXPO_PUBLIC_REVENUECAT_ENTITLEMENT_ID`, `EXPO_PUBLIC_REVENUECAT_MONTHLY_PRODUCT_ALIASES`, `EXPO_PUBLIC_REVENUECAT_ANNUAL_PRODUCT_ALIASES`, `EXPO_PUBLIC_REVENUECAT_LIFETIME_PRODUCT_ALIASES` |
| Mobile external links | `EXPO_PUBLIC_REVENUECAT_PLUS_URL`, `EXPO_PUBLIC_REVENUECAT_PRO_URL`, `EXPO_PUBLIC_REVENUECAT_LIFETIME_URL`, `EXPO_PUBLIC_TERMS_OF_USE_URL`, `EXPO_PUBLIC_PRIVACY_POLICY_URL` |

## Run commands

| Purpose | CODE_CONFIRMED command | Source/verification boundary |
|---|---|---|
| Local services | `docker compose up db redis -d` | README + Compose; not executed in P1 |
| Local backend setup | `cd backend`, `pip install -r requirements.txt`, `alembic upgrade head`, `uvicorn app.main:app --reload` | README/manifests; not executed in P1 |
| Container backend | `docker compose up -d backend` | README + Compose |
| Mobile dev | `cd mobile`, `npm run start`, `npm run android`, `npm run ios`, `npm run web` | `mobile/package.json` |
| Development Build reset | `npx expo start --dev-client --clear` | README |
| Repository checks | `npm run typecheck`, `npm run i18n:check`, `npm run ui:check`, `npm run api:check`, `npm run subscription:check`, `npm run quota:check` | package scripts; P1 does not claim a new execution |
| Backend CI commands | `alembic upgrade head`, `pytest tests/test_rate_limit_redis.py -v`, `pytest tests/ -v --tb=short`, `ruff check backend/app --select E,F,W --ignore E501` | Workflow hiện hành; hosted lint/test `PASSED` sau merge |

## Nguồn sự thật

- Runtime shape: current application code and manifests.
- Database intent: ordered Alembic migrations `001`–`019`, then current SQLAlchemy models for code alignment.
- API contract: FastAPI route decorators, Pydantic schemas and service error construction.
- Mobile contract: Expo routes, Zustand stores, `mobile/lib/api.ts` and `mobile/types/api.ts`.
- README is runbook evidence only; stale roadmap or historical claims are not promoted into owner pages.

## Nguồn legacy được bảo toàn

- `legacy-2026-07-29/README.md` (Legacy wiki README, Git history) và `legacy-2026-07-29/00-overview.md` (legacy overview, Git history) giữ bối cảnh/runbook cũ; facts hiện hành do trang này sở hữu.
- `legacy-2026-07-29/07-changelog.md` (Legacy changelog, Git history) chỉ dùng để truy vết lịch sử. Các claim pass/verified trong đó không được nâng thành Success hoặc UAT.
