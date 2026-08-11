import { Appearance, Platform } from "react-native";
import { reloadAppAsync } from "expo";
import { create } from "zustand";

import { hasBundledThemeResources } from "@/constants/theme";
import { secureStorage } from "@/lib/storage";

export type ThemeMode = "light" | "dark";

const THEME_STORAGE_KEY = "ai_nutrition.theme";

type ThemeState = {
  initialized: boolean;
  mode: ThemeMode;
  initializeTheme: () => Promise<void>;
  setThemeMode: (mode: ThemeMode) => Promise<void>;
};

function isThemeMode(value: string | null): value is ThemeMode {
  return value === "light" || value === "dark";
}

function applyThemeMode(mode: ThemeMode): void {
  Appearance.setColorScheme(mode);
  if (Platform.OS === "web" && typeof document !== "undefined") {
    document.documentElement.style.colorScheme = mode;
  }
}

export const useThemeStore = create<ThemeState>((set) => ({
  initialized: false,
  mode: "light",

  initializeTheme: async () => {
    let mode: ThemeMode = "light";
    const initialColorScheme = Appearance.getColorScheme();

    try {
      const savedMode = await secureStorage.getItem(THEME_STORAGE_KEY);
      if (isThemeMode(savedMode)) {
        mode = savedMode;
      }
    } finally {
      applyThemeMode(mode);
      if (!hasBundledThemeResources && initialColorScheme !== mode) {
        try {
          await reloadAppAsync("Apply persisted nutrition theme");
          return;
        } catch {
          // Continue rendering if the current host does not support JS reload.
        }
      }
      set({ initialized: true, mode });
    }
  },

  setThemeMode: async (mode) => {
    const previousColorScheme = Appearance.getColorScheme();
    await secureStorage.setItem(THEME_STORAGE_KEY, mode);
    applyThemeMode(mode);
    set({ mode });
    if (!hasBundledThemeResources && previousColorScheme !== mode) {
      await reloadAppAsync("Apply nutrition theme");
    }
  },
}));
