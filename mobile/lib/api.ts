import axios from "axios";

import { supabase } from "@/lib/supabase";
import type { UserProfile } from "@/types/api";

export const apiClient = axios.create({
  baseURL: process.env.EXPO_PUBLIC_API_URL ?? "http://localhost:8000/api/v1",
  timeout: 30000,
});

apiClient.interceptors.request.use(async (config) => {
  const { data } = await supabase.auth.getSession();
  const token = data.session?.access_token;

  config.headers = config.headers ?? {};
  const headers = config.headers as Record<string, string>;
  headers.Accept = "application/json";

  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }

  return config;
});

const DEFAULT_API_ERROR_MESSAGE = "Đã xảy ra lỗi, vui lòng thử lại";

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

export function getApiErrorMessage(error: unknown): string {
  if (axios.isAxiosError(error)) {
    return (
      normalizeErrorMessage(error.response?.data) ??
      normalizeErrorMessage(error.message) ??
      DEFAULT_API_ERROR_MESSAGE
    );
  }

  if (error instanceof Error) {
    return error.message || DEFAULT_API_ERROR_MESSAGE;
  }

  return normalizeErrorMessage(error) ?? DEFAULT_API_ERROR_MESSAGE;
}

export async function getProfile(): Promise<UserProfile> {
  const { data } = await apiClient.get<UserProfile>("/profiles/me");
  return data;
}
