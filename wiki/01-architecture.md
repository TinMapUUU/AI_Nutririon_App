# Kiến trúc

## Sơ đồ layer

```mermaid
flowchart TD
  Client[Expo Mobile / React Native Web] -->|Axios + Bearer token| API[FastAPI localhost:8000 /api/v1]
  Client -->|email/password, OAuth| Supabase[Supabase Auth]
  Client -->|Native SDK purchase/restore| RevenueCat[RevenueCat]
  API -->|GET /auth/v1/user + service key| Supabase
  API -->|Subscriber sync / webhook| RevenueCat
  API --> DB[(PostgreSQL 16 ai_nutrition)]
  API --> Redis[(Redis 7)]
  API --> OpenAI[OpenAI GPT-4o Vision]
  API --> Stripe[Stripe Checkout/Webhook]
  API -.future.-> PTH[Local .pth food classifier]
```

## Trách nhiệm chính

| Lớp | Trách nhiệm |
|---|---|
| Mobile/Web | Auth UI, route guard, dashboard, diary, scan, recipes, profile, settings |
| Zustand stores | Giữ auth/session/backend user, daily summary, food logs, scan, recipes và RevenueCat entitlement |
| API client | Inject Bearer token từ Supabase session vào request backend |
| FastAPI | Verify token, sync user, xử lý nghiệp vụ, trả JSON API |
| PostgreSQL | Source of truth cho user mirror, profile, subscription, food, logs, scan, recipes |
| Supabase | Identity provider; không thay thế DB nghiệp vụ local |
| OpenAI | Nhận diện món ăn từ ảnh ở luồng AI scan |

## Mẫu giao tiếp

| Pattern | Mô tả |
|---|---|
| Auth | Frontend đăng nhập Supabase, sau đó gọi `POST /auth/sync` để mirror user vào PostgreSQL |
| API auth | Backend nhận Bearer token, gọi Supabase Auth endpoint để lấy user id thật |
| DB transaction | `get_db` commit khi request thành công, rollback khi exception |
| Dashboard | Home gọi `GET /food-logs/daily`, kết hợp `backendUser.profile` để hiển thị mục tiêu |
| Profile update | Profile gọi lại `POST /auth/onboarding` để cập nhật mục tiêu và tính lại calorie/macro |
| Settings | Trang ẩn trong tab route, vào từ Profile, không hiện ở bottom tab |
| Native payment | `/paywall` chọn package từ Current Offering; Development Build purchase/restore qua RevenueCat, sau đó sync backend |
| Web payment | Giữ `PaywallModal` và RevenueCat web checkout URL; không dùng native SDK |

## Module lõi

| Module | Vai trò |
|---|---|
| `backend/app/main.py` | Tạo FastAPI app, CORS, `/health`, mount `/api/v1` |
| `backend/app/core/security.py` | Verify Supabase token bằng `SUPABASE_SERVICE_KEY` |
| `backend/app/services/auth_service.py` | Sync user, tạo profile/subscription, onboarding/profile update |
| `backend/app/api/v1/food_logs.py` | Tạo/xóa log và trả daily summary |
| `backend/app/api/v1/ai_scan.py` | AI scan quota, upload, confirm scan |
| `mobile/stores/authStore.ts` | Supabase auth, backend sync, onboarding state |
| `mobile/stores/foodStore.ts` | Daily summary, food search/log, scan, recipes |
| `mobile/stores/subscriptionStore.ts` | RevenueCat initialization, offering, purchase/restore, entitlement và backend sync |
| `mobile/services/revenueCatService.ts` | Native SDK adapter, Expo Go detection, Current Offering và package helpers |
| `mobile/app/paywall.tsx` | Single paywall với ba package selector, shared detail pane và shared CTA |
| `mobile/app/(tabs)/index.tsx` | Web dashboard Home |
| `mobile/app/(tabs)/profile.tsx` | Profile editable form và subscription panel |
| `mobile/app/(tabs)/settings.tsx` | Settings/account/logout |

## Dịch vụ bên ngoài

| Service | Hiện trạng |
|---|---|
| Supabase Auth | Đang dùng thật cho register/login và token verification |
| OpenAI GPT-4o | Backend đã có service scan ảnh |
| Anthropic | Có env, chưa có service dùng trực tiếp |
| Stripe | Có checkout/webhook backend; chưa phù hợp merchant Việt Nam nếu không có tài khoản hỗ trợ |
| RevenueCat | Native SDK đã tích hợp; Development Build dùng Test Store, Expo Go preview-only, backend có entitlement sync/webhook |
| S3/R2 | Có env dự phòng, chưa có storage service |

## Hạ tầng local

| Thành phần | File | Ghi chú |
|---|---|---|
| Docker Compose | `docker-compose.yml` | DB host port `5433`, backend `8000`, Redis `6379` |
| Backend image | `backend/Dockerfile` | Python 3.12 |
| Frontend launcher | `mobile/scripts/start-web.js` | Chạy Expo web port `3000`, offline mode |
| Backend CI | `.github/workflows/backend-ci.yml` | Alembic, pytest, ruff |
