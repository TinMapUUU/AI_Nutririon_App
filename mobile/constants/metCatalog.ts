/**
 * MET (Metabolic Equivalent of Task) Catalog
 * Source: Product-defined values based on activity requirements
 *
 * Note: These are simplified mappings for client-side preview calculations.
 * Backend activity_calculator.py is the authoritative source of truth.
 */

export const MET_CATALOG: Record<string, number> = {
  // Walking / Đi bộ
  walking: 3.5,
  "đi bộ": 3.5,

  // Running / Chạy bộ
  running: 8.0,
  "chạy bộ": 8.0,

  // Gym / Tạ
  gym: 4.5,
  strength: 4.5,
  "tạ": 4.5,

  // Cycling / Đạp xe
  cycling: 5.5,
  "đạp xe": 5.5,

  // Swimming / Bơi
  swimming: 6.0,
  "bơi": 6.0,

  // Yoga / Pilates
  yoga: 3.0,
  pilates: 3.0,

  // Sports / Thể thao
  football: 7.0,
  "bóng đá": 7.0,
  soccer: 7.0,

  basketball: 6.5,
  "bóng rổ": 6.5,

  badminton: 5.5,
  "cầu lông": 5.5,

  pickleball: 4.5,

  volleyball: 4.0,
  "bóng chuyền": 4.0,

  "table tennis": 4.0,
  "bóng bàn": 4.0,

  // Martial Arts / Võ thuật
  boxing: 8.0,
  "muay thai": 8.0,
  judo: 7.5,
  taekwondo: 7.5,
  bjj: 7.5,
  "jiu-jitsu": 7.5,

  // Home Workout / Tập tại nhà
  calisthenics: 5.0,
  hiit: 5.0,
  "home workout": 5.0,
};

/**
 * Intensity multipliers for calculating final MET
 *
 * Maps to Vietnamese labels:
 * - light: "Sảng khoái, tươi tỉnh"
 * - moderate: "Hơi mệt nhưng ổn"
 * - hard: "Khá mệt, cần nghỉ ngơi"
 * - intense: "Rất mệt, kiệt sức"
 */
export const INTENSITY_MULTIPLIERS: Record<string, number> = {
  light: 0.75,
  moderate: 1.0,
  hard: 1.3,
  intense: 1.6,
};

/**
 * Get MET base value for an activity type
 */
export function getActivityMET(activityType: string | string[]): number {
  // Default MET for mixed or unknown activities
  const DEFAULT_MET = 5.5;

  if (Array.isArray(activityType)) {
    // For multiple activities, use the first non-sedentary one
    const mainActivity = activityType.find(type => type !== "sedentary" && !type.startsWith("sub:"));
    if (!mainActivity) return 0; // sedentary
    return MET_CATALOG[mainActivity.toLowerCase()] ?? DEFAULT_MET;
  }

  // Extract activity name from sub-activity format (e.g., "sub:sports:pickleball")
  const normalizedActivity = activityType.toLowerCase().replace(/^sub:(?:sports|martial_arts):/, "");

  return MET_CATALOG[normalizedActivity] ?? DEFAULT_MET;
}
