# AI Nutrition App

Subscription-based AI Nutrition app inspired by Cal AI and Recipe Keeper.

## Stack

- **Backend:** FastAPI + PostgreSQL + Alembic + Supabase Auth
- **Mobile:** Expo (React Native) — Tuần 2
- **AI:** GPT-4o Vision (food scan) + Claude Sonnet (coach)
- **Payments:** Stripe (web) + RevenueCat (mobile)
- **Infra:** Docker Compose + GitHub Actions

## Setup local (Tuần 1)

### 1. Clone & cấu hình env

```bash
cp backend/.env.example backend/.env
# Điền các API keys vào backend/.env
```

### 2. Chạy database + backend

```bash
docker compose up db redis -d
cd backend
pip install -r requirements.txt
alembic upgrade head
uvicorn app.main:app --reload
```

### 3. Kiểm tra API

```
http://localhost:8000/docs
http://localhost:8000/health
```

## Khắc phục `Network request failed` trên mobile

Chạy kiểm tra tự động trước:

```bash
cd mobile
npm run api:check
```

Nếu kiểm tra thất bại:

1. Khởi động lại backend và xem trạng thái:

   ```bash
   docker compose up -d backend
   docker compose ps
   docker compose logs backend --tail 100
   ```

2. Mở `http://localhost:8000/health`. Backend phải trả HTTP 200.
3. Nếu log báo `Extra inputs are not permitted`, xóa biến môi trường cũ không còn tồn tại trong `backend/app/core/config.py` khỏi `backend/.env`, rồi recreate backend.
4. Android emulator dùng `EXPO_PUBLIC_API_URL_NATIVE=http://10.0.2.2:8000/api/v1`.
5. iPhone Expo Go và thiết bị Android thật phải dùng IP LAN của máy tính, ví dụ `http://192.168.x.x:8000/api/v1`; thiết bị và máy tính phải cùng mạng, firewall phải cho phép cổng 8000.
6. Sau khi sửa `.env`, khởi động lại Metro:

   ```bash
   npx expo start --dev-client --clear
   ```

Không dùng `localhost` làm API host trên Android emulator hoặc thiết bị thật.

### RevenueCat sync trả 503

`POST /api/v1/payments/sync` cần `REVENUECAT_API_KEY` là server-only RevenueCat REST secret.

1. Đặt key trong `backend/.env`; không đặt key này vào `EXPO_PUBLIC_*` và không dùng SDK public key của mobile.
2. Recreate backend để Docker nạp lại `env_file` (restart đơn thuần có thể giữ biến môi trường cũ):

   ```bash
   docker compose up -d --force-recreate backend
   docker compose exec backend alembic upgrade head
   ```

3. Kiểm tra an toàn, chỉ in trạng thái cấu hình:

   ```bash
   docker compose exec backend python -c "from app.core.config import settings; print(bool(settings.REVENUECAT_API_KEY.strip()))"
   ```

Nếu vẫn lỗi, xem structured log `revenuecat_payment_sync_configuration_error`. Log không chứa API key; product không được đoán hoặc fallback sang quota Free. Product identifier hợp lệ phải được thêm vào các biến alias exact trong `backend/.env`, sau đó recreate backend.

## API Endpoints

| Method | Path | Mô tả |
|--------|------|--------|
| GET | /health | Health check |
| POST | /api/v1/auth/sync | Đồng bộ user từ Supabase |
| POST | /api/v1/auth/onboarding | Hoàn tất onboarding |
| GET | /api/v1/auth/me | Lấy thông tin user |
| GET | /api/v1/profiles/me | Lấy profile |
| PUT | /api/v1/profiles/me | Cập nhật profile |
| GET | /api/v1/foods/search?q= | Tìm kiếm món ăn |
| GET | /api/v1/foods/barcode/{barcode} | Lookup barcode |
| POST | /api/v1/foods/ | Tạo món ăn mới |
| GET | /api/v1/food-logs/daily?date= | Nhật ký theo ngày |
| POST | /api/v1/food-logs/ | Thêm food log |
| DELETE | /api/v1/food-logs/{id} | Xóa food log |
| POST | /api/v1/ai-scan/ | Upload ảnh → AI nhận diện |
| POST | /api/v1/ai-scan/confirm | Xác nhận & lưu kết quả scan |
| GET | /api/v1/recipes/ | Danh sách công thức |
| POST | /api/v1/recipes/ | Tạo công thức |
| GET | /api/v1/subscriptions/me | Xem subscription |
| POST | /api/v1/payments/sync | Đồng bộ entitlement RevenueCat |
| GET | /api/v1/usage/summary | Xem quota AI của user đang đăng nhập |
| POST | /api/v1/subscriptions/checkout | Tạo Stripe checkout |
| POST | /api/v1/subscriptions/webhook/stripe | Stripe webhook |

## Roadmap

- [x] Giai đoạn 1 — Backend scaffold + Auth + DB schema + CI/CD
- [ ] Tuần 2 — Mobile app (Expo) + Camera scan UI
- [ ] Tuần 3 — Dashboard + Food diary UI
- [ ] Tuần 4 — Subscription paywall + Push notifications
- [ ] Tuần 5–6 — Beta testing + App Store submission
