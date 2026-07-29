# Phân loại tài liệu — migration và project review

> 2026-07-29 · Record: REVIEW · Scope: toàn bộ tài liệu dự án · Source: migration inventory, code/config/migrations/tests review

## KEEP

| Nguồn | Lý do |
|---|---|
| `README.md` | Hướng dẫn setup, vận hành local và API còn khớp với cấu trúc hiện tại; cần giữ làm entry point. |
| `wiki/00-overview.md`, `01-architecture.md`, `02-database.md`, `03-api.md`, `04-flows.md`, `05-modules.md`, `06-conventions.md`, `07-changelog.md` | Nguồn lịch sử và chi tiết kỹ thuật đã có giá trị; giữ làm legacy reference. |
| `wiki/08-d1-redo-recipes-spec.md` | Decision/spec có ràng buộc tương thích Diary; giữ để truy vết, không coi là trạng thái triển khai. |
| `backend/tests/*`, `mobile/scripts/*` | Bằng chứng kiểm thử/contract hiện hành, không phải tài liệu cần di chuyển. |

## UPDATE

| Nguồn/owner | Cập nhật |
|---|---|
| `wiki/00_INDEX.md` | Đã tạo bản đồ liên kết Feature–Frontend–Backend/API–Workflow–Test–Bug–Decision. |
| `wiki/01_PROJECT/*`, `wiki/02_ARCHITECTURE/*`, `wiki/03_WORKFLOWS/*`, `wiki/04_QUALITY/*`, `wiki/05_DECISIONS/*` | Đã bootstrap theo kiến trúc project-wiki-qa; cần bổ sung record chi tiết khi có bằng chứng runtime. |
| `wiki/06_REPORTS/*` | Lưu inventory và báo cáo review này; append-only. |
| `wiki/07-changelog.md` | Cần ghi nhận migration và mọi thay đổi docs tiếp theo. |

## MERGE

| Nguồn | Cách xử lý |
|---|---|
| `docs/wiki/*` | Nội dung template mới đã được hợp nhất vào `wiki/` (configured `wiki_root`); thư mục nguồn giữ nguyên để chờ quyết định dọn dẹp. |
| Legacy wiki và `README.md` | Dùng legacy làm nguồn chi tiết, các trang mới làm bản đồ/owner; không nhân bản nội dung dài. |

## ARCHIVE

| Nguồn | Điều kiện |
|---|---|
| `wiki/08-d1-redo-recipes-spec.md` | Archive khi D1-redo hoàn tất và đã có decision/feature record thay thế; hiện chưa archive vì còn ràng buộc tương thích. |
| Legacy flat pages | Chỉ archive sau khi mọi link chuyển sang owner mới và audit không còn tham chiếu bắt buộc. |

## DELETE_CANDIDATE

| Nguồn | Lý do/chặn |
|---|---|
| `backend/.pytest_cache/README.md`, `mobile/.expo/README.md` | Generated cache metadata; không phải nguồn sự thật. Chỉ là candidate, chưa xóa. |
| `docs/wiki/*` | Trùng với `wiki/` sau merge; chưa xóa trực tiếp theo yêu cầu an toàn. |

## Đối chiếu hiện trạng

- **Confirmed:** `wikiqa.config.json` đặt canonical root là `wiki`; Alembic hiện có revisions `001`–`012`; backend tests và mobile contract scripts tồn tại.
- **Inferred:** một số trạng thái “IMPLEMENTED” trong legacy changelog cần runtime/device evidence để chuyển sang `VERIFIED`.
- **Unknown:** chưa có kết quả chạy full Docker/Expo trong phiên review này; các mục liên quan payment, camera và native RevenueCat giữ trạng thái chờ kiểm thử người dùng.

## Superseded record — append-only

> 2026-07-29 · Record: REVIEW · Scope: supersession link · Source: user-approved P2 and recovery review

Review provisional này được giữ làm historical point-in-time record. Các nhận định merge/archive và phạm vi hiện hành được supersede bởi [recovery review và mapping migration legacy wiki](2026-07-29-legacy-recovery-migration-mapping.md).

