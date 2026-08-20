import assert from "node:assert/strict";
import test from "node:test";

import {
  getRecipeDisplayName,
  getRecipeTextForLocale,
  parseRecipeSteps,
  toggleExpandedRecipeStep,
} from "../lib/recipe.ts";

test("recipe content follows locale and safely falls back to original text", () => {
  const recipe = {
    recipe_text: "CÃCH Náº¤U:\n1. Náº¥u chÃ¡o.",
    localized_recipe_texts: { en: "METHOD:\n1. Cook the porridge." },
  };

  assert.equal(getRecipeTextForLocale(recipe, "en-US"), "METHOD:\n1. Cook the porridge.");
  assert.equal(getRecipeTextForLocale(recipe, "vi-VN"), recipe.recipe_text);
});

test("AI recipe name follows the active locale", () => {
  const recipe = {
    label: "Cháo lòng",
    name: "Cháo lòng",
    original_name: "Cháo lòng",
    localized_names: { vi: "Cháo lòng", en: "Pork Offal Porridge" },
    name_source: "AI",
  };

  assert.equal(getRecipeDisplayName(recipe, "vi-VN"), "Cháo lòng");
  assert.equal(getRecipeDisplayName(recipe, "en-US"), "Pork Offal Porridge");
});

test("user recipe name is never translated automatically", () => {
  const recipe = {
    label: "Cháo của mẹ",
    name: "Cháo của mẹ",
    original_name: "Cháo của mẹ",
    localized_names: { en: "Mom's porridge" },
    name_source: "USER",
  };

  assert.equal(getRecipeDisplayName(recipe, "en"), "Cháo của mẹ");
});

test("recipe steps exclude ingredients and keep stable ids after rehydrate", () => {
  const recipeText = [
    "INGREDIENTS:",
    "- 200 g rice",
    "- 1 l broth",
    "METHOD:",
    "1. Rinse the rice.",
    "2. Simmer until tender.",
  ].join("\n");

  const firstRead = parseRecipeSteps(recipeText);
  const rehydratedRead = parseRecipeSteps(`${recipeText}`);

  assert.deepEqual(firstRead.map((step) => step.instruction), [
    "Rinse the rice.",
    "Simmer until tender.",
  ]);
  assert.deepEqual(firstRead.map((step) => step.id), rehydratedRead.map((step) => step.id));
});

test("accordion opens, switches, and closes one stable step at a time", () => {
  assert.equal(toggleExpandedRecipeStep(null, "step-a"), "step-a");
  assert.equal(toggleExpandedRecipeStep("step-a", "step-b"), "step-b");
  assert.equal(toggleExpandedRecipeStep("step-b", "step-b"), null);
});
