import type { ImagePickerAsset } from "expo-image-picker";
import { Platform } from "react-native";
import { create } from "zustand";

import { apiClient, getApiErrorMessage } from "@/lib/api";
import type {
  AIScanResponse,
  ConfirmScanPayload,
  ConfirmScanResponse,
  DailySummary,
  FoodCreatePayload,
  FoodResponse,
  FoodLogCreatePayload,
  FoodLogResponse,
  FoodSearchResult,
  Recipe,
  RecipeCreatePayload,
} from "@/types/api";

type FoodState = {
  selectedDate: string;
  dailySummary: DailySummary | null;
  recipes: Recipe[];
  scanResult: AIScanResponse | null;
  isLoading: boolean;
  error: string | null;
  setSelectedDate: (date: string) => void;
  fetchDailySummary: (date?: string) => Promise<void>;
  searchFoods: (query: string) => Promise<FoodSearchResult[]>;
  createFood: (payload: FoodCreatePayload) => Promise<FoodResponse>;
  createFoodLog: (payload: FoodLogCreatePayload) => Promise<FoodLogResponse>;
  deleteFoodLog: (logId: string) => Promise<void>;
  scanImage: (asset: ImagePickerAsset) => Promise<AIScanResponse>;
  confirmScan: (payload: ConfirmScanPayload) => Promise<ConfirmScanResponse>;
  fetchRecipes: (query?: string) => Promise<void>;
  createRecipe: (payload: RecipeCreatePayload) => Promise<Recipe>;
  resetScan: () => void;
  clearError: () => void;
};

export function formatDateInput(date: Date): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

function getAssetMimeType(asset: ImagePickerAsset): string {
  if (asset.mimeType) {
    return asset.mimeType;
  }

  const extension = asset.uri.split(".").pop()?.toLowerCase();
  if (extension === "png") {
    return "image/png";
  }
  if (extension === "webp") {
    return "image/webp";
  }
  if (extension === "heic") {
    return "image/heic";
  }
  return "image/jpeg";
}

async function appendScanImage(formData: FormData, asset: ImagePickerAsset): Promise<void> {
  const mimeType = getAssetMimeType(asset);
  const extension = mimeType.split("/")[1] ?? "jpg";
  const fileName = `meal.${extension === "jpeg" ? "jpg" : extension}`;

  if (Platform.OS === "web") {
    const response = await fetch(asset.uri);
    const blob = await response.blob();
    const file = typeof File !== "undefined"
      ? new File([blob], fileName, { type: blob.type || mimeType })
      : blob;

    formData.append("file", file, fileName);
    return;
  }

  formData.append("file", {
    uri: asset.uri,
    name: fileName,
    type: mimeType,
  } as unknown as Blob);
}

export const useFoodStore = create<FoodState>((set, get) => ({
  selectedDate: formatDateInput(new Date()),
  dailySummary: null,
  recipes: [],
  scanResult: null,
  isLoading: false,
  error: null,

  setSelectedDate: (date) => set({ selectedDate: date }),

  fetchDailySummary: async (date) => {
    const logDate = date ?? get().selectedDate;
    set({ isLoading: true, error: null });
    try {
      const { data } = await apiClient.get<DailySummary>("/food-logs/daily", {
        params: { date: logDate },
      });
      set({ dailySummary: data, selectedDate: logDate });
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  searchFoods: async (query) => {
    if (!query.trim()) {
      return [];
    }

    try {
      const { data } = await apiClient.get<FoodSearchResult[]>("/foods/search", {
        params: { q: query.trim(), limit: 20 },
      });
      return data;
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    }
  },

  createFood: async (payload) => {
    set({ error: null });
    try {
      const { data } = await apiClient.post<FoodResponse>("/foods/", payload);
      return data;
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    }
  },

  createFoodLog: async (payload) => {
    set({ isLoading: true, error: null });
    try {
      const { data } = await apiClient.post<FoodLogResponse>("/food-logs", payload);
      await get().fetchDailySummary();
      return data;
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  deleteFoodLog: async (logId) => {
    set({ isLoading: true, error: null });
    try {
      await apiClient.delete(`/food-logs/${logId}`);
      await get().fetchDailySummary();
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  scanImage: async (asset) => {
    set({ isLoading: true, error: null, scanResult: null });
    try {
      const formData = new FormData();
      await appendScanImage(formData, asset);

      const { data } = await apiClient.post<AIScanResponse>("/ai-scan/", formData, {
        headers: Platform.OS === "web" ? undefined : { "Content-Type": "multipart/form-data" },
      });
      set({ scanResult: data, error: null });
      return data;
    } catch (error) {
      set({ error: getApiErrorMessage(error), scanResult: null });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  confirmScan: async (payload) => {
    set({ isLoading: true, error: null });
    try {
      const { data } = await apiClient.post<ConfirmScanResponse>("/ai-scan/confirm", {
        create_log: true,
        ...payload,
      });
      set({ scanResult: null });
      const refreshDate = (payload.logged_at ?? data.logged_at ?? formatDateInput(new Date())).slice(0, 10);
      await get().fetchDailySummary(refreshDate);
      return data;
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  fetchRecipes: async (query) => {
    set({ isLoading: true, error: null });
    try {
      const { data } = await apiClient.get<Recipe[]>("/recipes/", {
        params: query ? { q: query } : undefined,
      });
      set({ recipes: data });
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  createRecipe: async (payload) => {
    set({ isLoading: true, error: null });
    try {
      const { data } = await apiClient.post<Recipe>("/recipes/", payload);
      set({ recipes: [data, ...get().recipes] });
      return data;
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  resetScan: () => set({ scanResult: null }),
  clearError: () => set({ error: null }),
}));
