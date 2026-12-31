# AI Nutrition App — Wiki Index

> 2026-08-26 · Status: BLOCKED · Scope: Google Play Closed Testing audit · Source: [release audit](06_REPORTS/v1_history/2026-08-26-google-play-closed-testing-audit.md) and synchronized owner pages

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: Recommendation Engine/AI Coach owner synchronization · Source: current owner pages, implementation report and automated evidence

> 2026-07-29 · Status: TRIAGED · Scope: project-wide migration/review with P0–P2 owner sync · Source: code, config, migrations 001–012, tests, canonical owners and preserved legacy sources

## Sơ đồ liên kết

```mermaid
flowchart TD
  O[Project Overview] --> SM[System Map]
  SM --> F[Features]
  F --> FE[Frontend]
  F --> BE[Backend]
  F --> API[API Flow]
  F --> DF[Data Flow]
  F --> UF[User Flows]
  F --> TM[Test Matrix]
  F --> B[Bug]
  B --> S[Success]
  F --> D[Decisions]
  F --> I[Ideas / Roadmap]
```

## Điều hướng

### Project

- [Overview](01_PROJECT/OVERVIEW.md)
- [Features](01_PROJECT/FEATURES.md)
- [Ideas backlog](01_PROJECT/IDEAS_BACKLOG.md)
- [Roadmap](01_PROJECT/ROADMAP.md)
- [Release status](01_PROJECT/RELEASE_STATUS.md)

### Architecture

- [System map](02_ARCHITECTURE/SYSTEM_MAP.md)
- [Frontend](02_ARCHITECTURE/FRONTEND.md)
- [Backend](02_ARCHITECTURE/BACKEND.md)
- [API flow](02_ARCHITECTURE/API_FLOW.md)
- [Data flow](02_ARCHITECTURE/DATA_FLOW.md)
- [Integrations](02_ARCHITECTURE/INTEGRATIONS.md)

### Workflows

- [User flows](03_WORKFLOWS/USER_FLOWS.md)
- [Agentic workflow](03_WORKFLOWS/AGENTIC_WORKFLOW.md)
- [Module workflows](03_WORKFLOWS/MODULE_WORKFLOWS.md)
- [Test workflow](03_WORKFLOWS/TEST_WORKFLOW.md)

### Quality

- [Bug và Success](04_QUALITY/BUGS.md)
- [Success](04_QUALITY/SUCCESS.md)
- [Test matrix](04_QUALITY/TEST_MATRIX.md)
- [User acceptance](04_QUALITY/USER_ACCEPTANCE.md)
- [Risks](04_QUALITY/RISKS.md)

### Decisions và Reports

- [Decisions](05_DECISIONS/DECISIONS.md)
- [Change requests](05_DECISIONS/CHANGE_REQUESTS.md)
- [Deprecated](05_DECISIONS/DEPRECATED.md)
- [Reports](06_REPORTS/README.md)
- [Recommendation Engine + AI Coach implementation](06_REPORTS/v1_history/2026-08-24-recommendation-engine-ai-coach.md)
- [Changelog](07-changelog.md)
- [RL-01/RL-03 rate limiting closeout](06_REPORTS/v1_history/2026-08-03-rate-limit-rl01-rl03-closeout.md)
- [Recovery review, mapping và P0–P2 execution record](06_REPORTS/v1_history/2026-07-29-legacy-recovery-migration-mapping.md)
- [Archive](_archive/README.md)

### Mupy v2 (Codename: Greenhouse) — Phase 1 Audit & Architecture

- [Project audit](02_ARCHITECTURE/v2_greenhouse/PROJECT_AUDIT.md)
- [Technology comparison](02_ARCHITECTURE/v2_greenhouse/TECHNOLOGY_COMPARISON.md)
- [Architecture proposal](02_ARCHITECTURE/v2_greenhouse/ARCHITECTURE_PROPOSAL.md)
- [Migration roadmap](02_ARCHITECTURE/v2_greenhouse/MIGRATION_ROADMAP.md)
- [Risk assessment](02_ARCHITECTURE/v2_greenhouse/RISK_ASSESSMENT.md)
- [Phase 0 checklist](02_ARCHITECTURE/v2_greenhouse/PHASE0_CHECKLIST.md)
- [Phase 2 Flutter architecture](02_ARCHITECTURE/v2_greenhouse/PHASE2_FLUTTER_ARCHITECTURE.md)
- [Phase 2 API & Backend v2 spec](02_ARCHITECTURE/v2_greenhouse/PHASE2_API_AND_BACKEND_SPEC.md)
- [Phase 7 Production Release Checklist](02_ARCHITECTURE/v2_greenhouse/PRODUCTION_RELEASE_CHECKLIST.md)

### Lưu trữ lịch sử

- [Archive index](_archive/README.md) · [Changelog lịch sử Mupy v1 (2026-07 – 2026-10)](_archive/07-changelog-v1.md) · [26 báo cáo v1](06_REPORTS/README.md)

## Mapping chức năng

AI scan & quota có thêm bounded RL-01/RL-03 closeout: Redis counter/TTL atomicity và real-Redis regression protection đã `VERIFIED`; toàn bộ rate limiting, anti-automation và application security vẫn không được coi là hoàn tất.

| Feature | Frontend | Backend/API | Workflow | Test | Bug | Decision | Status |
|---|---|---|---|---|---|---|---|
| Auth & onboarding | `mobile/app/(auth)/*`, `mobile/stores/authStore.ts` | `backend/app/core/security.py`, `backend/app/api/v1/auth.py`, `profiles.py` | `03_WORKFLOWS/USER_FLOWS.md` | `test_auth.py` có test source; backend pytest `BLOCKED` | `04_QUALITY/BUGS.md` | `05_DECISIONS/DECISIONS.md` | `IMPLEMENTED`; static checked; runtime pending |
| Profile, deadline & weight goal | Onboarding/Profile, `authStore.activeWeightGoal` | `profile.py`, `profiles.py`, `calorie_calculator.py`, `weight_goal_service.py` | `03_WORKFLOWS/USER_FLOWS.md`, `03_WORKFLOWS/MODULE_WORKFLOWS.md` | `test_calorie_calculator.py` có source; backend pytest `BLOCKED` | `04_QUALITY/BUGS.md` | `05_DECISIONS/DECISIONS.md` | `IMPLEMENTED`; deadline API exposed, screens use local validator |
| Food diary & nutrition | `mobile/app/(tabs)/diary.tsx`, `foodStore.ts` | `backend/app/api/v1/food_logs.py`, `foods.py` | `03_WORKFLOWS/MODULE_WORKFLOWS.md` | Không có backend coverage: `test_foods.py` rỗng | `04_QUALITY/BUGS.md` | `05_DECISIONS/DECISIONS.md` | `IMPLEMENTED`; test gap recorded |
| AI scan & quota | `mobile/app/(tabs)/scan.tsx`, `usageStore.ts`, `lib/quota.ts` | `ai_scan.py`, `usage.py`, `usage_service.py`, `quota_manifest.py` | `03_WORKFLOWS/MODULE_WORKFLOWS.md` | `test_usage_service.py` có source; `test_ai_scan.py` rỗng; mobile quota checks PASS | `04_QUALITY/BUGS.md` | `05_DECISIONS/DECISIONS.md` | `IMPLEMENTED`; backend pytest `BLOCKED`; device pending |
| Recipes | `mobile/app/(tabs)/recipes.tsx`, `usageStore.ts` | `backend/app/api/v1/recipes.py`, `usage_service.py`, `recipe.py` | `03_WORKFLOWS/MODULE_WORKFLOWS.md` | Không có dedicated backend test; `test_foods.py` không phải indirect evidence; mobile quota UI check PASS | `04_QUALITY/BUGS.md` | `05_DECISIONS/DECISIONS.md` — chưa có accepted decision | `IMPLEMENTED`; runtime pending |
| Subscription & payments | `mobile/app/paywall.tsx`, `subscriptionStore.ts`, `usageStore.ts` | `payments.py`, `payment_service.py`, `usage.py`, `usage_service.py` | `03_WORKFLOWS/USER_FLOWS.md` | PAY-03 runtime; lifecycle `typecheck`/`i18n:check`/`subscription:check`/`ui:check` PASS | `04_QUALITY/BUGS.md` | `05_DECISIONS/DECISIONS.md` | MVP repurchase guard `AUTOMATED_TESTED`; PAY-01 Development Build UAT pending |
| Localization | `mobile/lib/i18n.ts`, Settings, API interceptor | `languages.py`, `users.locale`, `language_packs` | `03_WORKFLOWS/USER_FLOWS.md`, `03_WORKFLOWS/MODULE_WORKFLOWS.md` | `i18n:check` PASS from P0 evidence | `04_QUALITY/BUGS.md` | `05_DECISIONS/DECISIONS.md` | `IMPLEMENTED`; remote pack/runtime pending |
