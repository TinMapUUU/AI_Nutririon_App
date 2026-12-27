# AI Coach conversational V2 review

> 2026-08-24 · Record: REVIEW · Scope: authenticated conversational nutrition assistant across backend, Redis, provider, mobile and QA · Source: current code, Docker Compose/Redis tests and local mobile/runtime checks

## Kết luận

AI Coach V2 is implemented and runtime-verified locally. The server now owns identity, nutrition context, temporary conversation state, safe candidate selection, tool budget, validation and trace redaction. Automated evidence is `113 passed, 1 skipped` for the full backend and all mobile gates plus 22 Node tests. Known constraint codes are localized for VI/EN while custom text is preserved. Status remains `PENDING_USER_TEST`: paid live-model output, physical-device conversation UX, shadow metrics and production rollout were not executed.

## Final report 1–19

1. **Root cause:** the previous endpoint was a deterministic template driven partly by client session; it had no provider abstraction, server conversation memory, deep tools, idempotency or post-model validator.
2. **Architecture:** V2 composes context builder → selector → safe recommendation set → provider/tools → validator → retry/fallback; Core Context is authoritative.
3. **Files changed:** Coach schemas/services/config/route/tests, recommendation snack metadata, mobile API/types/screen and affected wiki owners.
4. **DB/schema:** no new migration for V2; existing migration 016 remains the Profile personalization owner.
5. **AI provider:** one configurable `AIProvider`/OpenAI implementation uses `AI_COACH_MODEL`; missing/outage provider yields deterministic minimum-safety output.
6. **Context builder:** loads only the authenticated user's Profile, current-day Diary, latest scan freshness/confidence and Redis state; selector serializes intent-required categories.
7. **Personalization:** allergy/diet are hard filters; health is registry-backed consideration; goals, verified nutrition state, saved and temporary preferences rank only safe candidates.
8. **Conversation:** hashed Redis user key, one-hour configurable TTL, no automatic Profile write; different-meal rejection and snack context persist within TTL.
9. **Tools:** history, contributors, recent meals and scientific references only; maximum 3 executions, 2-second per-call timeout, argument dedupe and unavailable-data disclosure.
10. **Safety validator:** client recommendations are rebuilt only from deterministic safe IDs; allergen/hard-diet answer conflicts and schema violations are rejected.
11. **Retry/fallback:** one corrective retry. Repeated safety failure returns fixed empty-recommendation fallback; technical failure may use deterministic allergy/diet-safe output only.
12. **Observability:** trace ID, context categories, tool latency/success, safety/retry/fallback, versions, token counts and latencies are server-only.
13. **Privacy:** no raw email, user ID, profile, diary, health note, conversation, prompt or model response in default Coach trace; Redis identities are SHA-256 truncated hashes.
14. **Versioning:** prompt, context schema, tool schema, safety rules and model each have explicit configuration/version fields.
15. **Rollout:** kill switch, allowlist, deterministic percentage cohort and non-mutating shadow mode are available; default local rollout is 100% V2.
16. **Idempotency/rate limit:** request/message ID stores the committed response atomically with state; duplicate replays it. Per-user rate limit is configurable and fails closed for V2 Redis outage.
17. **Tests:** all 24 specified cases have named tests; full real-Redis Docker suite, compile, typecheck, i18n/theme/UI/subscription/quota/API gates pass.
18. **Performance measured:** final backend suite completed in 11.36 seconds; runtime health/OpenAPI passed. Per-turn context/tool/total latency is instrumented, but no paid provider latency sample was collected.
19. **Remaining risks:** live model quality/cost, physical-device UX, production Redis/OpenAI reliability, shadow comparison and specialist health/privacy review remain unverified.

## Evidence

- `docker compose run --rm -e TEST_REDIS_URL=redis://redis:6379/15 backend python -m pytest tests -q`: `113 passed, 1 skipped` in 8.00 seconds on final code.
- `python -m pytest tests/test_coach_v2.py tests/test_recommendation_engine.py tests/test_rate_limit.py -q`: `41 passed`.
- Mobile: `typecheck`, `test:v1` (`22 passed`), i18n, theme, UI, subscription, quota and API connectivity all exited `0`.
- Runtime after backend restart: `/health` returned `200`; OpenAPI exposes Coach request/response schemas; provider configuration loaded without exposing or calling the key.

## Remaining risks

- No paid OpenAI request was sent, so provider latency, cost, tool-selection quality and safety-fallback rate are not runtime evidence.
- No Android/iOS authenticated UAT or production deployment/rollback/shadow observation was performed.
- Sensitive health-context governance and clinical/nutrition specialist review remain release prerequisites.

## Liên kết owner

- [Backend](../../02_ARCHITECTURE/BACKEND.md#recommendation-engine--ai-coach--2026-08-24)
- [API flow](../../02_ARCHITECTURE/API_FLOW.md#structured-recommendation-and-coach-api--2026-08-24)
- [User flow](../../03_WORKFLOWS/USER_FLOWS.md#personalized-next-meal--2026-08-24)
- [Test matrix](../../04_QUALITY/TEST_MATRIX.md#ai-coach-conversational-v2-evidence--2026-08-24)
- [Risks](../../04_QUALITY/RISKS.md#recommendation-residual-risks--2026-08-24)
