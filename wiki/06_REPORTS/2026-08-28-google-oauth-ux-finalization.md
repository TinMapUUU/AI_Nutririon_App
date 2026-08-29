# Hoàn thiện UX Google OAuth trước Closed Testing

> 2026-08-28 · Record: REVIEW · Scope: mobile Google OAuth account chooser, duplicate callback and Android lifecycle UX · Source: current mobile source, regression tests and local quality gates

> Status: `PENDING_USER_TEST` · Local implementation and automated evidence pass; signed Android dev-client UAT and provider/device boundary remain outside the repository.

Bug record: `BUG-2026-022` remains `IN_PROGRESS` until the Android dev-client UAT confirms the false-error flicker is gone.

## Kết luận

Hai vấn đề UX được xử lý trong phạm vi mobile, không thay đổi Supabase Auth, backend, redirect scheme hay native SDK:

1. Sau logout, request Google OAuth gửi `queryParams.prompt=select_account`, nên lần đăng nhập kế tiếp cho phép chọn lại tài khoản Google trong phiên browser hiện tại.
2. Callback lặp hoặc PKCE code đã được exchange không còn biến thành màn hình link hết hạn nếu Supabase đã có session hợp lệ. Completer dùng chung kiểm tra session hiện tại, giữ idempotency và route callback kiểm tra session truth trước khi commit lỗi hiển thị.

## Root cause và luồng trước/sau

- **Account reuse:** request trước đây không yêu cầu Google account chooser; browser có thể tiếp tục tài khoản gần nhất sau khi Mupy logout. Logout vẫn chỉ kết thúc Supabase session và xóa local user-scoped state.
- **False callback error:** Android có thể chuyển cùng callback qua browser result và Linking sau khi runtime reload. Promise exchange đầu tiên đã tiêu thụ code, lần xử lý thứ hai nhận lỗi code đã dùng và callback screen hiển thị invalid-link trước khi đọc session đã tồn tại.

Luồng sau:

```text
Google (prompt=select_account)
  → Supabase callback
  → ainutrition://auth/callback
  → browser result hoặc initial/live Linking URL
  → shared completer (PKCE exchange hoặc token fallback)
  → getSession fallback cho duplicate/already-consumed callback
  → onSessionReady → existing syncBackend(session) dedupe
  → root onboarding/Home decision
```

Provider errors, sai scheme/path, thiếu tham số hoặc callback exchange thất bại khi **không** có session vẫn hiển thị lỗi an toàn. Backend network/5xx vẫn giữ session và đi qua `BackendSyncError`/retry UX, không bị gắn nhầm là lỗi Google.

## Duplicate và diagnostics

`mobile/lib/google-oauth.ts` cache riêng session establishment và completion. Callback lặp khi completion đang chạy dùng lại promise; callback sau exchange kiểm tra `getCurrentSession`, phát marker `GOOGLE_AUTH_CALLBACK_DUPLICATE`, `GOOGLE_AUTH_CALLBACK_IN_FLIGHT` và `GOOGLE_AUTH_EXISTING_SESSION` khi có session. Thành công phát `GOOGLE_AUTH_CALLBACK_SUCCESS`/`GOOGLE_AUTH_SUCCESS`; stale UI phát `GOOGLE_AUTH_STALE_ERROR_IGNORED` và navigation phát `GOOGLE_AUTH_NAVIGATION_START`. Exchange/set-session failure cũng thử session truth trước khi báo lỗi. Không log code, access token, refresh token, JWT hoặc secret.

Callback screen dùng state machine `processing → success|error` với `completedRef`, `navigatingRef`, mounted guard và tập URL đã xử lý. Null initial URL hoặc app URL không liên quan chỉ giữ trạng thái processing; không commit lỗi. Mọi error branch đọc session lần cuối và bỏ qua stale error nếu success/navigation đã thắng.

## Logout boundary

`signOut()` không gọi Google global logout, revoke API, Firebase hoặc native Google SDK. Cookie/browser account selection thuộc provider; app chỉ sign out Supabase và reset state cục bộ theo user như trước.

## Files và phạm vi

- `mobile/stores/authStore.ts` — thêm `prompt=select_account`; wire `supabase.auth.getSession()` vào completer; giữ nguyên `changePassword`, recovery, verification, deletion và backend sync.
- `mobile/lib/google-oauth.ts` — duplicate/session fallback, marker allowlist và retry-safe completion.
- `mobile/app/(auth)/auth/callback.tsx` — đọc session truth trước khi hiển thị invalid-link sau race; cleanup listener/unmount giữ nguyên.
- `mobile/tests/google-oauth.test.mjs` — callback duplicate in-flight, existing session sau exchange failure, real failure không có session và provider denial.
- `mobile/tests/release-safety.test.mjs` — account chooser, duplicate diagnostics/session guard và logout boundary.

Không sửa backend, dashboard, secrets, `app.json` scheme, native Google SDK hoặc EAS configuration.

## Verification

- `npx.cmd tsc --noEmit`: **PASS**.
- `npm.cmd run test:v1`: **54/54 PASS**.
- `npm.cmd run i18n:check`: **PASS**.
- `npm.cmd run theme:check`: **PASS**.
- `npm.cmd run ui:check`: **PASS**.
- `git diff --check`: **PASS** (chỉ cảnh báo line-ending của Git).

Các regression A–J tương ứng với browser/initial/live callback, duplicate và in-flight sync, existing-session fallback, lỗi thật không có session, provider denial, invalid route, logout boundary và các static safety checks hiện có. Backend không bị chạm trong patch này nên không chạy lại backend auth riêng.

## UAT trước Closed Testing

Trên Android dev-client hiện tại, kiểm tra thủ công: logout Mupy → Google login hiển thị account chooser; chọn account A rồi logout → chọn account B; callback sau reload mở đúng route, không hiện false invalid-link; callback lặp không exchange/sync lần hai; backend tạm unavailable giữ session và cho retry; email/password, recovery, verification, change-password và deletion vẫn pass.

## Native/release boundary

`mobile/app.json` đã có scheme `ainutrition`; thay đổi chỉ là TS/TSX/tests. **Không cần native rebuild và không chạy EAS Build.** Provider dashboard, signed artifact và thiết bị Android thực vẫn là bước UAT ngoài repository.
