import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

test("AuthScreenWrapper component adheres to keyboard hardening contract", async () => {
  const wrapperSource = await readFile(
    new URL("../components/auth/AuthScreenWrapper.tsx", import.meta.url),
    "utf8",
  );

  assert.match(wrapperSource, /AUTH_KEYBOARD_MODE/);
  assert.match(wrapperSource, /KeyboardAwareScrollView/);
  assert.match(wrapperSource, /useSafeAreaInsets/);
  assert.match(wrapperSource, /keyboardShouldPersistTaps="handled"/);
  assert.match(wrapperSource, /showsVerticalScrollIndicator=\{false\}/);
  assert.match(wrapperSource, /insets\.bottom \+ spacing\.xl/);
  assert.match(wrapperSource, /behavior=\{Platform\.OS === "ios" \? "padding" : "height"\}/);
  assert.doesNotMatch(wrapperSource, /justifyContent:\s*["']center["']/);
  assert.doesNotMatch(wrapperSource, /paddingBottom:\s*(140|160)/);
});

test("all 5 auth screens use AuthScreenWrapper instead of raw ScrollView/KeyboardAvoidingView", async () => {
  const screens = [
    "../app/(auth)/login.tsx",
    "../app/(auth)/register.tsx",
    "../app/(auth)/forgot-password.tsx",
    "../app/(auth)/reset-password.tsx",
    "../app/(auth)/verify-email.tsx",
  ];

  for (const screenPath of screens) {
    const content = await readFile(new URL(screenPath, import.meta.url), "utf8");
    assert.match(content, /AuthScreenWrapper/, `Missing AuthScreenWrapper in ${screenPath}`);
    assert.doesNotMatch(
      content,
      /<KeyboardAvoidingView/,
      `Still has raw KeyboardAvoidingView in ${screenPath}`,
    );
    assert.doesNotMatch(
      content,
      /paddingBottom:\s*(140|160)/,
      `Still has hardcoded paddingBottom in ${screenPath}`,
    );
  }
});

test("root _layout wraps application with KeyboardProvider", async () => {
  const rootSource = await readFile(new URL("../app/_layout.tsx", import.meta.url), "utf8");
  assert.match(rootSource, /import\s+\{\s*KeyboardProvider\s*\}\s+from\s+["']react-native-keyboard-controller["']/);
  assert.match(rootSource, /<KeyboardProvider/);
});
