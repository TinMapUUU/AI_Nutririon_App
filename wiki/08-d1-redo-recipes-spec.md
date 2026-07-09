# Task D1-redo: Recipes generate + optimize

Tài liệu này là handoff/spec để triển khai lại Recipes từ trạng thái D1 hiện tại sang luồng generate từ URL/ảnh, tối ưu theo hồ sơ user, pin card và popup review/edit.

## Mục tiêu

D1 hiện tại đang là recipe thủ công:

| Layer | Hiện tại |
|---|---|
| DB | `recipes.name`, `description`, `instructions`, `servings`, `calories_per_serving`, macro per serving, `image_url`; bảng `recipe_ingredients` riêng |
| API | CRUD `/recipes`, list theo `search`, update full replace ingredients |
| Diary | `POST /food-logs/from-recipe` nhân `calories_per_serving/protein/carbs/fat` theo `servings_logged` |
| Mobile | Tab Recipes list/search; route riêng `/recipes/create`; route detail `/recipes/[id]`; `RecipeForm` thủ công |

D1-redo cần đổi sang:

| Layer | Target |
|---|---|
| DB | `recipes.label`, `pinned`, `source`, `image_url`, `cook_time_minutes`, `servings`, `kcal`, `recipe_text`, `note` |
| API | Generate từ URL/ảnh qua GPT-4o, optimize theo profile, pin, CRUD mới |
| Mobile | Tab `recipes.tsx` tự chứa search/create panel/review modal/card grid; bỏ trang tạo thủ công cũ |
| Docs | Cập nhật `02-database.md`, `03-api.md`, `05-modules.md`, append `07-changelog.md` sau khi code thật sự đổi |

## File đã đọc

Wiki:

- `wiki/README.md`
- `wiki/00-overview.md`
- `wiki/01-architecture.md`
- `wiki/02-database.md`
- `wiki/03-api.md`
- `wiki/04-flows.md`
- `wiki/05-modules.md`
- `wiki/06-conventions.md`
- `wiki/07-changelog.md`

Code liên quan:

- `backend/app/api/v1/recipes.py`
- `backend/app/models/recipe.py`
- `backend/app/schemas/recipe.py`
- `backend/app/models/user.py`
- `backend/app/models/weight_goal.py`
- `backend/app/core/config.py`
- `backend/app/services/ai_service.py`
- `mobile/app/(tabs)/recipes.tsx`
- `mobile/app/recipes/create.tsx`
- `mobile/app/recipes/[id].tsx`
- `mobile/components/recipes/RecipeForm.tsx`
- `mobile/lib/api.ts`
- `mobile/stores/foodStore.ts`
- `mobile/types/api.ts`

## Ràng buộc quan trọng

1. `OPENAI_API_KEY` đã có trong `backend/app/core/config.py`, nhưng recipe generate/optimize chưa có service riêng.
2. `weight_goals` model hiện dùng:
   - `target_weight_kg`
   - `target_date`
   - `weekly_rate_kg`
   Không có `deadline_date` hoặc `weekly_goal_kg` trong bảng này. Nếu cần tốc độ tuần, query `WeightGoal.weekly_rate_kg`.
3. `user_profiles` có:
   - `height_cm`, `weight_kg`, `goal`, `activity_level`
   - `daily_calorie_goal`, `daily_protein_goal_g`, `daily_carbs_goal_g`, `daily_fat_goal_g`
   - `weekly_goal_kg` nằm ở profile, không phải active `weight_goals`.
4. D1-redo target schema chỉ còn `kcal`, không còn macro per serving. Trong khi `POST /food-logs/from-recipe` hiện phụ thuộc `calories_per_serving`, `protein_per_serving_g`, `carbs_per_serving_g`, `fat_per_serving_g`. Khi redo phải chọn một trong hai hướng:
   - Giữ thêm các cột macro cũ để endpoint Diary không vỡ.
   - Hoặc cập nhật/ẩn `from-recipe` để chỉ log calories và macro = 0.
5. Existing DB đã có migration `007_recipes_diary_integration.py`. Migration mới nên dùng revision kế tiếp sau head hiện tại, không đoán số.

## Backend target design

### Model `Recipe`

Target columns:

| Column | Type | Note |
|---|---|---|
| `id` | UUID string | PK |
| `user_id` | UUID string | FK `users.id`, `ON DELETE CASCADE`, indexed |
| `label` | string | Tên món, search bằng ILIKE |
| `pinned` | boolean | Default `false`; sort đầu list |
| `source` | string | Chỉ nhận `"url"` hoặc `"image"` |
| `image_url` | text nullable | Ảnh cover |
| `cook_time_minutes` | integer nullable | Meta card/modal |
| `servings` | integer | Default `1`, `>0` |
| `kcal` | float | Calorie hiển thị tổng hoặc per recipe theo contract task; UI dùng đúng string `{kcal} kcal` |
| `recipe_text` | text | Nguyên liệu + bước nấu dạng text tự do |
| `note` | text nullable | Ghi chú riêng user |
| `created_at`, `updated_at` | timestamptz | `updated_at` dùng sort khi không pinned |

Gợi ý migration:

- Add new columns nullable trước.
- Backfill từ D1 hiện tại:
  - `label = recipes.name`
  - `recipe_text = concat_ws(E'\n\n', recipes.description, recipes.instructions, ingredient list if needed)`
  - `kcal = recipes.calories_per_serving`
  - `source = 'url'` hoặc default `'url'` nếu không rõ nguồn.
  - `pinned = false`
- Drop `recipe_ingredients` nếu D1-redo thật sự không dùng ingredient table nữa.
- Drop hoặc giữ compatibility columns tùy quyết định với `food_logs/from-recipe`.
- Nếu drop cột macro, cập nhật `food_logs/from-recipe` cùng migration/task.

### Schemas

Nên tạo các schema rõ ràng:

| Schema | Fields |
|---|---|
| `RecipeBase` | `label`, `image_url`, `cook_time_minutes`, `servings`, `kcal`, `recipe_text`, `note`, `source`, `pinned` |
| `RecipeCreate` | kế thừa base, validate `source in {"url","image"}` |
| `RecipeUpdate` | full update hoặc partial update có chủ đích |
| `RecipeResponse` | base + `id`, `user_id`, timestamps |
| `GenerateRecipeUrlRequest` | `url: str` |
| `GeneratedRecipeResponse` | `label`, `image_url`, `cook_time_minutes`, `servings`, `kcal`, `recipe_text` |
| `OptimizeRecipeRequest` | `recipe_text: str`, `kcal: float` |
| `OptimizeRecipeResponse` | `recipe_text`, `kcal`, `changes: list[str]` |
| `PinRecipeRequest` | `pinned: bool` |

### API

| Method | Path | Behavior |
|---|---|---|
| `GET` | `/api/v1/recipes?q=` | Filter `user_id=current_user.id`; search `Recipe.label ILIKE`; sort `pinned DESC, updated_at DESC` |
| `POST` | `/api/v1/recipes` | Create owner recipe from reviewed modal data |
| `PUT` | `/api/v1/recipes/{id}` | Owner-only update |
| `DELETE` | `/api/v1/recipes/{id}` | Owner-only delete |
| `PATCH` | `/api/v1/recipes/{id}/pin` | Owner-only pin toggle; return updated recipe |
| `POST` | `/api/v1/recipes/generate-from-url` | GPT-4o text extraction from URL |
| `POST` | `/api/v1/recipes/generate-from-image` | Multipart upload, base64 image, GPT-4o Vision |
| `POST` | `/api/v1/recipes/optimize` | Optimize current free-text recipe using profile context |

### GPT service

Không nên nhét prompt dài vào route. Nên tạo helper/service trong backend, ví dụ:

- `backend/app/services/recipe_ai_service.py`
- Dùng `AsyncOpenAI(api_key=settings.OPENAI_API_KEY)`
- Dùng `response_format={"type": "json_object"}`
- Parse JSON chặt, normalize key camelCase từ GPT sang snake_case API.
- Với lỗi OpenAI/auth/invalid JSON, route map về `422` theo message task.

URL prompt response cần map:

```json
{
  "label": "Tên món",
  "imageUrl": "https://...",
  "cookTimeMinutes": 30,
  "servings": 2,
  "kcal": 520,
  "recipeText": "Nguyên liệu...\n\nCác bước..."
}
```

API response snake_case:

```json
{
  "label": "Tên món",
  "image_url": "https://...",
  "cook_time_minutes": 30,
  "servings": 2,
  "kcal": 520,
  "recipe_text": "Nguyên liệu...\n\nCác bước..."
}
```

### Optimize profile context

Query current profile:

- `UserProfile.height_cm`
- `UserProfile.weight_kg`
- `UserProfile.goal`
- `UserProfile.activity_level`
- `UserProfile.daily_calorie_goal`
- `UserProfile.daily_protein_goal_g`
- `UserProfile.daily_carbs_goal_g`
- `UserProfile.daily_fat_goal_g`
- `UserProfile.target_weight_kg`
- `UserProfile.weekly_goal_kg`

Query active weight goal:

- `WeightGoal.target_weight_kg`
- `WeightGoal.weekly_rate_kg`
- `WeightGoal.target_date`

Profile context không được là blocker. Nếu thiếu nhiều field, vẫn optimize với phần có được.

## Frontend target design

### File strategy

Keep:

- `mobile/app/(tabs)/recipes.tsx`

Remove or stop using:

- `mobile/app/recipes/create.tsx`
- `mobile/app/recipes/[id].tsx`
- `mobile/components/recipes/RecipeForm.tsx`

Update:

- `mobile/lib/api.ts`
- `mobile/stores/foodStore.ts`
- `mobile/types/api.ts`
- `mobile/app/_layout.tsx` nếu route `recipes` stack cũ không còn dùng.

### API client/types

New types:

```ts
export type RecipeSource = "url" | "image";

export type Recipe = {
  id: string;
  user_id: string;
  label: string;
  pinned: boolean;
  source: RecipeSource;
  image_url: string | null;
  cook_time_minutes: number | null;
  servings: number;
  kcal: number;
  recipe_text: string;
  note: string | null;
  created_at: string;
  updated_at: string;
};
```

New API helpers:

- `getRecipes(q?: string)`
- `createRecipe(payload)`
- `updateRecipe(id, payload)`
- `deleteRecipe(id)`
- `toggleRecipePin(id, pinned)`
- `generateRecipeFromUrl(url)`
- `generateRecipeFromImage(asset)`
- `optimizeRecipe(recipe_text, kcal)`

Image upload can reuse the `appendScanImage` pattern from `foodStore.scanImage`: web converts asset URI to `Blob/File`; native appends `{ uri, name, type }`.

### Recipes screen state

Recommended local state in `recipes.tsx`:

| State | Purpose |
|---|---|
| `query` | Search text |
| `isCreatePanelOpen` | Slide-down create panel |
| `createMode` | `"url"` or `"image"` tab |
| `urlInput` | URL field |
| `selectedAsset` | Image asset |
| `generatedRecipe` | Data returned from generate endpoint |
| `reviewMode` | `"create"` or `"edit"` |
| `reviewRecipeId` | Existing id for edit |
| `reviewModalOpen` | Review modal visible |
| `optimizeChanges` | Changes returned by optimize endpoint |
| `errorByArea` | Inline errors for URL/image/optimize/save |

### UX rules

- Header: search bar placeholder `"Ức gà, salad..."`, button `"Tìm"`, button `"Tạo"`.
- Create panel appears under header with tabs `"Dán URL"` and `"Quét ảnh"`.
- URL tab:
  - Label `"Dán link YouTube hoặc trang web món ăn"`
  - Placeholder `"https://youtube.com/..."`
  - Button `"✨ Tạo công thức"`
  - Loading text `"Đang tạo..."`
- Image tab:
  - Upload dashed area with icon and text `"Chụp ảnh hoặc tải ảnh lên"`
  - Preview after choosing image
  - Button `"Quét ngay"` disabled until image selected
- Review modal:
  - Backdrop closes without saving.
  - Cover image ~150px.
  - Editable label over image bottom.
  - Meta exactly `"{cook_time_minutes} phút - {servings} người - {kcal} kcal"`.
  - Editable `recipe_text` textarea.
  - Secondary optimize button with loading `"Đang tối ưu..."`.
  - Preserve user text when optimize errors.
  - Show `"AI đã điều chỉnh:"` and bullet list changes.
  - `note` textarea.
  - Full-width `"✓ Lưu recipe"` button.
- Cards:
  - Responsive 2-3 columns.
  - Image as full card background, border radius 12px.
  - Bottom dark gradient overlay.
  - White title and meta.
  - Pin icon top right; optimistic toggle; stop propagation.
  - Pinned cards stay first.

## Compatibility decision before coding

D1-redo task text says "Xóa field cũ không dùng", but the current app has recipe-to-Diary integration. Before coding, decide:

| Option | Impact |
|---|---|
| A. Remove recipe-to-Diary support | Delete/hide `logFromRecipe`, update Diary/Home fallback docs and types, simplify recipe schema |
| B. Keep recipe-to-Diary support with calories only | Update `from-recipe` to use `Recipe.kcal * servings_logged`, set protein/carbs/fat totals to `0` |
| C. Keep hidden macro fields | Preserve current macro columns even if UI does not show them, `from-recipe` keeps working fully |

Option B is the smallest product-compatible path if the new recipe feature still needs Diary logging later. Option C preserves nutrition quality but violates the "xóa field cũ không dùng" wording.

## Verification checklist

Backend:

- `docker compose run --rm backend python -m py_compile app/api/v1/recipes.py`
- `docker compose run --rm backend alembic upgrade head`
- `docker compose run --rm backend alembic downgrade -1`
- `docker compose run --rm backend alembic upgrade head`
- `docker compose run --rm backend pytest tests/ -v`

Frontend:

- `npm.cmd run typecheck`
- `npm.cmd run web`

Manual:

- URL generate opens review modal.
- Image generate opens review modal.
- Optimize updates `recipe_text`, `kcal`, and `changes`.
- Optimize error keeps old textarea content.
- Save create inserts card.
- Pin optimistic update moves card first.
- Unpin returns to `updated_at` order.
- Card click opens edit modal with correct data.
- User A recipes do not appear for user B.

## Wiki updates after implementation

After code actually changes, update:

- `wiki/02-database.md`: new recipe columns, removed `recipe_ingredients` if removed, new migration revision.
- `wiki/03-api.md`: generate-from-url, generate-from-image, optimize, pin, updated CRUD contracts.
- `wiki/05-modules.md`: Recipes screen/module rewritten, API/service changes.
- `wiki/07-changelog.md`: append one row with exact date.

