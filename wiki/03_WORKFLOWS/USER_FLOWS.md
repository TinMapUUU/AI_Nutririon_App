# User flows

> 2026-07-29 · Status: TRIAGED · Scope: P1 current user flows · Source: user-approved P1, current Expo routes/stores and FastAPI contracts

> 2026-07-30 · Status: VERIFIED · Scope: auth session sync security boundary · Source: current auth flow and automated regression tests

> 2026-08-05 · Status: IN_PROGRESS · Scope: subscription lifecycle MVP mitigation · Source: owner Test Store observations, current mobile implementation and executed local checks

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: email confirmation and forgot/reset password flows · Source: current mobile routes/store and executed TypeScript/i18n checks

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: global appearance and canonical tab navigation · Source: current mobile routes/theme store and executed local checks

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: owner-reference Home, Diary, Scan and Recipe layouts · Source: current mobile implementation and executed static/runtime checks

> 2026-08-16 · Status: PENDING_USER_TEST · Scope: Profile-to-Settings root Stack navigation · Source: current Expo Router tree and executed TypeScript/iOS bundle checks

## Luồng người dùng

| Flow | Entry | Các bước chính | Code path khi hoàn tất | Failure/recovery | Feature/evidence |
|---|---|---|---|---|---|
| Đăng ký/đăng nhập/xác nhận email | Register/Login/Verify Email | Supabase signup gửi email confirm; no-session signup vào màn kiểm tra email; login chưa xác nhận vào cùng màn; resend dùng `type=signup`; verified session mới tiếp tục `/auth/sync` | Root guard có `backendUser`; user đã onboarding vào tabs, chưa onboarding vào wizard | UID/email mismatch vẫn trả generic `403`; resend lỗi có safe feedback; backend JWT/sync không đổi | `typecheck`, `i18n:check` PASS; real email/provider/device UAT pending |
| Quên/đặt lại mật khẩu | Login → Forgot Password → email deep link → Reset Password | Gửi reset email với custom-scheme redirect → đổi callback code/token thành recovery session → `updateUser({ password })` → local sign-out | Người dùng quay lại Login và đăng nhập bằng mật khẩu mới | Link thiếu/sai/hết hạn bị từ chối và có nút yêu cầu link mới; recovery route không bị root guard đẩy sang tabs | `IMPLEMENTED` + local type/i18n gates; email/deep-link/device runtime pending |
| Onboarding mục tiêu | Onboarding steps | Nhập identity/body/activity/goal → local deadline state → `/auth/onboarding` → backend snapshot/calorie/macros → review result | `onboarding_completed=true`, profile và active `weight_goals` được ghi; user bấm Done vào tabs | Danger deadline bị UI chặn; warning cần risk acceptance; backend thiếu age/gender/body/activity trả `422` | Static code confirmed; không phải UAT |
| Cập nhật deadline/profile | Profile | Load active/history → edit body/activity/target date → local safety check → `PUT /profile/weight-goal` hoặc `/profiles/me` | Backend deactivates old goal, creates active snapshot and updates profile targets | Missing target/danger blocked in UI; backend validation `422`; reset/retry draft | Deadline/profile source only |
| Xem và sửa nhật ký | Dashboard/Diary | Chọn ngày/tháng → load daily totals/calendar → add food, delete log hoặc log recipe | Daily summary refreshes; recipe log uses servings and recipe kcal | Request cancellation ignores stale response; missing food/recipe/log returns `404`; calendar refresh may retry | Food/diary source |
| Scan và xác nhận món | Scan | Empty camera/library state → reserve quota → AI hero result → choose serving/meal → confirm → saved-success page | `ai_scans` confirmed; food resolved/created; optional `food_logs` row; Diary/scan-again actions available | Unsupported/large image, AI error, invalid quantity/meal, `429` quota; quota UI opens paywall | Layout implemented; authenticated device result UAT pending |
| Tạo và lưu recipe | Recipes | Image-card list → create by URL/image → confirm dish → generated detail → optional optimize → save/pin/search | Owned `recipes` record returns to list and may be logged to diary with servings | URL/image validation or AI `422`; structured quota `429` opens paywall; failed AI path refunds reservation | Layout implemented; generate/detail device UAT pending |
| Subscription lifecycle | Paywall/Profile | Verified free/expired state → purchase; active state → lock packages + manage plan; unknown state → lock + retry; restore giữ luồng riêng | Purchase không tới RevenueCat khi active/unknown; recurring hiển thị renew/expiry; Lifetime không cảnh báo expiry | Provider/backend uncertainty fail closed; switch-plan không hỗ trợ; manage unavailable có safe alert | Owner Test Store observations; local checks PASS; Development Build UAT pending, PAY-01 chưa đóng |
| Đổi ngôn ngữ | Settings | Load bundled/remote options → update i18n locale → persist profile locale → send `Accept-Language` | Current UI resources and subsequent API locale change | Missing remote pack `404`; bundled `vi`/`en` remain local | i18n source |
| Đổi giao diện | Profile → `/settings` | Nhấn bánh răng → root Stack Settings → chọn Sáng/Tối → persist `ai_nutrition.theme` → Back/swipe-back về Profile | Toàn bộ screen dùng semantic token tương ứng; lần mở sau khôi phục lựa chọn | Persist lỗi có safe alert; first-run mặc định Sáng; Settings giữ safe area và native Back | `typecheck`, `i18n:check`, iOS export PASS; device navigation UAT pending |

## Deadline validation boundary

- Backend endpoint `POST /api/v1/profile/validate-deadline` accepts current/target weight, weekly goal, deadline and goal; it returns `safe`, `warning` or `danger` plus suggested deadline.
- Onboarding/Profile screens currently evaluate equivalent local helpers and do not call this endpoint. Saving still invokes backend `calculate_weight_goal()`, which clamps unsafe weekly rate and stores `is_feasible`/`suggested_target_date`.
- Expected code paths above are implementation mappings, not Success, UAT or user acceptance records.

## Nguồn legacy được bảo toàn

- [Legacy business flows](../_archive/legacy-2026-07-29/04-flows.md) giữ mô tả và evidence theo thời điểm. Luồng hiện hành do trang này sở hữu; kết quả historical không được coi là UAT mới.
