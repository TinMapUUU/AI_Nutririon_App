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
