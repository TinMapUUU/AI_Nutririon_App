# AI Coach meal history và provider stability fix

> 2026-09-11 · Record: REVIEW · Scope: BUG-2026-025 intent routing, Diary grounding, OpenAI output schema, timeout và failure UX · Source: user Android screenshot, current source, executed tests and live provider smoke

## 1. Kết luận

AI Coach đã được sửa tại source. Câu “Trưa nay tôi đã ăn món gì?” nay đi vào luồng deterministic đọc Diary thay vì model; hội thoại dùng OpenAI parse thẳng schema Pydantic. Patch chưa deploy nên trạng thái là `FIXED` + `PENDING_USER_TEST`, không phải production verified.

## 2. Root cause

- Intent detector không có `meal_history`; chuỗi “ăn món gì” cũng không match token “ăn gì”.
- Normalizer làm mất `đ`, khiến “đã ăn” thành “a an”.
- `getRecentMealsSummary` chỉ trả số lần xuất hiện, thiếu ngày, meal type và khẩu phần để trả lời câu hỏi lịch sử chính xác.
- Provider dùng JSON mode rồi tự validate; probe ghi nhận một `ValidationError` không ổn định ở khoảng 7,76 giây trong ngân sách tổng 8 giây.
- Technical fallback ghép thông báo provider lỗi với câu không có món an toàn, sai ngữ cảnh cho greeting.

## 3. Thay đổi

- Thêm intent `meal_history`, nhận diện câu quá khứ VI/EN và meal context như `trưa nay`/`sáng nay`.
- Đọc log đúng ngày của authenticated user, lọc meal type và trả tên + gram trực tiếp; không gửi dữ kiện lịch sử qua model.
- Giữ tool recent meals gửi model ở dạng aggregate tối thiểu; reader exact entries chỉ dùng nội bộ backend cho câu trả lời deterministic.
- Chuyển Coach provider sang `chat.completions.parse(..., response_format=CoachModelResponse)` và nâng timeout mặc định lên 20 giây.
- Technical failure của chat chung trả thông báo retry trung tính.

## 4. Evidence

| Gate | Kết quả | Boundary |
| --- | --- | --- |
| `test_coach_v2.py` | 32/32 PASS | Unit/mock DB/provider |
| Coach + personalization + recommendation | 44/44 PASS | Regression liên quan |
| Broad backend in-scope | 146/146 PASS | Bỏ bốn nhóm blocker đã biết |
| OpenAI smoke | Structured response hợp lệ, confidence high | Một request thật; không phải full API/device UAT |
| Full backend | 156 PASS; 4 fail + 10 setup errors | Lỗi account/OCR cũ, thiếu `TEST_REDIS_URL`, quyền temp; không thuộc patch |
| Diff | `git diff --check` PASS | Chỉ cảnh báo CRLF |

## 5. UAT và rollout

Sau khi deploy backend, tạo một lunch log có tên/khẩu phần biết trước rồi hỏi đúng câu trong screenshot. Kiểm tra thêm ngày không có log, greeting “hi” và một câu hỏi dinh dưỡng cần tool. Không commit, push hay deploy trong lần sửa này nếu chưa có phê duyệt riêng.

## 6. Liên kết owner

- [Bug](../../04_QUALITY/BUGS.md)
- [Backend](../../02_ARCHITECTURE/BACKEND.md)
- [API flow](../../02_ARCHITECTURE/API_FLOW.md)
- [User flow](../../03_WORKFLOWS/USER_FLOWS.md)
- [Test matrix](../../04_QUALITY/TEST_MATRIX.md)
- [User acceptance](../../04_QUALITY/USER_ACCEPTANCE.md)
