import { normalizeRecipeLibraryState, type RecipeLibraryState } from "@/lib/recipe-library";
import { secureStorage } from "@/lib/storage";

function getStorageKey(userId: string): string {
  return `ai_nutrition.recipe_library.${userId}`;
}

export async function loadRecipeLibraryState(userId: string): Promise<RecipeLibraryState> {
  const raw = await secureStorage.getItem(getStorageKey(userId));
  if (!raw) return normalizeRecipeLibraryState(null);

  try {
    return normalizeRecipeLibraryState(JSON.parse(raw));
  } catch {
    return normalizeRecipeLibraryState(null);
  }
}

export async function saveRecipeLibraryState(userId: string, state: RecipeLibraryState): Promise<void> {
  await secureStorage.setItem(getStorageKey(userId), JSON.stringify(state));
}

export async function clearRecipeLibraryState(userId: string): Promise<void> {
  await secureStorage.removeItem(getStorageKey(userId));
}
