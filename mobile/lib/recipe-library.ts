import type { Recipe } from "../types/api";

export type RecipeLibraryFilter = "all" | "main" | "dessert" | "drink" | "ai" | "optimized" | "favorite";
export type RecipeLibrarySort = "newest" | "calories" | "popular";
export type RecipeLibraryView = "grid" | "list";

export type RecipeCollection = {
  id: string;
  name: string;
  recipeIds: string[];
  createdAt: string;
  updatedAt: string;
};

export type RecipeLibraryState = {
  collections: RecipeCollection[];
  recentRecipeIds: string[];
  optimizedRecipeIds: string[];
};

export const EMPTY_RECIPE_LIBRARY_STATE: RecipeLibraryState = {
  collections: [],
  recentRecipeIds: [],
  optimizedRecipeIds: [],
};

const DESSERT_KEYWORDS = ["dessert", "cake", "cookie", "pudding", "sweet", "chè", "bánh", "kem", "tráng miệng"];
const DRINK_KEYWORDS = ["drink", "juice", "smoothie", "tea", "coffee", "nước", "sinh tố", "trà", "cà phê"];

function normalizeText(value: string): string {
  return value.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
}

function getLibraryRecipeName(recipe: Recipe, locale: string): string {
  const legacyName = recipe.label?.trim() || recipe.name?.trim();
  const originalName = recipe.original_name?.trim();
  if (recipe.name_source === "USER") return originalName || legacyName || "Recipe";
  const language = locale.toLowerCase().split("-")[0] ?? locale.toLowerCase();
  return recipe.localized_names?.[language]?.trim() || originalName || legacyName || "Recipe";
}

function matchesAnyKeyword(value: string, keywords: string[]): boolean {
  const normalized = normalizeText(value);
  return keywords.some((keyword) => normalized.includes(normalizeText(keyword)));
}

function getCategory(recipe: Recipe, locale: string): "main" | "dessert" | "drink" {
  const searchable = `${getLibraryRecipeName(recipe, locale)} ${recipe.recipe_text}`;
  if (matchesAnyKeyword(searchable, DRINK_KEYWORDS)) return "drink";
  if (matchesAnyKeyword(searchable, DESSERT_KEYWORDS)) return "dessert";
  return "main";
}

export function filterAndSortRecipes(
  recipes: Recipe[],
  options: {
    query: string;
    filter: RecipeLibraryFilter;
    sort: RecipeLibrarySort;
    locale: string;
    optimizedRecipeIds: string[];
  },
): Recipe[] {
  const query = normalizeText(options.query.trim());
  const optimizedIds = new Set(options.optimizedRecipeIds);
  const filtered = recipes.filter((recipe) => {
    const searchable = normalizeText(`${getLibraryRecipeName(recipe, options.locale)} ${recipe.recipe_text}`);
    if (query && !searchable.includes(query)) return false;

    if (options.filter === "ai") return recipe.name_source === "AI";
    if (options.filter === "optimized") return optimizedIds.has(recipe.id);
    if (options.filter === "favorite") return recipe.pinned;
    if (options.filter === "main" || options.filter === "dessert" || options.filter === "drink") {
      return getCategory(recipe, options.locale) === options.filter;
    }
    return true;
  });

  return [...filtered].sort((left, right) => {
    if (options.sort === "calories") return left.kcal - right.kcal;
    if (options.sort === "popular" && left.pinned !== right.pinned) {
      return Number(right.pinned) - Number(left.pinned);
    }
    return Date.parse(right.updated_at) - Date.parse(left.updated_at);
  });
}

export function normalizeRecipeLibraryState(value: unknown): RecipeLibraryState {
  if (!value || typeof value !== "object" || Array.isArray(value)) return EMPTY_RECIPE_LIBRARY_STATE;
  const record = value as Record<string, unknown>;
  const collections = Array.isArray(record.collections)
    ? record.collections.flatMap((item) => {
        if (!item || typeof item !== "object" || Array.isArray(item)) return [];
        const collection = item as Record<string, unknown>;
        if (typeof collection.id !== "string" || typeof collection.name !== "string") return [];
        return [{
          id: collection.id,
          name: collection.name,
          recipeIds: Array.isArray(collection.recipeIds)
            ? collection.recipeIds.filter((id): id is string => typeof id === "string")
            : [],
          createdAt: typeof collection.createdAt === "string" ? collection.createdAt : new Date(0).toISOString(),
          updatedAt: typeof collection.updatedAt === "string" ? collection.updatedAt : new Date(0).toISOString(),
        }];
      })
    : [];

  return {
    collections,
    recentRecipeIds: Array.isArray(record.recentRecipeIds)
      ? record.recentRecipeIds.filter((id): id is string => typeof id === "string").slice(0, 12)
      : [],
    optimizedRecipeIds: Array.isArray(record.optimizedRecipeIds)
      ? record.optimizedRecipeIds.filter((id): id is string => typeof id === "string")
      : [],
  };
}

export function updateRecipeCollectionMembership(
  collections: RecipeCollection[],
  recipeId: string,
  selectedCollectionIds: string[],
): RecipeCollection[] {
  const selected = new Set(selectedCollectionIds);
  const now = new Date().toISOString();
  return collections.map((collection) => {
    const recipeIds = collection.recipeIds.filter((id) => id !== recipeId);
    if (selected.has(collection.id)) recipeIds.push(recipeId);
    return recipeIds.length === collection.recipeIds.length && recipeIds.every((id, index) => id === collection.recipeIds[index])
      ? collection
      : { ...collection, recipeIds, updatedAt: now };
  });
}

export function createRecipeCollection(name: string, recipeId?: string): RecipeCollection {
  const now = new Date().toISOString();
  return {
    id: `collection-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
    name: name.trim(),
    recipeIds: recipeId ? [recipeId] : [],
    createdAt: now,
    updatedAt: now,
  };
}
