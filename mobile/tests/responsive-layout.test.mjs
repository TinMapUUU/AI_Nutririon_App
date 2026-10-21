import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const mobileRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");

function read(relativePath) {
  return fs.readFileSync(path.join(mobileRoot, relativePath), "utf8");
}

test("headerless navigation groups own their safe-area boundaries", () => {
  const authLayout = read("app/(auth)/_layout.tsx");
  const tabsLayout = read("app/(tabs)/_layout.tsx");

  assert.match(authLayout, /SafeAreaView edges=\{\["top", "bottom"\]\}/);
  assert.match(tabsLayout, /SafeAreaView edges=\{\["top"\]\}/);
});

test("dashboard can wrap its greeting and contract on narrow screens", () => {
  const dashboard = read("app/(tabs)/index.tsx");

  assert.doesNotMatch(dashboard, /style=\{styles\.greeting\} numberOfLines=\{1\}/);
  assert.match(dashboard, /width < 380 \|\| fontScale > 1\.2/);
  assert.match(dashboard, /dayItem: \{ alignItems: "center", flex: 1, gap: 6, minWidth: 0 \}/);
});

test("semantic typography and bounded tight-control scaling remain enabled", () => {
  const theme = read("constants/theme.ts");
  const button = read("components/ui/Button.tsx");
  const mobileSources = [
    theme,
    button,
    read("app/(tabs)/index.tsx"),
    read("app/paywall.tsx"),
  ].join("\n");

  for (const role of ["display", "title", "heading", "body", "bodySmall", "caption", "label", "legal"]) {
    assert.match(theme, new RegExp(`\\b${role}:`));
  }
  assert.match(button, /maxFontSizeMultiplier=\{1\.4\}/);
  assert.doesNotMatch(mobileSources, /allowFontScaling=\{false\}/);
});

test("paywall actions and legal copy stay inside the vertical scroll content", () => {
  const paywall = read("app/paywall.tsx");
  const scrollStart = paywall.indexOf("<ScrollView");
  const footerStart = paywall.indexOf("<View style={styles.footer}>", scrollStart);
  const scrollEnd = paywall.indexOf("</ScrollView>", footerStart);

  assert.ok(scrollStart >= 0 && footerStart > scrollStart && scrollEnd > footerStart);
  assert.match(paywall, /fontSize: typography\.legal/);
  assert.match(paywall, /productCardCompact/);
});

test("tabs footer navigation dynamically clears Android navigation bar and system insets", () => {
  const rootLayout = read("app/_layout.tsx");
  const tabsLayout = read("app/(tabs)/_layout.tsx");
  const homeScreen = read("app/(tabs)/index.tsx");
  const diaryScreen = read("app/(tabs)/diary.tsx");
  const recipeLibrary = read("components/recipe/RecipeLibrary.tsx");

  // Root layout hydrates initialWindowMetrics for zero-flash edge-to-edge
  assert.match(rootLayout, /initialMetrics=\{initialWindowMetrics\}/);

  // Tabs layout calculates dynamic height and bottom padding from safe insets
  assert.match(tabsLayout, /useSafeAreaInsets\(\)/);
  assert.match(tabsLayout, /const bottomInset = Math\.max\(insets\.bottom, 0\)/);
  assert.match(tabsLayout, /const tabPaddingBottom = bottomInset > 0 \? bottomInset \+ 6 : 8/);
  assert.match(tabsLayout, /const tabHeight = 68 \+ tabPaddingBottom/);
  assert.match(tabsLayout, /height: tabHeight/);
  assert.match(tabsLayout, /minHeight: tabHeight/);
  assert.match(tabsLayout, /paddingBottom: tabPaddingBottom/);

  // Home dashboard FAB and scroll content clear the dynamic footer
  assert.match(homeScreen, /paddingBottom: 116 \+ insets\.bottom/);
  assert.match(homeScreen, /bottom: 92 \+ insets\.bottom/);

  // Diary, Recipes, and Profile list content clear dynamic footer
  const recipesScreen = read("app/(tabs)/recipes.tsx");
  const profileScreen = read("app/(tabs)/profile.tsx");
  const scanScreen = read("app/(tabs)/scan.tsx");

  assert.match(diaryScreen, /paddingBottom: 112 \+ insets\.bottom/);
  assert.match(recipeLibrary, /112 \+ insets\.bottom/);
  assert.match(recipesScreen, /paddingBottom: 128 \+ insets\.bottom/);
  assert.match(profileScreen, /paddingBottom: 112 \+ insets\.bottom/);

  // Scan tab does not double-pad insets.bottom above the tab bar
  assert.match(scanScreen, /styles\.stickyAction, \{ paddingBottom: spacing\.md \}/);
});

test("all app screens and modals clear Android system insets and avoid bottom bar overlap (CHƯA XÁC MINH TRÊN MÁY THẬT)", () => {
  const recipeLibrary = read("components/recipe/RecipeLibrary.tsx");
  const coachScreen = read("app/nutrition-insights.tsx");
  const changePassword = read("app/change-password.tsx");
  const preferences = read("app/preferences.tsx");
  const settings = read("app/settings.tsx");
  const collectionSheet = read("components/recipe/RecipeCollectionSheet.tsx");
  const recipesScreen = read("app/(tabs)/recipes.tsx");
  const heatmap = read("components/profile/NutritionHeatmap.tsx");

  // RecipeLibrary FAB floats safely above the tab bar and system insets
  assert.match(recipeLibrary, /styles\.fab,\s*\{\s*bottom:\s*92\s*\+\s*insets\.bottom\s*\}/);

  // Coach screen uses KeyboardAwareScrollView with bottomOffset so keyboard does not cover input
  assert.match(coachScreen, /import\s+\{\s*KeyboardAwareScrollView\s*\}\s+from\s+["']react-native-keyboard-controller["']/);
  assert.match(coachScreen, /<KeyboardAwareScrollView/);
  assert.match(coachScreen, /bottomOffset=\{spacing\.xl\s*\+\s*insets\.bottom\}/);
  assert.match(coachScreen, /paddingBottom:\s*Math\.max\(insets\.bottom,\s*spacing\.xl\)\s*\+\s*spacing\.xl/);

  // Root stack screens clear insets.bottom with breathing room
  assert.match(changePassword, /paddingBottom:\s*Math\.max\(insets\.bottom,\s*spacing\.xl\)\s*\+\s*spacing\.xl/);
  assert.match(preferences, /paddingBottom:\s*Math\.max\(insets\.bottom,\s*spacing\.xl\)\s*\+\s*spacing\.xl/);
  assert.match(settings, /paddingBottom:\s*Math\.max\(insets\.bottom,\s*spacing\.xl\)\s*\+\s*spacing\.xl/);

  // Modal sheets clear insets.bottom with breathing room
  assert.match(collectionSheet, /paddingBottom:\s*Math\.max\(insets\.bottom,\s*spacing\.lg\)\s*\+\s*spacing\.md/);
  const recipeModalMatches = [...recipesScreen.matchAll(/paddingBottom:\s*Math\.max\(insets\.bottom,\s*spacing\.\w+\)(\s*\+\s*spacing\.\w+)?/g)];
  assert.equal(recipeModalMatches.length, 4, "recipes.tsx must have 4 modal insets paddingBottom rules");
  for (const match of recipeModalMatches) {
    assert.ok(match[1], `Every modal in recipes.tsx must add extra spacing clearance: ${match[0]}`);
  }
  assert.match(heatmap, /paddingBottom:\s*Math\.max\(insets\.bottom,\s*spacing\.xl\)\s*\+\s*spacing\.lg/);
});

