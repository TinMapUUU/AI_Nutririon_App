> 2026-07-29 · Status: TRIAGED · Scope: legacy wiki page · Source: current repository review

# Luá»“ng nghiá»‡p vá»¥

## Auth vÃ  sync user

### MÃ´ táº£

Supabase xá»­ lÃ½ Ä‘Äƒng kÃ½/Ä‘Äƒng nháº­p. Backend verify token báº±ng Supabase Auth endpoint rá»“i mirror user vÃ o PostgreSQL.

### BÆ°á»›c chÃ­nh

1. `mobile/app/(auth)/login.tsx` hoáº·c `register.tsx` gá»i `authStore.signIn/signUp`.
2. `mobile/stores/authStore.ts` gá»i Supabase Auth.
3. Khi cÃ³ session, `syncBackend` gá»i `POST /api/v1/auth/sync`.
4. `backend/app/api/v1/auth.py::sync_user` verify Bearer token qua `verify_supabase_token`.
5. `backend/app/services/auth_service.py::get_or_create_user` táº¡o Ä‘á»§ `users`, `user_profiles`, `subscriptions` náº¿u user má»›i.
6. `mobile/app/_layout.tsx` vÃ  `mobile/app/(tabs)/_layout.tsx` Ä‘iá»u hÆ°á»›ng theo session/onboarding.

```mermaid
sequenceDiagram
  participant F as Frontend
  participant S as Supabase Auth
  participant B as FastAPI
  participant D as PostgreSQL
  F->>S: signIn/signUp
  S-->>F: session + access token
  F->>B: POST /auth/sync + Bearer token
  B->>S: GET /auth/v1/user
  S-->>B: user id/email
  B->>D: get/create users, profile, subscription
  B-->>F: UserResponse
```

### Edge cases

| Case | Xá»­ lÃ½ |
|---|---|
| Supabase public env sai | Frontend bÃ¡o lá»—i cáº¥u hÃ¬nh hoáº·c `Invalid API key` |
| `SUPABASE_SERVICE_KEY` sai/thiáº¿u | Backend tráº£ 401 khi verify token |
| UID body khÃ¡c token | `POST /auth/sync` tráº£ 403 |
| User chÆ°a sync mÃ  gá»i endpoint auth-required | `get_current_user` tráº£ 404 |

## Onboarding vÃ  cáº­p nháº­t Profile

### MÃ´ táº£

Onboarding láº§n Ä‘áº§u vÃ  Profile edit Ä‘á»u cáº­p nháº­t thÃ´ng tin cÃ¡ nhÃ¢n, má»¥c tiÃªu, váº­n Ä‘á»™ng. Backend tÃ­nh láº¡i calorie/macro goal vÃ  set `onboarding_completed=True`.

### BÆ°á»›c chÃ­nh

1. User chÆ°a Ä‘á»§ profile bá»‹ chuyá»ƒn tá»›i `mobile/app/(auth)/onboarding.tsx`.
2. User Ä‘Ã£ vÃ o app cÃ³ thá»ƒ chá»‰nh trong `mobile/app/(tabs)/profile.tsx`.
3. Cáº£ hai gá»i `authStore.completeOnboarding`.
4. Store gá»i `POST /api/v1/auth/onboarding`.
5. `complete_onboarding` cáº­p nháº­t `users`, `user_profiles`, target weight, weekly goal, macro goals.
6. Frontend nháº­n `UserResponse` má»›i vÃ  refresh UI.

### File liÃªn quan

`mobile/app/(auth)/onboarding.tsx`, `mobile/app/(tabs)/profile.tsx`, `mobile/stores/authStore.ts`, `backend/app/api/v1/auth.py`, `backend/app/services/auth_service.py`.

## Home Dashboard

### MÃ´ táº£

Home hiá»‡n lÃ  web dashboard panel, khÃ´ng cÃ²n layout mobile card kÃ©o rá»™ng. Dá»¯ liá»‡u chÃ­nh Ä‘áº¿n tá»« daily summary vÃ  backend profile.

### Panel hiá»‡n cÃ³

| Panel | Nguá»“n dá»¯ liá»‡u |
|---|---|
| Calories cÃ²n láº¡i | `dailySummary.total_calories`, `profile.daily_calorie_goal` |
| Calories Ä‘Ã£ náº¡p | `dailySummary.total_calories` |
| Bá»¯a Äƒn hÃ´m nay | `dailySummary.logs.length` |
| Má»¥c tiÃªu ngÃ y | `dailySummary.calorie_goal` hoáº·c `profile.daily_calorie_goal` |
| Macro progress | `dailySummary.total_*`, `profile.daily_*_goal` |
| AI coach summary | Logic frontend táº¡m thá»i dá»±a trÃªn calories/meal count |
| Tiáº¿n Ä‘á»™ cÃ¢n náº·ng | `profile.weight_kg`, `profile.target_weight_kg`, `weekly_goal_kg` |
| Gá»£i Ã½ mÃ³n Äƒn | Táº¡m hardcode frontend; sáº½ ná»‘i DB/AI sau |

### BÆ°á»›c chÃ­nh

1. `mobile/app/(tabs)/index.tsx` gá»i `foodStore.fetchDailySummary`.
2. `mobile/stores/foodStore.ts` gá»i `GET /food-logs/daily`.
3. Home káº¿t há»£p `dailySummary` vÃ  `authStore.backendUser.profile`.
4. User cÃ³ thá»ƒ Ä‘i nhanh tá»›i Scan hoáº·c Diary.

## Food Logging

### MÃ´ táº£

Diary/Scan táº¡o `food_logs`; Home Ä‘á»c daily summary Ä‘á»ƒ hiá»ƒn thá»‹ tá»•ng ngÃ y.

### BÆ°á»›c chÃ­nh

1. Manual: `diary.tsx` search food qua `/foods/search`.
2. User thÃªm log qua `POST /food-logs/`.
3. Backend tÃ­nh `calories_total`, `protein_total_g`, `carbs_total_g`, `fat_total_g` vÃ  lÆ°u vÃ o `food_logs`.
4. Daily summary Ä‘á»c logs trong ngÃ y vÃ  cá»™ng totals.
5. Delete log qua `DELETE /food-logs/{log_id}`.

### Edge cases

| Case | Xá»­ lÃ½ |
|---|---|
| Query search rá»—ng | Mobile khÃ´ng gá»i API |
| `quantity_g <= 0` | Pydantic reject |
| `food_id` khÃ´ng tá»“n táº¡i | HTTP 404 |
| Delete log khÃ´ng thuá»™c user | HTTP 404 |

## AI Scan

### MÃ´ táº£

User upload áº£nh, backend kiá»ƒm tra quota, thá»­ local `.pth` classifier trÆ°á»›c, fallback GPT-4o náº¿u model chÆ°a load hoáº·c confidence tháº¥p. Khi confirm cÃ³ thá»ƒ táº¡o food/log.

### BÆ°á»›c chÃ­nh

1. `mobile/app/(tabs)/scan.tsx` chá»n/chá»¥p áº£nh báº±ng `expo-image-picker`.
2. `foodStore.scanImage` gá»­i multipart tá»›i `POST /ai-scan/`; trÃªn web, asset URI Ä‘Æ°á»£c convert sang `Blob/File` Ä‘á»ƒ backend nháº­n Ä‘Ãºng `UploadFile`.
3. Backend kiá»ƒm tra file, quota free/premium.
4. `backend/app/api/v1/ai_scan.py` Ä‘á»c `app.state.local_model`; náº¿u model Ä‘Ã£ load thÃ¬ gá»i `LocalModelService.predict(image_bytes)`.
5. Náº¿u local confidence `>= LOCAL_MODEL_CONFIDENCE_THRESHOLD`, backend tra `food_database_vn` theo `pth_class_index`, map nutrition sang `AIScanResult`, lÆ°u `model_used="local_pth"` vÃ  `vn_food_id`.
6. Náº¿u local model chÆ°a load, lá»—i, thiáº¿u DB mapping, hoáº·c confidence tháº¥p, backend fallback sang `analyze_food_image`.
7. Trong `ENVIRONMENT=development`, `ai_service.py` tráº£ GPT-4o mock result vÃ  log `DEV MODE: GPT-4o mock response â€” khÃ´ng gá»i API tháº­t`; production má»›i gá»i OpenAI tháº­t.
8. Backend lÆ°u `ai_scans` vá»›i `model_used`, `confidence`, `inference_time_ms`, `vn_food_id` náº¿u cÃ³.
9. User confirm qua `POST /ai-scan/confirm`, frontend gá»­i thÃªm `logged_at` theo ngÃ y hiá»‡n táº¡i Ä‘á»ƒ log vÃ o Ä‘Ãºng ngÃ y Diary.
10. Sau confirm thÃ nh cÃ´ng, `foodStore.confirmScan` clear scan result vÃ  refresh daily summary theo `logged_at`.

### Confirm scan vÃ  tÃ­ch lÅ©y DB

1. Backend láº¥y `ai_scans` theo `scan_id` vÃ  current user.
2. Náº¿u UI gá»­i `food_id`, backend dÃ¹ng food cÃ³ sáºµn.
3. Náº¿u khÃ´ng cÃ³ `food_id` nhÆ°ng scan cÃ³ `vn_food_id`, backend tÃ¡i dÃ¹ng `foods.vn_food_id`; náº¿u chÆ°a cÃ³ thÃ¬ táº¡o food tá»« `food_database_vn` vá»›i `source="vn_database"` vÃ  `is_verified=true`.
4. Náº¿u scan khÃ´ng cÃ³ `vn_food_id`, backend dÃ¹ng `ai_result` GPT-4o/mock, tÃ¬m food trÃ¹ng tÃªn báº±ng ILIKE; náº¿u chÆ°a cÃ³ thÃ¬ táº¡o food `source="ai_generated"`, `is_verified=false`.
5. Food táº¡o/tÃ¡i dÃ¹ng tá»« scan Ä‘Æ°á»£c tÄƒng `scan_count` vÃ  cáº­p nháº­t `last_scanned`.
6. Backend set `ai_scans.confirmed_food_id`, `is_confirmed=true`.
7. Náº¿u `create_log=true`, backend táº¡o `food_logs` vá»›i macro totals computed tá»« `foods` vÃ  quantity user nháº­p.
8. `GET /food-logs/daily?date=YYYY-MM-DD` gom log theo ranh giá»›i ngÃ y Viá»‡t Nam UTC+7, nÃªn Home/Diary hiá»ƒn thá»‹ Ä‘Ãºng cÃ¡c log vá»«a lÆ°u.
9. Home vÃ  Diary refetch daily summary khi tab Ä‘Æ°á»£c focus, trÃ¡nh hiá»ƒn thá»‹ dá»¯ liá»‡u cÅ© sau khi scan/confirm.

### Edge cases

| Case | Xá»­ lÃ½ |
|---|---|
| Local model chÆ°a load trong Docker image cÅ© | Fallback GPT-4o; development dÃ¹ng mock, khÃ´ng gá»i API tháº­t |
| Local confidence tháº¥p hÆ¡n threshold | Fallback GPT-4o/mock |
| Local class index khÃ´ng cÃ³ trong `food_database_vn` | Fallback GPT-4o/mock |
| Production thiáº¿u `OPENAI_API_KEY` khi cáº§n fallback | Backend tráº£ lá»—i AI analysis failed |
| User confirm láº¡i cÃ¹ng scan nhiá»u láº§n | Food Ä‘Æ°á»£c tÃ¡i dÃ¹ng; náº¿u `create_log=true` cÃ³ thá»ƒ táº¡o thÃªm log má»›i theo quantity gá»­i lÃªn |
| Backend tráº£ Pydantic validation error dáº¡ng object/array | API/Scan UI chuáº©n hÃ³a thÃ nh string message trÆ°á»›c khi render |
| Log Ä‘Æ°á»£c lÆ°u UTC nhÆ°ng UI xem theo ngÃ y Viá»‡t Nam | Daily summary dÃ¹ng timezone UTC+7 Ä‘á»ƒ query theo ngÃ y local |

### Káº¿t quáº£ test C1-9 ngÃ y 2026-07-06

MÃ´i trÆ°á»ng test: Docker backend/db Ä‘ang cháº¡y, `ENVIRONMENT=development`, local `.pth` load OK, `food_database_vn` cÃ³ 54 mÃ³n, `LOCAL_MODEL_CONFIDENCE_THRESHOLD=0.99`, `AI_SCAN_FREE_LIMIT_ENABLED=false`, `AI_SCAN_OPENAI_FALLBACK_ENABLED=true`.

| Háº¡ng má»¥c | Káº¿t quáº£ thá»±c táº¿ |
|---|---|
| Local raw inference | `/ai-scan/test-local` vá»›i áº£nh phá»Ÿ tráº£ top-1 `pho`, confidence `0.2929`, `inference_time_ms=721`, round-trip `1233ms` |
| Local warm average | 5 láº§n predict trá»±c tiáº¿p trÃªn áº£nh phá»Ÿ: `[187, 171, 218, 227, 167]ms`, trung bÃ¬nh `194ms` |
| Flow chÃ­nh local | KhÃ´ng Ä‘áº¡t vá»›i áº£nh phá»Ÿ test vÃ¬ confidence `0.2929 < 0.99`; náº¿u gá»i `/ai-scan/` sáº½ fallback |
| DB scan history | `ai_scans`: `local_pth=7` báº£n ghi, avg `474.14ms`; `gpt4o=11` báº£n ghi, avg `2980.64ms`; confirmed `8/18` |
| Fallback mock dev | KhÃ´ng Ä‘Ãºng config hiá»‡n táº¡i: `AI_SCAN_OPENAI_FALLBACK_ENABLED=true` nÃªn fallback sáº½ gá»i OpenAI tháº­t, khÃ´ng tráº£ `Mock Food (dev mode)` |
| Free limit/paywall | KhÃ´ng test Ä‘Æ°á»£c 429 vÃ¬ `AI_SCAN_FREE_LIMIT_ENABLED=false`; DB Ä‘Ã£ cÃ³ free user scan `6` láº§n trong ngÃ y mÃ  khÃ´ng bá»‹ cháº·n |
| Database food/log | `foods.source='ai_generated'` cÃ³ dá»¯ liá»‡u; `food_logs` gáº§n nháº¥t cÃ³ Ä‘á»§ `calories_total`, `protein_total_g`, `carbs_total_g`, `fat_total_g` |

Edge case phÃ¡t hiá»‡n: threshold `0.99` quÃ¡ cao so vá»›i áº£nh ngoÃ i dataset; ká»ƒ cáº£ áº£nh phá»Ÿ Ä‘Æ°á»£c local model Ä‘oÃ¡n Ä‘Ãºng class váº«n fallback. Náº¿u muá»‘n Æ°u tiÃªn tiáº¿t kiá»‡m token báº±ng local model, cáº§n háº¡ threshold hoáº·c Ä‘Ã¡nh giÃ¡ láº¡i calibration/confidence cá»§a model.

## Profile vÃ  Settings

### MÃ´ táº£

Profile táº­p trung chá»‰nh má»¥c tiÃªu dinh dÆ°á»¡ng. Settings tÃ¡ch riÃªng cho account/app/logout.

### BÆ°á»›c chÃ­nh

1. `profile.tsx` load subscription qua `GET /subscriptions/me`.
2. User chá»‰nh height, weight, target, weekly goal, goal, activity.
3. Save gá»i `POST /auth/onboarding`.
4. Settings má»Ÿ tá»« Profile qua route `/(tabs)/settings`.
5. Settings cÃ³ app options, account security info, logout.

## Subscription

### MÃ´ táº£

Mobile dÃ¹ng RevenueCat cho native IAP vÃ  giá»¯ web checkout hiá»‡n cÃ³. `/paywall` lÃ  route duy nháº¥t cho Monthly, Annual vÃ  Lifetime; card chá»‰ chá»n gÃ³i, cÃ²n detail/CTA dÃ¹ng chung. Annual Ä‘Æ°á»£c chá»n máº·c Ä‘á»‹nh.

### Native purchase

```mermaid
sequenceDiagram
  participant U as User
  participant P as /paywall
  participant S as subscriptionStore
  participant RC as RevenueCat
  participant API as /payments/sync
  U->>P: Chá»n package
  U->>P: Báº¥m shared CTA
  alt Expo Go
    P-->>U: Alert cáº§n Development Build
  else Development Build
    P->>S: purchaseProduct(selectedProductId)
    S->>RC: Purchases.purchasePackage(package)
    RC-->>S: CustomerInfo
    S->>API: Sync RevenueCat app user
    API-->>S: Entitlement/subscription
    S-->>P: Premium active
    P-->>U: ThÃ nh cÃ´ng vÃ  Ä‘Ã³ng paywall
  end
```

- `mobile/services/revenueCatService.ts` dÃ¹ng `isRevenueCatExpoGoPreview()` Ä‘á»ƒ tÃ¡ch Expo Go khá»i Development Build.
- GiÃ¡ card láº¥y tá»« `Current Offering -> StoreProduct.priceString`; khi khÃ´ng cÃ³ package data, UI dÃ¹ng copy trung tÃ­nh thay vÃ¬ giÃ¡ giáº£.
- Intro price chá»‰ xuáº¥t hiá»‡n khi package cÃ³ `introPrice` hoáº·c Android `introPhase`.
- `subscriptionStore` xá»­ lÃ½ user cancellation yÃªn láº·ng, cháº·n lá»—i raw khá»i UI vÃ  sync backend sau purchase/restore.
- Restore chá»‰ gá»i RevenueCat restore vÃ  backend sync; mobile khÃ´ng tá»± cáº¥p bonus credit.

### Entry point vÃ  web

- Profile native, Scan/Recipes native khi cháº¡m quota Ä‘á»u má»Ÿ `/paywall`; Expo Go váº«n xem/chá»n Ä‘Æ°á»£c package vÃ  chá»‰ cáº£nh bÃ¡o khi báº¥m CTA.
- Profile web giá»¯ checkout URL theo product. Scan web tiáº¿p tá»¥c dÃ¹ng `PaywallModal`, sau Ä‘Ã³ Ä‘iá»u hÆ°á»›ng Profile; khÃ´ng cáº¥u hÃ¬nh RevenueCat Web Billing trong phase nÃ y.
- `__DEV__` hiá»ƒn thá»‹ badge giao dá»‹ch thá»­ nghiá»‡m. Terms/Privacy dÃ¹ng URL tá»« env vÃ  bÃ¡o thÃ¢n thiá»‡n náº¿u chÆ°a cáº¥u hÃ¬nh.

### Giá»›i háº¡n kiá»ƒm thá»­

Typecheck, i18n check vÃ  web bundle Ä‘Ã£ pass. Purchase/restore/cancellation end-to-end váº«n cáº§n Development Build trÃªn thiáº¿t bá»‹; khÃ´ng Ä‘Æ°á»£c coi Expo Go lÃ  báº±ng chá»©ng purchase thÃ nh cÃ´ng.

