# Sửa callback Google OAuth bị mất sau Android reload

> 2026-08-28 · Record: REVIEW · Scope: mobile Google OAuth callback lifecycle, Supabase session establishment và backend sync · Source: source inspection, regression tests và local TypeScript/mobile gates

> Status: `PENDING_USER_TEST` · Local implementation and regression evidence pass; provider configuration và Android dev-client UAT vẫn cần xác nhận ngoài repository.

## Kết luận

Nguyên nhân gốc là callback chỉ được xử lý trong promise trả về bởi `WebBrowser.openAuthSessionAsync()`. Khi Android dev-client mở lại/rebundle JavaScript qua custom scheme `ainutrition://auth/callback`, runtime cũ bị mất nên promise không còn handler. Runtime mới khôi phục `SESSION_MISSING`, sau đó root guard đưa người dùng về Login vì chưa có route callback để tiêu thụ URL.

Luồng mới giữ nguyên Supabase Auth và thêm một điểm hoàn tất dùng chung:

```text
Google
  → Supabase callback
  → ainutrition://auth/callback
  → Expo Router /(auth)/auth/callback
  → shared Google callback completer
  → exchangeCodeForSession(code) hoặc setSession(access_token, refresh_token)
  → Supabase session + existing syncBackend(session)
  → root onboarding/Home decision
```

`Linking.useURL()`, `Linking.getInitialURL()` và URL event đều được chuyển vào cùng handler. Browser result cũng gọi handler đó, nên một callback không tạo exchange/sync lặp lại.

## Bảo vệ và hành vi lỗi

- Chỉ chấp nhận scheme `ainutrition`, path `auth/callback` và các tham số OAuth được hỗ trợ (`code`, `error`/`error_code` hoặc cặp token).
- Query và fragment đều dùng `parseAuthCallbackParams()` hiện có.
- PKCE code được exchange; implicit token fragment vẫn dùng `setSession()`.
- Session promise được cache riêng với completion promise. Nếu `/auth/sync` lỗi, session Supabase đã thiết lập vẫn được giữ và lần retry chỉ chạy lại backend sync, không exchange code lần nữa.
- `backendSyncPromise`/`backendSyncUserId` hiện có tiếp tục deduplicate các lần sync đồng thời.
- `BackendSyncError` được ném nguyên dạng để UI không báo nhầm là lỗi Google provider; không có thao tác sign-out/clear session khi backend network/5xx lỗi.
- Diagnostics chỉ ghi marker và mã phân loại an toàn: `GOOGLE_AUTH_CALLBACK_RECEIVED`, `GOOGLE_AUTH_CODE_FOUND`, `GOOGLE_AUTH_SESSION_READY`, `GOOGLE_AUTH_BACKEND_SYNC_START`, `GOOGLE_AUTH_SUCCESS`, `GOOGLE_AUTH_CALLBACK_ERROR`. Không ghi code, access token, refresh token, JWT hoặc secret.

## Files thay đổi

- `mobile/lib/auth-flow.ts` — thêm validation scheme/path/parameter cho Google callback.
- `mobile/lib/google-oauth.ts` — completer dùng chung, idempotency và retry-safe session/backend sequencing.
- `mobile/stores/authStore.ts` — thêm `completeGoogleOAuth(url)`; browser result gọi chung completer; auth state được cập nhật ngay khi session sẵn sàng.
- `mobile/app/(auth)/auth/callback.tsx` — route lifecycle-safe cho initial URL và URL event, hiển thị trạng thái/retry theo design system.
- `mobile/app/_layout.tsx` — cho phép callback route đi qua root auth guard.
- `mobile/locales/en/auth.json`, `mobile/locales/vi/auth.json` — copy thành công, link lỗi và retry callback.
- `mobile/tests/google-oauth.test.mjs` — regression A–F.
- `mobile/tests/release-safety.test.mjs` — static checks route lifecycle, parser và safe diagnostics.
- `mobile/tsconfig.json` — cho phép import `.ts` explicit để Node native test runner load module mới.

Không thay đổi `mobile/lib/supabase.ts`, authStore Supabase session logic ngoài wiring completer, `updatePassword()`, `changePassword()`, password recovery/email verification, backend API hoặc native configuration.

## Verification

- `npx.cmd tsc --noEmit` (mobile): **PASS**.
- `npm.cmd run test:v1` (mobile): **47/47 PASS**.
- `npm.cmd run i18n:check`: **PASS**.
- `npm.cmd run theme:check`: **PASS**.
- `npm.cmd run ui:check`: **PASS**.
- `python -m pytest tests/test_auth.py -q` (backend): **14 passed**; chỉ có warning dependency hiện có.

Regression mới bao phủ browser result, initial URL sau runtime restart, live URL event, duplicate delivery, URL không hợp lệ và backend unavailable sau khi session đã được thiết lập.

## Native/release boundary

`mobile/app.json` đã có scheme `ainutrition`; thay đổi chỉ là TypeScript/TSX/router và test config. **Không cần native rebuild cho patch này** và không chạy EAS Build, production build, deploy hay dashboard mutation. Android dev-client/provider UAT thực tế vẫn là bước xác nhận ngoài source.
