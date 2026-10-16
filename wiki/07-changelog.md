# Changelog

> 2026-10-16 · Status: FIXED · Scope: BUG-2026-042 Tinh chỉnh xác thực email (tách riêng email_not_confirmed, phân biệt rate limit user 60s vs rate limit project, gỡ lỗi mạng giả TypeError), chuẩn hóa ngôn ngữ ngặt nghèo (normalizeAuthLocale 'vi'|'en' duy nhất), lưu thống kê password reminder và has_password ở backend UserProfile (migration 018), luồng reauthentication OTP bảo mật khi đổi/tạo mật khẩu, gỡ offlineAccess ở native Google Sign-In · Source: Phase 5B release hardening review; automated test suites, typecheck, contract checks
- 2026-10-16 — Hoàn thiện Phase 5B tinh chỉnh xác thực, chuẩn hóa locale, backend password columns và reauth OTP (`BUG-2026-042`):
  1. Tinh chỉnh `mobile/lib/email-verification.ts`: tách bạch mã lỗi `email_not_confirmed` khỏi `already_confirmed`; phân biệt rõ giới hạn tần suất 60s của user (`rate_limit_user`) và giới hạn theo giờ của project (`rate_limit_project`); loại bỏ `err.name === "TypeError"` khỏi điều kiện nhận diện lỗi mạng.
  2. Tạo module `mobile/lib/locale-helper.ts` xuất hàm `normalizeAuthLocale`: chuẩn hóa ngặt nghèo mọi chuỗi bắt đầu bằng "vi" thành `"vi"`, mọi chuỗi khác thành `"en"`, ngăn chặn rò rỉ mã vùng ("vi-vn", "en-us") vào Supabase `user_metadata.locale`.
  3. Áp dụng `normalizeAuthLocale` thống nhất ở `signUp`, `setLocale`, Native Google Sign-In, và Web OAuth callback.
  4. Tạo Alembic migration `018_add_password_prompt_profile_columns.py` bổ sung 3 cột `has_password`, `password_prompt_count`, `password_prompt_last_at` vào bảng `user_profiles` backend; đồng bộ models, schemas Pydantic và mobile types `UserProfile`.
  5. Cập nhật `shouldShowPasswordReminder` ưu tiên dữ liệu `has_password` và lịch sử prompt từ backend user profile.
  6. Xây dựng luồng Reauthentication OTP bảo mật trên `mobile/app/change-password.tsx`: bắt lỗi `isReauthenticationNeededError`, gọi `supabase.auth.reauthenticate()`, hiển thị form OTP 6 số và xác thực trước khi cập nhật mật khẩu.
  7. Gỡ bỏ `offlineAccess: true` ở `GoogleSignin.configure(...)` trong `mobile/lib/google-signin.ts`.
  8. Kiểm thử toàn diện: 120/120 unit tests mobile PASS, `tsc --noEmit` PASS, 100% mobile contract checks PASS, 6/6 email templates PASS, 181 backend tests PASS.

> 2026-10-15 · Status: FIXED · Scope: BUG-2026-041 Password Reminder Banner cho tài khoản Google-only trên Home, chuyển số điện thoại thành tùy chọn khi đăng ký (không gây hiểu nhầm xác thực OTP) và bổ sung gợi ý phục hồi mật khẩu qua email · Source: Người dùng đăng nhập hoàn toàn bằng Google không có mật khẩu độc lập, dễ bị khóa nếu mất phiên Google; số điện thoại bị bắt buộc trong khi chưa có dịch vụ SMS/OTP và Settings hiển thị nhãn xác thực sai
- 2026-10-15 — Triển khai banner nhắc tạo mật khẩu cho tài khoản Google và chuyển số điện thoại thành tùy chọn (`BUG-2026-041`):
  1. Xây dựng module kiểm tra tần suất thông minh `mobile/lib/password-reminder.ts`: chỉ kích hoạt với tài khoản đăng nhập thuần Google (`isGoogleOnlyUser`), tài khoản tạo được ít nhất 2 ngày (`MIN_ACCOUNT_AGE_MS`), chu kỳ nhắc lại tối thiểu 7 ngày (`REMINDER_INTERVAL_MS`), và tối đa 3 lần nhắc (`MAX_REMINDER_COUNT`).
  2. Xây dựng `mobile/lib/password-reminder-storage.ts` lưu trữ bền vững trạng thái số lần và thời điểm nhắc (`loadPasswordReminderStats`, `dismissPasswordReminder`) thông qua `secureStorage`.
  3. Tạo component giao diện `PasswordReminderBanner` (`mobile/components/auth/PasswordReminderBanner.tsx`) với phong cách trực quan, hỗ trợ nút "Để sau", nút đóng và CTA "Thiết lập mật khẩu" dẫn trực tiếp đến `/change-password?mode=create`.
  4. Nhúng banner vào màn hình chính `mobile/app/(tabs)/index.tsx` dưới khu vực AdBanner.
  5. Cải tiến form đăng ký `mobile/app/(auth)/register.tsx`: đổi nhãn số điện thoại thành "Số điện thoại (tùy chọn)", chỉ validate regex khi người dùng có nhập, bỏ chặn đăng ký khi để trống.
  6. Gỡ bỏ huy hiệu xác thực giả (`verified`) đối với số điện thoại trong `mobile/app/settings.tsx`, bảo vệ tính minh bạch khi hệ thống chưa tích hợp cổng SMS/OTP.
  7. Bổ sung ghi chú `googleBackupHint` ở `mobile/app/change-password.tsx` hướng dẫn tài khoản Google luôn có thể phục hồi/tạo mật khẩu qua email bằng tính năng "Quên mật khẩu".
  8. Bản địa hóa toàn bộ chuỗi UI sang tiếng Việt và tiếng Anh (`settings.json`, `auth.json`).
  9. Bổ sung bộ kiểm thử tự động `mobile/tests/password-reminder-and-phone.test.mjs` (8 test cases). Toàn bộ 117/117 mobile unit tests PASS, `tsc --noEmit` PASS, 100% contract checks PASS, backend pytest 181 PASS.

> 2026-10-15 · Status: FIXED · Scope: BUG-2026-040 Đồng bộ ngôn ngữ app (vi/en) vào Supabase user_metadata (signUp, setLocale, Google Auth), bộ 6 email template song ngữ Mupy theo chuẩn Go template và script kiểm tra check_email_templates.py · Source: Supabase gửi email mặc định tiếng Anh và mang nhãn Supabase; thiếu locale trong signUp và khi đổi ngôn ngữ dẫn đến reset password rơi về tiếng Anh
- 2026-10-15 — Triển khai giải pháp đồng bộ ngôn ngữ người dùng và 6 template email song ngữ (`BUG-2026-040`):
  1. Cập nhật hàm `signUp` trong `mobile/stores/authStore.ts`: tự động truyền `locale: getCurrentAppLanguage()` vào `options.data` để Supabase lưu ngôn ngữ của người dùng vào `user_metadata.locale` ngay khi đăng ký.
  2. Nâng cấp hàm `setLocale` trong `mobile/stores/authStore.ts`: khi người dùng đã đăng nhập và đổi ngôn ngữ trong Cài đặt, hệ thống tự động gọi `supabase.auth.updateUser({ data: { locale: normalizedLocale } })` để cập nhật `user_metadata.locale`, đảm bảo các email phát sinh sau này (như Reset password, Change email) luôn hiển thị đúng ngôn ngữ mới.
  3. Hoàn thiện đồng bộ `locale` cho tài khoản Google Sign-In ở cả chế độ Native (`signInWithGoogle`) và Web OAuth fallback (`onSessionReady`).
  4. Tạo thư mục tài liệu và template chuẩn `docs/email-templates/` chứa 6 mẫu email HTML song ngữ Mupy (`confirm-sign-up`, `invite-user`, `magic-link-or-otp`, `change-email-address`, `reset-password`, `reauthentication`) và file tiêu đề `subjects.json`.
  5. Thiết kế template tuân thủ chặt chẽ cú pháp Go template của Supabase: `{{ if and .Data.locale (eq .Data.locale "vi") }} ... {{ else }} ... {{ end }}`, CSS inline an toàn cho mobile email client, màu thương hiệu `#2E9E6B`, footer "Mupy by Sunn Labs", 100% không chứa từ "Supabase".
  6. Soạn thảo `docs/email-templates/README.md` hướng dẫn chi tiết các bước cho Owner dán từng template và subject vào Supabase Dashboard (Authentication -> Email Templates).
  7. Bổ sung script kiểm tra tự động `scripts/check_email_templates.py` kiểm tra cấu trúc if/else/end, biến bắt buộc, nhánh tiếng Việt và loại trừ chữ "Supabase".
  8. Bổ sung bộ kiểm thử `mobile/tests/email-template-locale.test.mjs` (4 test cases kiểm tra truyền locale ở signUp, setLocale, Google auth và kiểm tra template). Toàn bộ 109/109 tests mobile PASS, `tsc --noEmit` PASS, 100% contract checks PASS, `check_email_templates.py` 6/6 PASS, backend pytest 181 PASS.

> 2026-10-15 · Status: FIXED · Scope: BUG-2026-039 Countdown đếm ngược 60s cho nút gửi lại email xác nhận (verify-email), phân loại lỗi chi tiết (Rate Limit 429, Already Confirmed, SMTP 500, Network Offline), loại bỏ hoàn toàn thương hiệu Supabase ở UI copy và bảo vệ PII trong log · Source: Resend SMTP áp dụng giới hạn tối thiểu 60s/lần gửi; người dùng bấm liên tục gây 429 không rõ nguyên nhân; copy cũ còn chứa tên Supabase
- 2026-10-15 — Triển khai giải pháp đếm ngược gửi lại email xác nhận, phân loại lỗi và làm sạch thương hiệu Supabase (`BUG-2026-039`):
  1. Thêm bộ đếm ngược 60 giây (`countdown`) trên màn hình `mobile/app/(auth)/verify-email.tsx`: tự động kích hoạt 60s khi người dùng vừa đăng ký thành công chuyển sang, hoặc sau khi bấm gửi lại email.
  2. Nút "Gửi lại email xác nhận" chuyển thành "Gửi lại sau 59s" ("Resend in 59s") và bị vô hiệu hóa trong suốt thời gian đếm ngược, ngăn chặn việc bấm liên tục gây lỗi Rate Limit của Resend SMTP.
  3. Bổ sung module `mobile/lib/email-verification.ts` phân loại chi tiết các trường hợp lỗi từ backend/Supabase:
     - `rate_limit` (HTTP 429 / `over_email_send_rate_limit`): hiển thị thông báo đợi 60s và kích hoạt lại countdown.
     - `already_confirmed`: thông báo email đã xác nhận, hướng dẫn người dùng quay lại đăng nhập.
     - `smtp_error` (HTTP 500 / lỗi giao vận SMTP): hiển thị thông báo lỗi máy chủ gửi email thay vì báo chung chung.
     - `network_error`: hiển thị thông báo mất kết nối mạng.
  4. Nâng cấp `resendSignUpConfirmation` trong `mobile/stores/authStore.ts`: bổ sung diagnostic logs `EMAIL_RESEND_START`, `EMAIL_RESEND_SUCCESS`, `EMAIL_RESEND_ERROR` chỉ ghi `code` và `status`, tuyệt đối không ghi email hay PII ra console/log.
  5. Rà soát và loại bỏ 100% các chuỗi chứa tên "Supabase" hiển thị cho người dùng trong `mobile/locales/vi/auth.json` và `mobile/locales/en/auth.json` (`backendUnavailableMessage`), thay bằng "Mupy".
  6. Bổ sung bộ kiểm thử `mobile/tests/email-verification.test.mjs` (8 test cases kiểm tra phân loại lỗi, format tin nhắn, kiểm tra PII safety và audit sạch thương hiệu Supabase). Toàn bộ 105/105 tests mobile PASS, `tsc --noEmit` PASS, 100% contract checks PASS, backend pytest 181 PASS.

> 2026-10-15 · Status: FIXED · Scope: BUG-2026-038 Triển khai Google Sign-In native bằng @react-native-google-signin/google-signin và Supabase signInWithIdToken, giữ web OAuth fallback bằng GOOGLE_SIGNIN_MODE, đồng bộ app locale vào user_metadata và phân loại lỗi rõ ràng (PLAY_SERVICES_NOT_AVAILABLE, DEVELOPER_ERROR, NETWORK_ERROR, silent cancel) · Source: Chrome Custom Tab bị kill khi người dùng chuyển sang Gmail/Authenticator 2FA; giải quyết triệt để ở tầng native với Play Services token và fallback cấu hình
- 2026-10-15 — Triển khai giải pháp Google Sign-In Native thay thế Custom Tab trên Android (`BUG-2026-038`):
  1. Cài đặt thư viện `@react-native-google-signin/google-signin@16.1.5` tương thích Expo SDK 54, React Native 0.81.5 và kiến trúc New Architecture (`newArchEnabled=true`).
  2. Bổ sung module helper `mobile/lib/google-signin.ts` bọc `GoogleSignin` native của Play Services, tích hợp kiểm tra Play Services, phân loại lỗi chi tiết (`isGooglePlayServicesError`, `isGoogleDeveloperError`, `isGoogleSignInCancelled`, `isNetworkError`).
  3. Cung cấp cờ cấu hình `GOOGLE_SIGNIN_MODE` ("native" hoặc "web_fallback") cho phép chuyển đổi linh hoạt hoặc tự động fallback sang WebBrowser OAuth nếu chạy trong môi trường không có native module hoặc chưa cấu hình `webClientId`.
  4. Nâng cấp hàm `signInWithGoogle()` trong `mobile/stores/authStore.ts`: ở chế độ native, lấy `idToken` từ Google Play Services và xác thực vào Supabase qua `supabase.auth.signInWithIdToken({ provider: "google", token: idToken })`.
  5. Sau khi đăng nhập Google thành công, tự động đồng bộ ngôn ngữ ứng dụng (`appLocale = getCurrentAppLanguage()`) vào trường `user_metadata.locale` của Supabase để các email và thông báo tiếp theo hiển thị đúng ngôn ngữ.
  6. Tối ưu UX tại `mobile/app/(auth)/login.tsx`: xử lý hủy đăng nhập (`SIGN_IN_CANCELLED`) hoàn toàn êm dịu (silent cancel), không bật popup làm phiền; hiển thị thông báo localized rõ ràng khi gặp lỗi Play Services, cấu hình SHA-1 / Client ID (Developer Error) hoặc mất kết nối mạng.
  7. Đồng bộ chuỗi UI qua i18n (`mobile/locales/vi/auth.json` và `mobile/locales/en/auth.json`), bổ sung 10 automated unit test cases trong `mobile/tests/google-signin.test.mjs`. Toàn bộ 97/97 tests mobile PASS, `tsc --noEmit` PASS, 100% contract checks PASS, backend pytest 181 PASS.

> 2026-10-15 · Status: PENDING_USER_TEST · Scope: BUG-2026-037 Sửa lỗi bàn phím Android che khuất ô nhập và nút submit trên 5 màn hình Auth bằng AuthScreenWrapper và react-native-keyboard-controller · Source: user report, bàn phím ảo che khuất form Auth trên Android edge-to-edge
- 2026-10-15 — Triển khai giải pháp chống che khuất bàn phím toàn diện trên Android Edge-to-Edge (`BUG-2026-037`):
  1. Cài đặt và tích hợp `react-native-keyboard-controller@1.22.7` cùng config plugin trong `mobile/app.json`.
  2. Bọc toàn bộ ứng dụng trong `<KeyboardProvider statusBarTranslucent navigationBarTranslucent>` tại `mobile/app/_layout.tsx`, đồng bộ hoàn hảo với cấu hình `edgeToEdgeEnabled=true` trong `mobile/android/gradle.properties`.
  3. Xây dựng component dùng chung `AuthScreenWrapper` (`mobile/components/auth/AuthScreenWrapper.tsx`) tích hợp `KeyboardAwareScrollView` với khoảng đệm `bottomOffset={spacing.xl}`, `keyboardShouldPersistTaps="handled"`, và gỡ bỏ hoàn toàn hardcode `paddingBottom: 140/160`.
  4. Thay thế padding cố định bằng khoảng đệm động thông minh dựa trên `useSafeAreaInsets`: `paddingBottom = insets.bottom + spacing.xl`, `paddingTop = Math.max(insets.top, spacing.lg)` giúp hiển thị an toàn trên mọi kích thước màn hình và tai thỏ.
  5. Cung cấp cờ cấu hình `AUTH_KEYBOARD_MODE` hỗ trợ fallback an toàn về `KeyboardAvoidingView` với behavior chuẩn hệ điều hành ("height" trên Android, "padding" trên iOS).
  6. Áp dụng `AuthScreenWrapper` đồng bộ trên toàn bộ 5 màn hình auth (`register`, `login`, `forgot-password`, `reset-password`, `verify-email`).
  7. Bổ sung test tự động `mobile/tests/auth-screen-wrapper.test.mjs` (3 test cases kiểm tra hợp đồng cấu trúc và việc áp dụng trên 5 màn hình). Toàn bộ 87/87 mobile unit tests PASS, `tsc --noEmit` PASS, 100% contract checks PASS, backend pytest 181 PASS. Trạng thái thực tế: Chờ xác minh trên preview APK.

> 2026-10-15 · Status: FIXED · Scope: BUG-2026-036 Sửa lỗi Google OAuth trên Android khi xác thực 2 bước (2FA) qua Gmail/Authenticator làm đóng Custom Tab · Source: user report, người dùng đăng nhập/đăng ký bằng Google sau khi xác nhận 2 bước ở Gmail thì app bị báo lỗi không thể đăng nhập
- 2026-10-15 — Khắc phục triệt để lỗi đăng nhập/đăng ký Google OAuth khi xác thực 2 bước 2FA trên Android (`BUG-2026-036`):
  1. Khi người dùng chuyển app sang Gmail hoặc Authenticator để bấm xác nhận 2 bước, Custom Tab của trình duyệt trên nhiều dòng Android (Samsung, Xiaomi, Oppo...) bị đóng hoặc giải phóng tài nguyên nền, khiến `WebBrowser.openAuthSessionAsync` trả về `{ type: "cancel" }` hoặc `{ type: "dismiss" }`.
  2. Bổ sung cơ chế lưu trữ tạm thời `rememberPendingGoogleOAuthCallback` và `consumePendingGoogleOAuthCallback` trong `mobile/lib/auth-flow.ts`, kích hoạt ngay khi nhận callback qua `Linking.addEventListener("url")` tại root `mobile/app/_layout.tsx`.
  3. Bổ sung hàm `buildGoogleOAuthCallbackUrlFromRouteParams` nhằm tái tạo URL callback hợp lệ khi Expo Router bóc tách các tham số query (`code`, `access_token`, `refresh_token`) thành route parameters tại màn hình `mobile/app/(auth)/auth/callback.tsx`.
  4. Nâng cấp hàm `signInWithGoogle()` trong `mobile/stores/authStore.ts`: nếu Custom Tab trả về hủy/đóng, hệ thống lập tức kiểm tra callback tạm thời hoặc phiên xác thực đã được tạo qua `supabase.auth.getSession()` để hoàn tất đăng nhập thay vì quăng lỗi hay báo hủy sai.
  5. Chặn Alert "Đã hủy đăng nhập" giả lập tại `mobile/app/(auth)/login.tsx` khi phiên xác thực đã được tạo hoặc phục hồi thành công.
  6. Bổ sung 2 automated unit test cases mới trong `mobile/tests/auth-flow.test.mjs` bảo vệ luồng route param fallback và transient handoff.
  7. Kiểm thử: Mobile `test:v1` đạt 84/84 PASS (tăng từ 82), `tsc --noEmit` PASS, toàn bộ contract scripts (`i18n:check`, `theme:check`, `ui:check`, `subscription:check`, `quota:check`) PASS 100%.

> 2026-10-14 · Status: FIXED · Scope: BUG-2026-035 Sửa lỗi bàn phím Android che khuất ô nhập Auth, bổ sung feedback lỗi mật khẩu Đăng ký và xử lý Rate Limit gửi lại email · Source: user report, ảnh lỗi giao diện bàn phím che form đăng ký, nút Đăng ký vô hiệu hóa khi mật khẩu 4 ký tự; ảnh lỗi verify-email resend
- 2026-10-14 — Khắc phục triệt để lỗi UX và bàn phím trên các màn hình xác thực Android (`BUG-2026-035`):
  1. Loại bỏ cấu hình `justifyContent: "center"` với `flexGrow: 1` gây khóa cuộn và cắt xén nội dung khi bàn phím xuất hiện trên toàn bộ các màn hình auth (`register`, `login`, `forgot-password`, `reset-password`, `verify-email`).
  2. Bổ sung `paddingTop: spacing.xxl`, `paddingBottom: 140-160`, và `showsVerticalScrollIndicator={false}` để đảm bảo khi bàn phím ảo hiển thị, người dùng có thể cuộn tự do và các trường nhập mật khẩu, nút bấm submit luôn hiển thị rõ ràng trên bàn phím.
  3. Bổ sung `passwordError` inline màu đỏ ("Mật khẩu phải có ít nhất 8 ký tự.") ngay dưới ô mật khẩu trên màn hình `RegisterScreen` khi người dùng nhập mật khẩu chưa đủ 8 ký tự (giải quyết triệt để trường hợp người dùng nhập `tétr` bị tắt nút mà không hiểu nguyên nhân).
  4. Bổ sung validation chi tiết và thông báo Alert theo thứ tự (Họ tên, Email, Số điện thoại, Mật khẩu) trong `handleRegister()`.
  5. Nâng cấp hàm `handleResend()` trong `VerifyEmailScreen` để phân loại lỗi chính xác: thông báo rõ ràng khi gặp Rate Limit 60 giây của Supabase (`over_email_send_rate_limit` / HTTP 429) hoặc khi email đã được xác nhận trước đó (`already confirmed`).
  6. Đồng bộ toàn diện các khóa dịch mới `passwordTooShort`, `nameRequired`, `emailInvalid`, `resendRateLimit`, `alreadyConfirmed` trong cả hai bộ ngôn ngữ `mobile/locales/vi/auth.json` và `mobile/locales/en/auth.json`.
  7. Kiểm thử tự động: Mobile `tsc --noEmit` PASS, 82/82 mobile tests (`test:v1`) PASS, toàn bộ contract scripts (`i18n:check`, `theme:check`, `ui:check`, `subscription:check`, `quota:check`) PASS; Backend 181/181 tests PASS.

> 2026-10-12 · Status: VERIFIED · Scope: EAS Production Build versionCode 29 & Deploy GitHub master · Source: user request, commit d66d35f
- 2026-10-12 — Deploy mã nguồn lên GitHub (commit `d66d35f`) và hoàn tất tạo bản phát hành Production AAB trên EAS Build: Build ID `13d758c2-573e-4fdd-bbf5-aca5b16c9197`, `versionCode` 29 hoàn tất thành công. Bản AAB (`https://expo.dev/artifacts/eas/4QaeTAlGxS3npVlFdHOGUfw8roZoSBAVuon1ptugKWA.aab`) sẵn sàng tải và phát hành trên Google Play Console với đầy đủ bản vá luồng xác nhận email qua Web Bridge, Route Params, transient handoff và thương hiệu Mupy.

> 2026-10-11 · Status: FIXED · Scope: BUG-2026-034 Sửa lỗi luồng xác nhận email Android & cập nhật thương hiệu Mupy · Source: user report, ảnh lỗi web {"detail":"Not Found"} tại nutritionhealth.id.vn và màn hình verify-email; user request đổi copy Supabase -> Mupy
- 2026-10-11 — Khắc phục triệt để lỗi luồng xác nhận email đăng ký trên Android (`BUG-2026-034`):
  1. Thêm trang đích tĩnh Auth Bridge (`backend/app/static/auth-bridge.html` & `docs/auth-bridge.html`) phục vụ tại các route `/`, `/verify-email`, `/verify-email.html`, `/auth/callback`, `/reset-password` của FastAPI backend. Khi link xác nhận từ Supabase redirect về Site URL (`https://nutritionhealth.id.vn`), trang Auth Bridge sẽ tự động chuyển hướng sang Android Intent (`intent://verify-email...#Intent;scheme=ainutrition;package=com.ainutrition.app;end`) và cung cấp nút bấm rõ ràng "Mở ứng dụng Mupy" thay vì trả về lỗi 404 thô JSON `{"detail":"Not Found"}`.
  2. Bổ sung transient memory `rememberPendingEmailVerificationCallback` và `consumePendingEmailVerificationCallback` trong `mobile/lib/auth-flow.ts` và bắt sự kiện qua `Linking.addEventListener` tại `mobile/app/_layout.tsx`.
  3. Màn hình `VerifyEmailScreen` đọc đồng thời params từ Expo Router (`useLocalSearchParams`, `useGlobalSearchParams` qua `buildEmailVerificationCallbackUrlFromRouteParams`), URL tức thời và initial URL, ngăn ngừa việc Expo Router nuốt mất query params khi định tuyến ngầm.
  4. Hàm `establishEmailVerificationSession` trong `mobile/lib/supabase.ts` tự động gán fallback type `signup` cho `token_hash` khi param `type` bị thiếu, đồng thời cho phép tái sử dụng phiên hợp lệ hiện có nếu token đã được xác nhận trước đó.
  5. Thêm nút "Gửi lại email xác nhận" khi gặp liên kết hết hạn/lỗi trên `VerifyEmailScreen` để người dùng không bị kẹt.
  6. Thay đổi toàn bộ các nhãn thông báo hiển thị "Supabase đã gửi email xác nhận" thành "Mupy đã gửi email xác nhận" và các chuỗi liên quan trong `mobile/locales/vi/auth.json` và `mobile/locales/en/auth.json`.
  7. Kiểm thử: Mobile `tsc --noEmit` PASS, 82/82 mobile tests (`test:v1`) PASS, toàn bộ contract scripts (`i18n:check`, `theme:check`, `ui:check`, `subscription:check`, `quota:check`) PASS; Backend 181/181 tests PASS (bao gồm 9 test cases cho trang Auth Bridge).

> 2026-10-11 · Status: VERIFIED · Scope: [DRIFT FIX] Đồng bộ hóa toàn diện hệ thống wiki và hoàn thiện xử lý quyền truy cập AI Scan · Source: repository-wide audit, mobile/backend regression suites
- 2026-10-11 — [DRIFT FIX] Đồng bộ hóa wiki và hoàn thiện xử lý lỗi quyền: Đưa `BUG-2026-033` vào bảng Bug chính trong `wiki/04_QUALITY/BUGS.md`; bổ sung các kết quả đã xác minh (`PAY-03`, `AUTH-02`, `BUG-2026-032`, `BUG-2026-033`) vào `wiki/04_QUALITY/SUCCESS.md`; cập nhật ma trận kiểm thử cho `BUG-2026-032` và `BUG-2026-033` trong `wiki/04_QUALITY/TEST_MATRIX.md`; cập nhật trạng thái `AD-MOB-FREE-01` trong `wiki/01_PROJECT/FEATURES.md` (JS stubs cho Closed Testing); tinh chỉnh khối bắt lỗi quyền trong `mobile/app/(tabs)/scan.tsx` để phân biệt và thông báo Alert chính xác theo nguồn (Camera vs Thư viện ảnh) cùng khả năng chịu lỗi API level string/number. Toàn bộ các bộ kiểm thử tự động đều PASS: Mobile `tsc --noEmit`, 79/79 unit tests (`test:v1`), `i18n:check`, `theme:check`, `ui:check`, `subscription:check`, `quota:check`; Backend 175/175 tests pass.

> 2026-10-10 · Status: FIXED · Scope: Closed Testing build stabilization & Native AdMob Rollback (BUG-2026-033 preserved) · Source: EAS build Kotlin 2.3.0 metadata mismatch in Closed Testing
- 2026-10-10 — Tối ưu và dọn dẹp môi trường Thử nghiệm khép kín (Google Play Closed Testing): Gỡ bỏ triệt để thư viện native `react-native-google-mobile-ads` để loại bỏ xung đột binary metadata Kotlin (2.3.0 vs 2.1.20) và build Gradle crash; thay thế `AdBanner` và `useInterstitialAd` bằng JS stubs an toàn không tải SDK native trong giai đoạn thử nghiệm kín; bảo toàn nguyên vẹn bản sửa `BUG-2026-033` (quyền Camera, Photo Picker, fallback activity và intent `IMAGE_CAPTURE` trong `AndroidManifest.xml`). Mobile typecheck (`tsc --noEmit`) và 79/79 unit tests (`test:v1`) PASS. EAS Production Build (Build ID `32d2d373-eb23-48a6-8bae-e480ae37a5b5`) hoàn tất thành công, sinh bản AAB versionCode 26 sẵn sàng nộp Google Play Console.

> 2026-10-11 · Status: FIXED · Scope: BUG-2026-033 Sửa lỗi quyền Camera và Storage trên Android 9 (BlueStacks P64) & Android 10+ trong AI Scan · Source: user report, ảnh lỗi ExponentImagePicker.launchCameraAsync rejected (User rejected permissions) trên BlueStacks P64 dù đã cấp quyền Camera

- 2026-10-11 — Hoàn thiện sửa lỗi `BUG-2026-033`: Trên Android <= 9 (API <= 28, như BlueStacks P64), thư viện `expo-image-picker` bắt buộc cần cả quyền `WRITE_EXTERNAL_STORAGE` để lưu ảnh chụp tạm thời. Khắc phục bằng cách bỏ cờ `tools:node="remove"`, khai báo `WRITE_EXTERNAL_STORAGE` với `android:maxSdkVersion="28"` và `READ_EXTERNAL_STORAGE` với `android:maxSdkVersion="32"` trong `AndroidManifest.xml` (đảm bảo Android 9 hoạt động và không vi phạm chính sách Scoped Storage trên Google Play Android 10+); bổ sung kiểm tra quyền lưu trữ trước trên Android < 29 và bắt lỗi quyền thân thiện trong `mobile/app/(tabs)/scan.tsx`. Typecheck và 79/79 tests PASS. Kích hoạt EAS Production Build (Build ID `abe371a6-8b03-46aa-8414-8f1cf2116306`, versionCode 27).

> 2026-10-10 · Status: IMPLEMENTED · Scope: AD-MOB-FREE-01 Tích hợp Google Mobile Ads cho tài khoản Free · Source: user request, mobile AdMob integration with UX/privacy guards

- 2026-10-10 — Tích hợp Google Mobile Ads (`react-native-google-mobile-ads`) cho tài khoản Free: Banner Ads adaptive có khung giữ chỗ chống layout shift tại Home (dưới Overview) và Diary (giữa meal list và summary, cách xa nút bấm); Interstitial Ads có hook `useInterstitialAd` preload ngầm, kích hoạt sau khi lưu scan thành công và tại điểm chuyển tiếp khi bấm "Về nhật ký", miễn 3 lượt scan đầu (Grace Period), Frequency Capping 5 phút / tối đa 3 lần mỗi ngày theo giờ UTC+7 và chỉ ghi nhận cap khi `AdEventType.OPENED`; khởi tạo MobileAds với kiểm tra độ tuổi < 18 (COPPA/child-directed); ẩn hoàn toàn ads khi `isPremium` hoặc `backendEntitled`. TypeScript check, 79/79 mobile unit tests, i18n/theme/subscription/quota checks PASS.

> 2026-10-09 · Status: FIXED · Scope: BUG-2026-032 App icon Android không hiển thị sau khi cài từ Google Play · Source: user report, missing icon assets and config in app.json and native mipmap resources

- 2026-10-09 — Sửa lỗi `BUG-2026-032`: App icon không hiển thị sau khi cài ứng dụng từ Google Play Store. Đã bổ sung logo PNG 1024x1024 (`mobile/assets/icon.png`), foreground adaptive icon (`mobile/assets/adaptive-icon.png`), cấu hình `icon` và `android.adaptiveIcon` trong `mobile/app.json`, đồng thời sinh đầy đủ các tài nguyên mipmap native (`ic_launcher`, `ic_launcher_round`, `ic_launcher_foreground` ở các mức mdpi-xxxhdpi) và `mipmap-anydpi-v26` XMLs cho Android 8.0+. Script kiểm tra tự động Python PASSED.

> 2026-09-19 · Status: PENDING_USER_TEST · Scope: BUG-2026-026 responsive UI, safe area và Premium paywall · Source: current mobile patch, 75 tests, quality gates and Android bundle export

- 2026-09-19 — Chuẩn hóa safe area ở Auth/Tabs navigation group, bổ sung semantic typography/line-height, cho Dashboard wrap/co layout theo width và font scale, đưa CTA/legal của Paywall vào vùng cuộn và thêm regression contract. TypeScript, 75/75 mobile tests, i18n/theme/quota/subscription gates và Android bundle export PASS; native Gradle bị JVM daemon môi trường crash, device matrix còn pending. RevenueCat/product IDs/purchase logic không đổi. [Report](06_REPORTS/2026-09-19-responsive-ui-typography-fix.md).

> 2026-09-11 · Status: PENDING_USER_TEST · Scope: BUG-2026-025 AI Coach meal history and provider stability · Source: user Android screenshot, current source, 44 related tests and live OpenAI smoke

- 2026-09-11 — AI Coach nhận diện câu hỏi lịch sử bữa ăn, đọc tên/khẩu phần trực tiếp từ Diary theo ngày và meal type, sửa normalize tiếng Việt `đ`, chuyển JSON mode sang Pydantic Structured Outputs, tăng timeout mặc định 8→20 giây và bỏ fallback sai ngữ cảnh. Coach 32/32, related 44/44 và live provider smoke PASS; patch chưa deploy, Android UAT pending. [Report](06_REPORTS/2026-09-11-ai-coach-history-stability-fix.md).

> 2026-09-11 · Status: PENDING_USER_TEST · Scope: Batch Food Scan fixes, horizontal result UX and production rollout · Source: master c6a813f, automated verification, user Android UAT and production OpenAPI

- 2026-09-11 — Thêm batch scan 1–5 ảnh với ordered per-item status, quota N-image atomic reservation, nutrition fail-closed, idempotent confirm/Diary refresh, retry item lỗi, delete không refund và carousel swipe LEFT/RIGHT. Backend focused 36 và broad 144 pass; mobile 71/71 + type/i18n/theme pass. `master` đã fast-forward tới `c6a813f`; production OpenAPI đúng item schema; Android TEST A đã user-verified, TEST B–J còn pending.

> 2026-08-28 · Record: REVIEW · Scope: Google OAuth callback lifecycle fix · Source: current mobile source, regression tests and local QA gates

- 2026-08-28 - Finalize Google OAuth UX before Closed Testing: add Supabase `prompt=select_account`, make duplicate/already-consumed callbacks consult current session, enforce terminal `processing -> success|error` UI state and suppress stale errors, preserve backend-sync retry/idempotency and keep logout scoped to Supabase/local state. Mobile `test:v1` 54/54 plus type/i18n/theme/UI/diff gates pass; provider/device UAT pending; no native rebuild or EAS Build.

- 2026-08-28 - Fix Android Google OAuth callback loss after dev-client reload: add `/auth/callback` route consuming initial/live Linking URLs, route browser results through one validated idempotent completer, preserve Supabase session across backend outage and retry without code re-exchange. New callback regression coverage passes; mobile `test:v1` 47/47, type/i18n/theme/UI gates and backend auth 14 pass. No native rebuild/EAS Build or external mutation.

- 2026-08-28 - Google Sign-In callback hardening: shared query/fragment parser, required Supabase session, preserved PKCE/token fallback, safe allowlisted diagnostics, localized cancellation/retry copy and distinct backend-sync failure UX. Mobile typecheck, i18n/theme, 40/40 Node tests and backend auth 14/14 pass; provider/device UAT remains pending; no EAS Build or external mutation.

- 2026-08-28 — Mobile password fields thêm toggle `Eye`/`EyeOff` dùng chung trong `Input`, state độc lập từng field, nhãn accessibility VI/EN và touch target 48pt; áp dụng cho login/register/reset/change-password. `npx tsc --noEmit`, mobile `test:v1` (38/38) và `i18n:check` PASS; device/UAT còn pending, không chạy EAS Build.

- 2026-08-26 — Closed Testing audit sửa fail-closed AI/API, session/logout cache isolation, remote auth claims, Change Password, strict profile/scan validation, production EAS/legal config, branding và Android permissions; backend `136 passed, 2 skipped`, mobile `29/29` + gates PASS, Android manifest build PASS. Verdict vẫn `NOT READY`: direct Render timeout, migration/provider/EAS credentials và signed-artifact E2E `0/10` chưa xác minh. [Report](06_REPORTS/2026-08-26-google-play-closed-testing-audit.md).

- 2026-08-25 — FastAPI phục vụ trang xóa tài khoản tại `GET/HEAD /delete-account` và `.html` từ file nằm trong Docker context; local Uvicorn trả HTML 200, backend 129 tests pass. HTTPS production đã hợp lệ nhưng bản deploy hiện vẫn JSON 404; migration 017/deploy chưa chạy và Privacy Policy retention chưa khớp code.

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: AI Coach endpoint activation · Source: user screenshot and Docker runtime verification

- 2026-08-24 — `BUG-2026-011`: AI Coach localize mã ràng buộc như `gain_muscle` thành nhãn VI/EN, giữ nguyên chuỗi tùy chỉnh; Coach 27/27, mobile 22/22 và full backend Redis 113 pass + 1 skip; chờ device UAT.

- 2026-08-24 — AI Coach V2 thêm authenticated/minimized context, Redis TTL + idempotency, provider/tools có budget, safety retry/fallback, rate limit, rollout/shadow và mobile quick replies; 24/24 case, full backend 112 pass + 1 skip, mọi mobile gate pass; live-model/device UAT pending.

- 2026-08-24 — `BUG-2026-010`: nạp endpoint AI Coach mới và chuẩn hóa dị ứng `cá thu` thành nhóm `fish`; đúng hồ sơ lỗi chuyển từ 404/0 gợi ý sang 5 gợi ý an toàn, full backend 86 pass + 1 skip; chờ user nhấn Thử lại.

- 2026-08-24 — Recommendation Engine/AI Coach chuyển sang pipeline deterministic với hard allergy/diet gate, 20 ứng viên macro đã xác minh, structured reasons/session follow-up; thêm migration 016, editor 4 nhóm, recipe safety, 86 backend + 20 mobile tests pass, device UAT pending.

- 2026-08-24 — Profile thêm rolling heatmap 7 ngày và sheet đóng góp từ log thật; Free khóa vi chất, Premium chỉ đánh giá khi đủ coverage, không suy diễn UL; mobile gates, 20/20 tests và Android production export pass, device UAT pending.
- 2026-08-21 — Làm mới Home, Diary/Add Food, Profile, Preferences và AI Coach theo hướng glance-first; giữ nguyên API/entitlement/quota, không giả lập UL hoặc dữ liệu y tế; mobile gates và 16/16 tests pass, device UAT pending.
- 2026-08-21 — Recipe Library chuyển sang FlatList grid/list, thêm search/filter/sort, Recent, collection collage/detail và multi-select organizer lưu local theo user; type/i18n/theme và mobile 16/16 tests pass, device UAT pending.
- 2026-08-21 — Scan micronutrients: Premium bỏ khóa và hiển thị vitamin/khoáng chất GPT-4o theo khẩu phần, ẩn field `null`; Hạt điều/Cơm trắng emulator pass, backend 72 pass + 1 skip và mobile typecheck pass (Free UAT pending).
- 2026-08-21 — `BUG-2026-006`: thêm migration `015` và cache body Recipe VI/EN, dịch locale còn thiếu một lần, cập nhật trực tiếp modal; backend 72, mobile 8 và Android emulator VI→EN→VI pass, user retest pending.
- 2026-08-20 — V2 nutrition slice: migration `014`, sourced micronutrients, expandable Diary macros, Premium Coach/weekly report/recipe optimization, separate cuisine preferences and email-verified one-device transfer; automated/runtime checks pass, device UAT pending.

> 2026-08-10 · Status: VERIFIED · Scope: AUTH-02 verified JWT trust boundary · Source: current backend patch and executed Docker Compose test suite

> 2026-08-10 · Status: IN_PROGRESS · Scope: bounded SEC-01 non-payment error/log sanitization · Source: source grep and executed focused/Docker regressions

- 2026-08-10 — `AUTH-02`: `/auth/sync` lấy user ID, email và verification flags từ verified JWT, từ chối UID body/JWT không khớp bằng `403`, đồng thời đạt 12 auth tests và 53 Docker backend tests.
- 2026-08-10 — `SEC-01`: non-payment auth/AI responses dùng generic error codes, recipe logs chỉ giữ `user_id` suffix và bỏ label/dish name; focused 16 passed, Docker backend 57 passed và 1 skipped.
- 2026-08-10 — Mobile auth thêm email confirmation/resend và forgot/reset password qua Supabase deep link; `typecheck` và `i18n:check` PASS, provider/device UAT pending.
- 2026-08-11 — Mobile Dashboard: Cập nhật component "Tổng quan ngày" (Daily Overview) hỗ trợ biểu đồ khuyết 270° dạng Arc cho calo còn lại, thanh chọn thứ ngày (T2–T6) và 3 thanh tiến độ Dinh dưỡng (Protein, Carb, Fat) theo đúng thiết kế mẫu; `typecheck` PASS.
- 2026-08-18 — V1 stabilization: sửa Recipe accordion/VI-EN/legacy persistence, Home truth/cache/loading states, LAN native URL và Profile recommendation confirmation; thêm migration `013`, focused tests và [implementation report](06_REPORTS/2026-08-18-v1-stabilization-implementation.md). Device/UAT còn pending.
- 2026-08-18 — `BUG-2026-009`: xử lý schema drift Recipe bằng migration PostgreSQL `012 → 013`; Alembic current, ORM read của user bị ảnh hưởng và health đều pass; UI refresh còn chờ user xác nhận.
- 2026-08-21 — Diary liên kết vi chất từ AI scan vào từng món và tổng ngày; Premium xem đầy đủ theo khẩu phần, Free chỉ thấy khóa trong chi tiết món.
- 2026-08-21 — Mobile API bỏ phụ thuộc IP Wi-Fi cố định: ưu tiên public HTTPS, tự nhận host Expo khi đổi LAN và giữ bridge riêng cho Android emulator.

- 2026-08-27 — Production stabilization: backend chuyển Torch/model warm-up sang background one-shot có lock và `to_thread`, giữ `/health` nhẹ; mobile thêm centralized auth redirects, callback parser (PKCE/implicit/token_hash), bounded `/auth/sync` retry và diagnostic-safe errors. Local Docker `139 passed, 2 skipped`; mobile `38/38` + all contract gates PASS. Direct/custom production health vẫn timeout, không deploy/migrate production.
- 2026-08-29 - Sửa recovery deep-link race: reset screen chờ callback/session/PASSWORD_RECOVERY, chỉ nhận `ainutrition://reset-password`, hỗ trợ PKCE/token/token-hash, dedupe completion và kiểm tra `getSession()` trước lỗi; thêm Google-only `Not set`/Create password, phone `Not added`, create-password form, forgot-current-password action và provider-based status. Mobile `test:v1` 63/63, tsc/i18n/theme/UI/diff PASS; Android/email UAT pending; không backend/native/dashboard/secrets/EAS Build.
- 2026-08-29 - Bổ sung instrumentation-only `RECOVERY_*` markers cho route, auth guard, callback sources, session và exchange để bắt log UAT thật; không thay đổi behavior recovery và không log URL/token/password. Focused 11/11, full `test:v1` 66/66, typecheck/diff PASS; `adb`/device/email unavailable, Android cold/warm UAT vẫn pending.
- 2026-08-29 - Ghi nhận real Android UAT: `MainActivity` nhận `ainutrition://reset-password`, root JS nhận callback hợp lệ nhưng Router params rỗng và `getInitialURL` là bootstrap dev-client; không có exchange/session và kết thúc `callback_timeout`. Bổ sung marker `RECOVERY_NATIVE_HANDOFF` (kèm cờ access/refresh), `RECOVERY_ROUTER_STATE`, `RECOVERY_URL_REPLACED` và CASE-B transient handoff (không log/persist payload); focused recovery 14/14, mobile `test:v1` 69/69, `tsc`/diff PASS. Cần real cold/warm retest trước khi claim fixed.
