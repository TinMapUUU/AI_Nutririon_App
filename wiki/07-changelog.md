# Changelog Wiki

File này theo dõi thay đổi wiki và drift giữa wiki với code.

| Date | Trigger | Files Updated | Sections Changed | Summary |
|------|---------|---------------|------------------|---------|
| 2026-06-21 | Initial wiki generation | all | all | Created Vietnamese project wiki from then-current codebase |
| 2026-07-01 | Expo Web loading issue | `06-conventions.md` | Local web run/debug | Added `npm.cmd run web`, `web:clear`, offline-mode note, and port 3000 guidance |
| 2026-07-03 | Sync after auth/DB/UI progress | all | overview, architecture, database, API, flows, modules, conventions | [DRIFT FIX] Rewrote wiki in readable UTF-8 Vietnamese; updated Supabase token verification, migration 002/003, Home dashboard, editable Profile, Settings page, current run/debug flow |
| 2026-07-03 | Task B1-1 daily food log summary | `03-api.md` | `GET /food-logs/daily` | Documented `date=YYYY-MM-DD` query and response based on computed totals from `food_logs` |
| 2026-07-03 | Task B1-2 food log create totals | `03-api.md` | `POST /food-logs` | Documented request body, automatic nutrition total computation, response food fields, and 404 behavior |
| 2026-07-03 | Task B1-3 unified food search | `03-api.md` | `GET /foods/search` | Documented combined search across `foods` and `food_database_vn`, dedup order, limit, and unified response |
| 2026-07-03 | Task B1-3 empty VN food database behavior | `03-api.md` | `GET /foods/search` | Clarified that empty or unmatched `food_database_vn` search returns `[]` without error |
| 2026-07-03 | Task B1-4 Diary daily view | `05-modules.md` | Diary screen | Documented Diary date picker, grouped meal sections, daily food log fetch, and footer calorie progress |
| 2026-07-03 | Task B1-5 Diary add food bottom sheet | `05-modules.md` | Diary screen | Documented bottom sheet search, food selection, quantity preview, add log, and daily refresh flow |
| 2026-07-03 | Task B1-6 Diary delete food log | `05-modules.md` | Diary screen | Documented long-press delete confirmation for food logs and local summary recalculation after DELETE |
| 2026-07-03 | Task B1-7 Home calorie dashboard | `05-modules.md` | Home screen | Documented calorie SVG ring and profile-based protein/carbs/fat macro bars on Home |
| 2026-07-03 | Task C1-1 seed VN food database | `02-database.md` | `food_database_vn` | Documented 54 seeded Vietnamese foods from CSV and upsert script by `pth_class_index` |
| 2026-07-03 | Task C1-2 local .pth inference | `05-modules.md` | AI Service | Documented local ResNet18 model service, startup load, and development test endpoint |
| 2026-07-03 | Task C1-3 hybrid AI scan routing | `03-api.md`, `04-flows.md` | `POST /ai-scan/`, AI Scan flow | Documented local .pth first routing, GPT-4o fallback, development mock response, `model_used`, and `vn_food_id` behavior |
| 2026-07-03 | Task C1-4 free scan limit | `03-api.md` | `POST /ai-scan/`, Quota | Documented free daily scan limit enforcement before inference and HTTP 429 response body |
| 2026-07-03 | Task C1-5 scan confirm persistence | `02-database.md`, `03-api.md`, `04-flows.md` | `foods`, `POST /ai-scan/confirm`, AI Scan flow | Documented food scan tracking columns, confirm-to-food reuse/create logic, food log creation, and DB accumulation |
| 2026-07-03 | Scan validation error rendering fix | `07-changelog.md` | Scan error handling | Normalized backend scan validation errors and frontend Scan screen error rendering to string messages |
| 2026-07-03 | Temporarily disable free scan quota | `00-overview.md`, `03-api.md` | Env vars, Quota | Documented `AI_SCAN_FREE_LIMIT_ENABLED` and how to enable or disable free daily scan limits |
| 2026-07-04 | C1-5 scan confirm post-test sync | `03-api.md`, `04-flows.md`, `05-modules.md` | `POST /ai-scan/confirm`, AI Scan flow, Scan/Home/Diary modules | Documented `logged_at`, confirm response, scan result clearing, and daily summary refresh after confirm |
| 2026-07-04 | Scan-to-Diary display bug fixes | `03-api.md`, `04-flows.md`, `05-modules.md` | `GET /food-logs/daily`, AI Scan edge cases, mobile screens | Documented UTC+7 daily query boundary, web multipart upload fix, string error rendering, and tab-focus refetch |
| 2026-07-06 | Task C1-6 camera scan screen | `05-modules.md` | Scan screen | Documented camera/gallery upload, image preview, recognition loading state, retry/error handling, quota message, confirm success reset flow |
| 2026-07-06 | Task C1-7 scan result confirm UI | `05-modules.md` | Scan screen | Documented model badge, confidence bar, realtime nutrition preview, alternatives, disabled confirm, and toast reset flow |
| 2026-07-06 | Task C1-8 scan paywall UI | `05-modules.md` | Scan screen, UI components | Documented 429 paywall modal, Free scan counter, upgrade navigation to Profile, and daily reset note |
| 2026-07-06 | Task C1-9 AI Scan E2E test report | `04-flows.md` | AI Scan flow | Documented actual local inference timing, DB scan stats, config blockers for local main flow, GPT mock, and free limit/paywall |
| 2026-07-06 | AI Scan dev config defaults | `07-changelog.md` | Config verification | Updated local confidence threshold, dev OpenAI fallback flag, and free scan limit defaults; verified local phở confidence and 5-scan free limit |
| 2026-07-06 | C1-9 config-only fixes | `07-changelog.md` | Config verification | Rechecked AI Scan env defaults, lowered threshold to 0.25 after phở confidence test, and verified free scan 429 behavior |
| 2026-07-06 | AI Scan free limit user-scope verification | `07-changelog.md` | AI Scan quota | Verified scan quota query filters by `user_id`; exhausted user returns 429 while available/new users return 201 |
| 2026-07-06 | Enable real GPT-4o fallback naming | `ai_service.py`, `config.py` | AI Scan fallback | Enabled real OpenAI fallback by default and tightened GPT-4o prompt to always return English `food_name` plus Vietnamese `food_name_vi` |
| 2026-07-06 | Task UX-1 serving-based scan quantity | `05-modules.md` | Scan screen | Replaced direct gram entry with serving selector, advanced manual gram input, and serving-based realtime nutrition preview |
| 2026-07-06 | Task UX-1 serving size source sync | `05-modules.md` | Scan screen | Documented local `serving_size_g`, GPT-4o `estimated_quantity_g`, and 100g fallback for serving-based quantity |
| 2026-07-06 | Seed VN serving sizes | `07-changelog.md` | Seed verification | Reran `scripts/seed_vn_foods.py` and verified updated `serving_size_g` values for 54 Vietnamese foods |
| 2026-07-06 | Task UX-1 backend serving size response | `05-modules.md`, `07-changelog.md` | Scan screen, AI Scan response | Added backend `serving_size_g` response documentation for local PTH and GPT-4o scan results |
| 2026-07-06 | Task UX-2 calendar date picker | `03-api.md`, `05-modules.md` | Food logs API, Home screen, Diary screen | Documented dates-with-logs endpoint and shared CalendarPicker date selection for Home/Diary |
| 2026-07-06 | Calendar date race fix | `07-changelog.md` | Home/Diary calendar | Debounced calendar date fetches and added AbortController cancellation for stale daily summary requests |
| 2026-07-07 | Task A2 profile/onboarding calorie engine | `02-database.md`, `03-api.md`, `05-modules.md` | Database, Auth/Profile API, Onboarding/Profile modules | Added `weight_goals` snapshots, calorie/macro engine docs, onboarding wizard, and Profile weight-goal editing flow |
| 2026-07-07 | Task A2-fix age sync | `02-database.md`, `03-api.md`, `05-modules.md` | Database, Profile API, Onboarding/Profile modules | Replaced onboarding DOB with age, added profile age sync, and documented active weight-goal refresh after age/goal edits |
| 2026-07-07 | Calendar library and period dots | `03-api.md`, `05-modules.md`, `07-changelog.md` | Onboarding, Home/Diary calendar, Food logs API | Added `react-native-calendars`, target-date calendar, 10-week weekly-rate suggestion, and calories/goal ratio dots for Home/Diary |
| 2026-07-07 | Split calendar pickers | `07-changelog.md` | Home/Diary calendar, Onboarding date picker | Split `CalendarPicker` for log-ratio dots and added `DatePicker` for onboarding future target dates |
| 2026-07-07 | Calendar log day rounded marks | `07-changelog.md` | Home/Diary calendar | Replaced log dots with rounded custom date backgrounds by calorie ratio and selected-state border |
| 2026-07-07 | Calendar period marking | `07-changelog.md` | Home/Diary calendar | Switched log calendar marks to continuous period ranges while keeping per-day calorie ratio colors |
| 2026-07-07 | Task D1 recipes diary integration | `02-database.md`, `03-api.md`, `05-modules.md`, `07-changelog.md` | Recipes, Food logs, Diary | Added structured recipes, recipe ingredients, recipe-to-Diary logging, deleted-recipe fallback, and API/module docs |
| 2026-07-09 | Task D1-redo Recipes profile optimization | `02-database.md`, `03-api.md`, `05-modules.md`, `07-changelog.md` | Recipes database, API, mobile module | Redid Recipes around URL/image generation, profile optimization, `recipe_text`, pinning, and single-tab review/edit flow |
| 2026-07-09 | Task D1-redo recipes handoff doc | `README.md`, `08-d1-redo-recipes-spec.md`, `07-changelog.md` | Recipes redo spec | Added implementation handoff for URL/image recipe generation, profile optimization, pinning, schema/API/frontend changes, and compatibility risks |
| 2026-07-09 | Recipes URL recognition bugfix | `03-api.md`, `07-changelog.md` | `POST /recipes/generate-from-url` | Documented backend URL fetch/extraction before GPT so YouTube, Shorts, and normal recipe pages provide real page context |
| 2026-07-09 | Task D1-fix TikTok URL and source badge | `03-api.md`, `05-modules.md`, `07-changelog.md` | Recipes generate URL, Recipes screen | Documented TikTok URL caption extraction, `source_reliability`, and source badge behavior in the recipe review popup |
