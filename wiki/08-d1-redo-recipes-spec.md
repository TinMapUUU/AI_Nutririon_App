> 2026-07-29 · Status: TRIAGED · Scope: legacy wiki page · Source: current repository review

# Task D1-redo: Recipes generate + optimize

TÃ i liá»‡u nÃ y lÃ  handoff/spec Ä‘á»ƒ triá»ƒn khai láº¡i Recipes tá»« tráº¡ng thÃ¡i D1 hiá»‡n táº¡i sang luá»“ng generate tá»« URL/áº£nh, tá»‘i Æ°u theo há»“ sÆ¡ user, pin card vÃ  popup review/edit.

## Má»¥c tiÃªu

D1 hiá»‡n táº¡i Ä‘ang lÃ  recipe thá»§ cÃ´ng:

| Layer | Hiá»‡n táº¡i |
|---|---|
| DB | `recipes.name`, `description`, `instructions`, `servings`, `calories_per_serving`, macro per serving, `image_url`; báº£ng `recipe_ingredients` riÃªng |
| API | CRUD `/recipes`, list theo `search`, update full replace ingredients |
| Diary | `POST /food-logs/from-recipe` nhÃ¢n `calories_per_serving/protein/carbs/fat` theo `servings_logged` |
| Mobile | Tab Recipes list/search; route riÃªng `/recipes/create`; route detail `/recipes/[id]`; `RecipeForm` thá»§ cÃ´ng |

D1-redo cáº§n Ä‘á»•i sang:

| Layer | Target |
|---|---|
| DB | `recipes.label`, `pinned`, `source`, `image_url`, `cook_time_minutes`, `servings`, `kcal`, `recipe_text`, `note` |
| API | Generate tá»« URL/áº£nh qua GPT-4o, optimize theo profile, pin, CRUD má»›i |
| Mobile | Tab `recipes.tsx` tá»± chá»©a search/create panel/review modal/card grid; bá» trang táº¡o thá»§ cÃ´ng cÅ© |
| Docs | Cáº­p nháº­t `02-database.md`, `03-api.md`, `05-modules.md`, append `07-changelog.md` sau khi code tháº­t sá»± Ä‘á»•i |

## File Ä‘Ã£ Ä‘á»c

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

Code liÃªn quan:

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

## RÃ ng buá»™c quan trá»ng

1. `OPENAI_API_KEY` Ä‘Ã£ cÃ³ trong `backend/app/core/config.py`, nhÆ°ng recipe generate/optimize chÆ°a cÃ³ service riÃªng.
2. `weight_goals` model hiá»‡n dÃ¹ng:
   - `target_weight_kg`
   - `target_date`
   - `weekly_rate_kg`
   KhÃ´ng cÃ³ `deadline_date` hoáº·c `weekly_goal_kg` trong báº£ng nÃ y. Náº¿u cáº§n tá»‘c Ä‘á»™ tuáº§n, query `WeightGoal.weekly_rate_kg`.
3. `user_profiles` cÃ³:
   - `height_cm`, `weight_kg`, `goal`, `activity_level`
   - `daily_calorie_goal`, `daily_protein_goal_g`, `daily_carbs_goal_g`, `daily_fat_goal_g`
   - `weekly_goal_kg` náº±m á»Ÿ profile, khÃ´ng pháº£i active `weight_goals`.
4. D1-redo target schema chá»‰ cÃ²n `kcal`, khÃ´ng cÃ²n macro per serving. Trong khi `POST /food-logs/from-recipe` hiá»‡n phá»¥ thuá»™c `calories_per_serving`, `protein_per_serving_g`, `carbs_per_serving_g`, `fat_per_serving_g`. Khi redo pháº£i chá»n má»™t trong hai hÆ°á»›ng:
   - Giá»¯ thÃªm cÃ¡c cá»™t macro cÅ© Ä‘á»ƒ endpoint Diary khÃ´ng vá»¡.
   - Hoáº·c cáº­p nháº­t/áº©n `from-recipe` Ä‘á»ƒ chá»‰ log calories vÃ  macro = 0.
5. Existing DB Ä‘Ã£ cÃ³ migration `007_recipes_diary_integration.py`. Migration má»›i nÃªn dÃ¹ng revision káº¿ tiáº¿p sau head hiá»‡n táº¡i, khÃ´ng Ä‘oÃ¡n sá»‘.

## Backend target design

### Model `Recipe`

Target columns:

| Column | Type | Note |
|---|---|---|
| `id` | UUID string | PK |
| `user_id` | UUID string | FK `users.id`, `ON DELETE CASCADE`, indexed |
| `label` | string | TÃªn mÃ³n, search báº±ng ILIKE |
| `pinned` | boolean | Default `false`; sort Ä‘áº§u list |
| `source` | string | Chá»‰ nháº­n `"url"` hoáº·c `"image"` |
| `image_url` | text nullable | áº¢nh cover |
| `cook_time_minutes` | integer nullable | Meta card/modal |
| `servings` | integer | Default `1`, `>0` |
| `kcal` | float | Calorie hiá»ƒn thá»‹ tá»•ng hoáº·c per recipe theo contract task; UI dÃ¹ng Ä‘Ãºng string `{kcal} kcal` |
| `recipe_text` | text | NguyÃªn liá»‡u + bÆ°á»›c náº¥u dáº¡ng text tá»± do |
| `note` | text nullable | Ghi chÃº riÃªng user |
| `created_at`, `updated_at` | timestamptz | `updated_at` dÃ¹ng sort khi khÃ´ng pinned |

Gá»£i Ã½ migration:

- Add new columns nullable trÆ°á»›c.
- Backfill tá»« D1 hiá»‡n táº¡i:
  - `label = recipes.name`
  - `recipe_text = concat_ws(E'\n\n', recipes.description, recipes.instructions, ingredient list if needed)`
  - `kcal = recipes.calories_per_serving`
  - `source = 'url'` hoáº·c default `'url'` náº¿u khÃ´ng rÃµ nguá»“n.
  - `pinned = false`
- Drop `recipe_ingredients` náº¿u D1-redo tháº­t sá»± khÃ´ng dÃ¹ng ingredient table ná»¯a.
- Drop hoáº·c giá»¯ compatibility columns tÃ¹y quyáº¿t Ä‘á»‹nh vá»›i `food_logs/from-recipe`.
- Náº¿u drop cá»™t macro, cáº­p nháº­t `food_logs/from-recipe` cÃ¹ng migration/task.

### Schemas

NÃªn táº¡o cÃ¡c schema rÃµ rÃ ng:

| Schema | Fields |
|---|---|
| `RecipeBase` | `label`, `image_url`, `cook_time_minutes`, `servings`, `kcal`, `recipe_text`, `note`, `source`, `pinned` |
| `RecipeCreate` | káº¿ thá»«a base, validate `source in {"url","image"}` |
| `RecipeUpdate` | full update hoáº·c partial update cÃ³ chá»§ Ä‘Ã­ch |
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

KhÃ´ng nÃªn nhÃ©t prompt dÃ i vÃ o route. NÃªn táº¡o helper/service trong backend, vÃ­ dá»¥:

- `backend/app/services/recipe_ai_service.py`
- DÃ¹ng `AsyncOpenAI(api_key=settings.OPENAI_API_KEY)`
- DÃ¹ng `response_format={"type": "json_object"}`
- Parse JSON cháº·t, normalize key camelCase tá»« GPT sang snake_case API.
- Vá»›i lá»—i OpenAI/auth/invalid JSON, route map vá» `422` theo message task.

URL prompt response cáº§n map:

```json
{
  "label": "TÃªn mÃ³n",
  "imageUrl": "https://...",
  "cookTimeMinutes": 30,
  "servings": 2,
  "kcal": 520,
  "recipeText": "NguyÃªn liá»‡u...\n\nCÃ¡c bÆ°á»›c..."
}
```

API response snake_case:

```json
{
  "label": "TÃªn mÃ³n",
  "image_url": "https://...",
  "cook_time_minutes": 30,
  "servings": 2,
  "kcal": 520,
  "recipe_text": "NguyÃªn liá»‡u...\n\nCÃ¡c bÆ°á»›c..."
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

Profile context khÃ´ng Ä‘Æ°á»£c lÃ  blocker. Náº¿u thiáº¿u nhiá»u field, váº«n optimize vá»›i pháº§n cÃ³ Ä‘Æ°á»£c.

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
- `mobile/app/_layout.tsx` náº¿u route `recipes` stack cÅ© khÃ´ng cÃ²n dÃ¹ng.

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

- Header: search bar placeholder `"á»¨c gÃ , salad..."`, button `"TÃ¬m"`, button `"Táº¡o"`.
- Create panel appears under header with tabs `"DÃ¡n URL"` and `"QuÃ©t áº£nh"`.
- URL tab:
  - Label `"DÃ¡n link YouTube hoáº·c trang web mÃ³n Äƒn"`
  - Placeholder `"https://youtube.com/..."`
  - Button `"âœ¨ Táº¡o cÃ´ng thá»©c"`
  - Loading text `"Äang táº¡o..."`
- Image tab:
  - Upload dashed area with icon and text `"Chá»¥p áº£nh hoáº·c táº£i áº£nh lÃªn"`
  - Preview after choosing image
  - Button `"QuÃ©t ngay"` disabled until image selected
- Review modal:
  - Backdrop closes without saving.
  - Cover image ~150px.
  - Editable label over image bottom.
  - Meta exactly `"{cook_time_minutes} phÃºt - {servings} ngÆ°á»i - {kcal} kcal"`.
  - Editable `recipe_text` textarea.
  - Secondary optimize button with loading `"Äang tá»‘i Æ°u..."`.
  - Preserve user text when optimize errors.
  - Show `"AI Ä‘Ã£ Ä‘iá»u chá»‰nh:"` and bullet list changes.
  - `note` textarea.
  - Full-width `"âœ“ LÆ°u recipe"` button.
- Cards:
  - Responsive 2-3 columns.
  - Image as full card background, border radius 12px.
  - Bottom dark gradient overlay.
  - White title and meta.
  - Pin icon top right; optimistic toggle; stop propagation.
  - Pinned cards stay first.

## Compatibility decision before coding

D1-redo task text says "XÃ³a field cÅ© khÃ´ng dÃ¹ng", but the current app has recipe-to-Diary integration. Before coding, decide:

| Option | Impact |
|---|---|
| A. Remove recipe-to-Diary support | Delete/hide `logFromRecipe`, update Diary/Home fallback docs and types, simplify recipe schema |
| B. Keep recipe-to-Diary support with calories only | Update `from-recipe` to use `Recipe.kcal * servings_logged`, set protein/carbs/fat totals to `0` |
| C. Keep hidden macro fields | Preserve current macro columns even if UI does not show them, `from-recipe` keeps working fully |

Option B is the smallest product-compatible path if the new recipe feature still needs Diary logging later. Option C preserves nutrition quality but violates the "xÃ³a field cÅ© khÃ´ng dÃ¹ng" wording.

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


