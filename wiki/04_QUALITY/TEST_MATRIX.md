# Test matrix

> 2026-07-29 · Status: BLOCKED · Scope: P0 auth/payment/quota test evidence · Source: current test files and executed commands; backend dependencies missing

> 2026-07-30 · Status: TRIAGED · Scope: P0 auth security regression and backend evidence; historical 2026-07-29 blocked rows retained · Source: current test files and executed commands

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

## Evidence rules áp dụng

- File test tồn tại nhưng rỗng không phải coverage.
- Test source được đọc nhưng suite không chạy chỉ là `STATIC_CHECKED`, không phải `AUTOMATED_TESTED`.
- Mobile checks chỉ chứng minh command tương ứng exit 0 trong phiên này; không chứng minh runtime/device/production.
- P0 `BUG-2026-001` liên kết Bug/Success/Decision; không tạo UAT vì evidence chỉ là local ASGI/unit simulation, chưa có Supabase/RevenueCat production runtime.
