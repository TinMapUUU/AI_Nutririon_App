import type { Recipe, RecipeSummary } from "@/types/api";

type RecipeNameFields = Pick<
  Recipe | RecipeSummary,
  "label" | "name" | "original_name" | "localized_names" | "name_source"
>;

export type RecipeStep = {
  id: string;
  instruction: string;
};

type RecipeTextFields = Pick<Recipe, "recipe_text" | "localized_recipe_texts">;

const METHOD_HEADING = /^(?:cách\s+(?:làm|nấu)|hướng\s+dẫn|phương\s+pháp|method|instructions?|directions?)\s*:?[\s]*$/i;
const SECTION_HEADING = /^(?:nguyên\s+liệu(?:\s+chính|\s+tùy\s+chọn)?|ingredients?(?:\s+required|\s+optional)?|cách\s+(?:làm|nấu)|hướng\s+dẫn|phương\s+pháp|method|instructions?|directions?)\s*:?[\s]*$/i;
const NUMBERED_STEP = /^\s*(?:bước|step)?\s*\d+\s*[.):\-]\s*/i;
const BULLET = /^\s*[-*•]\s*/;

export function getRecipeDisplayName(
  recipe: RecipeNameFields,
  locale: string,
  fallback = "Recipe",
): string {
  const legacyName = recipe.label?.trim() || recipe.name?.trim();
  const originalName = recipe.original_name?.trim();

  if (recipe.name_source === "USER") {
    return originalName || legacyName || fallback;
  }

  const language = locale.toLowerCase().split("-")[0] ?? locale.toLowerCase();
  const localizedName = recipe.localized_names?.[language]?.trim();
  return localizedName || originalName || legacyName || fallback;
}

export function getRecipeTextForLocale(recipe: RecipeTextFields, locale: string): string {
  const language = locale.toLowerCase().split("-")[0] ?? locale.toLowerCase();
  return recipe.localized_recipe_texts?.[language]?.trim() || recipe.recipe_text;
}

export function parseRecipeSteps(recipeText: string): RecipeStep[] {
  const lines = recipeText
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter(Boolean);
  const methodHeadingIndex = lines.findIndex((line) => METHOD_HEADING.test(line));
  const methodLines = methodHeadingIndex >= 0 ? lines.slice(methodHeadingIndex + 1) : lines;
  const numberedLines = methodLines.filter((line) => NUMBERED_STEP.test(line));
  const candidates = numberedLines.length > 0
    ? numberedLines
    : methodLines.filter((line) => !SECTION_HEADING.test(line) && !BULLET.test(line));

  const occurrences = new Map<string, number>();
  return candidates
    .map((line) => line.replace(NUMBERED_STEP, "").replace(BULLET, "").trim())
    .filter(Boolean)
    .map((instruction) => {
      const fingerprint = stableHash(instruction.toLocaleLowerCase());
      const occurrence = occurrences.get(fingerprint) ?? 0;
      occurrences.set(fingerprint, occurrence + 1);
      return {
        id: occurrence === 0 ? `step-${fingerprint}` : `step-${fingerprint}-${occurrence}`,
        instruction,
      };
    });
}

export function toggleExpandedRecipeStep(
  currentStepId: string | null,
  selectedStepId: string,
): string | null {
  return currentStepId === selectedStepId ? null : selectedStepId;
}

function stableHash(value: string): string {
  let hash = 0x811c9dc5;
  for (let index = 0; index < value.length; index += 1) {
    hash ^= value.charCodeAt(index);
    hash = Math.imul(hash, 0x01000193);
  }
  return (hash >>> 0).toString(36);
}
