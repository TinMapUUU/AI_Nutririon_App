# Decisions

> 2026-07-29 · Status: DETECTED · Scope: decisions · Source: bootstrap

> 2026-08-05 · Status: IN_PROGRESS · Scope: subscription lifecycle MVP mitigation · Source: owner decision, current mobile implementation and executed local checks

## Decision index

| Ngày | ID | Quyết định | Scope | Status | Record |
| --- | --- | --- | --- | --- | --- |
| 2026-07-30 | DEC-2026-001 | `/auth/sync` chỉ được chọn/mutate account theo `sub` và email từ verified JWT; body mismatch trả generic `403`; không email-based merge | Auth/security trust boundary | `VERIFIED` | [Decision record](#dec-2026-001), [review](../06_REPORTS/v1_history/2026-07-30-p0-auth-sync-security-review.md) |
| 2026-08-05 | DEC-2026-002 | MVP không hỗ trợ switch-plan khi Premium active; active/unknown state fail closed trước purchase | Subscription/payment lifecycle | `IN_PROGRESS` | [Decision record](#dec-2026-002), [review](../06_REPORTS/v1_history/2026-08-05-subscription-lifecycle-feasibility-review.md) |
| 2026-08-11 | DEC-2026-003 | Chốt baseline redesign mobile: tab order, locale Việt, Back header, semantic teal/Lavender và global dark theme | Mobile UI/design system | `PENDING_USER_TEST` | [Decision record](#dec-2026-003) |
| 2026-12-26 | DEC-2026-004 | Định hướng nâng cấp Mupy v2 (codename Greenhouse): giữ nguyên thương hiệu/Store `Mupy`, Rive 5A / Filament 3D 5B, 5 tab có `Garden`, backend additive + Free 7-day Insights; **đã chốt Option 2 (Flutter 3.50.4 + Dart 3.14.4 + Riverpod + GoRouter + Drift + Rive tại `mobile_flutter/`, đóng băng `mobile/` làm tham chiếu)** | Product identity, mobile architecture, backend & design system | `ACCEPTED` | [Decision record](#dec-2026-004), [Phase 1 docs](../02_ARCHITECTURE/v2_greenhouse/ARCHITECTURE_PROPOSAL.md) |
| 2026-12-31 | DEC-2026-005 | Giữ 1 Monorepo; Dev dùng Postgres Docker (`021 head`) + Redis cục bộ & Supabase Free mới cho Auth; Production dùng Render Starter `$7/tháng` (`Root Directory = backend`) + Supabase Postgres + Upstash Redis Free; hoãn Vercel tới khi làm `admin_web/`; gỡ PyTorch/model local chuyển AI Scan sang OpenAI Vision trực tiếp | Hosting, repo topology, AI Scan backend & cost optimization | `ACCEPTED` | [Decision record](#dec-2026-005) |
<!-- WIKIQA:DECISION_ROWS -->

## DEC-2026-001

> 2026-07-30 · Status: VERIFIED · Scope: `/auth/sync` identity trust boundary · Source: current `auth.py`, `auth_service.py`, `test_auth.py`, executed pytest/compileall

- **Decision:** Verified JWT/Supabase identity is authoritative. `supabase_uid` and `email` in the request body are consistency checks only; mismatch is rejected with generic `403 Identity mismatch`.
- **Rationale:** Prevent cross-account lookup, merge, relink or mutation based solely on client-controlled identity fields.
- **Contract:** No request/response schema change; legitimate new-user sync and account switching remain supported.
- **Evidence:** P0 regression tests `2 passed`, auth tests `10 passed`, full backend suite `38 passed`, `python -m compileall app/ -q` exit `0`.
- **Boundary:** This decision covers the `/auth/sync` trust boundary only. It does not certify production security, provider runtime, rate limiting, upload limits, exception sanitization or quota concurrency.

## DEC-2026-002

> 2026-08-05 · Status: IN_PROGRESS · Scope: subscription lifecycle MVP mitigation · Source: owner decision `IMPLEMENT_MVP_MITIGATION_FIRST`, current mobile source and executed local checks

- **Decision:** Khi Premium active, không cho phép mua lại hoặc switch-plan; UI hiển thị current plan/lifecycle và `Quản lý gói`. Khi state không xác định, purchase fail closed và chỉ cho retry verification.
- **Rationale:** Tránh tạo giao dịch mới khi app không thể cam kết switch-plan hoặc phản ánh đúng final provider state.
- **Contract:** Không đổi backend API/schema, RevenueCat config, quota hay restore behavior. Purchase chỉ mở khi verified state không có active Premium.
- **Evidence:** `typecheck`, `i18n:check`, `subscription:check` và `ui:check` đều PASS.
- **Boundary:** Implementation đã `AUTOMATED_TESTED` nhưng chưa có Development Build/store UAT; PAY-01 không được đóng.

## DEC-2026-003

> 2026-08-11 · Status: PENDING_USER_TEST · Scope: mobile navigation, localization and color/theme baseline · Source: owner-approved direction, current implementation, static WCAG calculation and executed local checks

- **Decision:** Giữ tab order `Home → Diary → Scan → Recipe → Profile`; locale mặc định là tiếng Việt; bỏ hamburger, dùng Back cho màn hình con và không hiển thị Back giả ở tab gốc; chữ teal nhỏ dùng `primaryCTA #08615C`; dark mode là theme toàn cục do Settings điều khiển.
- **Dark tokens:** `background #0F1719`, `surface #161F21`, `border #223033`, `textPrimary #EBF1F2`, `textSecondary #9FAFB3`, `primary/primaryCTA #3FB7BB`. Giữ nguyên Coral `#FF8A73`, Lavender `#CBB8E8`, Error `#E2685C`, Warning background `#4A3417`, Warning text `#F4C572`.
- **Accessibility correction:** Trên Lavender solid light mode, dùng `textPrimary #152625` (`6.96:1`) thay vì chữ trắng (`2.26:1`) hoặc `primary #0E8A82` (`1.87:1`). Trên CTA dark `#3FB7BB`, dùng `dark.background #0F1719` (`7.52:1`) thay vì chữ trắng (`2.41:1`).
- **Evidence:** Code mobile đã triển khai semantic theme, Settings persistence, tab order và locale fallback; `typecheck`, `i18n:check`, `ui:check`, `subscription:check`, `quota:check`, Expo config và Android resource compile đều PASS.
- **Boundary:** Chưa có screenshot comparison, device visual UAT hoặc xác nhận của người dùng cho light/dark trên iOS/Android; không nâng lên `VERIFIED`.

## DEC-2026-004

> 2026-12-26 · Status: ACCEPTED · Scope: Mupy v2 (codename Greenhouse) Phase 1 audit, brand continuity, visual/3D direction, navigation IA, additive backend & framework selection · Source: user-confirmed `/grill-me` decisions + Option 2 (Flutter) sign-off, read-only audit on `develop-v2`, local Windows toolchain check

- **Decision (6 điểm đã chốt chính thức bởi Product Owner):**
  1. **Store & Product Identity:** Giữ nguyên tên sản phẩm & định danh Store là **`Mupy`** (`com.ainutrition.app`, `ainutrition://`, EAS org `tinmapumaps-team`, `projectId: 0af378c9-e5b2-4116-b77a-5cfc6a61659c`, RevenueCat IDs `mupy_premium:monthly`, `mupy_premium:annual`, `mupy_premium_lifetime`). `Greenhouse` chỉ là codename nâng cấp v2 và định hướng Design System / Virtual Garden.
  2. **Framework Track (ACCEPTED — Option 2):** Chọn **`Flutter 3.50.4 + Dart 3.14.4 + Riverpod + GoRouter + Drift + Rive`** phát triển song song tại `mobile_flutter/` (đóng băng `mobile/` làm bản tham chiếu cho tới khi đạt 100% parity và UAT thiết bị thật Android + iOS). **Dùng `drift` (loại `Isar` đã ngừng bảo trì)**; cách ly Design System lên core `widgets` + `ThemeExtension` để tránh ảnh hưởng từ việc tách `material_ui`/`cupertino_ui` trên Flutter 3.50; bố trí macOS CI (Codemagic / GitHub Actions `macos-latest`) cho build & ký iOS.
  3. **Rive & 3D Strategy:** **Phase 5A** dùng **Rive (`.riv`)** cho Virtual Garden, Mascot & Thành tựu; **Phase 5B (tùy chọn)** mới triển khai Real 3D (`.glb`) bằng native Google Filament (`thermion_flutter`) khi có bộ model chuẩn. Không nhúng WebView Three.js vào UI cốt lõi.
  4. **Navigation IA (5 Tab):** `Home → Diary → Scan (nút trung tâm nổi bật) → Garden → Profile` *(thay thế tạm thời tab order `Recipe` ở `DEC-2026-003` khi triển khai v2)*; giữ trọn 100% **Recipe Studio** qua entry nổi bật tại `Diary` và `Home`.
  5. **Backend Additive & Free/Premium Boundary:** Cho phép mở rộng Backend tương thích ngược 100% cho 6 khoảng trống đã xác minh (sửa bug macro = 0 của `POST /food-logs/from-recipe`, thêm `PATCH /food-logs/{log_id}`, `GET /nutrition/trends`, Alembic `020` `water_logs`, Alembic `021` `user_streaks`/`garden_state`/`user_achievements`/tùy chọn `coach_messages`, header `X-Timezone` fallback `Asia/Ho_Chi_Minh`). Mở **basic 7-day insights + Virtual Garden** cho Free tier; giữ **30-day trends, Micronutrients, AI Coach, Unlimited Scan** cho Premium.
  6. **Documentation Location:** Bộ tài liệu Mupy v2 (codename Greenhouse) được hợp nhất tại `wiki/02_ARCHITECTURE/v2_greenhouse/` (chuyển từ `architecture/greenhouse/` ngày `2026-12-27`, tách biệt khỏi `docs/legal/*.html` công khai).
- **Local Toolchain Check (Windows, 2026-12-26):** Đã có **Android SDK** (`C:\Users\Admin\AppData\Local\Android\Sdk`), `adb.exe`, **JDK 17**, **Docker**. **Chưa cài Flutter SDK / Dart**, chưa set `ANDROID_HOME` / `ANDROID_SDK_ROOT`, chưa có `gh` CLI và không có macOS/Xcode cục bộ.
- **Greenhouse Visual Direction (thay thế màu baseline cũ của `DEC-2026-003` khi thực thi v2):** Primary `#1C6B42`, Accent `#86D3A0`, Light Background `#F5F8F5`, Dark Background `#14231B`, White Surface `#FFFFFF` — triển khai bằng Flutter `ThemeExtension` trên core `widgets` (gỡ bỏ coupling `PlatformColor` Android XML).
- **Evidence:** [PROJECT_AUDIT.md](../02_ARCHITECTURE/v2_greenhouse/PROJECT_AUDIT.md), [TECHNOLOGY_COMPARISON.md](../02_ARCHITECTURE/v2_greenhouse/TECHNOLOGY_COMPARISON.md), [ARCHITECTURE_PROPOSAL.md](../02_ARCHITECTURE/v2_greenhouse/ARCHITECTURE_PROPOSAL.md), [MIGRATION_ROADMAP.md](../02_ARCHITECTURE/v2_greenhouse/MIGRATION_ROADMAP.md), [RISK_ASSESSMENT.md](../02_ARCHITECTURE/v2_greenhouse/RISK_ASSESSMENT.md).

## DEC-2026-005

> 2026-12-31 · Status: ACCEPTED · Scope: Monorepo vs multi-repo, Render/Supabase/Vercel strategy & PyTorch removal · Source: owner `/grill-me` decisions + measured Docker footprint (`2.14GB → 765MB`, `436.6MiB → 147.6MiB`)

- **Decision:**
  1. **Giữ 1 Monorepo:** Không tách riêng 2 repo FE/BE để đảm bảo đồng bộ schema/API contract tự động (ví dụ `check_quota_sync.dart`) và giảm chi phí phối hợp. Khi deploy cloud dùng `Root Directory` riêng (`backend` trên Render, `admin_web` sau này trên Vercel).
  2. **Môi trường Dev hiện tại:** Dùng PostgreSQL 16 (`021 head`, `54` món Việt) + Redis 7 trên Docker máy Windows cho tốc độ cao và tránh pause 7 ngày; tạo project **Supabase Free mới** chỉ phục vụ Auth JWT.
  3. **Môi trường Production sau khi test xong:** Mở lại **Render Starter (`$7/tháng`)** (`Root Directory = backend`, không ngủ đông) + **Supabase PostgreSQL** + **Upstash Redis Free**.
  4. **Chưa dùng Vercel ngay:** Trang pháp lý đã có GitHub Pages; app mobile chạy trên thiết bị người dùng nên Vercel không giảm tải Render. Vercel (`$0`) sẽ được thêm khi phát triển **`admin_web/`** (quản trị user realtime, báo cáo góp ý, doanh thu RevenueCat vs chi phí hạ tầng).
  5. **Gỡ PyTorch/model local và nhánh tham vấn `food_database_vn` khỏi luồng quét ảnh Backend:** Chuyển **cả** AI Food Scan (`ai_scan.py`) và Recipe Image Scan (`recipes.py`) sang gọi thẳng **OpenAI Vision (`gpt-4o`)**, loại bỏ `torch`/`torchvision`, 2 file `.pth` trùng và mọi tra cứu `food_database_vn` khi quét ảnh/sinh công thức để tối ưu RAM (`436.6MiB → 147.6MiB`) trên gói Render `512 MB RAM`. Giữ nguyên bảng `FoodDatabaseVN` (`54` món Việt) cho tìm kiếm thủ công Food Diary (`GET /foods/search`) và gợi ý AI Coach (`recommendation_engine.py`).
- **Evidence:** Docker build & runtime measurements (`ai-nutrition-app-backend:latest` `765MB`, `147.6MiB`), `NO_TORCH_OK`, `pytest` kèm Redis thật (`251 passed, 3 skipped`, `14.57s`).
- **Boundary:** Chưa có mã nguồn nào trong `mobile/` hay `backend/` được thay đổi; `mobile_flutter/` chưa được khởi tạo. Cần hoàn thành Phase 0 (bảo mật `RISK-2026-035`, cài Flutter SDK + set `ANDROID_HOME`, chạy baseline backend `pytest`, `mobile-ci.yml`) và hoàn thiện Phase 2 Architecture spec trước khi scaffold `mobile_flutter/`.
