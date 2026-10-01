# Device-transfer email deep-link fix

> 2026-10-01 · Record: REVIEW · Scope: BUG-2026-029 Supabase magic-link redirect, callback and backend device transfer · Source: user Android real-email UAT, current source, executed mobile/backend tests and official Supabase documentation

## Kết luận

`BUG-2026-029` là finding High và giữ `IN_PROGRESS`. Lần đầu user mở email thật, Chrome kết thúc tại `https://nutritionhealth.id.vn/#...`. Sau exact-URL patch, email mới đã tự mở Mupy; root Linking nhận đúng transfer callback có `type` và access/refresh token pair, Supabase session được tạo thành công. Final `/auth/sync` vẫn trả `409 device_transfer_required`. Không ghi lại token hoặc full email.

Mobile đã được sửa để nhận PKCE code, token hash và access/refresh token fragment trên đúng route `ainutrition://transfer-device`, kể cả Linking event đến trước khi route mount. Redirect hiện là URL exact, không chứa PII, và provider handoff đã runtime PASS. Backend patch bảo toàn proof claims qua live Supabase verification; commit `12bce56` đã push lên `origin/master`, còn end-to-end chờ Render rollout được nhận diện và email mới.

## Root cause

1. Provider redirect không được áp dụng và fallback về Site URL. Mobile đã gửi `ainutrition://transfer-device?email=...`, không trùng URL exact `ainutrition://transfer-device` được hướng dẫn trong Supabase Redirect URLs. Đây là sai lệch source-confirmed; email không cần thiết trong callback vì identity đã nằm trong verified session.
2. Client Transfer Device trước patch chỉ đọc Router `code` và gọi `exchangeCodeForSession`; URL thật dùng fragment token. Nhánh này không thể hoàn tất dù provider mở đúng app.
3. Backend `/auth/sync` gọi `verify_supabase_token_remotely` để yêu cầu live session. Supabase `/auth/v1/user` trả identity nhưng helper chỉ dựng lại identity/confirmation fields, làm rơi JWT `amr` và `iat`. `_is_email_otp_after_challenge` vì thế luôn false và trả 409 dù callback đã tạo session OTP hợp lệ.

Theo Supabase documentation, `redirectTo` phải khớp Redirect URLs allow-list; mobile custom scheme cần được đăng ký trong Auth settings. Với custom email template, `RedirectTo`/`ConfirmationURL` phải được giữ thay vì hard-code `SiteURL`.

## Thay đổi

- `auth-flow.ts`: validate app-owned transfer route, rebuild callback từ Router params và giữ callback transient first-valid-wins.
- Root layout: nhận transfer Linking event sớm mà không log/persist credential values.
- `supabase.ts`: hoàn tất transfer session qua shared code/token-hash/token-pair handler, chỉ chấp nhận email/magiclink type.
- `transfer-device.tsx`: gửi exact `ainutrition://transfer-device` không query email; consume root handoff, Router params, live URL hoặc initial URL; sync backend bằng verified session rồi vào Tabs.
- Regression tests khóa exact redirect không query/PII, route validation, callback formats, transient handoff và zero token logging.
- `security.py`: sau khi Supabase chấp nhận bearer token, đọc `amr`/`iat` từ cùng JWT, bắt buộc token `sub` khớp provider user ID rồi mới chuyển proof vào device policy. Session bị thu hồi, token malformed, thiếu proof hoặc mismatch vẫn fail closed.
- Backend regression giữ live-verification contract, kiểm tra OTP proof preservation và từ chối subject mismatch.

## Evidence

| Check | Kết quả |
| --- | --- |
| Real Android email link trước exact patch | `USER_FAILED`: Site URL/API 404; app không nhận transfer callback |
| Real email sau exact patch | `RUNTIME_VERIFIED`: Mupy mở; root nhận type + token pair; Supabase session thành công |
| Focused auth-flow/backend-sync/Google/release safety | 33/33 PASS |
| Full mobile `npm.cmd run test:v1` | 79/79 PASS |
| `npm.cmd run typecheck` | PASS |
| Android restart sau exact-URL patch | JS bundle mới chạy; restore session → backend 409 → Transfer Device đúng identity |
| Redirect source contract | exact `ainutrition://transfer-device`, không query/email: PASS |
| Production final sync sau valid callback | `USER_FAILED`: `/auth/sync` trả 409 |
| Backend auth/account/device focused tests | 29/29 PASS |
| Source delivery + availability | Commit `12bce56` trên `origin/master`; post-push production health HTTP 200 qua Render/Uvicorn, không có deployed revision |
| Backend production deploy + final transfer | `PENDING_USER_TEST` |

## Owner action và retest

1. Chờ/xác nhận Render rollout commit `12bce56` chứa `verify_supabase_token_remotely` mới; không cần migration.
2. Quay lại Transfer Device và tạo email mới sau deploy để `iat` nằm sau open challenge hiện hành.
3. Mở email mới trên cùng emulator. Expected: Mupy mở, callback được consume một lần, `/auth/sync` trả 200, old device bị thu hồi và app vào Onboarding/Home.

## Remaining risks

- Backend patch đã push nhưng production không công bố running commit; health 200 chỉ chứng minh availability, chưa chứng minh rollout.
- Chưa có real-provider proof rằng production token `amr` dùng method `otp`/`email`; code fail closed nếu provider trả method khác.
- Chưa có UAT xác nhận old device bị thu hồi và current device trở thành active sau deploy.
- `BUG-2026-027` về unexpected password-recovery email là investigation độc lập.

## Liên kết owner

- [Bug/Success](../04_QUALITY/BUGS.md)
- [Integrations](../02_ARCHITECTURE/INTEGRATIONS.md)
- [Backend](../02_ARCHITECTURE/BACKEND.md)
- [API flow](../02_ARCHITECTURE/API_FLOW.md)
- [User flows](../03_WORKFLOWS/USER_FLOWS.md)
- [Test matrix](../04_QUALITY/TEST_MATRIX.md)
- [User acceptance](../04_QUALITY/USER_ACCEPTANCE.md)
