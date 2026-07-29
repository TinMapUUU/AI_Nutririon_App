import { create } from "zustand";

import { getApiErrorMessage, getUsageSummary } from "@/lib/api";
import type { UsageSummaryResponse } from "@/types/api";

type RefreshUsageOptions = {
  silent?: boolean;
};

type UsageState = {
  error: string | null;
  isLoading: boolean;
  summary: UsageSummaryResponse | null;
  refreshUsage: (options?: RefreshUsageOptions) => Promise<UsageSummaryResponse | null>;
  resetUsage: () => void;
};

let refreshRequestId = 0;

export const useUsageStore = create<UsageState>((set) => ({
  error: null,
  isLoading: false,
  summary: null,

  refreshUsage: async (options = {}) => {
    const requestId = refreshRequestId + 1;
    refreshRequestId = requestId;
    set((state) => ({
      error: options.silent ? state.error : null,
      isLoading: options.silent ? state.isLoading : true,
    }));

    try {
      const summary = await getUsageSummary();
      if (requestId === refreshRequestId) {
        set({ error: null, isLoading: false, summary });
      }
      return summary;
    } catch (error) {
      if (requestId === refreshRequestId) {
        set({
          error: getApiErrorMessage(error),
          isLoading: false,
        });
      }
      return null;
    }
  },

  resetUsage: () => {
    refreshRequestId += 1;
    set({ error: null, isLoading: false, summary: null });
  },
}));
