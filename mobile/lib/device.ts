import { Platform } from "react-native";

import { secureStorage } from "@/lib/storage";

const DEVICE_ID_KEY = "nutrition.device.id.v1";
let cachedDeviceId: string | null = null;

function createDeviceId(): string {
  const random = Array.from({ length: 4 }, () => Math.random().toString(36).slice(2)).join("");
  return `${Date.now().toString(36)}-${random}`;
}

export async function getDeviceIdentity(): Promise<{ id: string; label: string }> {
  if (!cachedDeviceId) {
    cachedDeviceId = await secureStorage.getItem(DEVICE_ID_KEY);
    if (!cachedDeviceId) {
      cachedDeviceId = createDeviceId();
      await secureStorage.setItem(DEVICE_ID_KEY, cachedDeviceId);
    }
  }
  return {
    id: cachedDeviceId,
    label: Platform.OS === "ios" ? "iOS device" : Platform.OS === "android" ? "Android device" : "Web browser",
  };
}
