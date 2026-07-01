import * as SecureStore from "expo-secure-store";
import { Platform } from "react-native";

const webStorage = {
  getItem: async (key: string) => {
    if (typeof localStorage === "undefined") {
      return null;
    }
    return localStorage.getItem(key);
  },
  setItem: async (key: string, value: string) => {
    if (typeof localStorage !== "undefined") {
      localStorage.setItem(key, value);
    }
  },
  removeItem: async (key: string) => {
    if (typeof localStorage !== "undefined") {
      localStorage.removeItem(key);
    }
  },
};

const nativeStorage = {
  getItem: (key: string) => SecureStore.getItemAsync(key),
  setItem: (key: string, value: string) => SecureStore.setItemAsync(key, value),
  removeItem: (key: string) => SecureStore.deleteItemAsync(key),
};

export const secureStorage = Platform.OS === "web" ? webStorage : nativeStorage;
