# Reports

> 2026-08-26 · Status: BLOCKED · Scope: Google Play Closed Testing audit · Source: current report and synchronized owner pages

> 2026-08-25 · Status: PENDING_USER_TEST · Scope: account deletion and Recommendation Engine report inventory · Source: current reports and synchronized owner pages

> 2026-07-29 · Status: TRIAGED · Scope: report inventory and supersession navigation · Source: controlled P2 migration, current report metadata

Lưu báo cáo theo thời điểm:

- project review;
- release audit;
- migration;
- bug investigation phức tạp;
- handoff;
- architecture review.

Báo cáo không thay thế các trang owner ổn định.

## Report index

| Ngày | Báo cáo | Record | Quan hệ | File |
|---|---|---|---|---|
| 2026-07-29 | Recovery review và mapping migration legacy wiki | `MAPPING` | Current recovery record; chứa execution record P0–P2 và đề xuất archive | [Mở](2026-07-29-legacy-recovery-migration-mapping.md) |
| 2026-07-29 | Phân loại tài liệu — migration và project review | `REVIEW` | Superseded bởi recovery record; giữ historical | [Mở](2026-07-29-project-review-classification.md) |
| 2026-07-29 | Inventory migration | `MIGRATION` | Superseded bởi recovery record; giữ historical | [Mở](2026-07-29-wiki-migration-inventory.md) |
| 2026-07-30 | P0 `/auth/sync` security review | `REVIEW` | P0 fixed/verified by automated tests; production/provider boundary remains open | [Mở](2026-07-30-p0-auth-sync-security-review.md) |
| 2026-08-03 | RL-01/RL-03 rate limiting closeout | `REVIEW` | Bounded Redis counter/TTL remediation and real-Redis regression protection; not whole-app GO | [Mở](2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| 2026-08-05 | Subscription lifecycle feasibility review | `REVIEW` | MVP repurchase/switch guard implemented; automated checks pass; PAY-01 runtime boundary remains open | [Mở](2026-08-05-subscription-lifecycle-feasibility-review.md) |
| 2026-08-09 | Pre-UI repository-wide bug rescan | `REVIEW` | Verification-only finding convergence; verdict `PARTIALLY_READY_FOR_GLOBAL_UI`; Auth/Paywall/Security remain non-final | [Mở](2026-08-09-pre-ui-repository-bug-rescan.md) |
<!-- WIKIQA:REPORT_ROWS -->
| 2026-08-26 | Google Play Closed Testing audit | `REVIEW` | P0/P1 local stabilization complete; production API, provider config, migration and signed-artifact E2E remain blocked | [Mở](2026-08-26-google-play-closed-testing-audit.md) |
| 2026-08-27 | Production stabilization follow-up | `REVIEW` | Background model warm-up và auth callback/backend retry đã có local evidence; Render health, deployed link, provider/migration/signed UAT vẫn blocked | [Mở](2026-08-26-google-play-closed-testing-audit.md#i-production-stabilization-follow-up--2026-08-27) |
| 2026-08-25 | Google Play account deletion implementation | `IMPLEMENTATION` | FastAPI public route and deletion flows complete locally; production deploy/route and retention alignment remain blocked | [Mở](2026-08-25-account-deletion-google-play.md) |
| 2026-08-24 | AI Coach conversational V2 review | `REVIEW` | Authenticated context, Redis state/idempotency, tools, safety, rollout and 24-case evidence; device/live-model UAT pending | [Mở](2026-08-24-ai-coach-conversational-v2.md) |
| 2026-08-24 | Recommendation Engine + AI Coach implementation | IMPLEMENTATION | Deterministic safety/ranking pipeline; automated/runtime evidence passed, device UAT pending | [Mở](2026-08-24-recommendation-engine-ai-coach.md) |
