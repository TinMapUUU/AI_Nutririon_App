import assert from "node:assert/strict";
import test from "node:test";

import {
  createRecipeCollection,
  filterAndSortRecipes,
  normalizeRecipeLibraryState,
  updateRecipeCollectionMembership,
} from "../lib/recipe-library.ts";

function recipe(overrides) {
  return {
    id: "recipe-1",
    label: "Chicken bowl",
    name: "Chicken bowl",
    original_name: null,
    localized_names: {},
    name_source: "USER",
    recipe_text: "Chicken and rice",
    pinned: false,
    kcal: 450,
    updated_at: "2026-08-20T00:00:00.000Z",
    ...overrides,
  };
}

test("recipe library searches names and filters AI, optimized, and favorites", () => {
  const items = [
    recipe({ id: "ai", label: "Berry smoothie", name: "Berry smoothie", recipe_text: "drink", name_source: "AI", kcal: 220 }),
    recipe({ id: "favorite", label: "Chicken bowl", name: "Chicken bowl", pinned: true }),
  ];
  const base = { query: "", filter: "all", sort: "newest", locale: "en", optimizedRecipeIds: ["favorite"] };

  assert.deepEqual(filterAndSortRecipes(items, { ...base, query: "berry" }).map((item) => item.id), ["ai"]);
  assert.deepEqual(filterAndSortRecipes(items, { ...base, filter: "ai" }).map((item) => item.id), ["ai"]);
  assert.deepEqual(filterAndSortRecipes(items, { ...base, filter: "optimized" }).map((item) => item.id), ["favorite"]);
  assert.deepEqual(filterAndSortRecipes(items, { ...base, filter: "favorite" }).map((item) => item.id), ["favorite"]);
});

test("recipe library sorts calories ascending and pinned recipes first", () => {
  const items = [
    recipe({ id: "high", kcal: 600, pinned: false }),
    recipe({ id: "low", kcal: 180, pinned: true }),
  ];
  const base = { query: "", filter: "all", locale: "en", optimizedRecipeIds: [] };

  assert.deepEqual(filterAndSortRecipes(items, { ...base, sort: "calories" }).map((item) => item.id), ["low", "high"]);
  assert.deepEqual(filterAndSortRecipes(items, { ...base, sort: "popular" }).map((item) => item.id), ["low", "high"]);
});

test("collection membership supports multi-select and remove-only behavior", () => {
  const first = createRecipeCollection("Weekly");
  const second = createRecipeCollection("Protein");
  const added = updateRecipeCollectionMembership([first, second], "recipe-1", [first.id, second.id]);
  assert.ok(added.every((collection) => collection.recipeIds.includes("recipe-1")));

  const removedFromFirst = updateRecipeCollectionMembership(added, "recipe-1", [second.id]);
  assert.equal(removedFromFirst[0].recipeIds.includes("recipe-1"), false);
  assert.equal(removedFromFirst[1].recipeIds.includes("recipe-1"), true);
});

test("invalid local library data is normalized safely", () => {
  assert.deepEqual(normalizeRecipeLibraryState(null), {
    collections: [],
    recentRecipeIds: [],
    optimizedRecipeIds: [],
  });
  assert.equal(normalizeRecipeLibraryState({ collections: [{ id: 1 }] }).collections.length, 0);
});
