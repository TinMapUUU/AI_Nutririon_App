import type { ImagePickerAsset } from "expo-image-picker";
import { Platform } from "react-native";
import { create } from "zustand";

import {
  apiClient,
  createRecipe as createRecipeApi,
  getApiErrorMessage,
  getDailySummary,
  getDatesWithLogs,
  getRecipes,
  isRequestCanceled,
} from "@/lib/api";
import { canReuseDailySummary } from "@/lib/home";
import { getCurrentAppLanguage } from "@/lib/i18n";
import type {
  AIScanResponse,
  BatchScanResponse,
  ConfirmScanPayload,
  ConfirmScanResponse,
  DailySummary,
  DateWithLogStats,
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
  datesWithLogs: DateWithLogStats[];
  dailySummary: DailySummary | null;
  lastFetchTime: number | null;
  lastFetchDate: string | null;
  recipes: Recipe[];
  scanResult: AIScanResponse | null;
  isLoading: boolean;
  isRefreshing: boolean;
  error: string | null;
  setSelectedDate: (date: string) => void;
  shouldRefetchDailySummary: (date?: string) => boolean;
  fetchDailySummary: (date?: string) => Promise<void>;
  fetchDatesWithLogs: (month?: string) => Promise<void>;
  searchFoods: (query: string) => Promise<FoodSearchResult[]>;
  createFood: (payload: FoodCreatePayload) => Promise<FoodResponse>;
  createFoodLog: (payload: FoodLogCreatePayload) => Promise<FoodLogResponse>;
  deleteFoodLog: (logId: string) => Promise<void>;
  scanImage: (asset: ImagePickerAsset) => Promise<AIScanResponse>;
  scanImages: (assets: ImagePickerAsset[]) => Promise<BatchScanResponse>;
  confirmScan: (payload: ConfirmScanPayload) => Promise<ConfirmScanResponse>;
  confirmScans: (payloads: ConfirmScanPayload[]) => Promise<Array<{
    payload: ConfirmScanPayload;
    response?: ConfirmScanResponse;
    error?: string;
  }>>;
  fetchRecipes: (query?: string, locale?: string) => Promise<void>;
  createRecipe: (payload: RecipeCreatePayload) => Promise<Recipe>;
  resetScan: () => void;
  resetUserData: () => void;
  clearError: () => void;
};

let dailySummaryController: AbortController | null = null;
let dailySummaryRequestId = 0;
let datesWithLogsController: AbortController | null = null;
const DAILY_SUMMARY_STALE_MS = 60_000;
let recipesRequestId = 0;

export function formatDateInput(date: Date): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

function getMonthInput(dateValue: string): string {
  return dateValue.slice(0, 7);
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

async function appendScanImage(formData: FormData, asset: ImagePickerAsset, fieldName = "file"): Promise<void> {
  const mimeType = getAssetMimeType(asset);
  const extension = mimeType.split("/")[1] ?? "jpg";
  const fileName = `meal.${extension === "jpeg" ? "jpg" : extension}`;

  if (Platform.OS === "web") {
    const response = await fetch(asset.uri);
    const blob = await response.blob();
    const file = typeof File !== "undefined"
      ? new File([blob], fileName, { type: blob.type || mimeType })
      : blob;

    formData.append(fieldName, file, fileName);
    return;
  }

  formData.append(fieldName, {
    uri: asset.uri,
    name: fileName,
    type: mimeType,
  } as unknown as Blob);
}

export const useFoodStore = create<FoodState>((set, get) => ({
  selectedDate: formatDateInput(new Date()),
  datesWithLogs: [],
  dailySummary: null,
  lastFetchTime: null,
  lastFetchDate: null,
  recipes: [],
  scanResult: null,
  isLoading: false,
  isRefreshing: false,
  error: null,

  setSelectedDate: (date) => set({ selectedDate: date }),

  shouldRefetchDailySummary: (date) => {
    const state = get();
    const logDate = date ?? state.selectedDate;
    return (
      !state.dailySummary ||
      state.lastFetchDate !== logDate ||
      !state.lastFetchTime ||
      Date.now() - state.lastFetchTime > DAILY_SUMMARY_STALE_MS
    );
  },

  fetchDailySummary: async (date) => {
    const logDate = date ?? get().selectedDate;
    const currentState = get();
    const hasCachedSummary = canReuseDailySummary(
      Boolean(currentState.dailySummary),
      currentState.lastFetchDate,
      logDate,
    );
    dailySummaryController?.abort();
    const controller = new AbortController();
    const requestId = dailySummaryRequestId + 1;
    dailySummaryController = controller;
    dailySummaryRequestId = requestId;

    set({
      dailySummary: hasCachedSummary ? currentState.dailySummary : null,
      isLoading: !hasCachedSummary,
      isRefreshing: hasCachedSummary,
      error: null,
    });
    try {
      const data = await getDailySummary(logDate, controller.signal);
      if (controller.signal.aborted || requestId !== dailySummaryRequestId) {
        return;
      }
      set({
        dailySummary: data,
        selectedDate: logDate,
        lastFetchDate: logDate,
        lastFetchTime: Date.now(),
      });
    } catch (error) {
      if (isRequestCanceled(error)) {
        return;
      }
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      if (dailySummaryController === controller) {
        dailySummaryController = null;
        set({ isLoading: false, isRefreshing: false });
      }
    }
  },

  fetchDatesWithLogs: async (month) => {
    const logMonth = month ?? getMonthInput(get().selectedDate);
    datesWithLogsController?.abort();
    const controller = new AbortController();
    datesWithLogsController = controller;

    set({ error: null });
    try {
      const dates = await getDatesWithLogs(logMonth, controller.signal);
      if (controller.signal.aborted || datesWithLogsController !== controller) {
        return;
      }
      set({ datesWithLogs: dates });
    } catch (error) {
      if (isRequestCanceled(error)) {
        return;
      }
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      if (datesWithLogsController === controller) {
        datesWithLogsController = null;
      }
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
      try {
        await get().fetchDatesWithLogs(getMonthInput(payload.logged_at ?? get().selectedDate));
      } catch {
        // Daily summary is the primary mutation result; calendar dots can retry on month focus/change.
      }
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
      try {
        await get().fetchDatesWithLogs();
      } catch {
        // Daily summary is the primary mutation result; calendar dots can retry on month focus/change.
      }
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
      formData.append("locale", getCurrentAppLanguage());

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

  scanImages: async (assets) => {
    set({ isLoading: true, error: null });
    try {
      const formData = new FormData();
      for (const asset of assets) {
        await appendScanImage(formData, asset, "files");
      }
      formData.append("locale", getCurrentAppLanguage());
      const { data } = await apiClient.post<BatchScanResponse>("/ai-scan/batch", formData, {
        headers: Platform.OS === "web" ? undefined : { "Content-Type": "multipart/form-data" },
        timeout: 90_000,
      });
      return data;
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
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
      const refreshDate = (payload.logged_at ?? data.logged_at ?? formatDateInput(new Date())).slice(0, 10);
      await get().fetchDailySummary(refreshDate);
      try {
        await get().fetchDatesWithLogs(getMonthInput(refreshDate));
      } catch {
        // Daily summary is the primary mutation result; calendar dots can retry on month focus/change.
      }
      set({ scanResult: null });
      return data;
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  confirmScans: async (payloads) => {
    set({ isLoading: true, error: null });
    try {
      const outcomes = await Promise.all(payloads.map(async (payload) => {
        try {
          const { data } = await apiClient.post<ConfirmScanResponse>("/ai-scan/confirm", {
            create_log: true,
            ...payload,
          });
          return { payload, response: data };
        } catch (error) {
          return { payload, error: getApiErrorMessage(error) };
        }
      }));
      const successful = outcomes.filter((outcome) => outcome.response);
      if (successful.length) {
        const firstSuccess = successful[0]!;
        const refreshDate = (firstSuccess.payload.logged_at ?? firstSuccess.response?.logged_at ?? formatDateInput(new Date())).slice(0, 10);
        await get().fetchDailySummary(refreshDate);
        try {
          await get().fetchDatesWithLogs(getMonthInput(refreshDate));
        } catch {
          // Daily summary confirms the durable diary write; calendar dots can retry later.
        }
      }
      return outcomes;
    } finally {
      set({ isLoading: false });
    }
  },

  fetchRecipes: async (query, locale) => {
    const requestId = recipesRequestId + 1;
    recipesRequestId = requestId;
    set({ isLoading: true, error: null });
    try {
      const recipes = await getRecipes(query, locale);
      if (requestId === recipesRequestId) {
        set({ recipes });
      }
    } catch (error) {
      if (requestId === recipesRequestId) {
        set({ error: getApiErrorMessage(error) });
      }
      throw error;
    } finally {
      if (requestId === recipesRequestId) {
        set({ isLoading: false });
      }
    }
  },

  createRecipe: async (payload) => {
    set({ isLoading: true, error: null });
    try {
      const recipe = await createRecipeApi(payload);
      set({ recipes: [recipe, ...get().recipes] });
      return recipe;
    } catch (error) {
      set({ error: getApiErrorMessage(error) });
      throw error;
    } finally {
      set({ isLoading: false });
    }
  },

  resetScan: () => set({ scanResult: null }),
  resetUserData: () => {
    dailySummaryController?.abort();
    datesWithLogsController?.abort();
    dailySummaryController = null;
    datesWithLogsController = null;
    dailySummaryRequestId += 1;
    recipesRequestId += 1;
    set({
      selectedDate: formatDateInput(new Date()),
      datesWithLogs: [],
      dailySummary: null,
      lastFetchTime: null,
      lastFetchDate: null,
      recipes: [],
      scanResult: null,
      isLoading: false,
      isRefreshing: false,
      error: null,
    });
  },
  clearError: () => set({ error: null }),
}));
