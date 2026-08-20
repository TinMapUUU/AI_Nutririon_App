# V1 stabilization implementation

> 2026-08-18 · Status: PENDING_USER_TEST · Scope: Recipe, Home, development connectivity, Profile/calorie-goal synchronization and regression evidence · Source: current code, local automated checks and LAN health probe

## Kết quả triển khai

- Recipe đã lưu phục hồi nguyên liệu từ `recipe_text`, tách đúng các bước nấu, dùng ID ổn định và accordion chỉ mở một bước. Modal detail giữ `onClose`/`onRequestClose`; repository không có entry Recipe Detail từ Diary hoặc Scan Result nên không tạo route/fallback giả.
- Recipe AI lưu `original_name`, `localized_names` và `name_source`; tên AI theo locale, tên USER giữ nguyên, dữ liệu legacy tiếp tục dùng `label`. Migration `013` thêm ba cột nullable và không đoán/backfill nguồn tên cũ.
- Home dùng dữ liệu diary thật, ưu tiên calorie còn lại/vượt mục tiêu, macro gram/target, ba quick action thật, skeleton theo component và cache đúng ngày có nhãn thời gian/lỗi. AI Coach tĩnh đã bị gỡ vì chưa có backend thật.
- `PUT /profiles/me` chỉ lưu dữ liệu hồ sơ và không tạo weight-goal snapshot ngầm. Endpoint preview mới chỉ tính đề xuất; mobile luôn yêu cầu người dùng chọn giữ mục tiêu hiện tại hoặc áp dụng đề xuất.
- API URL vẫn tập trung tại `mobile/lib/api.ts`. Backend bind `0.0.0.0`; cấu hình native cục bộ dùng LAN `192.168.1.9`, không dùng địa chỉ emulator cho iPhone.
- Tài nguyên Android light/dark được đồng bộ với token Teal–Coral–Lavender. Không thêm tính năng V2.

## Evidence

- Backend focused: `7 passed`; backend không Redis: `56 passed`.
- Full backend: `56 passed`, 9 setup errors chỉ vì thiếu `TEST_REDIS_URL`; Docker daemon và CLI Alembic/Ruff không khả dụng trong phiên này.
- Mobile: `typecheck`, `i18n:check`, `theme:check`, `ui:check`, `subscription:check`, `quota:check` đều PASS; `test:v1` đạt `7 passed`.
- Migration `001 → 013` tuyến tính và `compileall` PASS; JSONB search compile thành PostgreSQL `->>`.
- LAN probe: backend `/health` HTTP 200 tại `192.168.1.9:8000`; `api:check:device` PASS.
- Runtime follow-up: user gặp `UndefinedColumnError` vì container code ở head `013` nhưng PostgreSQL còn `012`. Đã chạy `alembic upgrade head`; current `013`, truy vấn ORM đúng user trả 1 Recipe và health 200.

## Giới hạn nghiệm thu

- Chưa chạy tương tác accordion/Back/VI-EN trên build thiết bị sau restart.
- Chưa đăng nhập và gọi API đã xác thực đồng thời từ Android Emulator và iPhone Expo Go.
- Migration upgrade đã chạy trên PostgreSQL local; downgrade và real-Redis suite chưa chạy trong phiên này.
- Các luồng Supabase email/recovery hiện có chỉ được audit; không thêm OTP/change-email/change-phone vì backend không có contract tương ứng.
