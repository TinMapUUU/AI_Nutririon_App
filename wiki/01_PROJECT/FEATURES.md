# Báo cáo chức năng

> 2026-09-11 · Status: PENDING_USER_TEST · Scope: Batch Food Scan queue, carousel and Save All · Source: current implementation and automated evidence

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: Recommendation Engine/AI Coach · Source: current implementation, migration and automated evidence

> 2026-07-29 · Status: DETECTED · Scope: features · Source: bootstrap

## Danh sách chức năng

| ID | Chức năng | Module | Status | Verification | Release readiness | Chi tiết |
|---|---|---|---|---|---|---|
<!-- WIKIQA:FEATURE_ROWS -->
| AD-MOB-FREE-01 | Google Mobile Ads cho tài khoản Free (gỡ SDK native, giữ JS stubs an toàn cho Closed Testing) | Mobile/Ads/Monetization | STUBBED_FOR_TESTING | tsc exit 0, mobile 79/79 pass, i18n/theme/subscription/quota gates pass | READY_CLOSED_TESTING | Đã gỡ SDK native để loại bỏ xung đột binary Kotlin 2.3.0 trên Play; thay bằng JS stubs an toàn; sẵn sàng tái kích hoạt khi chuẩn bị Open Testing |
| AI-SCAN-BATCH-01 | Batch Food Scan 1–5 ảnh với carousel ngang và Save All | Mobile/Backend/AI/Diary | IMPLEMENTED | Backend 36 focused + 144 broad; mobile 71/71 + gates | PENDING_USER_TEST | [Batch scan report](../06_REPORTS/v1_history/2026-09-11-batch-food-scan-fix.md) |
| NUT-UX-01 | Glance-first Home, Diary, Profile heatmap, preferences và AI Coach V2 | Mobile Nutrition | IMPLEMENTED | AI Coach 32/32; related suite 44/44; live structured provider smoke PASS | PENDING_USER_TEST | [AI Coach stability fix](../06_REPORTS/v1_history/2026-09-11-ai-coach-history-stability-fix.md) |
| REC-LIB-01 | Thư viện công thức quy mô lớn và bộ sưu tập local | Mobile Recipes | IMPLEMENTED | Type/i18n/theme + 16/16 mobile tests PASS | PENDING_USER_TEST | [Frontend](../02_ARCHITECTURE/FRONTEND.md#recipe-library-quy-mô-lớn--2026-08-21) |

## Recommendation Engine + AI Coach · 2026-08-24

> Status: PENDING_USER_TEST · Premium · Backend/mobile implemented

- Deterministic hard-safety/ranking over 24 verified-macro candidates; AI may explain/select only from the safe set.
- Server-owned Redis conversation TTL, request idempotency, intent-minimized context, bounded deep tools and one-retry safety validator.
- Configurable provider/model, fail-closed Coach rate limit, kill switch, allowlist/percentage rollout and shadow mode.
- Automated/local runtime evidence passed; paid live-model behavior, production rollout and device UAT remain pending.

## Nguyên tắc

Mỗi chức năng chi tiết nằm trong `features/`. Trang này chỉ là index.
