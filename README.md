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
| POST | /api/v1/subscriptions/checkout | Tạo Stripe checkout |
| POST | /api/v1/subscriptions/webhook/stripe | Stripe webhook |

## Roadmap

- [x] Giai đoạn 1 — Backend scaffold + Auth + DB schema + CI/CD
- [ ] Tuần 2 — Mobile app (Expo) + Camera scan UI
- [ ] Tuần 3 — Dashboard + Food diary UI
- [ ] Tuần 4 — Subscription paywall + Push notifications
- [ ] Tuần 5–6 — Beta testing + App Store submission