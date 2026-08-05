# Test matrix

> 2026-07-29 · Status: BLOCKED · Scope: P0 auth/payment/quota test evidence · Source: current test files and executed commands; backend dependencies missing

> 2026-07-30 · Status: TRIAGED · Scope: P0 auth security regression and backend evidence; historical 2026-07-29 blocked rows retained · Source: current test files and executed commands

> 2026-08-03 · Status: VERIFIED · Scope: RL-01/RL-03 Redis rate-limit atomicity and regression evidence · Source: executed backend/security closeout evidence and clean image

> 2026-08-03 · Status: VERIFIED · Scope: post-merge Ruff baseline and Redis AI rate-limit hosted CI · Source: master merge commits and user-provided GitHub Actions results

> 2026-08-05 · Status: VERIFIED · Scope: PAY-03 RevenueCat webhook/config closeout evidence · Source: owner-provided locked finding metadata and locked technical evidence

> 2026-08-05 · Status: IN_PROGRESS · Scope: subscription lifecycle MVP mitigation · Source: current mobile implementation, executed local checks and owner-provided Test Store observations

## Ma trận

| Feature/Bug | Scenario | Environment | Expected | Verification level | Result | Date |
|---|---|---|---|---|---|---|
| Backend suite | `python -m pytest tests -q` | Local Python | Collect và chạy backend tests | `STATIC_CHECKED` | `BLOCKED`: thiếu `httpx`, `pydantic_settings`; pytest cảnh báo `Unknown config option: asyncio_mode`; không có test pass/fail | 2026-07-29 |
| Auth | HS256 local, invalid token/remote fallback, ES256 JWKS trong `test_auth.py` | Source review; backend suite blocked | Test source bao phủ ba verification paths | `STATIC_CHECKED` | 6 test functions tồn tại; chưa `AUTOMATED_TESTED` trong phiên này | 2026-07-29 |
| Calorie/weight goal | Calculation scenarios trong `test_calorie_calculator.py` | Source review; backend suite blocked | Feasible/unrealistic/maintain/floor cases | `STATIC_CHECKED` | 4 test functions tồn tại; chưa chạy được | 2026-07-29 |
| Payment | Missing key, generic `503`, unknown product mapping trong `test_payments.py` | Source review; backend suite blocked | Không lộ config secret; unknown product không được map | `STATIC_CHECKED` | 3 test functions tồn tại; chưa chạy được | 2026-07-29 |
| Usage/quota | Policy limits, windows, structured `429`, API metadata, manifest sync trong `test_usage_service.py` | Source review; backend suite blocked | Contract test source khớp policy | `STATIC_CHECKED` | 14 test functions tồn tại; chưa chạy được | 2026-07-29 |
| AI scan | `backend/tests/test_ai_scan.py` | Repository | Có test route/quota/confirm nếu dùng làm coverage | `STATIC_CHECKED` | `NOT_COVERED`: file rỗng, 0 test function | 2026-07-29 |
| Food/Diary/Recipes | `backend/tests/test_foods.py` | Repository | Có test food/log/recipe nếu dùng làm coverage | `STATIC_CHECKED` | `NOT_COVERED`: file rỗng, 0 test function; không dùng làm indirect recipe evidence | 2026-07-29 |
| Mobile TypeScript | `npm.cmd run typecheck` | Local `mobile/node_modules` | `tsc --noEmit` exit 0 | `AUTOMATED_TESTED` | PASS | 2026-07-29 |
| Mobile i18n | `npm.cmd run i18n:check` | Local Node | UTF-8/resources/key consistency check exit 0 | `AUTOMATED_TESTED` | PASS | 2026-07-29 |
| Mobile quota UI | `npm.cmd run ui:check` | Local Node | Usage API/store, quota parser, paywall allowance wiring present; forbidden legacy copy absent | `AUTOMATED_TESTED` | PASS | 2026-07-29 |
| Mobile subscription contract | `npm.cmd run subscription:check` | Local Node | Product alias/current plan/retry contract assertions pass | `AUTOMATED_TESTED` | PASS | 2026-07-29 |
| Backend/mobile quota manifest | `npm.cmd run quota:check` | Local Node/Python script | Generated mobile manifest equals backend render | `AUTOMATED_TESTED` | PASS | 2026-07-29 |
| Native payment/runtime | Purchase, restore, cancellation, webhook/provider behavior | Development Build/provider environment | End-to-end behavior confirmed | `IMPLEMENTED` | `UNKNOWN`: không chạy device/provider test; không tạo UAT/Success | 2026-07-29 |
| `BUG-2026-001` P0 auth sync | JWT/body email và UID mismatch, email collision/no merge, legitimate account switch, new-user defaults | Local Python; ASGI/unit simulation | Identity chỉ từ verified JWT; mismatch `403`; không cross-account mutation | `AUTOMATED_TESTED` | `VERIFIED`: P0 regression 2 passed, auth 10 passed | 2026-07-30 |
| Backend suite (verification update) | `python -m pytest` | Local backend environment | Full backend regression suite passes | `AUTOMATED_TESTED` | `PASS`: 38 passed, 158 warnings | 2026-07-30 |
| Backend compile check | `python -m compileall app/ -q` | Local backend environment | No syntax/bytecode compilation errors | `STATIC_CHECKED` | `PASS`: exit code 0 | 2026-07-30 |
| Mobile auth contract check | `tsc --noEmit` | Not run; API/schema contract unchanged | Mobile compile remains outside this patch evidence | `UNKNOWN` | `NOT_RUN` by scope decision | 2026-07-30 |
| RL-01 fail-before | Real Redis ACL fault probe and focused integration subset | Redis thật, pre-fix | Counter không để lại TTL=-1 sau partial failure | `AUTOMATED_TESTED` | `FAIL-BEFORE`: 3 failed, 6 deselected | 2026-08-03 |
| RL-01/RL-03 real Redis | `pytest tests/test_rate_limit_redis.py -v` | Redis thật, DB test riêng | TTL invariant, ACL recovery, legacy repair, concurrency, fixed-window, 429 ordering | `AUTOMATED_TESTED` | `PASS`: 9 passed, 0 skipped | 2026-08-03 |
| Backend suite | `pytest -v` | Backend + Redis service | Full backend regression includes real-Redis file | `AUTOMATED_TESTED` | `PASS`: 51 passed, 1 skipped; mobile-manifest skip ngoài scope | 2026-08-03 |
| Clean-image targeted | `pytest tests/test_rate_limit.py tests/test_rate_limit_redis.py -v` | Clean image `sha256:d8e4bba6d114b5b09f17854908f5e18c42c19a8d6643a5a0cb24b9a9ecdefebb` + Redis 7 | Artifact contains scoped source/tests | `AUTOMATED_TESTED` | `PASS`: 14 passed, 0 skipped | 2026-08-03 |
| Clean runtime | `/health` và graceful shutdown | Clean image, local Docker runtime | Health and lifecycle complete without test residue | `RUNTIME_VERIFIED` | `PASS`: HTTP 200, exit 0, 0 keys/users left | 2026-08-03 |
| Ruff baseline hosted CI | Ruff E/F/W lint và backend tests | GitHub Actions sau merge `e21750e` | Không còn 22 baseline errors; backend không regression | `AUTOMATED_TESTED` | `PASSED`: lint và backend tests; `F821` 17, `F401` 4, `W292` 1 đã xử lý | 2026-08-03 |
| Rate-limit hosted integration | `pytest tests/test_rate_limit_redis.py -v` | GitHub Actions + Redis 7 sau merge `a4f7f9f` | Real-Redis suite bắt buộc, không skip | `AUTOMATED_TESTED` | `PASS`: 9 passed, 0 skipped | 2026-08-03 |
| Rate-limit hosted CI gates | Ruff và full backend tests | GitHub Actions sau merge `a4f7f9f` | Lint/test workflow hoàn tất | `AUTOMATED_TESTED` | `PASSED`: lint và backend tests | 2026-08-03 |
| PAY-03 RevenueCat webhook/config | Sandbox delivery qua public HTTPS, route, Authorization và secret boundary | RevenueCat Sandbox → public HTTPS → backend container | `POST /api/v1/payments/revenuecat/webhook` trả HTTP 200, không lộ secret | `RUNTIME_VERIFIED` | `PASS`: 8 request HTTP 200; Authorization probes pass; payment `3 passed`; secret không bị expose/track | 2026-08-05 |
| Subscription lifecycle MVP mitigation | Active/unknown guard, pre-purchase entitlement re-check, manage CTA, renew/expiry/Lifetime copy | Local TypeScript/Node contract checks | Không external purchase khi active/unknown; không advertise switch-plan; locale/type contracts hợp lệ | `AUTOMATED_TESTED` | `PASS`: `typecheck`, `i18n:check`, `subscription:check`, `ui:check`; Development Build UAT pending | 2026-08-05 |

## Evidence rules áp dụng

- File test tồn tại nhưng rỗng không phải coverage.
- Test source được đọc nhưng suite không chạy chỉ là `STATIC_CHECKED`, không phải `AUTOMATED_TESTED`.
- Mobile checks chỉ chứng minh command tương ứng exit 0 trong phiên này; không chứng minh runtime/device/production.
- P0 `BUG-2026-001` liên kết Bug/Success/Decision; không tạo UAT vì evidence chỉ là local ASGI/unit simulation, chưa có Supabase/RevenueCat production runtime.
