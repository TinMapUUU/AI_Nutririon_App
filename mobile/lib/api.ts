import axios, { AxiosError } from "axios";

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

export function getApiErrorMessage(error: unknown): string {
  if (axios.isAxiosError(error)) {
    const axiosError = error as AxiosError<{ detail?: string; message?: string }>;
    return (
      axiosError.response?.data?.detail ??
      axiosError.response?.data?.message ??
      axiosError.message
    );
  }

  if (error instanceof Error) {
    return error.message;
  }

  return "Unexpected error";
}

export async function getProfile(): Promise<UserProfile> {
  const { data } = await apiClient.get<UserProfile>("/profiles/me");
  return data;
}
