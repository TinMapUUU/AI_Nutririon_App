# PHASE 0 CHECKLIST — Mupy v2 (Codename: Greenhouse)

> **Ngày cập nhật:** 2026-12-27  
> **Nhánh:** `develop-v2`  
> **Quyết định nền tảng (`DEC-2026-004`):** Giữ nguyên định danh **`Mupy`** (`com.ainutrition.app`, `ainutrition://`, `mupy_premium:*`); triển khai **Option 2 (`Flutter 3.50.4 + Dart 3.14.4 + Riverpod + GoRouter + Drift + Rive`)** song song tại `mobile_flutter/` và đóng băng `mobile/` làm tham chiếu.

---

## 1. Hạng mục đã hoàn thành trong repository

- [x] **Dọn vệ sinh repository (28 mục đã xác nhận xóa sạch `0` mục còn sót):**
  - Crash logs JVM (`hs_err_pid24572.log`, `replay_pid24572.log`, 4 log trong `mobile/android/`), log Expo cũ (`mobile/expo-*.log`, `startup-log.txt`), `mobile/dist/`, `package-lock.json` rỗng ở root, `project-tree.txt`, `tmp_validator/`, `__pycache__/`, `.pytest_cache/`.
  - Thư mục backup cũ `mobile/android-backup/` (37 file được Git theo dõi + `.gradle`/`.cxx`/`build`).
  - 5 script Python báo cáo Word (`build_full_docx.py`, `generate_mermaid_doc.py`, `validate_diagrams.py`, `validate_docx.py`, `verify_final.py`) và 3 file báo cáo thực tập (`BAO_CAO_THUC_TAP_DOANH_NGHIEP.docx/.md`, `MERMAID_DIAGRAMS.md`).
  - Bảo toàn nguyên vẹn: `mupy-upload.jks`, `backups/`, `mobile/package-lock.json`, `mobile/`, `backend/`, `docs/`, `wiki/`, `wiki/02_ARCHITECTURE/v2_greenhouse/`, `.venv/`.
- [x] **Kích hoạt `.github/workflows/mobile-ci.yml` (trước đó rỗng 0 byte):**
  - Job `legacy-mobile-checks` (Node `24` + Python `3.12`): chạy đủ 8 cổng kiểm tra trên `mobile/` (`typecheck`, `test:v1`, `i18n:check`, `theme:check`, `ui:check`, `subscription:check`, `quota:check`, `eas:check`).
  - Job `flutter-checks`: tự động kích hoạt `flutter pub get`, `dart format --output=none --set-exit-if-changed .`, `flutter analyze`, và `flutter test` ngay khi `mobile_flutter/pubspec.yaml` xuất hiện.
- [x] **Xác minh lại 8/8 cổng chất lượng mobile sau khi dọn repo (2026-12-27):** `typecheck`, `test:v1` (`192/192` PASS, 695ms), `i18n:check`, `theme:check`, `ui:check`, `subscription:check`, `quota:check`, `eas:check` đều exit `0`.

---

## 2. Cổng bảo mật & vận hành bắt buộc (Product Owner thực hiện ngoài repo)

> [!CAUTION]
> **Hard Gate trước khi public code hoặc phát hành production:** Không bỏ qua `RISK-2026-035` và `RISK-2026-025/029/033`.

### 2.1 `RISK-2026-035` — Khóa Supabase `service_role` cũ trong Git history (`CRITICAL`)
- [ ] Đăng nhập **Supabase Dashboard → Project Settings → API**, **thu hồi / xoay vòng (rotate/revoke)** khóa `service_role` legacy đã từng nằm trong lịch sử Git của `mobile/eas.json`.
- [ ] Cập nhật secret `SUPABASE_SERVICE_KEY` mới trên **Render** (và môi trường local `backend/.env`), tuyệt đối **không** đặt `service_role` vào bất kỳ biến `EXPO_PUBLIC_*` / `--dart-define` / client config nào.
- [ ] Kiểm tra `npx eas env:list preview` và `production` không còn giá trị `service_role`.
- [ ] Sau khi được phê duyệt riêng, dọn lịch sử Git bằng `git filter-repo` (chỉ thực hiện khi đã backup repo và đồng bộ với mọi clone).

### 2.2 `mupy-upload.jks` — Upload Keystore Google Play (`HIGH`)
- [ ] Sao lưu `mupy-upload.jks` vào kho lưu trữ bảo mật mã hóa ngoài repository (ví dụ: password manager / cloud vault riêng).
- [ ] Chạy lệnh kiểm tra SHA-1 cục bộ và đối chiếu với **Google Cloud Console → Android OAuth Client (`com.ainutrition.app`)** + **Play Console App Integrity**:
  ```powershell
  keytool -list -v -keystore mupy-upload.jks
  ```
- [ ] Sau khi xác nhận bản sao lưu mở được và trùng khớp SHA-1, **di chuyển/gỡ `mupy-upload.jks` khỏi thư mục gốc repo**.

### 2.3 API Production & Quyền riêng tư (`RISK-2026-025 / 029 / 033`)
- [ ] Kiểm tra **Render** dashboard cho `nutritionhealth.id.vn`: trạng thái service, cold-start, log lỗi, và revision Alembic đang chạy trên DB production (`017` hay `019`).
- [ ] Probe `/health` và form xóa tài khoản công khai `docs/legal/delete-account.html` (đảm bảo không còn 404/timeout).
- [ ] Chốt phương án `RISK-2026-025`: triển khai worker xóa dữ liệu sau 30 ngày **hoặc** cập nhật Privacy Policy cho đúng thực tế triển khai.

### 2.4 Chuẩn bị hạ tầng iOS cho Flutter
- [ ] Chọn nền tảng **macOS CI** để build & ký iOS từ Windows: **Codemagic** (đề xuất gọn nhất cho Flutter) hoặc **GitHub Actions `macos-latest`**.
- [ ] Chuẩn bị **Apple Developer Account** + bật **Sign in with Apple** capability cho App ID `com.ainutrition.app` (bắt buộc theo Apple Guideline 4.8 vì app có Google Sign-In) + cấu hình Apple provider trên Supabase Dashboard.

---

## 3. Thiết lập môi trường Flutter trên Windows

### 3.1 Trạng thái kiểm tra thực tế (2026-12-27)
| Thành phần | Trạng thái | Ghi chú |
|---|---|---|
| **Ổ `C:` trống** | **`13.2 GB`** | Giữ nguyên không bị chiếm dụng |
| **Ổ `D:` trống** | **`35.0 GB`** | Đã cài Flutter `3.50.4` tại `D:\src\flutter` (~1.6 GB) & `PUB_CACHE=D:\.pub-cache` |
| **Flutter / Dart / DevTools** | ✅ Đã cài | **Flutter `3.50.4`** (`stable`, rev `fd84ba6db8`), **Dart `3.14.4`**, **DevTools `2.61.0`** |
| **Android SDK** | ✅ Sẵn sàng | `C:\Users\Admin\AppData\Local\Android\Sdk` (Android SDK `36.0.0`, `platform android-36.1`, `build-tools 36.0.0`, Emulator `36.6.11.0`, OpenJDK `21.0.10`, **`cmdline-tools/latest`**, **`All Android licenses accepted`**) |
| **`ANDROID_HOME` / `ANDROID_SDK_ROOT`** | ✅ Đã cấu hình | Biến User trỏ về `C:\Users\Admin\AppData\Local\Android\Sdk` |
| **`adb.exe`** | ✅ Đã thêm `PATH` | `Android Debug Bridge 1.0.41 / 37.0.0` tại `...\Sdk\platform-tools\adb.exe` |
| **`PUB_CACHE`** | ✅ Đã cấu hình | `D:\.pub-cache` |
| **JDK 17** | ✅ Có sẵn | `C:\Program Files\Microsoft\bin\java.exe` (Android Studio JBR OpenJDK `21.0.10` được `flutter doctor` tự phát hiện) |
| **Docker** | ✅ Đang chạy (`29.3.1`) | `ai-nutrition-app-db-1` (`postgres:16-alpine`, `5433->5432`) & `ai-nutrition-app-redis-1` (`redis:7-alpine`, `6379->6379`) đều `healthy`/`PONG` |
| **Visual Studio C++** | ℹ️ Không cần | Cảnh báo `flutter doctor` cho Windows Desktop apps (không ảnh hưởng build Android/iOS mobile) |
| **`winget`** | ✅ Có sẵn | `C:\Users\Admin\AppData\Local\Microsoft\WindowsApps\winget.exe` |

### 3.2 Các bước cài đặt khuyến nghị (PowerShell)
```powershell
# 1. Tạo thư mục trên ổ D và clone Flutter kênh stable
New-Item -ItemType Directory -Force -Path D:\src | Out-Null
git clone https://github.com/flutter/flutter.git -b stable D:\src\flutter

# 2. Cấu hình biến môi trường User (giữ gọn ổ C)
[Environment]::SetEnvironmentVariable("ANDROID_HOME", "$env:LOCALAPPDATA\Android\Sdk", "User")
[Environment]::SetEnvironmentVariable("ANDROID_SDK_ROOT", "$env:LOCALAPPDATA\Android\Sdk", "User")
[Environment]::SetEnvironmentVariable("PUB_CACHE", "D:\.pub-cache", "User")

$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
$addPaths = @("D:\src\flutter\bin", "$env:LOCALAPPDATA\Android\Sdk\platform-tools")
foreach ($p in $addPaths) {
  if ($userPath -notlike "*$p*") { $userPath = "$userPath;$p" }
}
[Environment]::SetEnvironmentVariable("Path", $userPath.Trim(";"), "User")

# 3. Mở terminal mới rồi kiểm tra
flutter --version
flutter config --android-sdk "$env:LOCALAPPDATA\Android\Sdk"
flutter doctor -v
```
*(Nếu `flutter doctor` yêu cầu chấp nhận giấy phép Android: chạy `flutter doctor --android-licenses`.)*

---

## 4. Chạy Baseline Backend `pytest` qua Docker

### Vì sao không chạy trực tiếp bằng Python local?
- Máy local đang cài **Python `3.14.3`** (và `.venv` hiện không có `pytest`/dependencies).
- `backend/Dockerfile` và `backend-ci.yml` chuẩn hóa trên **`python:3.12-slim`**, `torch==2.3.1`, `torchvision==0.18.1`, PostgreSQL `16-alpine`, và Redis `7-alpine`.
- Hiện **Docker Desktop chưa bật** (`failed to connect to the docker API at npipe:////./pipe/dockerDesktopLinuxEngine`).

### Quy trình chạy baseline an toàn (không ghi đè DB phát triển `ai_nutrition`)
Sau khi **mở Docker Desktop**:
```powershell
# 1. Bật PostgreSQL và Redis (db publish port 5433, redis publish port 6379 theo docker-compose.yml)
docker compose up -d db redis

# 2. Tạo database test riêng (tương đồng backend-ci.yml)
docker compose exec db psql -U postgres -c "DROP DATABASE IF EXISTS ai_nutrition_test;"
docker compose exec db psql -U postgres -c "CREATE DATABASE ai_nutrition_test;"

# 3. Chạy migration & full pytest trong container backend (môi trường Python 3.12 đúng chuẩn)
docker compose run --rm --no-deps `
  -e DATABASE_URL=postgresql+asyncpg://postgres:password@db:5432/ai_nutrition_test `
  -e REDIS_URL=redis://redis:6379/0 `
  -e TEST_REDIS_URL=redis://redis:6379/15 `
  -e SUPABASE_URL=https://placeholder.supabase.co `
  -e SUPABASE_SERVICE_KEY=placeholder `
  -e SUPABASE_JWT_SECRET=placeholder-secret-at-least-32-chars-long `
  -e OPENAI_API_KEY=placeholder `
  -e ANTHROPIC_API_KEY=placeholder `
  -e STRIPE_SECRET_KEY=sk_test_placeholder `
  -e STRIPE_WEBHOOK_SECRET=whsec_placeholder `
  -e REVENUECAT_API_KEY=placeholder `
  backend sh -c "alembic upgrade head && pytest tests/test_rate_limit_redis.py -v && pytest tests/ -v --tb=short"
```
*(Ghi lại tổng số test pass/fail thực tế vào `wiki/04_QUALITY/TEST_MATRIX.md` và `wiki/07-changelog.md` sau khi chạy.)*

---

## 5. Tiêu chí nghiệm thu (Exit Gate Phase 0)

- [ ] `.github/workflows/mobile-ci.yml` có nội dung hợp lệ & xanh trên GitHub Actions sau khi push.
- [ ] 8/8 mobile quality gates PASS cục bộ sau đợt dọn dẹp repo.
- [x] **Flutter SDK (`stable`) + `ANDROID_HOME` + `PUB_CACHE` hoạt động, `flutter doctor -v` xanh cho Android toolchain (2026-12-27):** Flutter `3.50.4` / Dart `3.14.4` tại `D:\src\flutter`; `[√] Android toolchain` (`platform android-36.1`, `build-tools 36.0.0`, `cmdline-tools/latest`, `All Android licenses accepted`).
- [x] **Baseline Backend `pytest` chạy xanh trên PostgreSQL + Redis test DB (Python `3.12.14` Docker, 2026-12-27):** Alembic `001 → 019 (head)` trên `ai_nutrition_test`; `tests/test_rate_limit_redis.py` **`9/9 passed`**; full suite **`246 passed, 3 skipped, 23 warnings` (11.44s)** *(lưu ý: `test_generated_mobile_manifest_matches_backend` skip trong container do chỉ mount `./backend`, nhưng `mobile` `npm run quota:check` đã PASS)*.
- [ ] Đóng `RISK-2026-035`, di chuyển `mupy-upload.jks` an toàn, xác minh Render `nutritionhealth.id.vn`.
- [ ] Chốt công cụ macOS CI (Codemagic / GitHub Actions `macos-latest`) cho iOS.
