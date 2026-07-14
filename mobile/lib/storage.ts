import * as SecureStore from "expo-secure-store";
import { Platform } from "react-native";

const SECURE_STORE_CHUNK_SIZE = 1800;
const INVALID_SECURE_STORE_KEY_CHARS = /[^A-Za-z0-9._-]/g;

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

function getChunkManifestKey(key: string): string {
  return `${key.replace(INVALID_SECURE_STORE_KEY_CHARS, "_")}.chunks`;
}

function getChunkKey(key: string, index: number): string {
  return `${key.replace(INVALID_SECURE_STORE_KEY_CHARS, "_")}.chunk.${index}`;
}

async function getStoredChunkCount(key: string): Promise<number> {
  const value = await SecureStore.getItemAsync(getChunkManifestKey(key));
  const count = value ? Number(value) : 0;
  return Number.isInteger(count) && count > 0 ? count : 0;
}

async function removeStoredChunks(key: string, count: number): Promise<void> {
  await Promise.all(
    Array.from({ length: count }, (_, index) => SecureStore.deleteItemAsync(getChunkKey(key, index))),
  );
}

function splitValueIntoChunks(value: string): string[] {
  const chunks: string[] = [];
  for (let index = 0; index < value.length; index += SECURE_STORE_CHUNK_SIZE) {
    chunks.push(value.slice(index, index + SECURE_STORE_CHUNK_SIZE));
  }
  return chunks;
}

const nativeStorage = {
  getItem: async (key: string) => {
    const count = await getStoredChunkCount(key);
    if (count > 0) {
      const chunks = await Promise.all(
        Array.from({ length: count }, (_, index) => SecureStore.getItemAsync(getChunkKey(key, index))),
      );

      if (chunks.every((chunk): chunk is string => typeof chunk === "string")) {
        return chunks.join("");
      }

      await nativeStorage.removeItem(key);
      return null;
    }

    return SecureStore.getItemAsync(key);
  },
  setItem: async (key: string, value: string) => {
    const previousCount = await getStoredChunkCount(key);

    if (value.length <= SECURE_STORE_CHUNK_SIZE) {
      if (previousCount > 0) {
        await removeStoredChunks(key, previousCount);
        await SecureStore.deleteItemAsync(getChunkManifestKey(key));
      }
      await SecureStore.setItemAsync(key, value);
      return;
    }

    const chunks = splitValueIntoChunks(value);
    await Promise.all(
      chunks.map((chunk, index) => SecureStore.setItemAsync(getChunkKey(key, index), chunk)),
    );
    await SecureStore.setItemAsync(getChunkManifestKey(key), String(chunks.length));
    await SecureStore.deleteItemAsync(key);

    if (previousCount > chunks.length) {
      await Promise.all(
        Array.from(
          { length: previousCount - chunks.length },
          (_, index) => SecureStore.deleteItemAsync(getChunkKey(key, chunks.length + index)),
        ),
      );
    }
  },
  removeItem: async (key: string) => {
    const count = await getStoredChunkCount(key);
    if (count > 0) {
      await removeStoredChunks(key, count);
      await SecureStore.deleteItemAsync(getChunkManifestKey(key));
    }
    await SecureStore.deleteItemAsync(key);
  },
};

export const secureStorage = Platform.OS === "web" ? webStorage : nativeStorage;
