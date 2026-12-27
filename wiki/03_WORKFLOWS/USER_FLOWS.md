# User flows

> 2026-10-05 · Status: PENDING_USER_TEST · Scope: Ba gói Premium có quota 300/60 nhưng feature khóa; recipe YouTube/website/ảnh · Source: user report, code updates và automated tests; chờ AAB/Render UAT

> 2026-10-02 · Status: PENDING_USER_TEST · Scope: quét công thức từ YouTube và tải giá Premium · Source: implemented patch, backend 175/175 and mobile 79/79; signed/deployed runtime pending

## YouTube recipe và Premium price · 2026-10-02

```text
Dán URL YouTube công khai → backend lấy metadata đáng tin cậy → tạo preview/công thức
→ video private/deleted hoặc không có title/description: thông báo unavailable có kiểm soát

Mở Paywall → RevenueCat Current Offering → map ba Android product IDs
→ hiển thị localized priceString → chọn gói → purchase/restore → sync entitlement
```

UAT phải dùng backend đã deploy cho URL exact và AAB mới cài từ Play test track cho giá/mua/restore; kết quả local hoặc Product Catalog screenshot không thay thế hai bằng chứng này.

## Premium entitlement và recipe URL · 2026-10-05

Quota và feature gates phải cùng phản ánh entitlement đã xác minh cho tài khoản. Mobile tôn trọng `entitled=true` từ backend entitlement API gắn với user đăng nhập; SKU mapping phân loại plan, không phủ định quyền backend. Test Store không thay thế entitlement Production.

Recipe URL hỗ trợ trang HTML công khai, YouTube fallback hiện có và ảnh trực tiếp JPEG/PNG/WebP/GIF hợp lệ qua Vision; URL vẫn chịu public-host/redirect và kích thước validation. Website yêu cầu đăng nhập hoặc chặn request từ backend có thể không trích xuất được.

> 2026-10-01 · Status: PENDING_USER_TEST · Scope: Google Sign-In trên account đã gắn thiết bị khác · Source: Android runtime trace, current patch and automated regression tests

## Google Sign-In và chuyển thiết bị · 2026-10-01

```text
Google OAuth → Supabase SIGNED_IN → /auth/sync
→ 200: Onboarding/Home như hiện hành
→ 409 device_transfer_required: Transfer Device với email của session Google
→ cold start: restore session → /auth/sync 409 → root guard → Transfer Device
→ người dùng chủ động gửi magic link → Supabase redirect exact `ainutrition://transfer-device` (không email/query PII)
→ app parse code/token-hash/token-pair → session mới có email OTP AMR
→ backend live-verify cùng token, bind `sub`, giữ `amr`/`iat` → hoàn tất device challenge
→ /auth/sync hoàn tất challenge → Onboarding/Home
```

`409` này không phải lỗi kết nối dịch vụ và không phải password recovery. Trước khi người dùng bấm gửi trên màn Transfer Device, app không được gửi email nào; recipient không được lấy từ email cũ trong form Login. Cold-start routing và real-email app handoff đã được xác minh. Final sync vẫn chờ deploy backend patch bảo toàn proof claims rồi UAT link mới.

> 2026-09-11 · Status: PENDING_USER_TEST · Scope: Batch Food Scan result carousel and diary save · Source: current implementation and automated contract evidence

## Batch Food Scan · 2026-09-11

Upload/camera 1–5 ảnh → queue preview/remove → xác nhận Scan → quota precheck + atomic backend reservation → Batch API → carousel ngang LEFT/RIGHT, một ảnh + một result mỗi page → delete current (no refund) hoặc retry riêng item lỗi → Save All chỉ valid/unsaved → confirm API → DB success → refresh daily summary/calendar → Food Diary.

Partial success giữ slide hợp lệ và chỉ skip item lỗi. Thiếu calories không hiển thị 0 kcal hợp lệ. Device gesture, real provider, PostgreSQL persistence và Diary UAT còn chờ người dùng.

> 2026-08-26 · Status: PENDING_USER_TEST · Scope: password recovery/change and backend-sync recovery · Source: current mobile implementation and automated evidence

## Account recovery and session errors · 2026-08-26

```text
Forgot password → generic email acknowledgement → deep link reset-password
→ validate 8+ chars/confirmation → Supabase update → clear session/cache → Login

Authenticated Settings → Change password → validate → Supabase update
→ success feedback → user may logout/login with new password

Recovered session → backend sync transient failure → Retry screen
Recovered session → backend returns 401 → clear session/cache → Login
```

Các link hết hạn/đã dùng, cold-start deep links, Google callback, logout A→B và password E2E chưa được chạy trên signed production artifact; xem [UAT](../04_QUALITY/USER_ACCEPTANCE.md).

## Password-recovery UAT evidence gate · 2026-08-29

For the real email flow, capture Metro markers `RECOVERY_NATIVE_HANDOFF` (root/screen, scheme/path and credential booleans), `RECOVERY_ROUTER_STATE`, `RECOVERY_URL_REPLACED`, `RECOVERY_ROUTE_ENTERED`, `RECOVERY_SOURCE`, `RECOVERY_CALLBACK_SHAPE`, `RECOVERY_CALLBACK_PATH`, `RECOVERY_CALLBACK_SCHEME`, `RECOVERY_GUARD_STATE`, `RECOVERY_AUTH_EVENT`, `RECOVERY_SESSION_STATE`, `RECOVERY_EXCHANGE_STATE`, `RECOVERY_DECISION` and `RECOVERY_ROUTE_UNMOUNTED`. Run once after force-closing the app and once after backgrounding it. A missing root handoff or `PASSWORD_RECOVERY_PROCESS_START source=rootLinking` means CASE-B remains unresolved; automated or synthetic deep links are not acceptance evidence.

## Xóa tài khoản · 2026-08-25

> 2026-08-25 · Status: PENDING_USER_TEST · Scope: signed-in deletion and signed-out request flow · Source: current mobile/web/API code and automated/local runtime evidence

1. User đang đăng nhập mở Hồ sơ → Cài đặt → Vùng nguy hiểm, chọn Xóa tài khoản, đọc dữ liệu bị xóa và cảnh báo subscription, rồi xác nhận lần hai.
2. Backend lấy user từ live JWT session, không đọc client `userId`. Nếu bất kỳ bước bắt buộc nào thất bại, app báo lỗi và giữ user đăng nhập; khi thành công, app xóa cache/session và về Login.
3. User không đăng nhập được có thể dùng public form. Form chỉ gửi email để tạo yêu cầu xác minh; phản hồi không cho biết account có tồn tại và không tự xóa.
4. Xóa account không hủy App Store/Google Play subscription; user thực hiện việc đó riêng trong store.

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: Recommendation Engine/AI Coach user flow · Source: current mobile/API implementation and automated tests

## Personalized next meal · 2026-08-24

1. Premium user opens AI Coach; the app loads a deterministic safe next-meal result, then sends every chat turn with a unique request ID.
2. Backend resolves JWT user, claims idempotency, loads fresh Profile/Diary plus Redis conversation and minimizes model context by intent.
3. Hard allergies/diets filter before ranking. Optional history/reference tools are bounded/deduplicated; output passes deterministic safety validation before returning.
4. “Không muốn cá” remains temporary; “không thích cá” may offer Save but never mutates Profile without confirmation. “Đổi món khác” keeps constraints and excludes prior IDs; snack intent returns snack-only candidates.
5. Mobile shows server-applied constraints/quick replies and only shows medical disclaimer when required. Redis TTL expiry starts a new temporary conversation.
6. Với câu hỏi quá khứ về món đã ăn, backend xác định loại bữa từ câu tiếng Việt/Anh, đọc log đúng ngày của user và trả tên cùng khẩu phần trực tiếp; greeting/câu hỏi chung mới đi qua provider.

## Rolling 7-day heatmap · 2026-08-24

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: Profile heatmap and per-day contributor detail · Source: current mobile implementation and executed checks

1. Profile mở rolling 7 ngày kết thúc ở hôm nay; app truy vấn ngày có log trước rồi tải summary cho đúng các ngày đó.
2. Chạm energy/protein/fiber mở sheet tổng ngày và các món đóng góp nhiều nhất. Chạm vi chất của Premium mở các nutrient có nguồn cùng món đóng góp chính; Free đi đến Paywall.
3. Dữ liệu chưa đủ giữ trạng thái trung tính; vượt mốc tham chiếu không bị coi là vượt UL hoặc nguy hiểm.

## Personalized nutrition surfaces · 2026-08-21

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: glance-first Home/Diary/Profile/preferences/Coach · Source: current mobile implementation and local automated checks

1. Home tải daily summary và, với Premium, snapshot Coach; card chỉ nêu một quan sát và tối đa hai hành động.
2. Diary mở tối đa một món; collapsed state cho biết macro chính, expanded state cho contribution và Meal Tray Bar. Free gặp Premium lock trước vi chất, Premium thấy dữ liệu có nguồn.
3. Add Food chọn bữa trước rồi dùng món gần đây hoặc nhập tay; macro trống được lưu là `0`, không ép dữ liệu giả.
4. Preferences lưu cuisine/diet/allergy hiện có; Profile dẫn đến Preferences và Coach. Coach chat phản hồi từ snapshot hiện tại và công khai giới hạn dữ liệu.

## Recipe Library · 2026-08-21

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: virtualized library và device-local collections · Source: current mobile source và local checks

1. Tại Recipes, user giữ nguyên filter/sort/view khi chuyển giữa Tất cả và Bộ sưu tập; danh sách dùng `FlatList`.
2. Nhấn giữ hoặc nút More mở organizer để chọn nhiều collection hoặc tạo mới inline.
3. Trong collection detail, nút X chỉ gỡ recipe khỏi collection đó, không xóa recipe đã lưu.
4. Metadata collection/recent/optimized lưu local theo user; dữ liệu lỗi được normalize an toàn, nhưng chưa đồng bộ đa thiết bị.

## V2 user flows · 2026-08-20

> 2026-08-20 · Status: PENDING_USER_TEST · Scope: V2 nutrition and device transfer · Source: implemented mobile/backend flow and local automated evidence

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: Recipe Back and locale refresh · Source: user screenshot, mobile implementation and local automated checks

1. Diary exposes free calories/macros/fiber; Premium micronutrients are fetched separately from sourced snapshots.
2. Coach and weekly report use the authenticated user's diary and saved goals; low coverage is disclosed.
3. Recipe optimization checks Premium server-side and receives remaining macros plus cuisine, diet and allergy context.
4. Device B completes a Supabase OTP challenge before device A is revoked. Physical access to device A is unnecessary.
5. Streak remains deferred pending approved rules.

> 2026-07-29 · Status: TRIAGED · Scope: P1 current user flows · Source: user-approved P1, current Expo routes/stores and FastAPI contracts

> 2026-07-30 · Status: VERIFIED · Scope: auth session sync security boundary · Source: current auth flow and automated regression tests

> 2026-08-05 · Status: IN_PROGRESS · Scope: subscription lifecycle MVP mitigation · Source: owner Test Store observations, current mobile implementation and executed local checks

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: email confirmation and forgot/reset password flows · Source: current mobile routes/store and executed TypeScript/i18n checks

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: global appearance and canonical tab navigation · Source: current mobile routes/theme store and executed local checks

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: owner-reference Home, Diary, Scan and Recipe layouts · Source: current mobile implementation and executed static/runtime checks

> 2026-08-16 · Status: PENDING_USER_TEST · Scope: Profile-to-Settings root Stack navigation · Source: current Expo Router tree and executed TypeScript/iOS bundle checks

> 2026-08-18 · Status: PENDING_USER_TEST · Scope: V1 Recipe/Home/Profile/network flows · Source: current implementation, local tests and LAN probe

## Luồng người dùng

| Flow | Entry | Các bước chính | Code path khi hoàn tất | Failure/recovery | Feature/evidence |
|---|---|---|---|---|---|
| Đăng ký/đăng nhập/xác nhận email | Register/Login/Verify Email | Supabase signup gửi email confirm; no-session signup vào màn kiểm tra email; login chưa xác nhận vào cùng màn; resend dùng `type=signup`; verified session mới tiếp tục `/auth/sync` | Root guard có `backendUser`; user đã onboarding vào tabs, chưa onboarding vào wizard | UID/email mismatch vẫn trả generic `403`; resend lỗi có safe feedback; backend JWT/sync không đổi | `typecheck`, `i18n:check` PASS; real email/provider/device UAT pending |
| Quên/đặt lại mật khẩu | Login → Forgot Password → email deep link → Reset Password | Gửi reset email với custom-scheme redirect → đổi callback code/token thành recovery session → `updateUser({ password })` → local sign-out | Người dùng quay lại Login và đăng nhập bằng mật khẩu mới | Link thiếu/sai/hết hạn bị từ chối và có nút yêu cầu link mới; recovery route không bị root guard đẩy sang tabs | `IMPLEMENTED` + local type/i18n gates; email/deep-link/device runtime pending |
| Onboarding mục tiêu | Onboarding steps | Nhập identity/body/activity/goal → local deadline state → `/auth/onboarding` → backend snapshot/calorie/macros → review result | `onboarding_completed=true`, profile và active `weight_goals` được ghi; user bấm Done vào tabs | Danger deadline bị UI chặn; warning cần risk acceptance; backend thiếu age/gender/body/activity trả `422` | Static code confirmed; không phải UAT |
| Cập nhật deadline/profile | Profile | Edit inputs → preview recommendation → Cancel, keep current, or explicitly apply | Keep writes profile only; Apply creates a new active snapshot | Preview/network `422`/failure keeps old goal; duplicate save disabled | Focused backend tests + typecheck; device alert UAT pending |
| Xem và sửa nhật ký | Dashboard/Diary | Chọn ngày/tháng → load daily totals/calendar → add food, delete log hoặc log recipe | Daily summary refreshes; recipe log uses servings and recipe kcal | Request cancellation ignores stale response; missing food/recipe/log returns `404`; calendar refresh may retry | Food/diary source |
| Scan và xác nhận món | Scan | Empty camera/library state → reserve quota → AI hero result → choose serving/meal → confirm → saved-success page | `ai_scans` confirmed; food resolved/created; optional `food_logs` row; Diary/scan-again actions available | Unsupported/large image, AI error, invalid quantity/meal, `429` quota; quota UI opens paywall | Layout implemented; authenticated device result UAT pending |
| Tạo và lưu recipe | Recipes | YouTube/website/direct supported image URL → backend extract metadata/text or validate image → Vision if needed → review/rename → save/reopen | Persisted metadata survives restart; USER name stays exact; locale refresh chỉ nhận response mới nhất | Private/unavailable/invalid image URL hoặc AI `422`, structured quota `429`; system Back vẫn đóng modal | Automated parser/API tests; production URL/device/restart UAT pending |
| Subscription lifecycle | Paywall/Profile | Trạng thái free/expired đã xác minh → purchase; backend `entitled=true` cho user hiện tại → mở Premium/manage plan; trạng thái backend chưa rõ → khóa + retry; restore giữ luồng riêng | Purchase không tới RevenueCat khi active/unknown; recurring hiển thị renew/expiry; Lifetime không cảnh báo expiry | Giá/package không đủ để mở quyền; backend không entitlement hoặc provider/product state chưa rõ thì fail closed | Test Store và kiểm tra tự động local PASS; AAB Play/production entitlement UAT pending, PAY-01 chưa đóng |
| Đổi ngôn ngữ | Settings | Update i18n/profile locale → Recipes reload → detail reads cached body or localizes missing VI/EN once | UI, title, ingredients and steps follow locale; localized body persists across reopen | Translation failure keeps original body visible; stale list response cannot overwrite new locale | Backend/mobile tests and Android emulator VI↔EN PASS; user retest pending |
| Đổi giao diện | Profile → `/settings` | Nhấn bánh răng → root Stack Settings → chọn Sáng/Tối → persist `ai_nutrition.theme` → Back/swipe-back về Profile | Toàn bộ screen dùng semantic token tương ứng; lần mở sau khôi phục lựa chọn | Persist lỗi có safe alert; first-run mặc định Sáng; Settings giữ safe area và native Back | `typecheck`, `i18n:check`, iOS export PASS; device navigation UAT pending |

## Deadline validation boundary

- Backend endpoint `POST /api/v1/profile/validate-deadline` accepts current/target weight, weekly goal, deadline and goal; it returns `safe`, `warning` or `danger` plus suggested deadline.
- Onboarding/Profile screens currently evaluate equivalent local helpers and do not call this endpoint. Saving still invokes backend `calculate_weight_goal()`, which clamps unsafe weekly rate and stores `is_feasible`/`suggested_target_date`.
- Expected code paths above are implementation mappings, not Success, UAT or user acceptance records.

## Nguồn legacy được bảo toàn

- `legacy-2026-07-29/04-flows.md` (Legacy business flows, Git history) giữ mô tả và evidence theo thời điểm. Luồng hiện hành do trang này sở hữu; kết quả historical không được coi là UAT mới.

## Auth callback/network stabilization · 2026-08-27

- Signup/resend luôn gửi `emailRedirectTo` qua centralized production-safe builder; forgot-password và Google dùng cùng cơ chế, không còn localhost fallback trong production.
- Verify-email nhận deep link thật và đổi callback thành Supabase session; lỗi backend sau provider success giữ session, cho phép retry bounded. Login không còn gộp lỗi backend thành “sai mật khẩu”.
- Evidence: auth-flow/backend-sync tests và mobile gates PASS; Supabase redirect allow-list, email template, cold-start device và provider UAT vẫn `PENDING_USER_TEST`.

## Password recovery callback race remediation · 2026-08-29

Forgot Password keeps the existing Supabase email flow. Reset Password now waits for an app-owned `ainutrition://reset-password` callback, a live `PASSWORD_RECOVERY` session or an already valid session before rendering the form. PKCE `code`, recovery token fragments and token-hash links share one completion path; duplicate delivery is idempotent and a final Supabase session read runs before invalid-link UI. Success remains terminal and stale failures are ignored.

Google-only Settings uses Supabase provider metadata to show `Chưa thiết lập`/`Not set` and opens a create-password form with new-password plus confirmation only. Missing phone remains visible as `Chưa thêm`/`Not added`; the existing no-SMS/no-phone-edit boundary is unchanged.
