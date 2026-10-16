# Success đã xác minh

> 2026-07-29 · Status: DETECTED · Scope: success · Source: bootstrap

> 2026-08-03 · Status: VERIFIED · Scope: merged Ruff baseline and bounded Redis rate-limit outcomes · Source: canonical bug records, merge commits and hosted CI evidence

## Chức năng và kết quả verified

| Ngày | ID | Kết quả | Verification | Feature/Bug nguồn |
|---|---|---|---|---|
| 2026-10-17 | BUG-2026-049 | Release Hardening & Safety Architecture (Phase 7): chuẩn hóa locale normalizeAuthLocale ('vi'|'en') & Accept-Language q-weights; bộ lọc dị ứng song ngữ (allergic synonyms post-validation) chèn cảnh báo lên đầu kèm disclaimer_required nhưng bảo toàn nội dung gốc; bảo vệ thâm hụt calo > 1000 & sàn calo < 1200; chặn giảm cân người < 18 tuổi; chuyển hướng chuyên gia rối loạn ăn uống; cách ly cache theo locale; bảo vệ quyền riêng tư y tế trong log; khống chế ad_free_scans_used 0..100 chỉ tăng không giảm; bảo vệ incomplete profile; 27/27 phase 7 & 211/211 backend tests PASS | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [Test Matrix](TEST_MATRIX.md) |
| 2026-10-16 | BUG-2026-048 | Google Mobile Ads & Interstitial Hardening (Phase 6B): timeout 5s & AppState background resolver ngăn treo "Về nhật ký"; test hành vi InterstitialAd 6 kịch bản; test hành vi cờ tắt không gọi initialize/UMP; ad unit ID fail-closed; migration 019 ad_free_scans_used bảo toàn qua ngày & reinstall; tách backendSyncPending khỏi isPremium | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [Test Matrix](TEST_MATRIX.md) |
| 2026-10-16 | BUG-2026-047 | Google Mobile Ads & UMP Consent (Phase 6): react-native-google-mobile-ads@17.0.0; AndroidManifest sửa tay; useAdsEnabled fail-closed; chặn dữ liệu sức khỏe tuyệt đối; bộ đếm Interstitial UTC+7 & scan backend per-user; UMP privacy button Settings | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [Test Matrix](TEST_MATRIX.md) |
| 2026-10-16 | BUG-2026-046 | Nghiệm thu audit phát hành & đóng băng (5F): stats thật per-user vào PasswordReminderBanner, dismiss gọi cả storage + updateProfile + authStore, test gọi hàm thật với secureStorage mock, migration 018 test upgrade/downgrade trực tiếp trên Postgres engine, phân định ranh giới máy thật | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [Test Matrix](TEST_MATRIX.md) |
| 2026-10-16 | BUG-2026-045 | Đóng băng & vá dứt điểm Phase 1-5D (5E): Password reminder key/dismiss per-user; chủ đích hiện lại reminder khi API lỗi; migration 018 so sánh chuỗi mupy_password_set = 'true'; getDeviceAuthLocale fallback 'en'; phone chỉ ở options.data; app-update dùng Linking react-native & fallback web; tương thích worklets 0.5.1 + RN 0.81 | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [Test Matrix](TEST_MATRIX.md) |
| 2026-10-16 | BUG-2026-044 | Vá Phase 5D: hỗ trợ song song name & full_name; getDeviceAuthLocale fallback app locale; immutable update store; bounds 0..10; migration RAISE NOTICE; fallback marker; direct market openURL; quy trình APP_MIN_VERSION | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [Test Matrix](TEST_MATRIX.md) |
| 2026-10-16 | BUG-2026-043 | In-app updates (version-check backend, mobile modal force/soft update có snooze 24h & fail-open, market Play Store URI) và vá Phase 5B | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [Test Matrix](TEST_MATRIX.md) |
| 2026-10-16 | BUG-2026-042 | Phân loại chính xác auth verification; chuẩn hóa locale 'vi'/'en'; backend profile password prompt columns (migration 018); reauth OTP flow và gỡ offlineAccess | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [Test Matrix](TEST_MATRIX.md) |
| 2026-07-30 | BUG-2026-001 | Verified JWT là nguồn identity duy nhất; không merge theo client email | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [security review](../06_REPORTS/2026-07-30-p0-auth-sync-security-review.md) |
| 2026-08-03 | BUG-2026-002 | Backend Ruff baseline sạch sau khi xử lý 22 lỗi và merge vào `master` | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [Test Matrix](TEST_MATRIX.md) |
| 2026-08-03 | RL-01 | Redis counter/TTL atomicity đã merge và verified | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [closeout](../06_REPORTS/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| 2026-08-03 | RL-03 | Persistent real-Redis regression protection đạt `9 passed, 0 skipped` | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [closeout](../06_REPORTS/2026-08-03-rate-limit-rl01-rl03-closeout.md) |
| 2026-08-05 | PAY-03 | RevenueCat Sandbox webhook vượt Authorization và trả HTTP 200 mà không lộ secret | `RUNTIME_VERIFIED` | [BUGS](BUGS.md#pay-03-revenuecat-webhookconfig) |
| 2026-08-10 | AUTH-02 | Client body không còn quyết định identity hoặc verification flags của `/auth/sync`; UID mismatch trả generic 403 | `AUTOMATED_TESTED` | [BUGS](BUGS.md), [Test Matrix](TEST_MATRIX.md#auth-02-verification--2026-08-10) |
| 2026-10-01 | BUG-2026-029 | Device-transfer email mở Mupy và thiết bị mới vào authenticated Home sau challenge 409 ban đầu | `USER_VERIFIED` / `RUNTIME_VERIFIED` | [BUGS](BUGS.md), [report](../06_REPORTS/2026-10-01-device-transfer-email-deep-link-fix.md) |
| 2026-10-09 | BUG-2026-032 | App icon Android hiển thị đầy đủ trên mọi launcher sau khi cài từ Google Play | `AUTOMATED_TESTED` | [BUGS](BUGS.md) |
| 2026-10-11 | BUG-2026-033 | Quyền Camera/Storage trên Android <= 9 (BlueStacks P64) và Android 10+ được cấp và xử lý an toàn trong AI Scan | `AUTOMATED_TESTED` | [BUGS](BUGS.md) |
| 2026-10-11 | BUG-2026-034 | Deep link xác thực email qua web bridge và route param handoff; thay text Supabase thành Mupy | `AUTOMATED_TESTED` | [BUGS](BUGS.md) |
| 2026-10-14 | BUG-2026-035 | Bàn phím Android cuộn an toàn không che ô nhập; inline password validation error; phân loại lỗi resend 429 Rate Limit | `AUTOMATED_TESTED` | [BUGS](BUGS.md) |
| 2026-10-15 | BUG-2026-036 | Phục hồi phiên Google OAuth khi Custom Tab bị đóng do chuyển app xác thực 2 bước (2FA) trên Android; transient callback handoff | `AUTOMATED_TESTED` | [BUGS](BUGS.md) |
| 2026-10-15 | BUG-2026-037 | Bàn phím Android Edge-to-Edge không che ô nhập/submit trên 5 màn hình Auth qua AuthScreenWrapper và KeyboardAwareScrollView | `AUTOMATED_TESTED` / `PENDING_USER_TEST` | [BUGS](BUGS.md) |
| 2026-10-15 | BUG-2026-038 | Google Sign-In native bằng @react-native-google-signin/google-signin và Supabase signInWithIdToken, giữ web fallback, đồng bộ app locale | `AUTOMATED_TESTED` | [BUGS](BUGS.md) |
| 2026-10-15 | BUG-2026-039 | Countdown đếm ngược 60s nút gửi lại email xác nhận, phân loại lỗi (Rate Limit 429, Already Confirmed, SMTP 500, Network), dọn thương hiệu Supabase ở UI copy | `AUTOMATED_TESTED` | [BUGS](BUGS.md) |
| 2026-10-15 | BUG-2026-040 | Đồng bộ locale vào Supabase user_metadata (signUp, setLocale, Google Auth), bộ 6 template email song ngữ Mupy và check_email_templates.py | `AUTOMATED_TESTED` | [BUGS](BUGS.md) |
| 2026-10-15 | BUG-2026-041 | Banner nhắc tạo mật khẩu cho user Google, SĐT tùy chọn không báo xác thực sai, gợi ý khôi phục mật khẩu | `AUTOMATED_TESTED` | [BUGS](BUGS.md) |
<!-- WIKIQA:VERIFIED_ROWS -->
