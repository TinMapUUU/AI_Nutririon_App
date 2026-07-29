> 2026-07-29 · Status: TRIAGED · Scope: legacy wiki page · Source: current repository review

# Tham chiáº¿u API

## Base URL

| MÃ´i trÆ°á»ng | Base URL |
|---|---|
| Backend local | `http://localhost:8000` |
| API v1 | `http://localhost:8000/api/v1` |
| Frontend env | `EXPO_PUBLIC_API_URL` |

## i18n vÃ  ngÃ´n ngá»¯

Frontend gá»­i thÃªm header:

```text
Accept-Language: vi|en|ja|ko|zh|th
```

CÃ¡c endpoint AI gá»i GPT-4o Ä‘á»c header nÃ y Ä‘á»ƒ yÃªu cáº§u output cÃ¹ng ngÃ´n ngá»¯: `/ai-scan/`, `/recipes/generate-from-url`, `/recipes/generate-from-image`, `/recipes/generate-from-name`, `/recipes/identify-dish`, `/recipes/optimize`.

Endpoint language pack:

| Method | Path | Auth | MÃ´ táº£ |
|---|---|---:|---|
| GET | `/api/v1/languages` | CÃ³ | Tráº£ ngÃ´n ngá»¯ bundle `vi/en` vÃ  language pack active trong DB |
| GET | `/api/v1/languages/{locale}/translations` | CÃ³ | Tráº£ JSON translations cá»§a locale; response cÃ³ `Cache-Control: max-age=3600` |

## XÃ¡c thá»±c

Frontend Ä‘Äƒng nháº­p qua Supabase trong `mobile/stores/authStore.ts`. Axios interceptor á»Ÿ `mobile/lib/api.ts` láº¥y access token tá»« `supabase.auth.getSession()` vÃ  gá»­i:

```text
Authorization: Bearer <access_token>
```

Backend verify token trong `backend/app/core/security.py` báº±ng cÃ¡ch gá»i:

```text
GET {SUPABASE_URL}/auth/v1/user
apikey: SUPABASE_SERVICE_KEY
Authorization: Bearer <access_token>
```

Sau khi Supabase login thÃ nh cÃ´ng, frontend gá»i `POST /api/v1/auth/sync` Ä‘á»ƒ táº¡o/mirror user vÃ o PostgreSQL.

## Endpoint theo nhÃ³m

| Method | Path | Auth | MÃ´ táº£ |
|---|---|---:|---|
| GET | `/health` | KhÃ´ng | Health check |
| GET | `/api/v1/languages` | CÃ³ | Danh sÃ¡ch ngÃ´n ngá»¯ kháº£ dá»¥ng |
| GET | `/api/v1/languages/{locale}/translations` | CÃ³ | JSON translations cá»§a language pack active |
| POST | `/api/v1/auth/sync` | CÃ³ | Sync Supabase user sang PostgreSQL, táº¡o profile vÃ  free subscription náº¿u má»›i |
| POST | `/api/v1/auth/onboarding` | CÃ³ | Cáº­p nháº­t user/profile, set `onboarding_completed`, tÃ­nh calorie/macro goal |
| GET | `/api/v1/auth/me` | CÃ³ | Láº¥y current backend user |
| GET | `/api/v1/profiles/me` | CÃ³ | Láº¥y profile hiá»‡n táº¡i |
| PUT | `/api/v1/profiles/me` | CÃ³ | Upsert profile fields; nháº­n `age` Ä‘á»ƒ cáº­p nháº­t tuá»•i vÃ  tÃ­nh láº¡i active weight goal náº¿u Ä‘á»§ dá»¯ liá»‡u |
| PUT | `/api/v1/profile/weight-goal` | CÃ³ | TÃ­nh láº¡i má»¥c tiÃªu cÃ¢n náº·ng, calorie vÃ  macro; táº¡o snapshot active má»›i |
| GET | `/api/v1/profile/weight-goal/active` | CÃ³ | Láº¥y snapshot má»¥c tiÃªu cÃ¢n náº·ng Ä‘ang active |
| GET | `/api/v1/profile/weight-goal/history` | CÃ³ | Láº¥y lá»‹ch sá»­ snapshot má»¥c tiÃªu cÃ¢n náº·ng, má»›i nháº¥t trÆ°á»›c |
| GET | `/api/v1/foods/search?q=&limit=` | CÃ³ | Search há»£p nháº¥t trong `foods` vÃ  `food_database_vn` |
| GET | `/api/v1/foods/barcode/{barcode}` | CÃ³ | Lookup barcode |
| GET | `/api/v1/foods/{food_id}` | CÃ³ | Láº¥y food |
| POST | `/api/v1/foods/` | CÃ³ | Táº¡o food user/custom |
| GET | `/api/v1/food-logs/daily?date=` | CÃ³ | Daily summary theo ngÃ y; SUM trá»±c tiáº¿p cÃ¡c cá»™t computed trong `food_logs` |
| GET | `/api/v1/food-logs/dates-with-logs?month=` | CÃ³ | Danh sÃ¡ch ngÃ y trong thÃ¡ng cÃ³ Ã­t nháº¥t má»™t `food_log`, kÃ¨m calories/goal/ratio, tÃ­nh theo timezone Viá»‡t Nam UTC+7 |
| POST | `/api/v1/food-logs` | CÃ³ | Táº¡o food log thá»§ cÃ´ng; backend tá»± compute vÃ  lÆ°u nutrition totals |
| POST | `/api/v1/food-logs/from-recipe` | CÃ³ | Log recipe vÃ o Diary theo sá»‘ serving; backend nhÃ¢n nutrition per serving |
| DELETE | `/api/v1/food-logs/{log_id}` | CÃ³ | XÃ³a log cá»§a current user |
| POST | `/api/v1/ai-scan/` | CÃ³ | Upload áº£nh, thá»­ local `.pth` trÆ°á»›c, fallback GPT-4o/mock vÃ  nháº­n diá»‡n dinh dÆ°á»¡ng |
| POST | `/api/v1/ai-scan/confirm` | CÃ³ | Confirm scan, táº¡o food/log náº¿u cáº§n |
| GET | `/api/v1/recipes?q=` | CÃ³ | List recipe cÃ¡ nhÃ¢n cá»§a current user, filter theo `label`, sort `pinned DESC, updated_at DESC` |
| POST | `/api/v1/recipes/generate-from-url` | CÃ³ | Gá»i GPT-4o Ä‘á»ƒ trÃ­ch cÃ´ng thá»©c tá»« URL |
| POST | `/api/v1/recipes/identify-dish` | CÃ³ | Upload áº£nh, phÃ¢n loáº¡i food/not_food/ingredient vÃ  nháº­n diá»‡n tÃªn mÃ³n Ä‘á»ƒ mobile báº¯t buá»™c user xÃ¡c nháº­n |
| POST | `/api/v1/recipes/generate-from-image` | CÃ³ | Endpoint cÅ© tÆ°Æ¡ng thÃ­ch: upload áº£nh, nháº­n diá»‡n tÃªn mÃ³n rá»“i lookup cÃ´ng thá»©c chuáº©n |
| POST | `/api/v1/recipes/generate-from-name` | CÃ³ | Táº¡o cÃ´ng thá»©c chuáº©n tá»« tÃªn mÃ³n do user xÃ¡c nháº­n/sá»­a |
| POST | `/api/v1/recipes/optimize` | CÃ³ | Tá»‘i Æ°u `recipe_text` theo profile vÃ  active weight goal |
| POST | `/api/v1/recipes` | CÃ³ | LÆ°u recipe Ä‘Ã£ review vÃ o DB |
| GET | `/api/v1/recipes/{recipe_id}` | CÃ³ | Láº¥y recipe cá»§a current user |
| PUT | `/api/v1/recipes/{recipe_id}` | CÃ³ | Full update recipe cá»§a owner |
| PATCH | `/api/v1/recipes/{recipe_id}/pin` | CÃ³ | Owner toggle ghim recipe |
| DELETE | `/api/v1/recipes/{recipe_id}` | CÃ³ | XÃ³a recipe; log cÅ© Ä‘Æ°á»£c giá»¯ nhá» `ON DELETE SET NULL` |
| GET | `/api/v1/subscriptions/me` | CÃ³ | Láº¥y subscription |
| POST | `/api/v1/subscriptions/checkout` | CÃ³ | Táº¡o Stripe checkout URL |
| POST | `/api/v1/subscriptions/webhook/stripe` | KhÃ´ng | Stripe webhook, verify signature |
| GET | `/api/v1/payments/entitlement` | CÃ³ | Tráº£ entitlement hiá»‡n táº¡i tá»« subscription PostgreSQL |
| POST | `/api/v1/payments/sync` | CÃ³ | Äá»c RevenueCat subscriber vÃ  Ä‘á»“ng bá»™ subscription; `revenueCatAppUserId` pháº£i báº±ng current user ID |
| POST | `/api/v1/payments/revenuecat/webhook` | RevenueCat secret | Nháº­n event RevenueCat, xá»­ lÃ½ idempotent vÃ  tráº£ `ok`/`duplicate` |

## Request/response Ä‘Ã¡ng chÃº Ã½

### RevenueCat entitlement vÃ  sync

`GET /payments/entitlement` tráº£ tráº¡ng thÃ¡i backend hiá»‡n táº¡i:

```json
{
  "entitled": true,
  "subscription": {
    "product_id": "premium_annual",
    "plan": "premium",
    "status": "active"
  }
}
```

Sau native purchase hoáº·c restore thÃ nh cÃ´ng, `subscriptionStore` gá»i:

```http
POST /api/v1/payments/sync
Content-Type: application/json

{"revenueCatAppUserId":"<current_user.id>"}
```

Backend tá»« chá»‘i `403` náº¿u app user ID khÃ´ng khá»›p user Ä‘ang Ä‘Äƒng nháº­p; lá»—i cáº¥u hÃ¬nh RevenueCat tráº£ `503`, lá»—i upstream sync tráº£ `502`. Mobile khÃ´ng hiá»ƒn thá»‹ raw exception tá»« cÃ¡c lá»—i nÃ y trÃªn paywall.

### `POST /auth/sync`

Body:

```json
{
  "supabase_uid": "uuid",
  "email": "user@example.com",
  "name": "User",
  "phone": "0901234567",
  "phone_verified": false,
  "email_verified": true,
  "locale": "vi"
}
```

`phone` báº¯t Ä‘áº§u báº±ng `0` hoáº·c `+84`; backend bá» khoáº£ng tráº¯ng/dáº¥u gáº¡ch vÃ  validate trÆ°á»›c khi lÆ°u. Response `UserResponse` tráº£ `phone` dáº¡ng masked, kÃ¨m `phone_verified`, `email_verified`, `locale`.

RÃ ng buá»™c: `supabase_uid` pháº£i khá»›p vá»›i user id láº¥y tá»« Supabase token.

### `POST /auth/onboarding`

Onboarding gá»­i thÃ´ng tin cÆ¡ báº£n, má»¥c tiÃªu vÃ  má»©c váº­n Ä‘á»™ng. Backend cáº­p nháº­t `users`, táº¡o/cáº­p nháº­t `user_profiles`, set `onboarding_completed=true`, deactivate `weight_goals` cÅ© rá»“i táº¡o snapshot active má»›i:

```json
{
  "name": "minh",
  "age": 28,
  "gender": "male",
  "height_cm": 175,
  "weight_kg": 63,
  "target_weight_kg": 70,
  "target_date": "2026-10-01",
  "weekly_goal_kg": 0.3,
  "goal": "gain_muscle",
  "activity_level": "active"
}
```

Response lÃ  `UserResponse` kÃ¨m `profile` Ä‘Ã£ sync `daily_calorie_goal`, `daily_protein_goal_g`, `daily_carbs_goal_g`, `daily_fat_goal_g`. Náº¿u thiáº¿u `age`, `gender`, `height_cm`, `weight_kg`, `goal` hoáº·c `activity_level`, API tráº£ HTTP 422.

### `PUT /profiles/me`

NgoÃ i cÃ¡c field profile, endpoint nháº­n `locale` Ä‘á»ƒ lÆ°u vÃ o `users.locale`; Settings gá»i field nÃ y khi user Ä‘á»•i ngÃ´n ngá»¯.

Endpoint nÃ y váº«n upsert cÃ¡c field trong `user_profiles`; riÃªng `age` Ä‘Æ°á»£c lÆ°u vÃ o `users.age`. Khi `age` thay Ä‘á»•i vÃ  profile Ä‘Ã£ Ä‘á»§ `height_cm`, `weight_kg`, `goal`, `activity_level`, backend tá»± táº¡o láº¡i active `weight_goals` snapshot Ä‘á»ƒ láº§n gá»i `GET /profile/weight-goal/active` káº¿ tiáº¿p tráº£ BMR/TDEE/calorie/macro má»›i.

Request sá»­a tuá»•i:

```json
{
  "age": 29
}
```

Response váº«n lÃ  `UserProfileResponse`; mobile cáº­p nháº­t `backendUser.age` trong store tá»« request Ä‘Ã£ lÆ°u thÃ nh cÃ´ng.

### `PUT /profile/weight-goal`

Profile dÃ¹ng endpoint nÃ y Ä‘á»ƒ sá»­a láº¡i má»¥c tiÃªu sau onboarding. Backend dÃ¹ng Mifflin-St Jeor Ä‘á»ƒ tÃ­nh BMR, nhÃ¢n activity factor ra TDEE, clamp tá»‘c Ä‘á»™ giáº£m/tÄƒng cÃ¢n an toÃ n, rá»“i lÆ°u snapshot má»›i vÃ o `weight_goals`.

Request:

```json
{
  "height_cm": 175,
  "weight_kg": 63,
  "target_weight_kg": 70,
  "target_date": "2026-10-01",
  "weekly_goal_kg": 0.3,
  "goal": "gain_muscle",
  "activity_level": "active"
}
```

Response:

```json
{
  "id": "uuid",
  "user_id": "uuid",
  "current_weight_kg": 63.0,
  "target_weight_kg": 70.0,
  "target_date": "2026-10-01",
  "goal": "gain_muscle",
  "activity_level": "active",
  "weekly_rate_kg": 0.3,
  "bmr": 1580.0,
  "tdee": 2725.5,
  "daily_calorie_goal": 3055,
  "protein_g": 139,
  "fat_g": 85,
  "carb_g": 434,
  "is_feasible": true,
  "suggested_target_date": null,
  "is_active": true,
  "calculated_at": "2026-07-07T08:30:00Z"
}
```

Náº¿u `target_date` hoáº·c `weekly_goal_kg` yÃªu cáº§u tá»‘c Ä‘á»™ vÆ°á»£t ngÆ°á»¡ng an toÃ n, backend váº«n lÆ°u nhÆ°ng tráº£ `is_feasible=false`, clamp `weekly_rate_kg` vá» má»©c an toÃ n vÃ  set `suggested_target_date`.

### `GET /profile/weight-goal/active`

Tráº£ snapshot `WeightGoalResponse` Ä‘ang active cá»§a current user. Náº¿u chÆ°a cÃ³ snapshot, tráº£ HTTP 404 `Active weight goal not found`.

### `GET /profile/weight-goal/history`

Tráº£ máº£ng `WeightGoalResponse[]` cá»§a current user, order theo `calculated_at DESC`.

### `GET /foods/search?q=<chuá»—i>&limit=20`

Endpoint tÃ¬m Ä‘á»“ng thá»i trong:

| Báº£ng | Äiá»u kiá»‡n |
|---|---|
| `foods` | `name ILIKE`, `name_vi ILIKE` |
| `food_database_vn` | `name_vi ILIKE`, `name_en ILIKE`, `is_active=true` |

Káº¿t quáº£ Ä‘Æ°á»£c gá»™p vÃ  dedup theo `vn_food_id`. Thá»© tá»± Æ°u tiÃªn:

1. `foods.source = "vn_database"`
2. CÃ¡c record `foods` cÃ²n láº¡i
3. Record chá»‰ cÃ³ trong `food_database_vn`

`limit` máº·c Ä‘á»‹nh 20, tá»‘i Ä‘a 50. Response má»—i item:

```json
{
  "id": "uuid-or-vn-123",
  "name": "Beef pho",
  "name_vi": "Phá»Ÿ bÃ²",
  "calories_per_100g": 180.0,
  "protein_g": 12.0,
  "carbs_g": 24.0,
  "fat_g": 4.0,
  "serving_size_g": 350.0,
  "source": "vn_database"
}
```

Náº¿u item chá»‰ tá»“n táº¡i trong `food_database_vn`, `id` cÃ³ dáº¡ng `vn-{id}` vÃ  `source` lÃ  `food_database_vn`.

Náº¿u `food_database_vn` chÆ°a cÃ³ dá»¯ liá»‡u hoáº·c khÃ´ng cÃ³ káº¿t quáº£ khá»›p, endpoint tráº£ `[]` bÃ¬nh thÆ°á»ng vÃ  khÃ´ng xem Ä‘Ã³ lÃ  lá»—i.

### `GET /food-logs/daily?date=YYYY-MM-DD`

Endpoint tráº£ tá»•ng dinh dÆ°á»¡ng trong ngÃ y cá»§a current user. Backend khÃ´ng tÃ­nh láº¡i nutrition tá»« `foods`; tá»•ng ngÃ y Ä‘Æ°á»£c SUM trá»±c tiáº¿p tá»« cÃ¡c cá»™t Ä‘Ã£ computed trong `food_logs`: `calories_total`, `protein_total_g`, `carbs_total_g`, `fat_total_g`.

`date=YYYY-MM-DD` Ä‘Æ°á»£c hiá»ƒu theo ngÃ y Viá»‡t Nam UTC+7. Backend convert ranh giá»›i ngÃ y local sang UTC trÆ°á»›c khi query `food_logs.logged_at`, trÃ¡nh lá»—i log lÆ°u buá»•i tá»‘i theo UTC bá»‹ rÆ¡i sang ngÃ y trÆ°á»›c vÃ  khÃ´ng hiá»‡n trÃªn Home/Diary.

Response:

```json
{
  "date": "2026-07-03",
  "total_calories": 520.0,
  "total_protein_g": 35.0,
  "total_carbs_g": 55.0,
  "total_fat_g": 14.0,
  "calorie_goal": 2200,
  "logs": [
    {
      "id": "uuid",
      "food_id": "uuid",
      "recipe_id": null,
      "quantity_g": 150,
      "servings_logged": null,
      "meal_type": "lunch",
      "calories_total": 520.0,
      "protein_total_g": 35.0,
      "carbs_total_g": 55.0,
      "fat_total_g": 14.0,
      "food": {
        "id": "uuid",
        "name": "Chicken rice",
        "name_vi": "Com ga"
      },
      "recipe": null
    },
    {
      "id": "uuid",
      "food_id": null,
      "recipe_id": "uuid",
      "quantity_g": 0,
      "servings_logged": 1.5,
      "meal_type": "dinner",
      "calories_total": 450.0,
      "protein_total_g": 30.0,
      "carbs_total_g": 45.0,
      "fat_total_g": 15.0,
      "food": null,
      "recipe": {
        "id": "uuid",
        "name": "Uc ga meal prep",
        "image_url": null
      }
    }
  ]
}
```

### `GET /food-logs/dates-with-logs?month=YYYY-MM`

Endpoint tráº£ cÃ¡c ngÃ y cÃ³ Ã­t nháº¥t má»™t log cá»§a current user trong thÃ¡ng Ä‘Ã£ chá»n, dÃ¹ng ngÃ y local Viá»‡t Nam khi nhÃ³m log:

```json
{
  "dates": [
    {
      "date": "2026-07-03",
      "total_calories": 1850.0,
      "calorie_goal": 2000,
      "ratio": 0.925
    }
  ]
}
```

Backend láº¥y ngÃ y báº±ng `DATE(logged_at AT TIME ZONE 'Asia/Ho_Chi_Minh')`, lá»c thÃ¡ng báº±ng `DATE_TRUNC('month', logged_at AT TIME ZONE 'Asia/Ho_Chi_Minh')`, `SUM(calories_total)` theo ngÃ y vÃ  tÃ­nh `ratio = total_calories / user_profiles.daily_calorie_goal`. Mobile dÃ¹ng `ratio` Ä‘á»ƒ Ä‘Ã¡nh dot lá»‹ch: `<0.80` thiáº¿u, `0.80-1.10` vá»«a Ä‘á»§, `>1.10` quÃ¡ lÆ°á»£ng.

### `POST /food-logs`

Request body:

```json
{
  "food_id": "uuid",
  "quantity_g": 150,
  "meal_type": "lunch",
  "logged_at": "2026-07-03T08:30:00Z"
}
```

Backend query `foods` theo `food_id`, láº¥y `calories_per_100g`, `protein_g`, `carbs_g`, `fat_g`, rá»“i compute vÃ  lÆ°u vÃ o `food_logs`:

```text
calories_total = calories_per_100g * quantity_g / 100
protein_total_g = protein_g * quantity_g / 100
carbs_total_g = carbs_g * quantity_g / 100
fat_total_g = fat_g * quantity_g / 100
```

Response tráº£ `FoodLogResponse` Ä‘Ã£ insert, gá»“m Ä‘á»§ 4 computed fields, `food` khÃ¡c null vÃ  `recipe=null`. Náº¿u `food_id` khÃ´ng tá»“n táº¡i, API tráº£ HTTP 404 `Food not found`.

### `POST /food-logs/from-recipe`

Endpoint riÃªng Ä‘á»ƒ log recipe theo serving, khÃ´ng thay Ä‘á»•i flow `POST /food-logs` cÅ©.

Request body:

```json
{
  "recipe_id": "uuid",
  "servings_logged": 1.5,
  "meal_type": "dinner",
  "logged_at": "2026-07-03T12:00:00Z",
  "note": "optional"
}
```

Backend chá»‰ cho log recipe thuá»™c current user. Schema recipe má»›i chá»‰ lÆ°u `kcal`, nÃªn log recipe nhÃ¢n calories theo serving vÃ  Ä‘áº·t macro recipe báº±ng 0:

```text
calories_total = recipe.kcal * servings_logged
protein_total_g = 0
carbs_total_g = 0
fat_total_g = 0
```

Response lÃ  `FoodLogResponse` vá»›i `food_id=null`, `food=null`, `recipe_id` cÃ³ giÃ¡ trá»‹ vÃ  `recipe` lÃ  summary `{ id, label, name, image_url }`. Náº¿u recipe Ä‘Ã£ bá»‹ xÃ³a sau khi log, daily summary váº«n tráº£ log cÅ© vá»›i calories giá»¯ nguyÃªn nhÆ°ng `recipe=null`, `food=null`; mobile hiá»ƒn thá»‹ fallback "Recipe da xoa".

### `POST /ai-scan/`

Request multipart:

```text
file=<image/jpeg|image/png|image/webp|image/heic>
```

Backend cháº¡y hybrid routing. Quota free scan chá»‰ Ä‘Æ°á»£c kiá»ƒm tra khi `AI_SCAN_FREE_LIMIT_ENABLED=true`:

1. Äáº¿m `ai_scans` cá»§a current user trong ngÃ y.
2. Náº¿u `AI_SCAN_FREE_LIMIT_ENABLED=true` vÃ  user free Ä‘Ã£ Ä‘áº¡t `AI_SCAN_DAILY_FREE_LIMIT`, API tráº£ HTTP 429 vÃ  khÃ´ng cháº¡y local model/GPT.
3. Thá»­ `app.state.local_model.predict(image_bytes)` náº¿u local `.pth` model Ä‘Ã£ load.
4. Náº¿u confidence `>= LOCAL_MODEL_CONFIDENCE_THRESHOLD`, map `pth_class_index` sang `food_database_vn`, tráº£ nutrition tá»« DB vÃ  lÆ°u `model_used="local_pth"`.
5. Náº¿u local model chÆ°a load, lá»—i, confidence tháº¥p, hoáº·c thiáº¿u mapping DB, fallback GPT-4o.
6. Trong `ENVIRONMENT=development`, GPT-4o fallback tráº£ mock result vÃ  khÃ´ng gá»i OpenAI tháº­t.

Response:

```json
{
  "scan_id": "uuid",
  "image_url": "data:image/png;base64,...",
  "model_used": "local_pth",
  "vn_food_id": 42,
  "result": {
    "food_name": "Phá»Ÿ",
    "food_name_vi": "Phá»Ÿ",
    "confidence": 0.82,
    "estimated_quantity_g": 350.0,
    "calories_per_100g": 180.0,
    "protein_g": 12.0,
    "carbs_g": 24.0,
    "fat_g": 4.0,
    "alternatives": []
  },
  "scanned_at": "2026-07-03T08:30:00Z",
  "daily_scans_used": 1,
  "daily_scans_limit": 999
}
```

Khi fallback GPT-4o/mock, `model_used="gpt4o"` vÃ  `vn_food_id=null`.

Free-user quota error chá»‰ xuáº¥t hiá»‡n khi `AI_SCAN_FREE_LIMIT_ENABLED=true`:

```json
{
  "detail": "ÄÃ£ Ä‘áº¡t giá»›i háº¡n 5 láº§n scan/ngÃ y. NÃ¢ng cáº¥p Premium Ä‘á»ƒ scan khÃ´ng giá»›i háº¡n.",
  "scans_used": 5,
  "scans_limit": 5,
  "upgrade_url": "/subscription"
}
```

### `POST /ai-scan/confirm`

Request body:

```json
{
  "scan_id": "uuid",
  "food_id": null,
  "quantity_g": 150,
  "meal_type": "lunch",
  "logged_at": "2026-07-04T12:00:00.000Z",
  "create_log": true
}
```

Backend xá»­ lÃ½:

1. Láº¥y `ai_scans` theo `scan_id` vÃ  current user.
2. Náº¿u request cÃ³ `food_id`, backend dÃ¹ng food Ä‘Ã³.
3. Náº¿u `food_id=null` vÃ  scan cÃ³ `vn_food_id`, backend tÃ¬m `foods.vn_food_id`; náº¿u chÆ°a cÃ³ thÃ¬ táº¡o `foods` tá»« `food_database_vn` vá»›i `source="vn_database"`, `is_verified=true`.
4. Náº¿u `food_id=null` vÃ  scan lÃ  GPT-4o/mock, backend tÃ¬m food trÃ¹ng tÃªn báº±ng ILIKE; náº¿u chÆ°a cÃ³ thÃ¬ táº¡o `foods` vá»›i `source="ai_generated"`, `is_verified=false`.
5. Khi táº¡o hoáº·c tÃ¡i dÃ¹ng food tá»« scan, backend cáº­p nháº­t `scan_count` vÃ  `last_scanned`.
6. Backend cáº­p nháº­t `ai_scans.confirmed_food_id`, `is_confirmed=true`.
7. Náº¿u request cÃ³ `logged_at`, backend dÃ¹ng thá»i Ä‘iá»ƒm Ä‘Ã³ cho `food_logs.logged_at`; náº¿u khÃ´ng cÃ³ thÃ¬ dÃ¹ng thá»i Ä‘iá»ƒm confirm.
8. Náº¿u `create_log=true`, backend táº¡o `food_logs` vÃ  compute `calories_total`, `protein_total_g`, `carbs_total_g`, `fat_total_g` tá»« nutrition per 100g cá»§a food.

Response:

```json
{
  "food_id": "uuid",
  "food_log_id": "uuid-or-null",
  "logged_at": "2026-07-04T12:00:00+00:00",
  "message": "ÄÃ£ xÃ¡c nháº­n vÃ  lÆ°u vÃ o nháº­t kÃ½"
}
```

### `/recipes`

Recipe lÃ  dá»¯ liá»‡u cÃ¡ nhÃ¢n cá»§a current user. Ná»™i dung nguyÃªn liá»‡u vÃ  bÆ°á»›c náº¥u náº±m chung trong `recipe_text`; `source` lÃ  `url` hoáº·c `image`. Backend chá»‰ tráº£/lÆ°u recipe thuá»™c owner hiá»‡n táº¡i.

Generate tá»« URL:

```json
{
  "url": "https://youtube.com/..."
}
```

Backend tá»± táº£i URL trÆ°á»›c khi gá»i GPT-4o: validate chá»‰ cho `http/https` public, cháº·n private/localhost IP, follow redirect giá»›i háº¡n, trÃ­ch JSON-LD `Recipe`, meta title/description/image, text trang rÃºt gá»n, YouTube oEmbed cho link YouTube/Shorts vÃ  caption TikTok cho `vm.tiktok.com`, `vt.tiktok.com`, `m.tiktok.com`, `www.tiktok.com/@user/video/{id}`. Link TikTok Ä‘Æ°á»£c resolve redirect, strip tracking params á»Ÿ URL PC vÃ  tráº£ lá»—i rÃµ cho video Ä‘Ã£ xÃ³a, private hoáº·c unavailable.

`POST /recipes/generate-from-url` tráº£ HTTP 200:

```json
{
  "label": "á»¨c gÃ  Ã¡p cháº£o",
  "image_url": "https://example.com/image.jpg",
  "cook_time_minutes": 25,
  "servings": 2,
  "kcal": 420,
  "recipe_text": "NguyÃªn liá»‡u...\n\nCÃ¡ch lÃ m...",
  "source_reliability": "high"
}
```

`source_reliability` cho biáº¿t má»©c tin cáº­y cá»§a nguá»“n generate:

| GiÃ¡ trá»‹ | Khi dÃ¹ng |
|---|---|
| `high` | Web cÃ³ JSON-LD `Recipe` hoáº·c YouTube cÃ³ metadata/description Ä‘á»§ rÃµ |
| `medium` | Web cÃ³ ná»™i dung/meta nhÆ°ng khÃ´ng cÃ³ structured recipe |
| `low` | TikTok chá»‰ Ä‘á»c Ä‘Æ°á»£c caption hoáº·c generate tá»« áº£nh |

Náº¿u URL khÃ´ng chá»©a recipe, tráº£ HTTP 422:

```json
{"detail": "KhÃ´ng nháº­n diá»‡n Ä‘Æ°á»£c cÃ´ng thá»©c tá»« Ä‘Æ°á»ng dáº«n nÃ y. Thá»­ link khÃ¡c."}
```

Generate tá»« áº£nh dÃ¹ng pipeline D1.7: áº£nh chá»‰ dÃ¹ng Ä‘á»ƒ nháº­n diá»‡n loáº¡i thá»±c pháº©m vÃ  gá»£i Ã½ tÃªn mÃ³n, mobile luÃ´n dá»«ng á»Ÿ mÃ n xÃ¡c nháº­n tÃªn mÃ³n trÆ°á»›c khi gá»i lookup cÃ´ng thá»©c. NhÃ¡nh URL khÃ´ng Ä‘á»•i.

`POST /recipes/identify-dish` nháº­n multipart field `file`:

1. Food classifier báº±ng GPT-4o Vision: `meal`, `drink`, `ingredient`, `snack`, `not_food`.
2. Identify tÃªn mÃ³n/Ä‘á»“ uá»‘ng báº±ng GPT-4o Vision: `dish_name`, `dish_name_en`, `cuisine`, `category`, `confidence`, `alternatives`.
3. Tráº£ `image_data_url` Ä‘á»ƒ mobile dÃ¹ng áº£nh upload lÃ m bÃ¬a mÃ n confirm/review.

Response:

```json
{
  "dish_name": "Phá»Ÿ bÃ²",
  "dish_name_en": "Beef pho",
  "cuisine": "vietnamese",
  "category": "meal",
  "alternatives": [],
  "confidence": 0.92,
  "image_data_url": "data:image/jpeg;base64,..."
}
```

Náº¿u áº£nh lÃ  nguyÃªn liá»‡u thÃ´, API tráº£ HTTP 422 Ä‘á»ƒ frontend hiá»‡n nÃºt tÃ¬m cÃ´ng thá»©c theo nguyÃªn liá»‡u:

```json
{
  "detail": {
    "detail": "ÄÃ¢y lÃ  nguyÃªn liá»‡u chÆ°a cháº¿ biáº¿n.",
    "suggestion": "Báº¡n cÃ³ muá»‘n tÃ¬m cÃ´ng thá»©c dÃ¹ng cÃ  chua khÃ´ng?",
    "dish_name": "cÃ  chua"
  }
}
```

Náº¿u áº£nh khÃ´ng pháº£i thá»±c pháº©m hoáº·c confidence classifier `<0.5`, tráº£ HTTP 422:

```json
{"detail": "KhÃ´ng nháº­n diá»‡n Ä‘Æ°á»£c mÃ³n Äƒn trong áº£nh. Thá»­ áº£nh khÃ¡c."}
```

`POST /recipes/generate-from-image` váº«n tá»“n táº¡i cho tÆ°Æ¡ng thÃ­ch code cÅ©, nhÆ°ng mobile D1.7 khÃ´ng gá»i trá»±c tiáº¿p ná»¯a.

`POST /recipes/generate-from-name` táº¡o cÃ´ng thá»©c chuáº©n tá»« tÃªn mÃ³n:

```json
{
  "dish_name": "Canh chua cÃ¡",
  "cuisine": "vietnamese"
}
```

Response lÃ  `RecipeGeneratedResponse`; prompt khÃ³a tÃªn mÃ³n user xÃ¡c nháº­n, khÃ´ng tá»± Ä‘á»•i sang biáº¿n thá»ƒ khÃ¡c hoáº·c tá»± thÃªm nguyÃªn liá»‡u biáº¿n thá»ƒ khÃ´ng cÃ³ trong tÃªn.
Vá»›i `generate-from-name`, response cÃ³ thÃªm `ingredients` Ä‘á»ƒ popup review nhÃ³m nguyÃªn liá»‡u:

```json
{
  "label": "Canh chua cÃ¡",
  "ingredients": [
    { "name": "CÃ¡", "amount": "300", "unit": "g", "is_required": true },
    { "name": "Me chua", "amount": "50", "unit": "g", "is_required": true },
    { "name": "Äáº­u báº¯p", "amount": "100", "unit": "g", "is_required": false }
  ],
  "recipe_text": "NguyÃªn liá»‡u...\n\nCÃ¡ch lÃ m..."
}
```

`is_required=true` lÃ  nguyÃªn liá»‡u cá»‘t lÃµi; `is_required=false` lÃ  nguyÃªn liá»‡u lÃ m phong phÃº hÆ¡n, thiáº¿u váº«n ra Ä‘Ãºng mÃ³n. Field nÃ y khÃ´ng báº¯t buá»™c vá»›i client cÅ©; náº¿u thiáº¿u, mobile xem nguyÃªn liá»‡u lÃ  nhÃ³m chÃ­nh.

Optimize theo há»“ sÆ¡:

```json
{
  "recipe_text": "NguyÃªn liá»‡u...\n\nCÃ¡ch lÃ m...",
  "kcal": 420
}
```

Backend láº¥y `user_profiles` vÃ  active `weight_goals`, build prompt Ä‘á»™ng rá»“i gá»i GPT-4o. Profile gáº§n trá»‘ng váº«n Ä‘Æ°á»£c gá»­i vá»›i pháº§n dá»¯ liá»‡u hiá»‡n cÃ³, khÃ´ng block. Response:

```json
{
  "recipe_text": "CÃ´ng thá»©c Ä‘Ã£ tá»‘i Æ°u...",
  "kcal": 360,
  "changes": [
    "Giáº£m lÆ°á»£ng dáº§u Ä‘á»ƒ háº¡ kcal.",
    "TÄƒng rau Ä‘á»ƒ no lÃ¢u hÆ¡n."
  ]
}
```

Náº¿u khÃ´ng tá»‘i Æ°u Ä‘Æ°á»£c, tráº£:

```json
{"detail": "KhÃ´ng thá»ƒ tá»‘i Æ°u cÃ´ng thá»©c lÃºc nÃ y."}
```

Create/update body:

```json
{
  "label": "á»¨c gÃ  Ã¡p cháº£o",
  "image_url": "https://example.com/image.jpg",
  "cook_time_minutes": 25,
  "servings": 2,
  "kcal": 420,
  "recipe_text": "NguyÃªn liá»‡u...\n\nCÃ¡ch lÃ m...",
  "note": "Ãt cay",
  "source": "url",
  "pinned": false
}
```

Response:

```json
{
  "id": "uuid",
  "user_id": "uuid",
  "label": "á»¨c gÃ  Ã¡p cháº£o",
  "name": "á»¨c gÃ  Ã¡p cháº£o",
  "pinned": false,
  "source": "url",
  "image_url": "https://example.com/image.jpg",
  "cook_time_minutes": 25,
  "servings": 2,
  "kcal": 420,
  "recipe_text": "NguyÃªn liá»‡u...\n\nCÃ¡ch lÃ m...",
  "note": "Ãt cay",
  "created_at": "2026-07-07T12:00:00Z",
  "updated_at": "2026-07-07T12:00:00Z"
}
```

`PATCH /recipes/{recipe_id}/pin` body `{ "pinned": true }`, chá»‰ owner Ä‘Æ°á»£c pin. `GET /recipes?q=` lá»c theo `Recipe.label ILIKE`, chá»‰ tráº£ current user vÃ  luÃ´n Ä‘Æ°a recipe ghim lÃªn Ä‘áº§u. `DELETE /recipes/{recipe_id}` xÃ³a recipe nhÆ°ng khÃ´ng xÃ³a Diary logs Ä‘Ã£ táº¡o tá»« recipe.

## Lá»—i chung

FastAPI tráº£ lá»—i dáº¡ng:

```json
{"detail": "message"}
```

Mobile gom lá»—i qua `getApiErrorMessage` trong `mobile/lib/api.ts`.

## Quota

AI scan quota hiá»‡n táº¡m thá»i táº¯t máº·c Ä‘á»‹nh báº±ng `AI_SCAN_FREE_LIMIT_ENABLED=false` Ä‘á»ƒ tiá»‡n demo/dev vÃ  test local `.pth`.

| Tráº¡ng thÃ¡i | Cáº¥u hÃ¬nh | HÃ nh vi |
|---|---|
| KhÃ´ng cáº§n limit | `AI_SCAN_FREE_LIMIT_ENABLED=false` | KhÃ´ng tráº£ HTTP 429; response dÃ¹ng `daily_scans_limit=999` |
| Cáº§n limit free | `AI_SCAN_FREE_LIMIT_ENABLED=true` vÃ  `AI_SCAN_DAILY_FREE_LIMIT=5` | Free user bá»‹ cháº·n sau 5 scan/ngÃ y |
| Premium/Family active | `subscriptions.plan` lÃ  `premium` hoáº·c `family` | KhÃ´ng bá»‹ cháº·n; response dÃ¹ng `daily_scans_limit=999` |

Khi cáº§n báº­t limit:

```env
AI_SCAN_FREE_LIMIT_ENABLED=true
AI_SCAN_DAILY_FREE_LIMIT=5
```

Khi khÃ´ng cáº§n limit:

```env
AI_SCAN_FREE_LIMIT_ENABLED=false
```

Sau khi Ä‘á»•i `backend/.env`, restart backend Ä‘á»ƒ config Ä‘Æ°á»£c load láº¡i.

Náº¿u báº­t limit, vÆ°á»£t quota tráº£ HTTP 429 trÆ°á»›c khi cháº¡y inference:

```json
{
  "detail": "ÄÃ£ Ä‘áº¡t giá»›i háº¡n 5 láº§n scan/ngÃ y. NÃ¢ng cáº¥p Premium Ä‘á»ƒ scan khÃ´ng giá»›i háº¡n.",
  "scans_used": 5,
  "scans_limit": 5,
  "upgrade_url": "/subscription"
}
```

