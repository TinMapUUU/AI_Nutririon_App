# Reports

> 2026-08-28 · Record: AUDIT · Scope: Supabase client key, API URL and Google Sign-In configuration · Source: current worktree metadata scan, Git comparison, source inspection and executed local tests

> 2026-08-28 - Status: BLOCKED_BY_EXTERNAL_CONFIG - Scope: Google Sign-In callback, provider handoff and Android dev-client UAT - Source: current mobile/backend code and executed local tests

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
| 2026-07-29 | Recovery review và mapping migration legacy wiki | `MAPPING` | Current recovery record; chứa execution record P0–P2 và đề xuất archive | [Mở](v1_history/2026-07-29-legacy-recovery-migration-mapping.md) |
| 2026-07-29 | Phân loại tài liệu — migration và project review | `REVIEW` | Superseded bởi recovery record; giữ historical | [Mở](v1_history/2026-07-29-project-review-classification.md) |
| 2026-07-29 | Inventory migration | `MIGRATION` | Superseded bởi recovery record; giữ historical | [Mở](v1_history/2026-07-29-wiki-migration-inventory.md) |
| 2026-07-30 | P0 `/auth/sync` security review | `REVIEW` | P0 fixed/verified by automated tests; production/provider boundary remains open | [Mở](v1_history/2026-07-30-p0-auth-sync-security-review.md) |
| 2026-08-03 | RL-01/RL-03 rate limiting closeout | `REVIEW` | Bounded Redis counter/TTL remediation and real-Redis regression protection; not whole-app GO | [Mở](v1_history/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| 2026-08-05 | Subscription lifecycle feasibility review | `REVIEW` | MVP repurchase/switch guard implemented; automated checks pass; PAY-01 runtime boundary remains open | [Mở](v1_history/2026-08-05-subscription-lifecycle-feasibility-review.md) |
| 2026-08-09 | Pre-UI repository-wide bug rescan | `REVIEW` | Verification-only finding convergence; verdict `PARTIALLY_READY_FOR_GLOBAL_UI`; Auth/Paywall/Security remain non-final | [Mở](v1_history/2026-08-09-pre-ui-repository-bug-rescan.md) |
<!-- WIKIQA:REPORT_ROWS -->
| 2026-10-02 | Điều tra và sửa lỗi quét YouTube/tải giá RevenueCat | `REVIEW` | BUG-2026-030/031 đã implement và automated-tested; backend deploy, RevenueCat Offering và Play artifact UAT còn pending | [Mở](v1_history/2026-10-02-youtube-revenuecat-investigation.md) |
| 2026-10-01 | Device-transfer email deep-link fix | `REVIEW` | BUG-2026-029 redirect/callback runtime PASS; final sync 409 traced to remote verifier dropping `amr`/`iat`; backend deploy/UAT pending | [Mở](v1_history/2026-10-01-device-transfer-email-deep-link-fix.md) |
| 2026-10-01 | Google OAuth device-transfer routing fix | `REVIEW` | BUG-2026-028 cold-start routing runtime-verified; direct branches automated-tested, OTP/link completion remains UAT | [Mở](v1_history/2026-10-01-google-device-transfer-routing-fix.md) |
| 2026-09-25 | Google OAuth trùng thời điểm với unexpected recovery email | `REVIEW` | BUG-2026-027: HEAD tách biệt Google và recovery; exact production caller bị chặn bởi thiếu Supabase audit log/build fingerprint | [Mở](v1_history/2026-09-25-google-oauth-unexpected-recovery-investigation.md) |
| 2026-09-19 | Responsive UI và typography Android | `REVIEW` | BUG-2026-026 fixed locally; static/automated/bundle evidence pass; native Gradle và device matrix còn pending | [Mở](v1_history/2026-09-19-responsive-ui-typography-fix.md) |
| 2026-09-11 | AI Coach meal history và provider stability | `REVIEW` | BUG-2026-025 fixed locally; automated/live-provider evidence pass; deploy/device UAT pending | [Mở](v1_history/2026-09-11-ai-coach-history-stability-fix.md) |
| 2026-09-11 | Batch Food Scan fixes và horizontal carousel | REVIEW | BUG-2026-024 implemented/automated-tested; real provider/PostgreSQL/device UAT pending | [Mở](v1_history/2026-09-11-batch-food-scan-fix.md) |
| 2026-08-28 | Hoàn thiện UX Google OAuth trước Closed Testing | `REVIEW` | Account chooser `select_account`, duplicate callback/session truth và logout boundary; automated gates pass, Android/provider UAT pending | [Mở](v1_history/2026-08-28-google-oauth-ux-finalization.md) |
| 2026-08-28 | Sửa callback Google OAuth bị mất sau Android reload | `REVIEW` | Callback route lifecycle-safe, completer idempotent và backend outage retry-safe; provider/device UAT vẫn pending | [Mở](v1_history/2026-08-28-google-oauth-callback-lifecycle-fix.md) |
| 2026-08-28 | Supabase client key and Google Sign-In configuration audit | `AUDIT` | Current client/EAS values are publishable; legacy service-role history exposure remains a security blocker; Google provider/device UAT pending | [Mở](v1_history/2026-08-28-supabase-key-google-config-audit.md) |
| 2026-08-28 | Google Sign-In end-to-end closeout | `IMPLEMENTATION` | Callback hardening and backend-error distinction pass locally; Google provider/device configuration and 14-case UAT remain blocked | [Mở](v1_history/2026-08-28-google-sign-in-closeout.md) |
| 2026-08-29 | Hoàn thiện UX password/profile và sửa recovery callback | `REVIEW` | Recovery null/deep-link race, PKCE/token dedupe, Google-only password status/create flow và phone disclosure; mobile gates pass, Android email-link UAT pending | [Mở](v1_history/2026-08-29-password-profile-recovery-ux.md) |
| 2026-08-26 | Google Play Closed Testing audit | `REVIEW` | P0/P1 local stabilization complete; production API, provider config, migration and signed-artifact E2E remain blocked | [Mở](v1_history/2026-08-26-google-play-closed-testing-audit.md) |
| 2026-08-27 | Production stabilization follow-up | `REVIEW` | Background model warm-up và auth callback/backend retry đã có local evidence; Render health, deployed link, provider/migration/signed UAT vẫn blocked | [Mở](v1_history/2026-08-26-google-play-closed-testing-audit.md#i-production-stabilization-follow-up--2026-08-27) |
| 2026-08-25 | Google Play account deletion implementation | `IMPLEMENTATION` | FastAPI public route and deletion flows complete locally; production deploy/route and retention alignment remain blocked | [Mở](v1_history/2026-08-25-account-deletion-google-play.md) |
| 2026-08-24 | AI Coach conversational V2 review | `REVIEW` | Authenticated context, Redis state/idempotency, tools, safety, rollout and 24-case evidence; device/live-model UAT pending | [Mở](v1_history/2026-08-24-ai-coach-conversational-v2.md) |
| 2026-08-24 | Recommendation Engine + AI Coach implementation | IMPLEMENTATION | Deterministic safety/ranking pipeline; automated/runtime evidence passed, device UAT pending | [Mở](v1_history/2026-08-24-recommendation-engine-ai-coach.md) |
