# Module workflows

> 2026-10-05 · Status: PENDING_USER_TEST · Scope: Quyền Premium UI cho Monthly/Annual/Lifetime và quét công thức bằng URL ảnh · Source: quota người dùng báo 300/60, mobile/backend implementation và focused tests; chờ thiết bị/Render

> 2026-10-02 · Status: IN_PROGRESS · Scope: Recipe URL extraction và Premium price resolution · Source: current patch and complete automated suites; deploy/Play UAT pending

## Recipe URL và subscription modules · 2026-10-02

Recipe URL module chuẩn hóa YouTube URL → tải watch page an toàn → hợp nhất oEmbed/player/OG metadata. Nếu provider trả reason chống bot mà không có metadata, module xác minh video ID 11 ký tự, dựng CDN thumbnail và thêm ảnh vào AI recipe generation; instruction-like text trong ảnh không được tin. Private/deleted/unavailable thật vẫn trả controlled 422.

Subscription module lấy Current Offering → resolve exact store identifier bằng logical/default/configured aliases → chọn package theo plan → hiển thị `priceString` → purchase/restore → backend map cùng identifier. Package lạ hoặc thiếu trong Offering không được tự gán plan.

Khi hydrate subscription state, backend `entitled=true` của tài khoản đăng nhập là quyền UI có thẩm quyền; product mapping quyết định plan metadata/sync, không được làm UI khóa khi backend đã xác minh. Mobile CustomerInfo vẫn nhận entitlement ID tùy cấu hình hoặc entitlement/SKU đã biết; giá hiển thị không thay thế kiểm tra quyền. URL recipe hỗ trợ HTML, fallback thumbnail YouTube và direct image JPEG/PNG/WebP/GIF đưa vào Vision.

> 2026-10-01 · Status: PENDING_USER_TEST · Scope: auth sync device-transfer branch · Source: real-email callback runtime, current mobile/backend patches and automated tests; backend deploy pending

## Google device-transfer module · 2026-10-01

Google completer establishes the Supabase session → auth store persists that session → backend sync may raise `BackendSyncError` carrying `detail.error=device_transfer_required`. Login/callback route directly; session restore stores `backendSyncErrorCode`, then the root guard redirects protected routes. Transfer Device alone may send a magic link after explicit user action. `emailRedirectTo` is the exact allow-listed route `ainutrition://transfer-device`, without email/query PII. Root Linking handoff and route params accept code/token-hash/token-pair only on that route; `establishDeviceTransferSession` creates the verified email session. Backend then live-verifies the same bearer token, binds JWT `sub` to the provider user and preserves `amr`/`iat` so the post-challenge OTP can authorize the transfer. The authenticated session email remains the sole identity source.

> 2026-09-11 · Status: PENDING_USER_TEST · Scope: batch scan state, retry, quota and Save All · Source: current mobile/backend implementation and automated tests

## Batch scan module · 2026-09-11

Mobile queue → scanImages(files) → backend validate/reserve N → per-image local/OpenAI analysis → ordered batch response → independent carousel state. Delete mutates only local deleted; retry submits one failed asset; Save All builds payloads only from valid unsaved results. confirmScans retains per-item API outcomes, refreshes Diary once after confirmed writes, and leaves failures unsaved/retryable. Backend row locking and is_confirmed prevent duplicate FoodLog on repeated Save All.

> 2026-08-26 · Status: PENDING_USER_TEST · Scope: auth/session/cache cleanup workflow · Source: current implementation and automated regressions

## Auth/session cleanup workflow · 2026-08-26

1. Refresh/recover Supabase session.
2. Sync verified identity với backend; transient failure giữ session và cho retry, `401` mới revoke local state.
3. Change Password giữ authenticated session sau success; recovery password change quay về login.
4. Logout/delete luôn reset mọi user-scoped mobile store, recipe storage và subscription identity.
5. User B chỉ được hydrate dữ liệu sau khi backend identity mới sync xong.

Google OAuth giữ flow Supabase hiện có nhưng provider/client/SHA/redirect và signed-device UAT là external gate. SMS OTP không thuộc workflow hiện tại.

## Password recovery and account-method workflow · 2026-08-29

Recovery callback delivery is lifecycle-safe: route validation → PKCE/token/token-hash completion → current-session truth check → new-password form. Initial/live/duplicate callback sources share one in-flight completion and `PASSWORD_RECOVERY` is not sent through ordinary backend sync. Settings derives Google-only/password-enabled status from Supabase provider metadata; `createPassword` calls authenticated `updateUser({ password })` without a current password. Phone remains profile data with the existing no-SMS/no-phone-edit boundary.

The current CASE-B fix adds metadata-only `RECOVERY_*` logging at root/screen handoff, route, guard, Linking/Router/auth sources and exchange boundaries. A valid root callback is held transiently in JS memory, consumed once by Reset Password, and preferred over empty Router params or the unrelated dev-client bootstrap. It must be exercised with a real newest email on both force-closed and backgrounded Android starts; automated tests do not establish device callback delivery.

> 2026-08-25 · Status: PENDING_USER_TEST · Scope: account deletion module workflow · Source: current backend/mobile/web implementation and local tests

## Account deletion module · 2026-08-25

Public module: `delete-account.html` central config → email-only POST → anonymous Redis limit → idempotent pending queue → non-enumerating response. Authenticated module: Settings confirmation → `authStore.deleteAccount` → JWT-only API → Redis/PostgreSQL/Supabase cleanup → user-scoped local cleanup → Login. Invariants: email never authorizes deletion; client `userId` never selects the target; subscription cancellation is separate; local cleanup never runs when server deletion fails.

## Recommendation module · 2026-08-24

JWT Premium user → request-id claim/rate limit → authoritative Profile + Diary + Redis state → intent-minimized context → unresolved-constraint fail-closed → allergy/diet exclusion → next-meal target → 24 verified-macro candidates → weighted safe set → optional bounded AI tools → safety validator/retry/fallback → structured client response + redacted trace.

Session requests such as spicy, no rice, dislike fish, snack or different meal modify only Redis conversation state. Duplicate request IDs replay one committed response. Recipe optimization retains its separate target/context and shared ingredient safety gate.

## Profile heatmap module · 2026-08-24

> 2026-08-24 · Status: PENDING_USER_TEST · Scope: rolling summaries and source-aware heatmap presentation · Source: current mobile source and executed checks

`components/profile/NutritionHeatmap.tsx` điều phối `/food-logs/dates-with-logs` và `/food-logs/daily`; `lib/profile-heatmap.ts` sở hữu pure date/status/contributor rules. Module chỉ đọc contract hiện có, không đổi backend, quota hoặc entitlement.

## Personalized nutrition presentation · 2026-08-21

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: presentation-only Home, Diary, Profile, preferences and Coach changes · Source: current mobile source and executed checks

`(tabs)/index.tsx` và `/nutrition-insights` đọc Coach snapshot hiện có; `(tabs)/diary.tsx` suy ra contribution từ daily summary và food log; `/preferences` chỉ ghi các field profile đã được backend hỗ trợ. Không có API, database, entitlement hoặc quota mới.

## Recipe Library module · 2026-08-21

> 2026-08-21 · Status: PENDING_USER_TEST · Scope: Recipe Library presentation/state layer · Source: current mobile source và local checks

`recipes.tsx` giữ CRUD/AI/detail hiện có và giao phần library cho `components/recipe/*`. `lib/recipe-library.ts` sở hữu pure filter/sort/membership/normalization; `recipe-library-storage.ts` lưu collection/recent/optimized IDs local theo user. Backend `/recipes/*`, quota và database không đổi.

> 2026-07-29 · Status: TRIAGED · Scope: P1 cross-layer module workflows · Source: user-approved P1, current mobile/backend/API/models

> 2026-08-03 · Status: VERIFIED · Scope: merged six-route AI rate-limit ordering · Source: merge `a4f7f9f`, current route dependencies and real-Redis integration evidence

> 2026-08-05 · Status: IN_PROGRESS · Scope: subscription lifecycle MVP mitigation · Source: owner decision, current mobile implementation and executed local checks

> 2026-08-10 · Status: VERIFIED · Scope: AUTH-02 `/auth/sync` JWT trust boundary · Source: current backend patch and executed auth/Docker regression tests

> 2026-08-10 · Status: PENDING_USER_TEST · Scope: mobile email verification and password recovery workflow · Source: current mobile implementation and executed TypeScript/i18n checks

> 2026-08-18 · Status: PENDING_USER_TEST · Scope: V1 Recipe/Home/Profile synchronization · Source: current cross-layer implementation and local tests

## Mapping module

| Module | Entry | Biến/state | Function/service | Điều hướng/caller | API/data | Feature |
|---|---|---|---|---|---|---|
| Auth/session | `mobile/app/_layout.tsx`, `(auth)/*`, Settings | `session`, recovery state, provider/password status, `backendUser`, `initialized`, `isOnboarded` | `signIn/signUp/resendSignUpConfirmation/requestPasswordReset/preparePasswordRecovery/updatePassword/createPassword/changePassword/syncBackend` | Root guard → login/verify/reset/onboarding/tabs; Settings → create/change/recovery | Supabase email/recovery/provider metadata; unchanged `/auth/sync`, `/auth/onboarding`, `/auth/me`; users/profile/subscription | Auth/onboarding |
| Onboarding/deadline | `(auth)/onboarding.tsx` | target weight/date, weekly rate, risk acceptance, activity info | local `validateTargetDeadline`; `completeOnboarding`; `create_weight_goal_snapshot`; `calculate_weight_goal` | Multi-step onboarding → result → tabs | `/auth/onboarding`; `user_profiles`, `weight_goals` | Initial nutrition goal |
| Profile/weight goal | `(tabs)/profile.tsx` | selected goal + body/activity drafts | preview recommendation; keep via profile write; apply via explicit goal update | Profile confirmation/retry | recommendation, `/profile/weight-goal`, `/profiles/me` | Goal maintenance |
| Food/diary | Dashboard, Diary, Scan confirm | selected date, same-day daily cache, totals | food store + pure Home state helpers | Dashboard/Diary/Scan | `/foods/*`, `/food-logs/*`; foods/logs/profile goal | Nutrition diary |
| AI scan | `(tabs)/scan.tsx` | image, `scanResult`, quantity/meal/date, quota detail | `scanImage`, `_scan_food_impl`, local model/OpenAI, `quota_reservation`, `confirmScan` | Scan → confirm → diary or paywall | `/ai-scan/`, `/ai-scan/confirm`; scans/foods/logs/usage | Food recognition |
| Recipe AI/library | `(tabs)/recipes.tsx` | generated/saved recipe, localized metadata, expanded stable step ID | generators, name/step helpers, CRUD/pin/log | Recipes → modal detail/save/log/paywall | `/recipes/*`, migration 013, logs/usage | Recipe workflow |
| Subscription/quota | Root, Paywall, Profile, Scan/Recipes | customer info, backend entitlement, current product, `isPremium`, `willRenew`, expiration, usage summary | `subscriptionStore`, `usageStore`, RevenueCat service, payment/usage services | Verified free → purchase; active → manage; unknown → retry; restore riêng; quota exhaustion → paywall | `/payments/*`, `/usage/summary`; subscription/events/logs/reservations | Payment/quota |
| Localization | Root, Settings, API interceptor | current locale/resources | `waitForI18nReady`, `setAppLanguage`, `Accept-Language`, language routes | Settings changes locale; every API request carries language | `/languages`, translations; `users.locale`, `language_packs` | i18n |

## Cross-layer invariants

- Mobile store state is presentation/cache state; backend JWT identity, entitlement and quota are authoritative.
- Unverified email never reaches backend sync. Password recovery events skip backend sync, remain on Reset Password, update through Supabase and clear the local recovery session before returning to Login.
- Deadline UI uses local validators. Profile recommendation is server-calculated but non-mutating; a snapshot is replaced only after the user explicitly applies it.
- Food and recipe mutations refresh their primary state; calendar dots, usage and provider sync may retry independently.
- Subscription purchase fail closed khi state active hoặc unknown; store re-check active RevenueCat entitlement trước external purchase call. MVP không hỗ trợ switch-plan, không thay đổi restore/backend/quota contract.
- Recipe create/optimize and nutrition scan reserve quota before external work, then complete or refund through `usage_service.py`.
- RL-01/RL-03 bảo vệ đúng sáu AI routes theo thứ tự đã xác minh `verified authentication → rate limiter → quota/provider/business`; shared Redis lifecycle, counter/TTL atomicity và fail-open behavior đều `VERIFIED`. Multidimensional anti-automation vẫn là residual boundary.
- Source inspection confirms wiring only. No row represents UAT, Success or production verification.

## Nguồn legacy được bảo toàn

- `legacy-2026-07-29/05-modules.md` (Legacy module reference, Git history) giữ mapping module cũ để truy vết.
- `legacy-2026-07-29/08-d1-redo-recipes-spec.md` (D1 redo recipes historical spec, Git history) giữ target/checklist theo thời điểm; không phải accepted Decision, Success hoặc UAT. Workflow hiện hành do trang này và [API Flow](../02_ARCHITECTURE/API_FLOW.md) sở hữu.
