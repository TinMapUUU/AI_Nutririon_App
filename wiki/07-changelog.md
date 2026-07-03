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
