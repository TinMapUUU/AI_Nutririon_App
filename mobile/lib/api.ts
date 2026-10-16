import axios from "axios";
import Constants from "expo-constants";
import type { ImagePickerAsset } from "expo-image-picker";
import { Platform } from "react-native";

import { getHostname, isLoopbackHost, resolveApiBaseUrl } from "@/lib/api-url";
import { getCurrentAppLanguage } from "@/lib/i18n";
import { getDeviceIdentity } from "@/lib/device";
import { getFreshSupabaseSession } from "@/lib/supabase";
import type {
  DailySummary,
  DailyMicronutrients,
  CoachInsight,
  WeeklyNutritionReport,
  MicronutrientPanel,
  PersonalizedMealSuggestions,
  RecommendationResult,
  CoachChatResponse,
  CoachSessionContext,
  DeadlineValidationPayload,
  DeadlineValidationResult,
  DateWithLogStats,
  DatesWithLogsResponse,
  EntitlementResponse,
  GeneratedRecipe,
  IdentifyDishResponse,
  LanguageOption,
  OnboardingPayload,
  FoodLogResponse,
  LogFromRecipePayload,
  Recipe,
  RecipeCreatePayload,
  RecipeLocalizedContentResponse,
  RecipeNutritionReference,
  RecipeOptimizePayload,
  RecipeOptimizeResponse,
  Subscription,
  UserProfile,
  UserProfileUpdatePayload,
  UserResponse,
  UsageSummaryResponse,
  WeightGoalPayload,
  WeightGoalRecommendation,
  WeightGoalResponse,
} from "@/types/api";

type ExpoConstantsWithDevHosts = {
  expoConfig?: { hostUri?: string } | null;
  expoGoConfig?: { debuggerHost?: string } | null;
  manifest?: { debuggerHost?: string; hostUri?: string } | null;
  manifest2?: { extra?: { expoClient?: { hostUri?: string } } } | null;
};

function getExpoDevHost(): string | null {
  if (Platform.OS === "web" || !__DEV__) {
    return null;
  }

  const constants = Constants as unknown as ExpoConstantsWithDevHosts;
  const hostCandidates = [
    constants.expoConfig?.hostUri,
    constants.expoGoConfig?.debuggerHost,
    constants.manifest?.debuggerHost,
    constants.manifest?.hostUri,
    constants.manifest2?.extra?.expoClient?.hostUri,
  ];

  for (const candidate of hostCandidates) {
    const host = getHostname(candidate);
    if (host && !isLoopbackHost(host)) {
      return host;
    }
  }

  return null;
}

export const API_BASE_URL = resolveApiBaseUrl({
  platform: Platform.OS,
  isDev: __DEV__,
  publicUrl: process.env.EXPO_PUBLIC_API_URL_PUBLIC,
  webUrl: process.env.EXPO_PUBLIC_API_URL,
  nativeUrl: process.env.EXPO_PUBLIC_API_URL_NATIVE,
  expoHost: getExpoDevHost(),
});

if (__DEV__) {
  console.log(`[api] baseURL: ${API_BASE_URL}`);
}

export const apiClient = axios.create({
  baseURL: API_BASE_URL,
  timeout: 30000,
});

apiClient.interceptors.request.use(async (config) => {
  const [session, device] = await Promise.all([getFreshSupabaseSession(), getDeviceIdentity()]);
  const token = session?.access_token;

  config.headers = config.headers ?? {};
  const headers = config.headers as Record<string, string>;
  headers.Accept = "application/json";
  headers["Accept-Language"] = getCurrentAppLanguage();
  headers["X-Device-ID"] = device.id;
  headers["X-Device-Label"] = device.label;

  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }

  return config;
});

const DEFAULT_API_ERROR_MESSAGE = "Đã xảy ra lỗi, vui lòng thử lại";
const NETWORK_ERROR_MESSAGE =
  "Không thể kết nối đến máy chủ. Hãy kiểm tra backend đang chạy và cấu hình địa chỉ API.";

function normalizeErrorMessage(value: unknown): string | null {
  if (!value) {
    return null;
  }

  if (typeof value === "string") {
    return value || null;
  }

  if (typeof value === "number" || typeof value === "boolean") {
    return String(value);
  }

  if (Array.isArray(value)) {
    for (const item of value) {
      const message = normalizeErrorMessage(item);
      if (message) {
        return message;
      }
    }
    return null;
  }

  if (typeof value === "object") {
    const record = value as Record<string, unknown>;
    const response = record.response as { data?: unknown } | undefined;

    return (
      normalizeErrorMessage(response?.data) ??
      normalizeErrorMessage(record.detail) ??
      normalizeErrorMessage(record.message) ??
      normalizeErrorMessage(record.msg) ??
      normalizeErrorMessage(record.error)
    );
  }

  return null;
}

function findAxiosError(error: unknown): unknown {
  let current = error;
  const seen = new Set<unknown>();
  for (let depth = 0; depth < 4 && current && !seen.has(current); depth += 1) {
    if (axios.isAxiosError(current)) return current;
    seen.add(current);
    current = typeof current === "object" ? (current as { cause?: unknown }).cause : null;
  }
  return error;
}

export function getApiErrorMessage(error: unknown): string {
  const apiError = findAxiosError(error);
  if (axios.isAxiosError(apiError)) {
    if (!apiError.response && (apiError.code === "ERR_NETWORK" || /network request failed|failed to fetch/i.test(apiError.message))) {
      return __DEV__ ? `${NETWORK_ERROR_MESSAGE} (${API_BASE_URL})` : NETWORK_ERROR_MESSAGE;
    }
    return (
      normalizeErrorMessage(apiError.response?.data) ??
      normalizeErrorMessage(apiError.message) ??
      DEFAULT_API_ERROR_MESSAGE
    );
  }

  if (error instanceof Error) {
    if (/network request failed|failed to fetch/i.test(error.message)) {
      return __DEV__ ? `${NETWORK_ERROR_MESSAGE} (${API_BASE_URL})` : NETWORK_ERROR_MESSAGE;
    }
    return error.message || DEFAULT_API_ERROR_MESSAGE;
  }

  return normalizeErrorMessage(error) ?? DEFAULT_API_ERROR_MESSAGE;
}

export function getApiStatusCode(error: unknown): number | null {
  const apiError = findAxiosError(error);
  return axios.isAxiosError(apiError) ? apiError.response?.status ?? null : null;
}

export type ApiFailureKind = "network_error" | "timeout" | "quota_exceeded" | "server_error" | "backend_error";

export function getApiFailureKind(error: unknown): ApiFailureKind {
  const apiError = findAxiosError(error);
  if (!axios.isAxiosError(apiError)) return "backend_error";
  if (apiError.code === "ECONNABORTED" || apiError.code === "ETIMEDOUT") return "timeout";
  if (!apiError.response) return "network_error";
  if (apiError.response.status === 429) return "quota_exceeded";
  if (apiError.response.status >= 500) return "server_error";
  return "backend_error";
}

export function getApiErrorCode(error: unknown): string | null {
  const apiError = findAxiosError(error);
  if (!axios.isAxiosError(apiError)) return null;
  const data = apiError.response?.data as { detail?: { error?: unknown } } | undefined;
  return typeof data?.detail?.error === "string" ? data.detail.error : null;
}

export function isRequestCanceled(error: unknown): boolean {
  return axios.isCancel(error) || (axios.isAxiosError(error) && error.code === "ERR_CANCELED");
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

async function appendImageFile(formData: FormData, asset: ImagePickerAsset): Promise<void> {
  const mimeType = getAssetMimeType(asset);
  const extension = mimeType.split("/")[1] ?? "jpg";
  const fileName = `recipe.${extension === "jpeg" ? "jpg" : extension}`;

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

export async function getProfile(): Promise<UserProfile> {
  const { data } = await apiClient.get<UserProfile>("/profiles/me");
  return data;
}

export async function updateProfile(payload: UserProfileUpdatePayload): Promise<UserProfile> {
  const { data } = await apiClient.put<UserProfile>("/profiles/me", payload);
  return data;
}

export async function getLanguages(): Promise<LanguageOption[]> {
  const { data } = await apiClient.get<LanguageOption[]>("/languages");
  return data;
}

export async function getLanguageTranslations(locale: string): Promise<Record<string, unknown>> {
  const { data } = await apiClient.get<Record<string, unknown>>(`/languages/${locale}/translations`);
  return data;
}

export async function submitOnboarding(payload: OnboardingPayload): Promise<UserResponse> {
  const { data } = await apiClient.post<UserResponse>("/auth/onboarding", payload);
  return data;
}

export async function deleteAccount(): Promise<void> {
  await apiClient.delete("/account");
}

export async function updateWeightGoal(payload: WeightGoalPayload): Promise<WeightGoalResponse> {
  const { data } = await apiClient.put<WeightGoalResponse>("/profile/weight-goal", payload);
  return data;
}

export async function validateDeadline(payload: DeadlineValidationPayload): Promise<DeadlineValidationResult> {
  const { data } = await apiClient.post<DeadlineValidationResult>("/profile/validate-deadline", payload);
  return data;
}

export async function getWeightGoalHistory(): Promise<WeightGoalResponse[]> {
  const { data } = await apiClient.get<WeightGoalResponse[]>("/profile/weight-goal/history");
  return data;
}

export async function getActiveWeightGoal(): Promise<WeightGoalResponse> {
  const { data } = await apiClient.get<WeightGoalResponse>("/profile/weight-goal/active");
  return data;
}

export async function getSubscription(): Promise<Subscription> {
  const { data } = await apiClient.get<Subscription>("/subscriptions/me");
  return data;
}

export async function getEntitlement(): Promise<EntitlementResponse> {
  const { data } = await apiClient.get<EntitlementResponse>("/payments/entitlement");
  return data;
}

export async function syncRevenueCatEntitlement(revenueCatAppUserId: string): Promise<EntitlementResponse> {
  const { data } = await apiClient.post<EntitlementResponse>("/payments/sync", {
    revenueCatAppUserId,
  });
  return data;
}

export async function getDailySummary(date: string, signal?: AbortSignal): Promise<DailySummary> {
  const { data } = await apiClient.get<DailySummary>("/food-logs/daily", {
    params: { date },
    signal,
  });
  return data;
}

export async function getDatesWithLogs(month: string, signal?: AbortSignal): Promise<DateWithLogStats[]> {
  const { data } = await apiClient.get<DatesWithLogsResponse>("/food-logs/dates-with-logs", {
    params: { month },
    signal,
  });
  return data.dates;
}

export async function getRecipes(search?: string, locale?: string): Promise<Recipe[]> {
  const { data } = await apiClient.get<Recipe[]>("/recipes", {
    headers: locale ? { "Accept-Language": locale } : undefined,
    params: search?.trim() ? { q: search.trim() } : undefined,
  });
  return data;
}

export async function getRecipe(id: string): Promise<Recipe> {
  const { data } = await apiClient.get<Recipe>(`/recipes/${id}`);
  return data;
}

export async function createRecipe(payload: RecipeCreatePayload): Promise<Recipe> {
  const { data } = await apiClient.post<Recipe>("/recipes", payload);
  return data;
}

export async function updateRecipe(id: string, payload: RecipeCreatePayload): Promise<Recipe> {
  const { data } = await apiClient.put<Recipe>(`/recipes/${id}`, payload);
  return data;
}

export async function generateRecipeFromUrl(url: string): Promise<GeneratedRecipe> {
  const { data } = await apiClient.post<GeneratedRecipe>("/recipes/generate-from-url", {
    url,
    locale: getCurrentAppLanguage(),
  });
  return data;
}

export async function getUsageSummary(): Promise<UsageSummaryResponse> {
  const { data } = await apiClient.get<UsageSummaryResponse>("/usage/summary");
  return data;
}

export async function generateRecipeFromImage(asset: ImagePickerAsset): Promise<GeneratedRecipe> {
  const formData = new FormData();
  await appendImageFile(formData, asset);
  formData.append("locale", getCurrentAppLanguage());
  const { data } = await apiClient.post<GeneratedRecipe>("/recipes/generate-from-image", formData, {
    headers: Platform.OS === "web" ? undefined : { "Content-Type": "multipart/form-data" },
  });
  return data;
}

export async function identifyDishFromImage(asset: ImagePickerAsset): Promise<IdentifyDishResponse> {
  const formData = new FormData();
  await appendImageFile(formData, asset);
  formData.append("locale", getCurrentAppLanguage());
  const { data } = await apiClient.post<IdentifyDishResponse>("/recipes/identify-dish", formData, {
    headers: Platform.OS === "web" ? undefined : { "Content-Type": "multipart/form-data" },
  });
  return data;
}

export async function generateRecipeFromName(
  dishName: string,
  cuisine?: string | null,
  nutritionReference?: RecipeNutritionReference | null,
  localizedNames?: { vi?: string | null; en?: string | null },
): Promise<GeneratedRecipe> {
  const { data } = await apiClient.post<GeneratedRecipe>("/recipes/generate-from-name", {
    dish_name: dishName,
    dish_name_vi: localizedNames?.vi || undefined,
    dish_name_en: localizedNames?.en || undefined,
    cuisine: cuisine || undefined,
    nutrition_reference: nutritionReference || undefined,
    locale: getCurrentAppLanguage(),
  });
  return data;
}

export async function optimizeRecipe(payload: RecipeOptimizePayload): Promise<RecipeOptimizeResponse> {
  const { data } = await apiClient.post<RecipeOptimizeResponse>("/recipes/optimize", {
    ...payload,
    locale: getCurrentAppLanguage(),
  });
  return data;
}

export async function pinRecipe(id: string, pinned: boolean): Promise<Recipe> {
  const { data } = await apiClient.patch<Recipe>(`/recipes/${id}/pin`, { pinned });
  return data;
}

export async function deleteRecipe(id: string): Promise<void> {
  await apiClient.delete(`/recipes/${id}`);
}

export async function logFromRecipe(payload: LogFromRecipePayload): Promise<FoodLogResponse> {
  const { data } = await apiClient.post<FoodLogResponse>("/food-logs/from-recipe", payload);
  return data;
}

export async function localizeRecipeContent(
  id: string,
  locale: "vi" | "en",
): Promise<RecipeLocalizedContentResponse> {
  const { data } = await apiClient.post<RecipeLocalizedContentResponse>(`/recipes/${id}/localize`, {
    locale,
  });
  return data;
}

export async function getDailyMicronutrients(date: string, signal?: AbortSignal): Promise<DailyMicronutrients> {
  const { data } = await apiClient.get<DailyMicronutrients>("/nutrition/daily/micronutrients", {
    params: { date },
    signal,
  });
  return data;
}

export async function getCoachInsight(date: string): Promise<CoachInsight> {
  const { data } = await apiClient.get<CoachInsight>("/nutrition/coach", { params: { date } });
  return data;
}

export async function getWeeklyNutritionReport(weekStart?: string): Promise<WeeklyNutritionReport> {
  const { data } = await apiClient.get<WeeklyNutritionReport>("/nutrition/weekly-report", {
    params: weekStart ? { week_start: weekStart } : undefined,
  });
  return data;
}

export async function getRecipeMicronutrients(recipeId: string): Promise<MicronutrientPanel> {
  const { data } = await apiClient.get<MicronutrientPanel>(`/nutrition/recipes/${recipeId}/micronutrients`);
  return data;
}

export async function getPersonalizedMealSuggestions(date: string): Promise<PersonalizedMealSuggestions> {
  const { data } = await apiClient.get<PersonalizedMealSuggestions>("/nutrition/meal-suggestions", { params: { date } });
  return data;
}

export async function getNextMealRecommendations(date: string): Promise<RecommendationResult> {
  const { data } = await apiClient.get<RecommendationResult>("/nutrition/recommendations/next-meal", { params: { date } });
  return data;
}

export async function askNutritionCoach(message: string, date: string, session: CoachSessionContext, requestId: string): Promise<CoachChatResponse> {
  const { data } = await apiClient.post<CoachChatResponse>("/nutrition/coach/chat", { message, date, session, requestId });
  return data;
}

export async function getWeightGoalRecommendation(
  payload: WeightGoalPayload,
): Promise<WeightGoalRecommendation> {
  const { data } = await apiClient.post<WeightGoalRecommendation>(
    "/profile/weight-goal/recommendation",
    payload,
  );
  return data;
}

export type AppVersionCheckResponse = {
  min_version: string;
  latest_version: string;
  update_url_android: string;
  enabled: boolean;
};

export async function checkAppVersionApi(): Promise<AppVersionCheckResponse> {
  const { data } = await apiClient.get<AppVersionCheckResponse>("/app/version-check");
  return data;
}
