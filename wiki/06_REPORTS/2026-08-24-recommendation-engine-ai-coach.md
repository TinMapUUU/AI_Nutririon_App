# Recommendation Engine + AI Coach implementation

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: backend, mobile, data, migration, tests · Source: current diff and executed local/Compose checks

## Audit A–H

- **A — Current architecture:** Profile stored legacy arrays; Coach returned remaining macros; suggestions used name-only allergy matching; mobile chat replayed a static response; recipe optimization was prompt-led.
- **B — Problems:** Hard constraints were not reusable/fail-closed, health references were absent, and follow-ups had no session context.
- **C — Architecture:** deterministic context/safety/gap/candidate/ranking engine; conversational provider consumes only the safe structured set and is revalidated server-side.
- **D — Data model:** migration 016 adds structured health conditions and food preferences while preserving legacy fields.
- **E — Pipeline:** allergy/diet hard exclusion precedes scoring; health stays sourced context; preferences rerank safe candidates only.
- **F — Files:** recommendation/personalization/scientific services and datasets, nutrition/recipe APIs, profile model/schema/migration, mobile Coach/editor/types/API, tests and wiki.
- **G — Implementation:** 24 curated candidates hydrated from food_database_vn, including snack-only options; config weights 35/25/20/10/10; reason codes, low-confidence wording and conservative allergy aliases such as `cá thu` → `fish`.
- **H — Tests:** original engine scenarios plus 24 conversational V2 cases, recipe safety, real Redis and all mobile gates passed.

## Evidence and boundary

- Docker: migration head 016; current full suite 113 passed, 1 skipped.
- Mobile: typecheck, i18n/theme/UI/subscription/quota gates and 22/22 tests passed.
- Not verified: physical-device UX/accessibility, production migration/rollout, paid live OpenAI behavior, specialist health/privacy review. See [V2 review](2026-08-24-ai-coach-conversational-v2.md).
