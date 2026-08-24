# Changelog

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
