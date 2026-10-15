# Supabase Email Templates Song Ngữ (vi / en) cho Mupy

Tất cả các email template dưới đây đã được tối ưu hóa cho thương hiệu **Mupy** (Sunn Labs), hỗ trợ song ngữ tự động dựa trên `user_metadata.locale` của người dùng:
- Nếu người dùng có `locale = "vi"`: Hiển thị giao diện Tiếng Việt.
- Nếu người dùng có `locale = "en"` hoặc chưa có locale: Mặc định hiển thị Tiếng Anh.
- Không chứa từ ngữ "Supabase", nút bấm inline CSS màu `#2E9E6B`, tương thích mọi email client (Gmail mobile/web, Apple Mail, Outlook...).

---

## Hướng dẫn dán vào Supabase Dashboard

1. Mở **Supabase Dashboard** -> Chọn Project Mupy Nutrition.
2. Vào **Authentication** -> **Email Templates** (hoặc **Emails -> Templates**).
3. Lần lượt chọn từng template, sao chép nội dung từ file tương ứng và cập nhật **Subject** theo bảng sau:

| Tên mẫu trên Supabase | File template | Subject (Tiêu đề email) |
|---|---|---|
| **Confirm signup** | `confirm-sign-up.html` | `Mupy - Confirm your email / Xác nhận email` |
| **Invite user** | `invite-user.html` | `Mupy - You're invited / Lời mời tham gia Mupy` |
| **Magic Link** | `magic-link-or-otp.html` | `Mupy - Your sign-in code / Mã đăng nhập` |
| **Change Email Address** | `change-email-address.html` | `Mupy - Confirm your new email / Xác nhận email mới` |
| **Reset Password** | `reset-password.html` | `Mupy - Reset your password / Đặt lại mật khẩu` |
| **Reauthentication** | `reauthentication.html` | `Mupy - Verification code / Mã xác minh` |

4. Bấm **Save Changes** cho từng template.
5. Sau khi lưu, có thể dùng tính năng **Send test email** để kiểm tra hiển thị trên thiết bị di động.

---

## Kiểm tra tự động
Để kiểm tra tính hợp lệ của template (cú pháp Go template, biến bắt buộc, loại bỏ tên Supabase, cấu trúc if/else/end):
```bash
python scripts/check_email_templates.py docs/email-templates
```
