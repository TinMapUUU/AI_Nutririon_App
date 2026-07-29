# Test workflow

> 2026-07-29 · Status: DETECTED · Scope: testing · Source: bootstrap

## Developer → Agent → User

1. Agent xác định acceptance criteria.
2. Developer/agent thay đổi và chạy kiểm tra tập trung.
3. Trạng thái chuyển `PENDING_USER_TEST` nếu cần người dùng xác nhận.
4. Người dùng trả kết quả và môi trường.
5. Skill chuyển `VERIFIED` hoặc `REOPENED`.
6. Skill đồng bộ đúng trang liên quan.
7. Chỉ `CLOSED` sau audit tài liệu.

## Handoff format

## Nguồn legacy được bảo toàn

- [Legacy conventions](../_archive/legacy-2026-07-29/06-conventions.md) là historical workflow/runbook source. Wiki Gate và test evidence hiện hành phải theo owner pages, không theo mapping flat-wiki cũ.
