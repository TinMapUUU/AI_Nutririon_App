export type Gender = "male" | "female" | "other";
export type UserGoal = "lose_weight" | "maintain" | "gain_muscle";
export type ActivityLevel = "sedentary" | "light" | "moderate" | "active" | "very_active";
export type ActivityType =
  | "walking"
  | "gym"
  | "running"
  | "cycling"
  | "swimming"
  | "yoga"
  | "sports"
  | "martial_arts"
  | "home_workout"
  | "other"
  | "sedentary"
  | `sub:${string}`;
export type ActivityIntensity = "light" | "moderate" | "hard" | "intense";
export type WorkoutStyle = ActivityIntensity | "interval" | "continuous" | "mixed";

export type ActivityCalculationRequest = {
  activity_name: string;
  intensity: ActivityIntensity;
  sessions_per_week: number;
  minutes_per_session: number;
  weight_kg: number;
  bmr: number;
};

export type ActivityCalculationResponse = {
  activity_name: string;
  met_base: number;
  intensity_multiplier: number;
  met_final: number;
  calories_session: number;
  eeedaily: number;
  tdee: number;
  source: "local" | "ai" | "sedentary";
};

export type MealType = "breakfast" | "lunch" | "dinner" | "snack";
export type SubscriptionPlan = "free" | "premium" | "family";
export type SubscriptionStatus = "active" | "cancelled" | "expired" | "trial" | "grace_period" | "billing_issue";
export type FoodSource = "usda" | "custom" | "ai_generated" | "user_created" | "vn_database";
export type RecipeSource = "url" | "image";
export type RecipeNameSource = "AI" | "USER";
export type SourceReliability = "high" | "medium" | "low";
export type RecipeImageCategory = "meal" | "drink" | "snack" | "ingredient" | "not_food";

export type HealthCondition = { condition: string; notes?: string | null };
export type FoodPreference = { original_text: string; normalized_tags: string[] };

export type UserProfile = {
  id: string;
  user_id: string;
  height_cm: number | null;
  weight_kg: number | null;
  target_weight_kg: number | null;
  target_date: string | null;
  weekly_goal_kg: number | null;
  goal: UserGoal | null;
  activity_level: ActivityLevel | null;
  activity_type: ActivityType[] | null;
  sessions_per_week: number | null;
  minutes_per_session: number | null;
  workout_style: WorkoutStyle | null;
  daily_calorie_goal: number | null;
  daily_protein_goal_g: number | null;
  daily_carbs_goal_g: number | null;
  daily_fat_goal_g: number | null;
  cuisine_preferences: string[] | null;
  dietary_preferences: string[] | null;
  allergies: string[] | null;
  health_conditions: HealthCondition[] | null;
  food_preferences: FoodPreference[] | null;
  has_password?: boolean | null;
  password_prompt_count?: number | null;
  password_prompt_last_at?: string | null;
  ad_free_scans_used?: number | null;
  updated_at: string;
};

export type ActivityInfo = {
  activity_type: ActivityType[];
  sessions_per_week: number;
  minutes_per_session: number;
  workout_style: ActivityIntensity;
  sub_activity: string | null;
};

export type TDEEChangeEstimate = {
  old_tdee: number;
  new_tdee: number;
  difference: number;
  percent_change: number;
  message: string;
};

export type UserResponse = {
  id: string;
  email: string;
  name: string;
  avatar_url: string | null;
  phone: string | null;
  phone_verified: boolean;
  email_verified: boolean;
  locale: string;
  dob: string | null;
  age: number | null;
  gender: Gender | null;
  onboarding_completed: boolean;
  created_at: string;
  profile: UserProfile | null;
};

export type OnboardingPayload = {
  name: string;
  phone?: string;
  age?: number;
  gender?: Gender;
  height_cm?: number;
  weight_kg?: number;
  target_weight_kg?: number;
  target_date?: string;
  weekly_goal_kg?: number;
  goal?: UserGoal;
  activity_level?: ActivityLevel;
  activity_type?: ActivityType[];
  sessions_per_week?: number;
  minutes_per_session?: number;
  workout_style?: WorkoutStyle;
};

export type UserProfileUpdatePayload = Partial<UserProfile> & {
  age?: number;
  locale?: string;
};

export type WeightGoalPayload = {
  height_cm?: number;
  weight_kg: number;
  target_weight_kg?: number;
  target_date?: string;
  weekly_goal_kg?: number;
  goal: UserGoal;
  activity_level: ActivityLevel;
  activity_type?: ActivityType[];
  sessions_per_week?: number;
  minutes_per_session?: number;
  workout_style?: WorkoutStyle;
};

export type DeadlineValidationPayload = {
  current_weight_kg: number;
  target_weight_kg: number;
  weekly_goal_kg: number;
  deadline_date: string;
  goal: UserGoal;
};

export type DeadlineValidationResult = {
  is_valid: boolean;
  min_weeks: number;
  actual_weeks: number;
  actual_weekly_rate: number;
  suggested_deadline: string;
  warning_level: "safe" | "warning" | "danger";
  warning_message: string | null;
};

export type WeightGoalResponse = {
  id: string;
  user_id: string;
  current_weight_kg: number;
  target_weight_kg: number | null;
  target_date: string | null;
  goal: UserGoal;
  activity_level: ActivityLevel;
  weekly_rate_kg: number;
  bmr: number;
  tdee: number;
  daily_calorie_goal: number;
  protein_g: number;
  fat_g: number;
  carb_g: number;
  is_feasible: boolean;
  suggested_target_date: string | null;
  is_active: boolean;
  calculated_at: string;
};

export type WeightGoalRecommendation = {
  bmr: number;
  tdee: number;
  daily_calorie_goal: number;
  protein_g: number;
  fat_g: number;
  carb_g: number;
  weekly_rate_kg: number;
  is_feasible: boolean;
  suggested_target_date: string | null;
};

export type FoodSearchResult = {
  id: string;
  name: string;
  name_vi: string | null;
  calories_per_100g: number;
  protein_g: number;
  carbs_g: number;
  fat_g: number;
  serving_size_g: number;
  source: string;
  image_url?: string | null;
};

export type FoodResponse = FoodSearchResult & {
  fiber_g: number;
  sugar_g: number;
  sodium_mg: number;
  barcode: string | null;
  source: FoodSource;
  is_verified: boolean;
  created_at: string;
};

export type FoodCreatePayload = {
  name: string;
  name_vi?: string | null;
  cuisine_type?: string | null;
  calories_per_100g: number;
  protein_g?: number;
  carbs_g?: number;
  fat_g?: number;
  fiber_g?: number;
  sugar_g?: number;
  sodium_mg?: number;
  serving_size_g?: number;
  barcode?: string | null;
  image_url?: string | null;
  source?: FoodSource;
};

export type MicronutrientAmounts = Record<string, number>;

export type FoodLogResponse = {
  id: string;
  user_id: string;
  food_id: string | null;
  recipe_id: string | null;
  quantity_g: number;
  servings_logged: number | null;
  meal_type: MealType;
  calories_total: number;
  protein_total_g: number;
  carbs_total_g: number;
  fat_total_g: number;
  fiber_total_g: number | null;
  image_url: string | null;
  note: string | null;
  logged_at: string;
  created_at: string;
  food: FoodResponse | null;
  recipe: RecipeSummary | null;
  vitamins: MicronutrientAmounts | null;
  minerals: MicronutrientAmounts | null;
};

export type DailySummary = {
  date: string;
  total_calories: number;
  total_protein_g: number;
  total_carbs_g: number;
  total_fat_g: number;
  total_fiber_g: number;
  calorie_goal: number | null;
  protein_goal_g: number | null;
  carbs_goal_g: number | null;
  fat_goal_g: number | null;
  remaining_calories: number | null;
  remaining_protein_g: number | null;
  remaining_carbs_g: number | null;
  remaining_fat_g: number | null;
  total_vitamins: MicronutrientAmounts | null;
  total_minerals: MicronutrientAmounts | null;
  reference_goals: MicronutrientAmounts;
  logs: FoodLogResponse[];
};

export type NutrientTotal = {
  key: string;
  amount: number;
  unit: "g" | "mg" | "ug";
  source: string;
};

export type DailyMicronutrients = {
  date: string;
  coverage_ratio: number;
  covered_logs: number;
  total_logs: number;
  nutrients: NutrientTotal[];
  disclaimer: string;
};

export type MicronutrientPanel = {
  basis_label: string;
  nutrients: NutrientTotal[];
  disclaimer: string;
};

export type CoachInsight = {
  date: string;
  status: "no_data" | "on_track" | "attention";
  headline: string;
  observations: string[];
  next_actions: string[];
  based_on: string[];
};

export type WeeklyNutritionReport = {
  week_start: string;
  week_end: string;
  days_logged: number;
  average_calories: number;
  average_protein_g: number;
  average_carbs_g: number;
  average_fat_g: number;
  average_fiber_g: number;
  days_within_calorie_target: number;
  micronutrient_coverage_ratio: number;
  note: string;
};

export type PersonalizedMealSuggestions = {
  date: string;
  target_calories: number;
  suggestions: Array<{
    food_id: string;
    name: string;
    quantity_g: number;
    calories: number;
    protein_g: number;
    carbs_g: number;
    fat_g: number;
    cuisine: string | null;
    source: string;
  }>;
  disclaimer: string;
};

export type RecommendationNutrition = {
  calories: number;
  protein_g: number;
  carbs_g: number;
  fat_g: number;
  fiber_g: number;
};

export type RecommendationItem = {
  id: string;
  name: string;
  serving_label: string;
  nutrition: RecommendationNutrition;
  score: number;
  score_breakdown: Record<string, number>;
  reason_codes: string[];
  reasons: string[];
  why: string[];
  adjustments: string[];
  ingredient_tags: string[];
  source: "food_database_vn";
};

export type CoachSessionContext = {
  include_tags: string[];
  exclude_tags: string[];
  last_recommendation_ids: string[];
  meal_context?: "breakfast" | "lunch" | "dinner" | "snack" | "unknown" | null;
};

export type CoachClientRecommendation = {
  id?: string | null;
  name: string;
  reason: string;
  personalized_because: string[];
};

export type CoachAppliedConstraint = {
  type: "allergy" | "diet" | "health" | "goal" | "preference" | "temporary";
  label: string;
};

export type RecommendationResult = {
  date: string;
  meal_context: string;
  target: RecommendationNutrition & { remaining_meals: number; priority_nutrients: string[] };
  context_summary: { priority_nutrients: string[]; watch_nutrients: string[] };
  recommendations: RecommendationItem[];
  applied_personalization: {
    hard_constraints: string[];
    allergies: string[];
    diet_rules: string[];
    health_considerations: string[];
    preferences: string[];
    preference_tags: string[];
    session_constraints: string[];
  };
  safety_notices: string[];
  data_confidence: "low" | "medium" | "high";
  based_on: string[];
};

export type CoachChatResponse = {
  answer: string;
  result: RecommendationResult;
  session: CoachSessionContext;
  offer_profile_save: string[];
  recommendations: CoachClientRecommendation[];
  applied_constraints: CoachAppliedConstraint[];
  quick_replies: string[];
  confidence: "high" | "medium" | "low";
  disclaimer_required: boolean;
};

export type DateWithLogStats = {
  date: string;
  total_calories: number;
  calorie_goal: number | null;
  ratio: number;
};

export type DatesWithLogsResponse = {
  dates: DateWithLogStats[];
};

export type FoodLogCreatePayload = {
  food_id: string;
  quantity_g: number;
  meal_type: MealType;
  logged_at?: string;
  note?: string;
};

export type LogFromRecipePayload = {
  recipe_id: string;
  servings_logged: number;
  meal_type: MealType;
  logged_at?: string;
  note?: string;
};

export type AIScanModelUsed = "local_pth" | "gpt4o";

export type AIScanAlternative = {
  class_index?: number;
  class_name?: string;
  food_name?: string;
  food_name_vi?: string | null;
  confidence?: number;
  estimated_quantity_g?: number;
  serving_size_g?: number;
  calories_per_100g?: number;
  protein_g?: number;
  carbs_g?: number;
  fat_g?: number;
};

export type AIScanVitamins = {
  vitamin_a_mcg: number | null;
  vitamin_c_mg: number | null;
  vitamin_d_mcg: number | null;
  vitamin_e_mg: number | null;
  vitamin_b12_mcg: number | null;
};

export type AIScanMinerals = {
  calcium_mg: number | null;
  iron_mg: number | null;
  magnesium_mg: number | null;
  potassium_mg: number | null;
  zinc_mg: number | null;
  phosphorus_mg: number | null;
};

export type AIScanResult = {
  food_name: string;
  food_name_vi: string | null;
  confidence: number;
  estimated_quantity_g: number;
  serving_size_g?: number;
  calories_per_100g: number;
  protein_g: number;
  carbs_g: number;
  fat_g: number;
  vitamins?: AIScanVitamins | null;
  minerals?: AIScanMinerals | null;
  alternatives: AIScanAlternative[];
};

export type AIScanResponse = {
  scan_id: string;
  image_url: string;
  model_used: AIScanModelUsed;
  vn_food_id: number | null;
  result: AIScanResult | null;
  scanned_at: string;
  daily_scans_used: number;
  daily_scans_limit: number;
};

export type BatchScanItemStatus =
  | "success"
  | "not_recognized"
  | "upload_error"
  | "ai_error"
  | "timeout"
  | "backend_error";

export type BatchScanItem = {
  image_index: number;
  status: BatchScanItemStatus;
  scan_id: string | null;
  model_used: AIScanModelUsed | null;
  result: AIScanResult | null;
  error: { code: string; message: string } | null;
};

export type BatchScanResponse = {
  items: BatchScanItem[];
  daily_scans_used: number;
  daily_scans_limit: number;
};

export type ConfirmScanPayload = {
  scan_id: string;
  food_id?: string;
  quantity_g: number;
  meal_type: MealType;
  logged_at?: string;
  create_log?: boolean;
};

export type ConfirmScanResponse = {
  food_id: string;
  food_log_id: string | null;
  logged_at: string | null;
  message: string;
};

export type RecipeIngredient = {
  id?: string;
  ingredient_text?: string;
  sort_order?: number;
  name?: string;
  amount?: string | null;
  unit?: string | null;
  is_required?: boolean;
};

export type RecipeNutritionReference = {
  source: string;
  dish_name: string;
  dish_name_en?: string | null;
  vn_food_id?: number | null;
  pth_class_index?: number | null;
  serving_size_g: number;
  calories_per_100g: number;
  calories_per_serving: number;
  protein_g: number;
  carbs_g: number;
  fat_g: number;
};

export type RecipeSummary = {
  id: string;
  label: string;
  name?: string;
  original_name?: string | null;
  localized_names?: Record<string, string> | null;
  name_source?: RecipeNameSource | null;
  image_url: string | null;
};

export type Recipe = {
  id: string;
  user_id: string;
  label: string;
  name?: string;
  original_name: string | null;
  localized_names: Record<string, string> | null;
  name_source: RecipeNameSource | null;
  localized_recipe_texts?: Record<string, string> | null;
  pinned: boolean;
  source: RecipeSource;
  image_url: string | null;
  cook_time_minutes: number | null;
  servings: number;
  kcal: number;
  recipe_text: string;
  note: string | null;
  created_at: string;
  updated_at: string;
};

export type GeneratedRecipe = {
  label: string;
  original_name?: string | null;
  localized_names?: Record<string, string>;
  name_source?: RecipeNameSource;
  dish_name_vi?: string | null;
  dish_name_en?: string | null;
  cuisine?: string | null;
  category?: RecipeImageCategory | null;
  low_confidence?: boolean;
  alternatives?: string[];
  image_url: string | null;
  cook_time_minutes: number | null;
  servings: number;
  kcal: number;
  ingredients?: RecipeIngredient[];
  recipe_text: string;
  source_reliability: SourceReliability;
};

export type IdentifyDishResponse = {
  dish_name: string;
  dish_name_vi: string;
  dish_name_en: string;
  cuisine: string;
  category: RecipeImageCategory;
  confidence: number;
  recognition_source?: string;
  alternatives: string[];
  image_data_url: string;
  nutrition_reference?: RecipeNutritionReference | null;
};

export type RecipeCreatePayload = {
  label: string;
  original_name?: string | null;
  localized_names?: Record<string, string>;
  name_source?: RecipeNameSource | null;
  localized_recipe_texts?: Record<string, string>;
  image_url?: string | null;
  cook_time_minutes?: number | null;
  servings?: number;
  kcal: number;
  recipe_text: string;
  note?: string | null;
  source?: RecipeSource;
  pinned?: boolean;
  ingredient_edits_count?: number | null;
  recipe_text_edited?: boolean | null;
  recipe_text_delta_chars?: number | null;
};

export type RecipeOptimizePayload = {
  recipe_text: string;
  kcal: number;
  servings?: number;
  ingredients?: RecipeIngredient[];
  locale?: string;
};

export type RecipeLocalizedContentResponse = {
  locale: "vi" | "en";
  recipe_text: string;
  cached: boolean;
};

export type AIQuotaFeature = "nutrition_scan" | "recipe_ai";

export type UsageQuota = {
  limit: number;
  used: number;
  remaining: number;
  reset_at?: string;
};

export type UsageSummaryResponse = {
  plan: "free" | "premium_monthly" | "premium_annual" | "premium_lifetime" | string;
  is_premium: boolean;
  reset_at: string;
  quotas: Record<AIQuotaFeature, UsageQuota>;
};

export type AIQuotaExhaustedDetail = {
  code: "ai_quota_exhausted";
  feature: AIQuotaFeature;
  plan: UsageSummaryResponse["plan"];
  limit: number;
  used: number;
  remaining: number;
  reset_at: string;
};

export type RecipeOptimizeResponse = {
  recipe_text: string;
  kcal: number;
  ingredients?: RecipeIngredient[];
  changes: string[];
};

export type Subscription = {
  id: string;
  user_id: string;
  plan: SubscriptionPlan;
  status: SubscriptionStatus;
  revenuecat_app_user_id?: string | null;
  entitlement?: string | null;
  product_id?: "premium_monthly" | "premium_annual" | "premium_lifetime" | string | null;
  is_lifetime?: boolean;
  current_period_start?: string | null;
  current_period_end?: string | null;
  will_renew?: boolean;
  store?: "web" | "app_store" | "play_store" | null;
  expires_at: string | null;
  created_at: string;
  updated_at?: string;
};

export type EntitlementResponse = {
  entitled: boolean;
  subscription: Subscription | null;
};

export type LanguageOption = {
  locale: string;
  name: string;
  bundled: boolean;
};
