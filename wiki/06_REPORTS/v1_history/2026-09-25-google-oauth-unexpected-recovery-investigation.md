# Google OAuth unexpected password-recovery investigation

> 2026-09-25 · Record: REVIEW · Scope: Google OAuth email A followed by unsolicited Supabase recovery email to email B · Source: HEAD `b076fd65f0c086e207b0066a248e67018a374ba7`, Git history, repository-wide call-site/storage scan and executed local tests; no incident Supabase audit log or production build fingerprint

## Kết luận

`BUG-2026-027` là finding High và giữ `IN_PROGRESS`. Source hiện tại chứng minh Google OAuth không gọi password recovery, auth listener không map `SIGNED_IN` sang `PASSWORD_RECOVERY`, backend sync/onboarding không có API gửi email, và không có persisted email key được dùng làm recovery recipient.

### Runtime follow-up · 2026-10-01

Lần tái hiện mới trên Android đã chốt chuỗi sự kiện `SIGNED_IN` → Supabase session ready → backend sync → HTTP `409 device_transfer_required`. Không có `PASSWORD_RECOVERY` trong trace. Đây là lỗi UX riêng: challenge chuyển thiết bị bị phân loại nhầm thành backend unavailable và được theo dõi ở `BUG-2026-028`; nó không cung cấp bằng chứng rằng Google đã kích hoạt recovery email của `BUG-2026-027`. Bản vá và evidence nằm trong [report riêng](2026-10-01-google-device-transfer-routing-fix.md).

Repo chỉ có một call site có thể gửi recovery email: submit chủ động trên màn Forgot Password. Recipient expression là `email.trim()`, trong đó `email` là React state cục bộ khởi tạo `""` và chỉ được `Input.onChangeText` cập nhật. Do đó, nếu email B do HEAD này gửi thì B phải đến từ input của Forgot Password trong một lần bấm submit riêng; nó không thể đến từ form Login, SecureStore, Zustand, backend profile hoặc Google session theo dataflow hiện tại.

Sự cố production cụ thể chưa thể gọi là root cause `CONFIRMED`: repo không có log của lần gửi email, Supabase Auth audit event, installed build/versionCode hay commit fingerprint. Không được sửa behavior trước khi chốt các bằng chứng này.

## 1. Google login flow hiện tại

Call chain chính xác:

1. `mobile/app/(auth)/login.tsx::handleGoogleLogin` chỉ gọi `signInWithGoogle()`; local state `email`/`password` không được truyền vào Google flow.
2. `mobile/stores/authStore.ts::signInWithGoogle` gọi `supabase.auth.signInWithOAuth({ provider: "google" })`, mở browser và chuyển callback URL sang `completeGoogleOAuth`.
3. `mobile/lib/google-oauth.ts::complete` chỉ chấp nhận Google callback route, sau đó dùng `exchangeCodeForSession(code)` hoặc `setSession({ access_token, refresh_token })`.
4. Session từ Supabase được chuyển thẳng vào `onSessionReady`; store ghi `session` và `supabaseUser` từ `session.user`.
5. Cùng session được chuyển sang `syncBackend`; `postSyncUser` tạo `supabase_uid`, `email`, `name` từ `session.user`.
6. `POST /auth/sync` verify bearer token, yêu cầu body UID và email khớp verified token claims, rồi `get_or_create_user` ưu tiên stable `user_id`; email trùng với ID khác bị reject.
7. Root layout đợi `session` và `backendUser`; user chưa onboarding được chuyển tới Onboarding, user hoàn tất được chuyển tới tabs.

Không có nhánh nào trong chuỗi này gọi `requestPasswordReset`, `resetPasswordForEmail`, `resend({ type: "signup" })` hay backend mail API.

## 2. Email A tồn tại ở đâu

Source of truth sau callback là `response.data.session.user.email`. `postSyncUser` dùng trực tiếp `session.user.email`, còn backend chỉ chấp nhận khi email này khớp claim của verified bearer token.

`CODE_CONFIRMED`: không có đoạn code đổi email A thành email B trong Google callback, store hay backend sync. `UNKNOWN` cho incident: không có runtime log nên chưa thể chứng minh `session.user.email === A` trong lần production đã báo cáo.

## 3. Email B tồn tại ở đâu

Nguồn B duy nhất có thể truy ra trong recovery sender của repo:

`ForgotPasswordScreen useState("")` → `Input.onChangeText(setEmail)` → `handleResetRequest()` → `requestPasswordReset(email)` → `resetPasswordForEmail(email.trim())`.

Repository scan loại trừ:

- Không có `AsyncStorage` usage trong auth flow.
- `SecureStore` chỉ là storage adapter cho Supabase persisted session; sender không đọc session/profile email.
- Auth Zustand store không dùng `persist`, `redux-persist`, `user_email`, `last_email` hay credentials key.
- Login form email là React state riêng; `handleGoogleLogin` không tham chiếu biến này.
- Backend database/profile không có recovery mail sender.

Kết luận này chỉ xác định provenance trong HEAD. Nguồn B của incident production vẫn `BLOCKED` cho tới khi Supabase audit event xác nhận request source, timestamp và target, đồng thời build fingerprint xác nhận binary đang chạy HEAD này.

## 4. Password reset được trigger ở đâu

| File | Function | Caller | Điều kiện | Recipient expression | Nguồn gốc |
| --- | --- | --- | --- | --- | --- |
| `mobile/stores/authStore.ts` | `requestPasswordReset` | `ForgotPasswordScreen.handleResetRequest` | User bấm submit; UI enable khi local email có `@` | `email.trim()` | Local React state của Forgot Password, chỉ từ `Input.onChangeText` |

Không tìm thấy call site thứ hai cho `resetPasswordForEmail`, `/auth/v1/recover`, `admin.generateLink`, `generateLink({ type: "recovery" })` hoặc backend equivalent.

`resendSignUpConfirmation(email)` là luồng verification riêng, dùng `supabase.auth.resend({ type: "signup" })`; nó không gửi recovery email.

## 5. Vì sao A login nhưng B nhận mail

Không có dataflow A → B trong source hiện tại.

- A: Google callback → Supabase session → `session.user.email` → verified backend sync.
- B: explicit Forgot Password input → local state → sole recovery sender.

Hai flow không chia sẻ email variable, storage key, profile lookup hay fallback. Việc hai sự kiện trùng thời điểm chưa là bằng chứng nhân quả. Cần provider audit log để biết recovery request đến từ installed client nào, một client/API caller khác, hay một build không khớp HEAD.

## 6. Account-linking issue

`CODE_CONFIRMED`: không có bằng chứng account linking gây recovery email trong repo. Backend map theo verified Supabase user ID; UID/email mismatch trả `403`, và email đã thuộc ID khác bị reject. Account/provider metadata có thể ảnh hưởng password UX nhưng không được dùng làm recovery recipient.

`UNKNOWN`: Supabase dashboard identity state, Auth hooks và audit events của hai account A/B không có trong workspace; chưa thể tuyên bố provider-side account linking đã được runtime-loại trừ.

## 7. Root cause classification

| Classification | Finding | Evidence |
| --- | --- | --- |
| `CONFIRMED` | HEAD không có Google/profile/backend-error → password recovery path. | Repository-wide call-site scan và exact call-chain inspection |
| `CONFIRMED` | Trong HEAD, recipient của sole recovery sender chỉ là local Forgot Password input. | `forgot-password.tsx` và `authStore.ts` |
| `HIGH CONFIDENCE` | Stale login form, persisted Zustand/Redux email, backend profile và application DB không phải nguồn B trong HEAD. | State/storage/database scan |
| `POSSIBLE` | Incident đến từ build khác HEAD hoặc một recovery request riêng ngoài Google call chain. | Production build ID và provider audit log chưa có |
| `UNKNOWN` | Caller chính xác đã yêu cầu recovery cho B trong incident. | Thiếu Supabase Auth audit event/request metadata |

Không finding nào đủ bằng chứng để gọi production root cause là `CONFIRMED`.

## 8. Minimal fix đề xuất, chưa thực hiện

Không đề xuất behavior patch khi caller chưa được chứng minh. Patch nhỏ nhất sau khi có approval là instrumentation an toàn và regression protection:

1. Tại `requestPasswordReset`, log marker gồm caller cố định `forgot_password_submit`, masked recipient và request correlation ID; không log token/password/full email.
2. Tại Google `onSessionReady`/backend sync, log masked `session.user.email` và opaque user-ID suffix để chứng minh A end-to-end.
3. Bổ sung dependency-level regression test chứng minh Google A, Google C, backend outage, logout→C và cold start đều có zero recovery-send invocation; chỉ explicit Forgot Password B được gửi.
4. Đối chiếu Supabase Auth audit timestamp với app marker và installed build fingerprint. Chỉ sửa call site/build/config được log chứng minh.

Không xóa hoặc vô hiệu hóa Forgot Password.

## 9. Regression test bắt buộc

| Scenario | Invariant |
| --- | --- |
| Google login A | Session/backend email là A; zero recovery request; A/B không nhận recovery email |
| Google login C sau A/B | C không reuse A/B state; zero recovery request |
| Email/password login | Login và verification behavior hiện hành không đổi |
| Explicit Forgot Password B | Chỉ lần bấm submit này gửi recovery tới B |
| Google login khi backend lỗi | Session/error handling hoạt động; zero recovery request |
| Logout A → Google C | Store/cache của A bị xóa; zero recovery request |
| Cold start | Restore đúng session; zero recovery request |

## Evidence

- Repository-wide `rg` cho `resetPasswordForEmail`, `forgotPassword`, `resetPassword`, `PASSWORD_RECOVERY`, `generateLink`, `type: "recovery"`, `/auth/v1/recover`: chỉ một email-sending call site.
- Repository-wide storage scan cho `AsyncStorage`, `SecureStore`, Zustand persist, Redux persist và email/credential keys: không có persisted recipient source trong auth flow.
- Git history scan từ lúc password recovery được thêm tới HEAD: Google OAuth và recovery sender vẫn là hai call chain tách biệt.
- `npm.cmd run test:v1`: PASS, `75/75`.
- `npm.cmd run typecheck`: PASS.
- `python -m pytest tests/test_auth.py -q`: PASS, `14/14`; có deprecation warnings không liên quan.
- Không có production/device/provider runtime test trong lần điều tra này.

## Remaining risks

- Chưa biết installed Android build/commit/versionCode của incident.
- Chưa có Supabase Auth audit event, request timestamp/correlation metadata hoặc dashboard Auth-hook configuration.
- Current logs không ghi marker khi recovery email được request, nên không thể nối incident với sole app call site.
- Workspace history từng chứa client auth configuration không phù hợp; report cấu hình 2026-08-28 đã theo dõi rủi ro đó. Finding này không chứng minh nó gây incident hiện tại.

## Liên kết owner

- [Bug/Success](../../04_QUALITY/BUGS.md)
- [Supabase integration](../../02_ARCHITECTURE/INTEGRATIONS.md)
- [Auth user flows](../../03_WORKFLOWS/USER_FLOWS.md)
- [Test matrix](../../04_QUALITY/TEST_MATRIX.md)
- [Previous password recovery report](2026-08-29-password-profile-recovery-ux.md)
- [Supabase/Google configuration audit](2026-08-28-supabase-key-google-config-audit.md)
