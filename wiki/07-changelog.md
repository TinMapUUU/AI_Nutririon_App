# Changelog

> 2026-08-10 · Status: VERIFIED · Scope: AUTH-02 verified JWT trust boundary · Source: current backend patch and executed Docker Compose test suite

> 2026-08-10 · Status: IN_PROGRESS · Scope: bounded SEC-01 non-payment error/log sanitization · Source: source grep and executed focused/Docker regressions

- 2026-08-10 — `AUTH-02`: `/auth/sync` lấy user ID, email và verification flags từ verified JWT, từ chối UID body/JWT không khớp bằng `403`, đồng thời đạt 12 auth tests và 53 Docker backend tests.
- 2026-08-10 — `SEC-01`: non-payment auth/AI responses dùng generic error codes, recipe logs chỉ giữ `user_id` suffix và bỏ label/dish name; focused 16 passed, Docker backend 57 passed và 1 skipped.
- 2026-08-10 — Mobile auth thêm email confirmation/resend và forgot/reset password qua Supabase deep link; `typecheck` và `i18n:check` PASS, provider/device UAT pending.
- 2026-08-11 — Mobile Dashboard: Cập nhật component "Tổng quan ngày" (Daily Overview) hỗ trợ biểu đồ khuyết 270° dạng Arc cho calo còn lại, thanh chọn thứ ngày (T2–T6) và 3 thanh tiến độ Dinh dưỡng (Protein, Carb, Fat) theo đúng thiết kế mẫu; `typecheck` PASS.
