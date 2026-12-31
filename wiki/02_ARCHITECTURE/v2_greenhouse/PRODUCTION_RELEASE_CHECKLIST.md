# PRODUCTION RELEASE CHECKLIST — Mupy v2.0.0 (Codename: Greenhouse)

> **Ngày lập:** 2027-01-01  
> **Định danh Store:** `Mupy` (`com.ainutrition.app`, `ainutrition://`, RevenueCat `mupy_premium:monthly`, `mupy_premium:annual`, `mupy_premium_lifetime`)  
> **Nhánh phát hành:** `develop-v2` (tới khi ổn định trên Store với crash-free >= 99.5% mới gộp và dọn `mobile/`)  
> **Kiến trúc Production (`DEC-2026-005`):** **Render Starter (`$7/tháng`)** + **Supabase PostgreSQL (`qhqqptqqhyldfofkoxxc`)** + **Upstash Redis Free (`$0`)** — Docker backend `765 MB`, RAM idle `147.6 MiB` (dư dả trên `512 MB RAM`).

---

## 1. Triển khai Hạ tầng Cloud Backend (Dùng 4G/5G 24/7)

### 1.1. Supabase PostgreSQL (`qhqqptqqhyldfofkoxxc`)
1. Vào **Supabase Dashboard → Project Settings → Database** → copy chuỗi kết nối **Session pooler** hoặc **Direct connection** (`postgresql://postgres.<ref>:<password>@...`).
2. Chạy migrate & seed từ máy Windows (dùng `venv` hoặc Docker backend trỏ tạm vào `DATABASE_URL` production — **không ghi đè `backend/.env` dev**):
   ```powershell
   # Thay <SUPABASE_DB_URL> bằng chuỗi postgresql+asyncpg://...
   docker compose run --rm -e DATABASE_URL="<SUPABASE_DB_URL_ASYNC>" backend alembic upgrade head
   docker compose run --rm -e DATABASE_URL="<SUPABASE_DB_URL_SYNC>" backend python scripts/seed_vn_foods.py
   ```
3. Xác nhận sau migrate:
   - `alembic current` phải trả **`021 (head)`**.
   - `seed_vn_foods.py` in **`✅ Seeded 54/54 món`**.
   - Chạy kiểm tra SQL đối chiếu tại `docs/deploy/post-migration-checks.sql` (lưu ý head mới là **`021`**, không còn `019`).
4. **Khi sẵn sàng go-live công khai (Supabase Auth):**
   - **Bật lại `Confirm email`** trong *Authentication → Providers → Email*.
   - Gắn **Custom SMTP** (khuyến nghị **Resend** / Brevo) vì SMTP mặc định của Supabase giới hạn 2 email/giờ.
   - Xác nhận đủ 4 Redirect URLs: `ainutrition://verify-email`, `ainutrition://reset-password`, `ainutrition://transfer-device`, `ainutrition://auth/callback`.

### 1.2. Upstash Redis Free (`$0`)
1. Vào https://console.upstash.com → tạo database Redis mới (**Region:** `ap-southeast-1` Singapore, bật TLS).
2. Copy URL giao thức **`rediss://default:<password>@<host>:6379`** để điền vào `REDIS_URL` trên Render.

### 1.3. Render Starter (`$7/tháng`) từ `render.yaml`
1. Vào **Render Dashboard → New → Blueprint** → chọn repo `TinMapUUU/AI_Nutririon_App`, nhánh `develop-v2` (Render tự đọc [render.yaml](../../../render.yaml), `rootDir: backend`, `region: singapore`, `healthCheckPath: /health`).
2. Điền đủ **8 biến `sync: false`** trong Render Environment:
   - `DATABASE_URL` *(dùng chuỗi Supabase Postgres `postgresql+asyncpg://...`)*
   - `REDIS_URL` *(dùng chuỗi Upstash `rediss://...`)*
   - `SUPABASE_URL` (`https://qhqqptqqhyldfofkoxxc.supabase.co`)
   - `SUPABASE_SERVICE_KEY` *(legacy `service_role` — CHỈ đặt ở Render)*
   - `SUPABASE_JWT_SECRET` *(tùy chọn dự phòng `HS256`; project mới đã chạy `ES256` JWKS)*
   - `OPENAI_API_KEY` *(cho AI Food Scan `gpt-4o`, Recipes & AI Coach)*
   - `REVENUECAT_API_KEY` *(secret REST v1 key)*
   - `REVENUECAT_WEBHOOK_SECRET`
3. Gắn custom domain `api.nutritionhealth.id.vn` (hoặc dùng URL `https://mupy-api.onrender.com/api/v1`) và smoke test:
   ```powershell
   Invoke-WebRequest -UseBasicParsing https://api.nutritionhealth.id.vn/health
   Invoke-WebRequest -UseBasicParsing "https://api.nutritionhealth.id.vn/api/v1/app/version-check?platform=android&version=2.0.0"
   ```
   - Kỳ vọng: `/health` trả `200 {"status":"ok","environment":"production"}` và log Render **không** in SQL/base64/PII (`SQL_ECHO=false`).

---

## 2. Signing & CI/CD Mobile (`mobile_flutter/`)

### 2.1. GitHub Repository Variables & Secrets
- **Variables (công khai):**
  - `API_URL_PUBLIC` (`https://api.nutritionhealth.id.vn/api/v1`)
  - `SUPABASE_URL` (`https://qhqqptqqhyldfofkoxxc.supabase.co`)
  - `GOOGLE_WEB_CLIENT_ID` (`...apps.googleusercontent.com`)
  - `REVENUECAT_ANDROID_API_KEY` / `REVENUECAT_IOS_API_KEY`
  - `SENTRY_DSN` *(khuyến nghị bật cho Production; `sendDefaultPii=false` & `scrubSentryEvent` đã bật sẵn)*
  - `ADS_ENABLED` (`false` cho tới khi gắn ID AdMob thật)
  - `ADMOB_BANNER_ID` / `ADMOB_INTERSTITIAL_ID` *(cấm tiền tố test `ca-app-pub-3940256099942544` ở `production`)*
  - `ENABLE_3D_VIEWER` (`true` hoặc `false`)
- **Secrets (mật — KHÔNG commit):**
  - `SUPABASE_ANON_KEY` *(legacy `anon` key — **tuyệt đối không** dùng `service_role`)*
  - `ANDROID_KEYSTORE_BASE64` *(mã hóa base64 từ upload keystore ngoài repo)*
  - `ANDROID_KEYSTORE_PASSWORD`
  - `ANDROID_KEY_ALIAS`
  - `ANDROID_KEY_PASSWORD`

> **Cảnh báo bảo mật (`RISK-2026-035`):** File `mupy-upload.jks` ở root repo cần được di chuyển sang kho lưu trữ mật ngoài Git (và xoay vòng upload key trên Google Play Console nếu đã từng đẩy lên repo công khai).

### 2.2. Build Android AAB / APK (Google Play)
1. Sao chép [key.properties.example](../../../mobile_flutter/android/key.properties.example) → `mobile_flutter/android/key.properties` khi build cục bộ (đã gitignore).
2. Trên GitHub Actions, chạy workflow **`Build Android Release (AAB / APK)`** ([android-release.yml](../../../.github/workflows/android-release.yml)):
   - Kiểm tra tự động toàn bộ gate: `dart format`, `flutter analyze`, `check_env_config.dart`, `check_quota_sync.dart`, `check_phase6_hardening.dart`, `flutter test`.
   - Với **`production`**: bắt buộc `signing_mode = release_signed`, HTTPS công khai, cấm Google test AdMob ID.
   - Artifact `.aab` (Google Play) / split APKs (`armeabi-v7a`, `arm64-v8a`, `x86_64`) được lưu `14` ngày; keystore tạm được xóa trong bước `if: always()`.
3. Kiểm tra SHA-1 của upload keystore đã được thêm vào **Google Cloud Console → OAuth 2.0 Android Client (`com.ainutrition.app`)** để tránh `DEVELOPER_ERROR` (code 10).

### 2.3. Build iOS `.ipa` / TestFlight / App Store
- **Test miễn phí cá nhân (hiện tại):** Chạy [ios-unsigned-ipa.yml](../../../.github/workflows/ios-unsigned-ipa.yml) (`target_mode=live`, `app_env=preview`, `api_url_public=https://.../api/v1`) → tải `.ipa` → cài qua **Sideloadly**.
- **Phát hành TestFlight / App Store (cần tài khoản Apple Developer `$99/năm`):**
  1. Thiết lập **Distribution Certificate + Provisioning Profile** (`com.ainutrition.app`) trên Codemagic hoặc Xcode / GitHub Actions `macos-latest` (chỉ ký sau khi cấp secrets Apple).
  2. Xác nhận Capability: **Sign in with Apple**, **Associated Domains / URL Scheme `ainutrition://`**, **In-App Purchase (RevenueCat)**, `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`.
  3. Chú ý **App Review bắt buộc:** Mupy đã có **Sign in with Apple** (khi cung cấp Google Sign-In) và **xóa tài khoản 2 bước** ngay trong `Settings` + trang web `delete-account.html`. Khi phát hành bản Store, nhớ **tắt** `NSAllowsLocalNetworking` trong `Info.plist` nếu không còn cần test LAN.

---

## 3. Khai báo Quyền riêng tư (Store Compliance)

### 3.1. Google Play Data Safety
| Nhóm dữ liệu | Thu thập | Chia sẻ bên thứ 3 | Mục đích | Mã hóa khi truyền | Cho phép xóa |
| --- | --- | --- | --- | --- | --- |
| Email, Tên, User ID (Supabase Auth) | Có | Không (Auth processor) | Quản lý tài khoản, đồng bộ thiết bị | HTTPS | Có (`DELETE /account` + web) |
| Dữ liệu sức khỏe & dinh dưỡng (chiều cao, cân nặng, mục tiêu, nhật ký bữa ăn, dị ứng) | Có | Không (gửi ẩn danh tối thiểu tới OpenAI khi dùng Coach) | Tính TDEE, theo dõi dinh dưỡng, tư vấn AI | HTTPS | Có |
| Ảnh bữa ăn / Thư viện ảnh | Có (tùy chọn khi quét) | OpenAI Vision để phân tích | Nhận diện món ăn & ước tính calo/macro | HTTPS | Có |
| Lịch sử mua hàng / gói đăng ký | Có | RevenueCat / Google Play Billing | Mở khóa & đồng bộ quyền Premium | HTTPS | Có |
| Chẩn đoán lỗi / Crash logs | Có (nếu bật `SENTRY_DSN`) | Sentry *(đã tắt PII & lọc `21+` khóa nhạy cảm qua `scrubSentryEvent`)* | Theo dõi độ ổn định ứng dụng | HTTPS | Không gắn PII |
| Quảng cáo (chỉ Free tier khi `ADS_ENABLED=true`) | Có (AdMob SDK) | Google AdMob *(tắt khi Premium / thiếu consent)* | Hiển thị quảng cáo bản miễn phí | HTTPS | N/A |

### 3.2. Apple App Store Privacy Nutrition Labels
- **Data Linked to You:** Contact Info (Email, Name), Health & Fitness (Nutrition, Weight/Height goals), Identifiers (User ID), Purchases (Subscription status), User Content (Food photos uploaded for scanning, Coach messages).
- **Data Not Linked to You:** Diagnostics (Crash Data via Sentry with `sendDefaultPii=false` & PII scrubbing).
- **Tracking:** Chỉ khai báo *Data Used to Track You* **nếu** bật `ADS_ENABLED=true` với ATT prompt; mặc định `ADS_ENABLED=false` → **No Tracking**.
- **URL bắt buộc:**
  - Privacy Policy: `https://tinmapuuu.github.io/ai-nutrition-legal/privacy-policy.html`
  - Terms of Use: `https://tinmapuuu.github.io/ai-nutrition-legal/terms-of-use.html`
  - Account Deletion: `https://api.nutritionhealth.id.vn/delete-account.html`

---

## 4. Release Notes `v2.0.0` (Song ngữ VI / EN)

### Tiếng Việt
> **Mupy 2.0 — Diện mạo Greenhouse hoàn toàn mới!**
> - **Giao diện Greenhouse mới:** Thiết kế sáng/tối dịu mắt, mượt mà hơn, hỗ trợ *Giảm chuyển động* và trình đọc màn hình (*Accessibility*).
> - **Khu vườn Dinh dưỡng (Garden):** Nuôi dưỡng cây 5 giai đoạn phát triển & mở khóa 3 Biome theo chuỗi ngày ăn uống lành mạnh và thành tựu.
> - **Quét món AI nhanh & trung thực hơn:** Hỗ trợ quét 1–5 ảnh cùng lúc qua OpenAI Vision (`gpt-4o`), nén ảnh thông minh tiết kiệm dung lượng mạng, tự hiển thị cảnh báo độ tin cậy.
> - **Khám phá món ăn 3D & Vi lượng:** Theo dõi Chất xơ miễn phí, 11 vi chất chuyên sâu cho gói Premium, và mô hình món ăn 3D xoay 360° trực quan.
> - **Công thức, Phân tích & AI Coach:** Biểu đồ calo/macro tương tác theo ngày/tuần/tháng (Free 7 ngày, Premium 30 & 90 ngày) và trợ lý AI cá nhân hóa theo dị ứng & mục tiêu.

### English
> **Mupy 2.0 — Introducing the All-New Greenhouse Experience!**
> - **Fresh Greenhouse Design:** Refined light & dark themes built for smooth performance, Reduced Motion, and screen-reader accessibility.
> - **Virtual Nutrition Garden:** Grow a 5-stage plant and unlock 3 biomes through healthy daily streaks and achievements.
> - **Faster, Honest AI Food Scanner:** Batch-scan 1–5 meal photos powered by OpenAI Vision (`gpt-4o`) with smart image compression and transparent confidence cues.
> - **3D Dish Explorer & Micronutrients:** Track fiber for free, unlock 11 micronutrients with Premium, and explore interactive 360° dish visuals.
> - **Recipes, Insights & AI Coach:** Interactive calorie/macro charts (7-day Free, 30 & 90-day Premium) plus allergy- and goal-aware AI coaching.

---

## 5. Cổng nghiệm thu UAT Thiết bị thật (10 luồng bắt buộc trước Public Release)

| # | Luồng | Android thật | iOS thật | Ghi chú bằng chứng |
| --- | --- | --- | --- | --- |
| 1 | Email / Google / Apple Sign-In + 1-device OTP transfer | `PENDING_USER_TEST` | `PARTIAL` *(Email + Sync OK)* | Verify Apple & OTP transfer |
| 2 | Onboarding TDEE 4 bước + underage guard | `PENDING_USER_TEST` | `PENDING_USER_TEST` | Kiểm tra macro mục tiêu lưu đúng DB |
| 3 | AI Food Scanner (camera thật, batch 1–5, lỗi 1 phần, refund quota) | `PENDING_USER_TEST` | `PARTIAL` *(Scan LAN OK)* | Kiểm tra cả 4G/5G + từ chối/cấp lại quyền camera |
| 4 | Food Diary (create, `vn-{id}`, `PATCH` edit, delete, offline FIFO sync) | `PENDING_USER_TEST` | `PENDING_USER_TEST` | Bật/tắt chế độ máy bay chống trùng bản ghi |
| 5 | Recipe Studio (URL/YouTube/name → log vào Diary macro > 0) | `PENDING_USER_TEST` | `PENDING_USER_TEST` | Kiểm tra Free `403` Optimize |
| 6 | Nutrition Insights (Free 7 ngày vs PRO 30/90 ngày) & AI Coach | `PENDING_USER_TEST` | `PENDING_USER_TEST` | Kiểm tra reactive `Free → PRO` reload |
| 7 | Virtual Garden (5 cấp, 3 biome, claim thành tựu, Reduced Motion) | `PENDING_USER_TEST` | `PENDING_USER_TEST` | Đo độ mượt trên máy tầm trung |
| 8 | RevenueCat Sandbox/Prod (mua mới, restore, hết hạn, `mupy_premium_lifetime`) | `PENDING_USER_TEST` | `PENDING_USER_TEST` | Kiểm tra fail-closed repurchase guard |
| 9 | AdMob thật + UMP consent (không hiện cho Premium, không còn test ID) | `PENDING_USER_TEST` | `PENDING_USER_TEST` | Bật `ADS_ENABLED=true` chỉ sau khi chặn danh mục nhạy cảm |
| 10 | Đổi mật khẩu, xóa tài khoản trong app & web `delete-account.html` | `PENDING_USER_TEST` | `PENDING_USER_TEST` | Xác nhận xóa sạch Supabase + Postgres + Redis |

---

## 6. Chiến lược Cắt chuyển & Quay lui (Cutover & Rollback)
- Phát hành **Mupy v2.0.0** từ `mobile_flutter/` qua **Google Play Closed/Open Testing** và **Apple TestFlight** trước khi rollout rộng.
- Giữ nguyên thư mục **`mobile/`** (đóng băng làm bản tham chiếu v1) và tag rollback `v1` cho tới khi bản v2 đạt **crash-free rate >= 99.5%** tối thiểu 1 chu kỳ ổn định trên Production.
- Nếu sự cố backend nghiêm trọng xảy ra sau deploy: Render hỗ trợ **1-click Rollback** về Docker image/deploy trước đó; tuyệt đối không chạy downgrade Alembic trên DB đang có dữ liệu người dùng thật khi chưa backup `pg_dump`.
