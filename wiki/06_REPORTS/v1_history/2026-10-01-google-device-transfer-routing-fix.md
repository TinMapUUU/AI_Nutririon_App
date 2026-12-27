# Google OAuth device-transfer routing fix

> 2026-10-01 · Record: REVIEW · Scope: BUG-2026-028 Google OAuth backend-sync 409 on Android · Source: user screenshot, connected-emulator ADB trace, current source patch and executed mobile checks

## Kết luận

`BUG-2026-028` đã được `RUNTIME_VERIFIED` cho cold-start restore; hai direct branch được `AUTOMATED_TESTED`. Google OAuth/Supabase thành công; production backend trả `409 device_transfer_required`. Mobile trước đây gom lỗi này vào `BackendSyncError` chung, và sau restart còn làm Tabs hiển thị màn Retry chung vì structured code không được giữ trong auth state.

Bản vá nhận diện mã lỗi có cấu trúc ở cả direct Login completion và callback route, rồi mở màn Transfer Device bằng email từ Supabase session vừa xác thực. Không có password-recovery call nào được thêm hoặc kích hoạt.

## Runtime evidence trước bản vá

ADB log trên Pixel emulator ghi nhận theo thứ tự:

1. `GOOGLE_AUTH_START` và browser OAuth hoàn tất.
2. Auth event `SIGNED_IN`, `hasSession=true`.
3. `GOOGLE_AUTH_SESSION_READY` và `GOOGLE_AUTH_BACKEND_SYNC_START`.
4. Backend sync attempt 1 nhận HTTP `409`.
5. Callback kết thúc với `backend_sync_failed`, `status=409`, `category=backend_sync`.

Source backend xác nhận `409` này được phát ra khi device hash hiện tại khác active device và request chưa có email-OTP challenge hợp lệ. Vì emulator đã nhận phản hồi có cấu trúc từ API, đây không phải DNS, timeout hay backend unavailable.

## Root cause

Backend thực thi đúng one-device policy. Mobile email/password login đã có nhánh `device_transfer_required`, nhưng Google handler và callback route chưa có nhánh tương đương. Một Supabase session hợp lệ vì vậy vẫn rơi vào alert lỗi dịch vụ chung.

## Thay đổi

- `mobile/app/(auth)/login.tsx`: trước nhánh backend-sync chung, nhận diện `device_transfer_required` và route sang `/(auth)/transfer-device`.
- `mobile/app/(auth)/auth/callback.tsx`: xử lý cùng mã lỗi trước quy tắc “session truth wins”, vì session hợp lệ không có nghĩa device challenge đã hoàn tất.
- `mobile/stores/authStore.ts`: giữ `backendSyncErrorCode` qua failure của restored-session sync và xóa nó khi sync thành công, logout hoặc identity thay đổi.
- `mobile/app/_layout.tsx`: root guard chuyển protected route sang Transfer Device khi restored session gặp `device_transfer_required`.
- Cả hai route chỉ lấy recipient từ `useAuthStore.getState().session.user.email`; không đọc local Login email.
- `mobile/tests/release-safety.test.mjs`: khóa invariant session-email và zero password-recovery call cho hai entry point.

## Evidence sau bản vá

| Check | Kết quả |
| --- | --- |
| Backend sync + Google OAuth + release safety focused tests | 24/24 PASS |
| Full mobile `npm.cmd run test:v1` | 76/76 PASS |
| `npm.cmd run typecheck` | PASS |
| Android force-stop/launch, restored session + backend 409 | `RUNTIME_VERIFIED`: Transfer Device hiển thị đúng authenticated identity; không gửi email |
| User-triggered OTP, same-device link và final sync | `PENDING_USER_TEST` |

## Security và identity invariant

Email A của authenticated Google session là source of truth duy nhất. Email B còn sót trong form Login, profile hoặc storage không được phép chọn transfer recipient. Transfer OTP chỉ được request sau thao tác rõ ràng của người dùng trên màn Transfer Device; `resetPasswordForEmail` không thuộc flow này.

## UAT còn lại

1. Bấm gửi verification trên màn Transfer Device đã được runtime-verified.
2. Mở newest transfer link trên cùng emulator và xác nhận app hoàn tất `/auth/sync` rồi vào Onboarding/Home.
3. Nếu email hoặc route khác kỳ vọng, giữ Metro/ADB markers không chứa token/full email và cập nhật `UAT-GOOGLE-02`.

## Remaining risks

- Real-email follow-up failed because Supabase redirected to the API Site URL instead of the app. Callback remediation and external configuration are tracked as [BUG-2026-029](2026-10-01-device-transfer-email-deep-link-fix.md).
- `BUG-2026-027` về unexpected recovery email vẫn là investigation độc lập; trace mới chỉ chứng minh lần này là device-transfer 409, không xác định caller của recovery incident cũ.

## Liên kết owner

- [Bug/Success](../../04_QUALITY/BUGS.md)
- [User acceptance](../../04_QUALITY/USER_ACCEPTANCE.md)
- [Test matrix](../../04_QUALITY/TEST_MATRIX.md)
- [Frontend](../../02_ARCHITECTURE/FRONTEND.md)
- [User flows](../../03_WORKFLOWS/USER_FLOWS.md)
