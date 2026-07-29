> 2026-07-29 · Status: TRIAGED · Scope: legacy wiki page · Source: current repository review

# Tham chiáº¿u module

## Backend core

| Module | TrÃ¡ch nhiá»‡m | LÆ°u Ã½ khi sá»­a |
|---|---|---|
| `backend/app/main.py` | Táº¡o FastAPI app, CORS, `/health`, mount `/api/v1` | KhÃ´ng táº¡o schema tá»± Ä‘á»™ng á»Ÿ startup |
| `backend/app/core/config.py` | Load env báº±ng Pydantic Settings | KhÃ´ng hardcode secret |
| `backend/app/core/database.py` | Async engine/session, commit/rollback theo request | Route khÃ´ng nÃªn tá»± quáº£n lÃ½ transaction náº¿u khÃ´ng cáº§n |
| `backend/app/core/security.py` | Verify Supabase token qua Auth endpoint | Cáº§n `SUPABASE_URL` vÃ  `SUPABASE_SERVICE_KEY` |
| `backend/app/core/dependencies.py` | `get_current_user`, `get_premium_user` | User pháº£i sync DB trÆ°á»›c |

## Backend API/service

### i18n, Settings, Account Security

- `backend/app/api/v1/languages.py` cung cáº¥p `GET /languages` vÃ  `GET /languages/{locale}/translations` Ä‘á»ƒ mobile load language pack ngoÃ i bundle.
- `mobile/lib/i18n.ts` giá»¯ bundle `vi/en`, lÆ°u locale báº±ng storage hiá»‡n cÃ³ vÃ  cho phÃ©p náº¡p remote translations theo namespace.
- `mobile/lib/api.ts` tá»± gáº¯n `Accept-Language` vÃ o má»i request; cÃ¡c endpoint GPT trong Recipes vÃ  AI Scan dÃ¹ng header nÃ y Ä‘á»ƒ tráº£ output Ä‘Ãºng ngÃ´n ngá»¯.
- `mobile/app/(auth)/register.tsx` báº¯t buá»™c nháº­p SÄT, validate `0...` hoáº·c `+84...`, rá»“i gá»­i qua Supabase metadata Ä‘á»ƒ `/auth/sync` lÆ°u vÃ o `users.phone`.
- `mobile/app/(tabs)/settings.tsx` dÃ¹ng dropdown + modal chá»n ngÃ´n ngá»¯, áº©n UID/auth provider, chá»‰ hiá»ƒn thá»‹ email/SÄT Ä‘Ã£ mask vÃ  badge xÃ¡c thá»±c/coming soon.

| Module | Interface chÃ­nh | TrÃ¡ch nhiá»‡m |
|---|---|---|
| `backend/app/api/v1/auth.py` | `/auth/sync`, `/auth/onboarding`, `/auth/me` | Sync user, onboarding táº¡o profile vÃ  snapshot calorie/macro |
| `backend/app/api/v1/profile.py` | `/profile/weight-goal`, `/profile/weight-goal/active`, `/profile/weight-goal/history` | TÃ­nh láº¡i má»¥c tiÃªu cÃ¢n náº·ng, láº¥y active snapshot vÃ  lá»‹ch sá»­ |
| `backend/app/services/auth_service.py` | `get_or_create_user`, `complete_onboarding` | Táº¡o user/profile/subscription, gá»i weight goal service khi onboarding |
| `backend/app/services/calorie_calculator.py` | Pure functions BMR/TDEE/rate/macro | Mifflin-St Jeor, legacy `activity_level`, detailed activity habit multiplier from sessions/minutes/intensity, sedentary override, safe weekly rate, calorie floor, macro split |
| `backend/app/services/weight_goal_service.py` | `create_weight_goal_snapshot`, `get_or_create_profile` | Deactivate snapshot cÅ©, táº¡o `WeightGoal`, sync káº¿t quáº£ vá» `user_profiles` |
| `backend/app/api/v1/profiles.py` | `/profiles/me` GET/PUT | Profile CRUD; `PUT` nháº­n `age`, lÆ°u vÃ o `users`, vÃ  tÃ­nh láº¡i active weight goal náº¿u Ä‘á»§ dá»¯ liá»‡u |
| `backend/app/api/v1/foods.py` | `/foods/search`, `/foods/{id}`, `/foods/` | Food catalog |
| `backend/app/api/v1/food_logs.py` | `/food-logs/daily`, `/food-logs/`, `/food-logs/from-recipe` | Daily summary, create/delete food log, log recipe theo serving |
| `backend/app/api/v1/ai_scan.py` | `/ai-scan/`, `/ai-scan/confirm`, `/ai-scan/test-local` | Scan áº£nh GPT-4o, quota, confirm, test local model trong development |
| `backend/app/services/ai_service.py` | `analyze_food_image` | Gá»i GPT-4o Vision |
| `backend/app/services/local_model_service.py` | `LocalModelService.load`, `predict` | Load ResNet18 `.pth` má»™t láº§n khi startup, preprocess ImageNet vÃ  tráº£ top-3 prediction |
| `backend/app/api/v1/recipes.py` | `/recipes` CRUD, generate URL/áº£nh, generate tá»« tÃªn mÃ³n, optimize, pin | Recipe cÃ¡ nhÃ¢n dÃ¹ng `recipe_text`, `kcal`, `source`, `pinned`; GPT-4o trÃ­ch/tá»‘i Æ°u theo profile; URL fetch há»— trá»£ YouTube/Shorts, web recipe JSON-LD vÃ  TikTok caption vá»›i `source_reliability`; nhÃ¡nh áº£nh D1.6 dÃ¹ng classifier áº£nh, identify tÃªn mÃ³n rá»“i lookup cÃ´ng thá»©c chuáº©n tá»« knowledge base |
| `backend/app/api/v1/subscriptions.py` | `/subscriptions/me`, checkout, webhook | Subscription vÃ  Stripe |
| `backend/app/services/subscription_service.py` | Stripe session/webhook helpers | Verify webhook signature |
| `backend/app/api/v1/payments.py` | `/payments/entitlement`, `/payments/sync`, `/payments/revenuecat/webhook` | Entitlement PostgreSQL, RevenueCat subscriber sync vÃ  webhook authorization |
| `backend/app/services/payment_service.py` | RevenueCat REST sync, event application, entitlement helpers | `app_user_id` pháº£i khá»›p user; event webhook xá»­ lÃ½ idempotent |

## Backend models

| File | Model chÃ­nh | Ghi chÃº |
|---|---|---|
| `models/user.py` | `User`, `UserProfile` | Goal/activity enum, detailed activity habit fields, macro goals, onboarding flag, `age`, `target_date` |
| `models/weight_goal.py` | `WeightGoal` | Snapshot má»¥c tiÃªu cÃ¢n náº·ng, BMR/TDEE, calorie/macro, feasibility, active flag |
| `models/subscription.py` | `Subscription` | Free/premium/family |
| `models/food.py` | `FoodDatabaseVN`, `Food` | VN database + catalog |
| `models/food_log.py` | `FoodLog` | LÆ°u macro totals; source lÃ  `food_id` hoáº·c `recipe_id`, giá»¯ log cÅ© khi recipe bá»‹ xÃ³a |
| `models/ai_scan.py` | `AIScan` | `model_used`, confidence, local/gpt4o |
| `models/recipe.py` | `Recipe` | Recipe cÃ¡ nhÃ¢n, user-owned, `label`, `recipe_text`, `kcal`, `source`, `pinned`, `note` |
| `models/meal_plan.py` | `MealPlan` | ChÆ°a cÃ³ API |

## Mobile stores/libs

| Module | TrÃ¡ch nhiá»‡m | LÆ°u Ã½ |
|---|---|---|
| `mobile/lib/supabase.ts` | Táº¡o Supabase client, validate env public | Frontend chá»‰ dÃ¹ng anon/public key |
| `mobile/lib/api.ts` | Axios client, inject Bearer token | Base URL tá»« `EXPO_PUBLIC_API_URL`; cÃ³ helper onboarding, weight-goal, recipes CRUD, generate URL, generate áº£nh qua pipeline lookup, generate tá»« tÃªn mÃ³n, optimize, pin vÃ  `logFromRecipe` API |
| `mobile/lib/storage.ts` | SecureStore native, localStorage web | DÃ¹ng cho Supabase session |
| `mobile/stores/authStore.ts` | Auth, sync backend, onboarding, profile age, weight goal, sign out | `backendUser`, `activeWeightGoal`, `weightGoalHistory` lÃ  nguá»“n profile/macro trÃªn UI; sau PUT weight goal hoáº·c Ä‘á»•i tuá»•i Ä‘á»u refresh active snapshot |
| `mobile/stores/foodStore.ts` | Daily summary, search/log, scan, recipes | Web scan upload dÃ¹ng `Blob/File`; refresh summary sau create/delete/confirm/log recipe theo `logged_at`; cache list recipes |
| `mobile/services/revenueCatService.ts` | RevenueCat native adapter | DÃ¹ng Test API key trong `__DEV__`, phÃ¡t hiá»‡n Expo Go, láº¥y Current Offering, purchase/restore/manage vÃ  kiá»ƒm tra entitlement `premium` |
| `mobile/stores/subscriptionStore.ts` | Payment state vÃ  orchestration | Bind RevenueCat app user vá»›i backend user ID; purchase/restore Ä‘á»u sync `/payments/sync`; cancellation khÃ´ng táº¡o lá»—i UI |
| `mobile/lib/payments.ts` | Web checkout helper | Map ba product sang URL env vÃ  thÃªm `app_user_id`; khÃ´ng dÃ¹ng trÃªn native paywall |

## Mobile screens

| Screen | File | Tráº¡ng thÃ¡i |
|---|---|---|
| Root guard | `mobile/app/_layout.tsx` | Äiá»u hÆ°á»›ng auth/onboarding/tabs |
| Paywall | `mobile/app/paywall.tsx` | Má»™t route vá»›i Annual/Monthly/Lifetime selector; Annual máº·c Ä‘á»‹nh; má»™t shared detail pane vÃ  CTA; store price/intro data tá»« RevenueCat; Expo Go preview-only; restore, Terms, Privacy vÃ  `__DEV__` badge |
| Tabs guard | `mobile/app/(tabs)/_layout.tsx` | Cháº·n vÃ o tab náº¿u chÆ°a auth/onboarding; áº©n Settings khá»i tab |
| Login/Register | `mobile/app/(auth)/login.tsx`, `register.tsx` | Supabase email/password |
| Onboarding | `mobile/app/(auth)/onboarding.tsx` | Wizard nhiá»u bÆ°á»›c: thÃ´ng tin cÆ¡ báº£n dÃ¹ng `age`/ScrollPicker; má»¥c tiÃªu cÃ¢n náº·ng cÃ³ Äá» xuáº¥t, nÃºt tá»‘c Ä‘á»™ vÃ  DatePicker cÃ³ hard limit; bÆ°á»›c váº­n Ä‘á»™ng dÃ¹ng `ActivityHabitPicker` + `ActivityPicker` vá»›i 11 loáº¡i hoáº¡t Ä‘á»™ng, sub-activity inline cho thá»ƒ thao Ä‘á»™i/vÃµ thuáº­t, sá»‘ buá»•i/tuáº§n, thá»i gian/buá»•i, cÆ°á»ng Ä‘á»™ `light/moderate/hard/intense`, sedentary hide details vÃ  TDEE preview realtime; káº¿t quáº£ calorie/macro, cáº£nh bÃ¡o `is_feasible=false` vÃ  info BMR/TDEE |
| Home | `mobile/app/(tabs)/index.tsx` | Daily dashboard with CalendarPicker trÃªn `react-native-calendars`, dot ngÃ y cÃ³ log mÃ u vÃ ng/xanh/Ä‘á» theo `ratio`, calorie SVG ring vÃ  macro bars theo profile; selected date sync qua `foodStore`, refetch summary khi tab focus; recent meal rows há»— trá»£ food log, recipe log vÃ  fallback recipe Ä‘Ã£ xÃ³a |
| Diary | `mobile/app/(tabs)/diary.tsx` | CalendarPicker trÃªn `react-native-calendars` thay nÃºt ngÃ y trÆ°á»›c/sau, dot mÃ u theo calories/goal, daily food log fetch theo selected date dÃ¹ng chung vá»›i Home, grouped meal sections, bottom sheet search/add flow, recipe row cÃ³ icon/serving label, fallback "Recipe da xoa" khi recipe null, long-press delete confirm, footer calorie progress; refetch khi tab focus |
| Scan | `mobile/app/(tabs)/scan.tsx` | Camera/gallery upload, serving selector vÃ  nutrition preview; khi quota lá»—i, native má»Ÿ `/paywall`, web giá»¯ `PaywallModal`; confirm lÆ°u log vÃ  reset mÃ n |
| Recipes | `mobile/app/(tabs)/recipes.tsx` | Search + nÃºt Táº¡o; panel URL/áº£nh; URL giá»¯ flow review cÅ©; áº£nh dÃ¹ng state `idle/identifying/confirming/generating`, gá»i `/identify-dish` trÆ°á»›c rá»“i luÃ´n dá»«ng á»Ÿ modal xÃ¡c nháº­n tÃªn mÃ³n cÃ³ áº£nh bÃ¬a, input sá»­a trá»±c tiáº¿p vÃ  alternative chip chá»‰ Ä‘iá»n láº¡i tÃªn; báº¥m "Táº¡o cÃ´ng thá»©c" má»›i gá»i `/generate-from-name`; náº¿u áº£nh lÃ  nguyÃªn liá»‡u thÃ´ hiá»‡n nÃºt "TÃ¬m cÃ´ng thá»©c"; popup review dÃ¹ng badge xanh "CÃ´ng thá»©c tá»« database Ä‘áº§u báº¿p", tÃ¡ch generated ingredients thÃ nh "NguyÃªn liá»‡u chÃ­nh" (`is_required=true`) vÃ  "NguyÃªn liá»‡u tÃ¹y chá»n" (`is_required=false`) vá»›i amount scale theo servings Ä‘ang nháº­p, optimize theo há»“ sÆ¡, lÆ°u note; grid cards áº£nh ná»n 2-3 cá»™t, pin optimistic vÃ  card ghim Ä‘á»©ng Ä‘áº§u |
| Profile | `mobile/app/(tabs)/profile.tsx` | Quáº£n lÃ½ má»¥c tiÃªu/váº­n Ä‘á»™ng/subscription; native má»Ÿ `/paywall` khÃ´ng truyá»n package Ä‘á»ƒ Annual máº·c Ä‘á»‹nh, web giá»¯ RevenueCat checkout URL theo nÃºt gÃ³i |
| Settings | `mobile/app/(tabs)/settings.tsx` | Dropdown ngÃ´n ngá»¯ cÃ³ remote language packs, account security mask email/SÄT, áº©n UID/auth provider, logout |

## Recent onboarding update

- Backend `backend/app/services/calorie_calculator.py` now exposes `validate_deadline()` and `POST /api/v1/profile/validate-deadline` for safe deadline validation.
- Mobile Onboarding validates target date in realtime against current weight, target weight, and weekly rate; unsafe dates show an inline error, suggested minimum date, and disabled continue state.
- Risky but allowed deadlines show a warning and require explicit risk acknowledgement before continuing.
- Result step can show an inline diff panel for backend-suggested changes instead of navigating back to the deadline step.

## UI components

| Component | Vai trÃ² |
|---|---|
| `Button` | Primary/secondary/ghost/danger, icon + loading |
| `CalendarPicker` | Wrapper `react-native-calendars` cho Home/Diary, highlight ngÃ y chá»n, khÃ³a ngÃ y tÆ°Æ¡ng lai, dot nhá» mÃ u vÃ ng/xanh/Ä‘á» theo `datesWithLogs[].ratio` vÃ  legend thiáº¿u/vá»«a Ä‘á»§/quÃ¡ lÆ°á»£ng |
| `Card` | Panel/card surface |
| `Input` | Labeled text input |
| `ActivityPicker` | Grid 2 cá»™t cho loáº¡i hoáº¡t Ä‘á»™ng, tick selected, Ã´ sedentary full width, dropdown sub-activity inline cho thá»ƒ thao Ä‘á»™i/vÃµ thuáº­t |
| `ActivityHabitPicker` | UI dÃ¹ng chung cho Onboarding/Profile: bá»c `ActivityPicker`, chá»n buá»•i/tuáº§n, phÃºt/buá»•i, cÆ°á»ng Ä‘á»™ sau táº­p, preview TDEE vÃ  notice thay Ä‘á»•i TDEE |
| `ScrollPicker` | Picker sá»‘ dÃ¹ng cho tuá»•i/chiá»u cao/cÃ¢n náº·ng trÃªn mobile, render input number trÃªn web |
| `MacroRing` | Calorie progress ring |
| `NutritionCard` | Macro tá»•ng cÅ©, váº«n dÃ¹ng Ä‘Æ°á»£c á»Ÿ mÃ n khÃ¡c |
| `FoodLogItem` | Row log mÃ³n Äƒn; há»— trá»£ food log, recipe log vÃ  fallback recipe Ä‘Ã£ xÃ³a |
| `PaywallModal` | Modal quota dÃ nh cho web Scan; native dÃ¹ng route `/paywall` |

## Payment/Paywall

- UI policy metadata trong `paywall.tsx` mÃ´ táº£ monthly `100`, annual `100 + 100 bonus`, lifetime `60 + 300 bonus`; Ä‘Ã¢y chá»‰ lÃ  metadata hiá»ƒn thá»‹, backend/RevenueCat má»›i lÃ  nguá»“n enforcement.
- Card dÃ¹ng `StoreProduct.priceString`; khÃ´ng hardcode giÃ¡ chÃ­nh hoáº·c chuá»—i test package. Intro offer chá»‰ render khi package data xÃ¡c nháº­n cÃ³ offer.
- Má»™t `selectedProductId` Ä‘iá»u khiá»ƒn shared detail/CTA; `purchaseLockRef` vÃ  loading state ngÄƒn double-tap.
- Expo Go khÃ´ng purchase/restore vÃ  chá»‰ Alert sau thao tÃ¡c cuá»‘i. Development Build gá»i store action, kiá»ƒm tra entitlement, sync backend rá»“i Ä‘Ã³ng paywall khi thÃ nh cÃ´ng.
- Legal links Ä‘á»c `EXPO_PUBLIC_TERMS_OF_USE_URL` vÃ  `EXPO_PUBLIC_PRIVACY_POLICY_URL`; repo chÆ°a cung cáº¥p URL phÃ¡p lÃ½ production.

